# Week 8 Lab: Visualisation Principles and Superset

ITCET-706-2402 Business Intelligence and Reporting · MCAST · Week 8

> **In the course repository** this folder arrives with `git pull`. It needs the **Week 5** warehouse (loaded up
> to 2018-12-31) and, for the review charts, **Week 7 Task 1** (the `dw.fact_order_review` table).
> Superset starts with `docker compose --profile superset up -d` and opens at http://localhost:8088.

## What is in this folder

| File | What it is |
| --- | --- |
| `week08_dashboard_datasets.sql` | Creates the views Superset uses (`marts.v_dashboard_orders`, `marts.v_dashboard_freshness`) and the CHECK queries your dashboard must match. **Run it first.** |
| `week08_chart_principles.ipynb` | Part 1: six chart principles, each a misleading chart and a better one, with TODO questions (pandas + matplotlib, no Spark) |
| `week08_superset_lab.md` | Part 2: step-by-step guide to the Olist Customer Experience dashboard in Superset |

## Order of work

1. Run `week08_dashboard_datasets.sql` (DBeaver or VS Code). Write down the results of the CHECK queries.
2. Part 1: the notebook (about 10 minutes in class).
3. Part 2: follow `week08_superset_lab.md` (Parts A–E in class, F–G at home).

## The six principles (part 1)

| Task | Principle |
| --- | --- |
| 1 | Choose the chart for the question: sorted bars beat pies for comparisons |
| 2 | Bars start at zero |
| 3 | Declutter: sort, label directly, one colour, a title with the message |
| 4 | Colour with purpose: one highlight; never rely on red vs green alone |
| 5 | Small multiples instead of spaghetti lines |
| 6 | The dual-axis trap |

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `relation "marts.v_dashboard_orders" does not exist` | Run `week08_dashboard_datasets.sql` |
| The view disappeared after re-running Week 7 Task 1 | That task drops `dw.fact_order_review` with `CASCADE`: run `week08_dashboard_datasets.sql` again |
| Review charts are empty | Run Week 7 Task 1 (it loads the reviews), then this week's SQL file again |
| Week 9 story views disappeared after re-running this file | It drops `v_dashboard_orders` with `CASCADE`: run `week09_story_datasets.sql` again |
| Superset does not open | Wait 2–4 minutes after the first start; `docker compose logs superset` |
| More Superset problems | See the troubleshooting table at the end of `week08_superset_lab.md` |

---
Previous: **Week 7**, diagnostic analysis (`week07`). Next: **Week 9**, interactive dashboards and storytelling (`week09`).
