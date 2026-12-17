# Week 1 lab: BI foundations and the course stack smoke test

ITCET-706-2402 Business Intelligence and Reporting · MCAST · Week 1

> **In the course repository** this folder is already in place. Start the stack first (see `SETUP.md`),
> then open the notebook in JupyterLab (http://localhost:8888) or in VS Code inside the dev container.

## What is in this folder

| File | What it is |
| --- | --- |
| `week01_smoke_test.ipynb` | Checks that Spark, PostgreSQL and the JDBC driver all work, and creates the three schemas |

## You are done when

1. Spark prints **99,441** orders from `olist_orders_dataset.csv`;
2. the schemas `staging`, `dw` and `marts` exist in the `warehouse` database;
3. Spark can write a small test table to PostgreSQL over JDBC (step 4).

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `Path does not exist` for the Olist file | Put the 9 CSV files in `data/olist` (see `data/olist/README.md`) |
| DBeaver says "No active connection" | Select the `warehouse` connection in the SQL editor toolbar (Ctrl+9) |
| Step 4 fails: schema `staging` does not exist | Run step 2 first (in Codespaces the database starts empty) |
| VS Code cannot find SQLTools or Git | Reopen the folder in the dev container (Dev Containers: Reopen in Container) |

---
Next: **Week 2**, ETL concepts and types of analysis (`week02`).
