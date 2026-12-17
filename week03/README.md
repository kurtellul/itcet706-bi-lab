# Week 3 lab pack: Spark architecture and data ingestion

> **In the course repository** this folder is already in place, the Olist data goes in `data/olist`, and the
> PostgreSQL JDBC driver is built into the lab image, so you can skip the set-up steps below and just
> `git pull`, then open the notebook in JupyterLab.

ITCET-706-2402 Business Intelligence and Reporting · MCAST · Week 3

## What is in this pack

| File | Used for |
| --- | --- |
| `week03_spark_ingestion.ipynb` | Tasks 1–4: Spark UI and partitions, lazy evaluation, ingesting all nine Olist files, the holidays API |
| `olist_schemas.py` | Declared schemas for the nine Olist files, plus the expected row counts. **Keep it: you reuse it every week** |
| `holidays_2016_2018.json` | Offline copy of the holidays data, used when the API cannot be reached |

## Where to put it

Unzip into your course repository so the folders look like this:

```
itcet706-bi-lab/
├── data/olist/          <- the 9 Olist CSV files (from Week 1)
├── data/staging/        <- created by this lab (Parquet)
└── week03/              <- this lab pack
```

`olist_schemas.py` must sit in the same folder as the notebook.

## Before you start

1. Start the stack: `docker compose up -d`, then `docker compose ps` (all services running).
2. Make sure the `staging` schema exists: `CREATE SCHEMA IF NOT EXISTS staging;`
3. Open JupyterLab at http://localhost:8888 and open `week03/week03_spark_ingestion.ipynb`.
4. After the setup cell runs, the Spark UI is at http://localhost:4040 (4041 if another Spark
   session is already open). The course stack publishes this port. In Codespaces, open it from the
   **Ports** tab.

## Settings (environment variables)

| Variable | Default | Meaning |
| --- | --- | --- |
| `OLIST_DIR` | `../data/olist` | Folder with the Olist CSV files |
| `STAGING_DIR` | `../data/staging` | Where the Parquet staging tables are written |
| `WRITE_TO_POSTGRES` | `1` | Set to `0` to write Parquet only (e.g. Databricks Free Edition) |
| `PG_HOST` / `PG_DB` | `postgres` / `warehouse` | Database host and name |
| `PG_USER` / `PG_PASSWORD` | `bi` / `bi` | Course stack only; never reuse these elsewhere |
| `PG_JDBC_JAR` | not set | Path to a local PostgreSQL JDBC driver jar (works offline) |

The JDBC driver works exactly as in Week 2: see the Week 2 README.

## Expected row counts (Task 3)

| Table | Rows |
| --- | ---: |
| orders | 99,441 |
| order_items | 112,650 |
| customers | 99,441 |
| products | 32,951 |
| sellers | 3,095 |
| payments | 103,886 |
| reviews | 99,224 |
| geolocation | 1,000,163 |
| category_translation | 71 |

If `reviews` is wrong, the file was read without `multiLine` and `escape`: some comments contain
line breaks and quotes. Do not compare with `wc -l`: the header and multi-line comments make the
line count higher than the row count.

Geolocation is about a million rows, so writing it over JDBC takes a minute or two. On a
low-memory laptop you may keep geolocation in Parquet only this week.

## Task 4: the holidays API

The notebook calls `https://brasilapi.com.br/api/feriados/v1/{year}` for 2016–2018, with a
10-second timeout. If that fails (no internet, or the API is down), it loads
`holidays_2016_2018.json` instead and records `source = "file"`.

`holidays_2016_2018.json` is a **sample compiled in the API's format** (`date`, `name`, `type`):
the eight fixed national holidays plus Good Friday (moveable, two days before Easter). It is not a
copy of the API's own output, which may include extra dates. Comparing the two is part of Task 4.

## Running on Databricks Free Edition (fallback)

- Upload the Olist files to a volume and set `DATA` and `STAGING` to volume paths.
- Set `WRITE_TO_POSTGRES = False` in the setup cell.
- Serverless compute does not support the RDD API: replace `df.rdd.getNumPartitions()` with
  `df.select(F.spark_partition_id()).distinct().count()`, and skip the Spark UI questions.
- Remove the `.master("local[*]")` line.

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `ModuleNotFoundError: olist_schemas` | Put `olist_schemas.py` next to the notebook |
| Spark UI does not open | Run a cell that uses `spark`; check port 4040 (or 4041) is published |
| Review rows split or shifted | Use `multiLine=True` and `escape='"'` (already in the notebook) |
| `[CAST_INVALID_INPUT]` or other ANSI errors | Spark 4 strict casts: fix the schema type, or use `try_cast` in SQL |
| `ClassNotFoundException: org.postgresql.Driver` | JDBC driver missing: see the Week 2 README |
| `requests` error or timeout | Expected without internet: the cell falls back to the JSON file |

## Data licence

Olist Brazilian E-Commerce Public Dataset, CC BY-NC-SA 4.0 (Kaggle). For teaching use only.

---
Previous: **Week 2**, ETL concepts and types of analysis (`week02`). Next: **Week 4**, building the star schema and data marts (`week04`).
