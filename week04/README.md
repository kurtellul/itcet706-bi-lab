# Week 4 lab: building the star schema and data marts

ITCET-706-2402 Business Intelligence and Reporting · MCAST · Week 4

> **In the course repository** this folder arrives with `git pull`. It reads last week's staging
> tables (Week 3, Task 3). If you did not finish Week 3, the notebook falls back to the CSV files.

## What is in this folder

| File | Task | Run it in |
| --- | --- | --- |
| `week04_dw_ddl.sql` | 1. Create the five empty `dw` tables with primary keys, foreign keys and indexes | DBeaver |
| `week04_build_star.ipynb` | 2–3. Clean and conform, build four dimensions and the fact table, load `dw`, reconcile | JupyterLab |
| `week04_marts.sql` | 4. Build three data marts from the star, then answer five example questions | DBeaver |

## Order of work

1. Start the stack: `docker compose up -d`.
2. **Task 1:** open `week04_dw_ddl.sql` in DBeaver (connection: `localhost`, `5432`, `warehouse`, `bi` / `bi`)
   and run the whole script (**Alt + X**). The last query lists five tables.
3. **Tasks 2–3:** open `week04_build_star.ipynb` in JupyterLab and run the cells in order.
   The reconcile cell must print **RECONCILED**.
4. **Task 4:** open `week04_marts.sql` in DBeaver and run it. Query 1 must show the same revenue twice.

## The star schema you build

```
                 dim_date (date_key = yyyymmdd, -1 unknown)
                    | purchase / delivered / estimated
dim_customer --- fact_order_items --- dim_product
                    |   grain: one row per order item
                 dim_seller
```

## Expected results with the full Olist data

| Check | Expected |
| --- | --- |
| `dw.fact_order_items` rows | 112,650 (same as staging order items) |
| `dw.dim_customer` rows | 96,097 (96,096 real customers + the unknown member) |
| `dw.dim_date` rows | 1,097 (1,096 days in 2016–2018 + unknown) |
| Duplicate grain keys | 0 |
| Revenue in `dw` | exactly the same as in staging |

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `relation "dw.dim_date" does not exist` | Run Task 1 (`week04_dw_ddl.sql`) first |
| `schema "dw" does not exist` in the DDL | Create it: `CREATE SCHEMA dw;` (Week 1 smoke test), or run the DDL again: it creates it |
| `violates foreign key constraint` | The fact table was loaded before a dimension, or a key was not looked up. Re-run the whole notebook: it empties and reloads in the right order |
| `duplicate key value violates unique constraint` | The tables were not emptied first. Re-run the load cell: it truncates before appending |
| `ModuleNotFoundError: olist_schemas` | The `week03` folder must be next to `week04` (it is, in the course repository) |
| No PostgreSQL (Databricks fallback) | Set `WRITE_TO_POSTGRES=0`: the star is written to Parquet in `data/dw` and Task 4 is done in Spark SQL |

---
Previous: **Week 3**, Spark architecture and data ingestion (`week03`). Next: **Week 5**, production ETL pipelines (`week05`).
