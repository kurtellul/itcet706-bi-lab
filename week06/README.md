# Week 6 Lab: Deep Data Analysis

ITCET-706-2402 Business Intelligence and Reporting · MCAST · Week 6 · LO3: deep data analysis

> **In the course repository** this folder arrives with `git pull`. It reads the warehouse built by the
> **Week 5** pipeline: make sure it is loaded up to 2018-12-31 (`python -m pipeline.run --until 2018-12-31`
> in the `week05` folder).

## What is in this folder

| File | What it is |
| --- | --- |
| `week06_deep_analysis.ipynb` | The lab: six analyses in Spark, with charts and TODO questions |
| `week06_analysis_queries.sql` | The same analyses in PostgreSQL SQL, for DBeaver or VS Code (good practice for Practical 02) |

## The six tasks

| Task | Question | Technique |
| --- | --- | --- |
| 1 | How is the business growing? | KPI definitions, `lag`, moving averages |
| 2 | How long do deliveries really take? | Mean vs median, percentiles, IQR outliers, histogram |
| 3 | Do a few sellers bring most of the revenue? | Pareto (80/20), ABC classes |
| 4 | Do customers come back? | Cohort analysis, repeat rate |
| 5 | Which customers matter most? | RFM scores and rule-based segments |
| 6 | Do heavier items cost more to ship? | Correlation; plotting a sample |

Everything here is **descriptive analysis**: measuring and describing what happened. Week 7 asks **why**.
No model is trained anywhere: segments come from transparent rules.

## Settings

| Variable | Default | Meaning |
| --- | --- | --- |
| `MIN_N` | `500` | Groups with fewer rows are left out when comparing rates (e.g. late % by state) |

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `relation "dw.fact_order_items" does not exist` | Run the Week 5 pipeline first |
| Very few rows, or the last months missing | The pipeline has not loaded everything: run it `--until 2018-12-31` |
| `read with psycopg (fallback)` in the first cell | Spark did not find the JDBC driver; results are the same, only slower on very big data |
| A chart does not appear | Re-run the cell; in VS Code make sure the kernel is the container's Python |
| The cohort table is mostly empty | Expected: very few Olist customers come back (that is the insight!) |

---
Previous: **Week 5**, production ETL pipelines (`week05`). Next: **Week 7**, diagnostic analysis (`week07`).
