"""Entry point of the Week 5 pipeline.

From a notebook:              from pipeline import run as p
                              p.init_warehouse(); p.run(until="2017-06-30"); p.run_next()
From a terminal (scheduled):  python -m pipeline.run --until 2017-06-30
                              python -m pipeline.run --next --refresh-marts
"""
import argparse
import calendar
import json
import os
import time
from datetime import date, datetime

import pandas as pd
import psycopg
from pyspark.sql import SparkSession

from . import config
from .extract import extract_batch
from .transform import transform_batch
from .load import load_batch


def get_spark():
    spark = SparkSession.builder.master("local[*]").appName("week05-pipeline").getOrCreate()
    spark.sparkContext.setLogLevel("ERROR")
    return spark


def connect(autocommit=False):
    return psycopg.connect(**config.PG, autocommit=autocommit)


def query(sql, params=None):
    """Run a SELECT and return a pandas DataFrame (handy in the notebook)."""
    with connect() as conn, conn.cursor() as cur:
        cur.execute(sql, params)
        return pd.DataFrame(cur.fetchall(), columns=[d.name for d in cur.description])


# ----------------------------------------------------------------------------- set-up
SQL_DIM_DATE = """
INSERT INTO dw.dim_date
SELECT to_char(d, 'YYYYMMDD')::int, d::date,
       EXTRACT(YEAR FROM d)::smallint, EXTRACT(QUARTER FROM d)::smallint, EXTRACT(MONTH FROM d)::smallint,
       trim(to_char(d, 'Month')), to_char(d, 'YYYY-MM'), EXTRACT(DAY FROM d)::smallint,
       EXTRACT(ISODOW FROM d)::smallint, trim(to_char(d, 'Day')), EXTRACT(ISODOW FROM d) >= 6, false, NULL
FROM   generate_series(%(f)s::date, %(t)s::date, interval '1 day') AS d"""


def load_holidays(spark):
    path = os.path.join(config.STAGING_DIR, "holidays")
    if os.path.isdir(path):
        return [(str(r["date"])[:10], r["name"]) for r in spark.read.parquet(path).collect()]
    with open(config.WEEK03_DIR / "holidays_2016_2018.json", encoding="utf-8") as f:
        return [(h["date"], h["name"]) for h in json.load(f)]


def init_warehouse(spark=None):
    """Create dw and etl from scratch (DDL), then generate dim_date with holidays. Wipes dw!"""
    spark = spark or get_spark()
    ddl = (config.WEEK05_DIR / "week05_pipeline_ddl.sql").read_text(encoding="utf-8")
    with connect() as conn:
        with conn.transaction():
            conn.execute(ddl)
            conn.execute(SQL_DIM_DATE, {"f": config.DATE_FROM, "t": config.DATE_TO})
            with conn.cursor() as cur:
                cur.executemany("""UPDATE dw.dim_date SET is_holiday = true, holiday_name = %s
                                   WHERE full_date = %s::date AND holiday_name IS NULL""",
                                [(n, d) for d, n in load_holidays(spark)])
    print("dw and etl created; dim_date:", query("SELECT COUNT(*) AS n FROM dw.dim_date")["n"][0], "rows")


# ----------------------------------------------------------------------------- one run
def watermark():
    return query("SELECT high_water FROM etl.watermark WHERE source = 'orders'")["high_water"][0]


def run(until, window_from=None, inject_fault=None, spark=None):
    """Load orders purchased after window_from (default: the watermark) up to the end of `until`."""
    spark = spark or get_spark()
    window_from = window_from or watermark()
    window_to = datetime.fromisoformat(f"{until} 23:59:59")
    t0 = time.time()
    with connect(autocommit=True) as c:
        run_id = c.execute("""INSERT INTO etl.run_log (window_from, window_to, status)
                              VALUES (%s, %s, 'RUNNING') RETURNING run_id""",
                           (window_from, window_to)).fetchone()[0]
    print(f"run {run_id}: orders purchased after {window_from} up to {window_to}"
          + (f"  [fault injected: {inject_fault}]" if inject_fault else ""))
    status, message, stats = "SUCCESS", None, {}
    try:
        t = transform_batch(extract_batch(spark, str(window_from), str(window_to)), inject_fault)
        extracted = t["extracted"].count()
        with connect() as conn:
            with conn.transaction():                       # everything below commits together, or not at all
                stats = load_batch(conn, t, run_id, window_to, config.MAX_UNKNOWN_SHARE,
                                   config.REVENUE_TOLERANCE, extracted)
        stats["rows_extracted"] = extracted
    except Exception as e:                                 # the transaction has already rolled back
        status, message = "FAILED", f"{type(e).__name__}: {e}"
    with connect(autocommit=True) as c:
        c.execute("""UPDATE etl.run_log SET finished_at = now(), status = %s, message = %s,
                     rows_extracted = %s, rows_rejected = %s, rows_loaded = %s, new_customer_versions = %s
                     WHERE run_id = %s""",
                  (status, message, stats.get("rows_extracted"), stats.get("rows_rejected"),
                   stats.get("rows_loaded"), stats.get("new_customer_versions"), run_id))
    print(f"run {run_id}: {status} in {time.time() - t0:.1f} s", stats if status == "SUCCESS" else message)
    return status


def run_next(months=1, **kwargs):
    """Load the next `months` calendar month(s) after the watermark (the scheduled job)."""
    w = watermark()
    y, m = w.year, w.month + months
    y, m = y + (m - 1) // 12, (m - 1) % 12 + 1
    until = date(y, m, calendar.monthrange(y, m)[1]).isoformat()
    return run(until, **kwargs)


def refresh_marts():
    """Rebuild the Week 4 marts from the updated star (a separate step after the load)."""
    sql = (config.WEEK04_DIR / "week04_marts.sql").read_text(encoding="utf-8")
    with connect() as conn, conn.transaction():
        conn.execute(sql)
    print("marts refreshed:", query("SELECT COUNT(*) AS n FROM marts.sales_monthly")["n"][0], "rows in sales_monthly")


def main():
    ap = argparse.ArgumentParser(description="ITCET-706 Week 5 Olist pipeline")
    ap.add_argument("--init", action="store_true", help="create dw and etl from scratch (wipes dw)")
    ap.add_argument("--until", help="load up to this date (YYYY-MM-DD)")
    ap.add_argument("--next", action="store_true", help="load the next month after the watermark")
    ap.add_argument("--refresh-marts", action="store_true", help="rebuild the marts after loading")
    a = ap.parse_args()
    ok = True
    if a.init:
        init_warehouse()
    if a.until:
        ok = run(a.until) == "SUCCESS"
    elif a.next:
        ok = run_next() == "SUCCESS"
    if ok and a.refresh_marts:
        refresh_marts()
    raise SystemExit(0 if ok else 1)          # a non-zero exit code tells a scheduler the job failed


if __name__ == "__main__":
    main()
