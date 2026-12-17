# Week 5 lab: a production ETL pipeline

ITCET-706-2402 Business Intelligence and Reporting · MCAST · Week 5

> **In the course repository** this folder arrives with `git pull`. It reads the Week 3 staging tables
> (or the CSV files if staging is missing) and rebuilds the marts with `../week04/week04_marts.sql`.
> **Task 1 replaces the Week 4 `dw` tables** with the production design. Staging is not touched.

## What is in this folder

| File | What it is |
| --- | --- |
| `week05_production_pipeline.ipynb` | The lab: Tasks 1–5 |
| `week05_pipeline_ddl.sql` | The production warehouse: `dw` with identity keys and SCD 2 customers, `etl` run control |
| `pipeline/config.py` | Settings from environment variables, quality thresholds |
| `pipeline/extract.py` | Reads one batch (a time window of orders) from staging |
| `pipeline/transform.py` | Cleans, conforms and validates the batch in Spark; rejects broken rows |
| `pipeline/load.py` | Merges the batch into `dw` in ONE PostgreSQL transaction, with quality checks |
| `pipeline/run.py` | Entry point: `run()`, `run_next()`, `init_warehouse()`, `refresh_marts()`, and the command line |
| `tests/test_transform.py` | Unit tests for the transformation rules (pytest) |

## How a run works

```
watermark ─▶ extract (Spark) ─▶ transform + validate (Spark) ─┬─▶ rejects
                                                             ▼
             ┌──────────── one PostgreSQL transaction ─────────────┐
             │ COPY to work tables → upsert products, sellers      │
             │ → SCD 2 customers → upsert facts (point-in-time)    │
             │ → checks → rejects → move the watermark             │
             └─────── commit if every check passes, else roll back ┘
                                                             ▼
                                                    etl.run_log (SUCCESS / FAILED)
```

## Running it from a terminal (Task 5)

```bash
cd /workspace/week05                                   # inside the course stack
python -m pipeline.run --init                          # recreate dw and etl (wipes dw!)
python -m pipeline.run --until 2017-03-31              # first load
python -m pipeline.run --next                          # the next month after the watermark
python -m pipeline.run --until 2018-12-31 --refresh-marts
echo $?                                                # 0 = success, 1 = failed (a scheduler reads this)
```

## Expected results with the full Olist data

| After | Expected |
| --- | --- |
| Unit tests | 3 passed (4 after your TODO test) |
| All runs up to 2018-12-31 | `dw.fact_order_items` = 112,650 rows; revenue identical to staging |
| `dw.dim_customer` | more rows than 96,097: customers who moved have more than one version |
| `etl.run_log` | one row per run; failed runs never move the watermark |

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `ModuleNotFoundError: pipeline` | Open the notebook from the `week05` folder (the package must be next to it) |
| `ModuleNotFoundError: pytest` | The notebook installs it automatically; or run `pip install pytest` in a terminal |
| `relation "etl.watermark" does not exist` | Run Task 1 (`init_warehouse`) first |
| A run FAILED on "unknown members within limit" | Some rows did not find their product, seller or customer. Look at the batch in staging; raise `MAX_UNKNOWN_SHARE` in `config.py` only if the business agrees |
| Every `run_next()` fails on the same month | The pipeline will not skip a broken batch: fix the cause, then run again |
| `cannot drop table … other objects depend on it` | You have an old copy of the DDL: `git pull` (the scripts now use `CASCADE`) |

---
Previous: **Week 4**, building the star schema and data marts (`week04`). Next: **Week 6**, deep data analysis at scale (`week06`).
