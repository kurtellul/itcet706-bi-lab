# Week 2 Lab: ETL Concepts and SCD Type 2

> **In the course repository** this folder is already in place, the Olist data goes in `data/olist`, and the
> PostgreSQL JDBC driver is built into the lab image, so you can skip the set-up steps below and just
> `git pull`, then open the notebook in JupyterLab.

ITCET-706-2402 Business Intelligence and Reporting · MCAST · Week 2

## What is in this pack

| File | Used for |
| --- | --- |
| `week02_etl_lab.ipynb` | Tasks 1–3 in PySpark: extract with a schema, profile, clean, load to staging, reconcile |
| `week02_scd_type2.sql` | Task 4 in SQL: slowly changing dimension type 2 (run in DBeaver) |
| `dim_customer_initial.csv` | The 5 starting customers for Task 4 (same rows as the INSERTs in the SQL file) |
| `customer_changes_day2.csv` | The day-2 extract for Task 4: one customer moved, one unchanged, one new |

## Where to put it

Unzip into your course repository so the folders look like this:

```
itcet706-bi-lab/
├── data/olist/          <- the 9 Olist CSV files
└── week02/              <- this lab pack
```

The notebook reads the Olist files from `../data/olist`. If yours are elsewhere, set the
environment variable `OLIST_DIR`.

## Before you start

1. Start the stack: `docker compose up -d`, then `docker compose ps` (all services running).
2. Make sure the `staging` schema exists (Week 1 smoke test): `CREATE SCHEMA IF NOT EXISTS staging;`
3. Open JupyterLab at http://localhost:8888 and open `week02/week02_etl_lab.ipynb`.

## Connection settings

The notebook reads these environment variables, with defaults that match the course stack:

| Variable | Default | Meaning |
| --- | --- | --- |
| `PG_HOST` | `postgres` | Database host. Inside Docker Compose use the service name, not `localhost` |
| `PG_DB` | `warehouse` | Database name |
| `PG_USER` / `PG_PASSWORD` | `bi` / `bi` | Database user (course stack only; never reuse these elsewhere) |
| `OLIST_DIR` | `../data/olist` | Folder with the Olist CSV files |
| `PG_JDBC_JAR` | not set | Path to a local PostgreSQL JDBC driver jar (works offline) |

If your course repository uses different names, change them in the stack's `.env` file or
set the variables before starting JupyterLab.

## The PostgreSQL JDBC driver

Spark needs the PostgreSQL JDBC driver to talk to the database.

- The course image should already include it.
- If it does not, the notebook downloads `org.postgresql:postgresql` from Maven the first time
  (this needs internet). Check https://jdbc.postgresql.org/ for the current 42.7.x version.
- For offline use (for example Practical 02, which has no internet), set `PG_JDBC_JAR` to the
  path of a downloaded `postgresql-42.7.x.jar`.

## Task 4 expected result

After running Parts 1–3 of `week02_scd_type2.sql`:

- 7 rows in `dw.dim_customer_scd`, of which 6 are current
- `c001` has two rows: SP valid 2017-01-15 to 2018-02-28 (not current), and RJ valid from 2018-03-01 (current)
- Running Part 3 again changes nothing (the load is idempotent)

## Troubleshooting

| Symptom | Likely cause | Fix |
| --- | --- | --- |
| `ClassNotFoundException: org.postgresql.Driver` | JDBC driver not on Spark's classpath | Use the course image, allow the Maven download, or set `PG_JDBC_JAR` |
| `Connection refused` to `postgres:5432` | Stack not running, or using `localhost` inside a container | `docker compose ps`; use host `postgres` inside containers |
| `relation "staging.customers_clean" does not exist` | Schema missing | `CREATE SCHEMA IF NOT EXISTS staging;` |
| Spark settings ignored | A Spark session was already running | Restart the notebook kernel, then run from the top |
| All timestamps are null | Schema does not match the file | Check column order and `TimestampType` in the schema |
| Counts differ after the load | Write failed half-way, or rows were filtered | Re-run the load cell (it overwrites); check the rejects |

## Data licence

The Olist dataset is published on Kaggle under CC BY-NC-SA 4.0 (non-commercial, share-alike).
The two small CSV files in this pack are invented examples for teaching.

---
Previous: **Week 1**, BI foundations and the smoke test (`week01`). Next: **Week 3**, Spark architecture and data ingestion (`week03`).
