# Week 7 Lab: Diagnostic Analysis

ITCET-706-2402 Business Intelligence and Reporting · MCAST · Week 7 · LO3: deep data analysis

> **In the course repository** this folder arrives with `git pull`. It needs:
> - the warehouse built by the **Week 5** pipeline, loaded up to 2018-12-31
>   (`python -m pipeline.run --until 2018-12-31` in the `week05` folder);
> - the Olist CSV files in `data/olist` (they are already there if Weeks 3–5 worked).

## What is in this folder

| File | What it is |
| --- | --- |
| `week07_diagnostic_analysis.ipynb` | The lab: six tasks in Spark, with charts and TODO questions |
| `week07_review_fact.sql` | DDL for the new fact table `dw.fact_order_review` (the notebook runs it for you in Task 1) |
| `week07_diagnostic_queries.sql` | The same analyses in PostgreSQL SQL, for DBeaver or VS Code (good practice for Practical 02) |

## The six tasks

| Task | Question | Technique |
| --- | --- | --- |
| 1 | The warehouse has no reviews. Can we add them? | New fact table at its own grain; profiling; one review per order |
| 2 | When did things get worse, and why? | Symptom over time; mix vs rate decomposition; contribution by state |
| 3 | Does the delivery outcome explain the reviews? | Drill-down; roll-up with `ROLLUP` and `GROUPING` |
| 4 | Which states are really worse than average? | Rates with 95% confidence intervals |
| 5 | Are some categories really worse, or just later? | Confounders, Simpson's paradox, stratifying, standardising |
| 6 | What else matters, and how big is the prize? | More hypotheses; what-if sizing; evidence table; root-cause write-up |

This is **diagnostic analysis**: explaining why something happened, with transparent calculations on the
warehouse. No model is trained anywhere.

**Order of work:** run the notebook's Task 1 first. It creates and loads `dw.fact_order_review`; the SQL file
needs that table. Reloading the table drops the `marts.v_orders` view: run the first statement of the SQL file again.

## Settings

| Variable | Default | Meaning |
| --- | --- | --- |
| `MIN_N` | `500` | Groups with fewer orders are left out when comparing rates |
| `MONTH_B` | the worst month | The month to explain in Task 2, e.g. `2018-03` |
| `OLIST_DIR` | `../data/olist` | Where the Olist CSV files are |

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `relation "dw.fact_order_items" does not exist` | Run the Week 5 pipeline first |
| `FileNotFoundError` or `Path does not exist` for the reviews file | Put the Olist CSV files in `data/olist` (see `data/olist/README.md`) |
| `ModuleNotFoundError: olist_schemas` | Open the notebook from the `week07` folder, so `../week03` can be found |
| Review row count is not 99,224 | The CSV was read without `multiLine` and `escape`: use the cell as given |
| `relation "marts.v_orders" does not exist` in the SQL file | Run statement 0 (`CREATE OR REPLACE VIEW marts.v_orders …`) again |
| `read with psycopg (fallback)` in the first cells | Spark did not find the JDBC driver; results are the same, only slower |

---
Previous: **Week 6**, deep data analysis (`week06`). Next: **Week 8**, visualisation principles and Superset (`week08`).
