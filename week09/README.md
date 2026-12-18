# Week 9 Lab: Interactive Dashboards and Storytelling

ITCET-706-2402 Business Intelligence and Reporting · MCAST · Week 9 · LO4: dashboards that communicate insight

> **In the course repository** this folder arrives with `git pull`. It builds on **Week 8**: the view
> `marts.v_dashboard_orders` and the **Olist Customer Experience** dashboard in Superset.
> Superset starts with `docker compose --profile superset up -d` (http://localhost:8088).

## What is in this folder

| File | What it is |
| --- | --- |
| `week09_storyboard.md` | Part 1: plan the story on paper (audience, Big Idea, SCQA, one tab per chapter, the 3-minute talk), with an Olist example |
| `week09_story_datasets.sql` | Datasets for the story: a materialized monthly view, states with intervals and "extra unhappy customers", the size of the prize, and real events to annotate. **Run it before parts 2 and 3.** |
| `week09_explanatory_charts.ipynb` | Part 2: explanatory charts with annotations, a highlight and a call-out; saves one story figure to `my-work/` (no Spark) |
| `week09_story_dashboard_lab.md` | Part 3: turn the Week 8 dashboard into a three-tab story dashboard in Superset (annotation layer, Markdown narrator, scoped filters, drill by) |

## Order of work

1. Part 1: fill in the storyboard (`my-work/week09_storyboard.md`), about 10 minutes.
2. Run `week09_story_datasets.sql`; note the CHECK results (top states, the size of the prize).
3. Part 2: the notebook, about 10 minutes.
4. Part 3: Superset, Parts A–D in class, Part E at home.

## Good to know

- `marts.mv_story_monthly` is a **materialized view**: fast to chart, but it does not update by itself. After a new
  pipeline run: `REFRESH MATERIALIZED VIEW marts.mv_story_monthly;`
- Re-running Week 8's SQL file drops these views (`CASCADE`): run this week's SQL file again afterwards.

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `relation "marts.v_dashboard_orders" does not exist` | Run Week 8's `week08_dashboard_datasets.sql` first |
| Review numbers are empty | Run Week 7 Task 1, then the Week 8 and Week 9 SQL files again |
| The notebook cannot save the figure | Open it from the `week09` folder, so `../my-work` is the repository's `my-work` |
| More Superset problems | See the table at the end of `week09_story_dashboard_lab.md` |

---
Previous: **Week 8**, visualisation principles and Superset (`week08`). Next: **Week 10**, integration and assignment clinic (`week10`).
