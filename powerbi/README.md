# Power BI Lab: Supplementary Alternative to Superset

ITCET-706-2402 Business Intelligence and Reporting · MCAST · Supplementary · LO4: dashboards that communicate insight

> The unit's dashboard tool is **Apache Superset** (Weeks 8–9). This folder shows the same ideas in
> **Microsoft Power BI Desktop** (free, Windows only). You may use Power BI for the Assignment 03 dashboard instead
> of Superset: see Part H of the lab guide, and follow the assignment brief for what to submit.

## What is in this folder

| File | What it is |
| --- | --- |
| `powerbi_lab_guide.md` | Step-by-step guide: connect to the warehouse, Power Query, the star model, DAX measures, report pages, drill-through, bookmarks, PBIP and Git |
| `powerbi_views.sql` | Views for Power BI (a date table without the unknown row, an order-grain review fact, freshness) and CHECK queries. **Run it first.** |
| `powerbi_measures.dax` | The DAX measures, commented: paste them one at a time |
| `mcast_powerbi_theme.json` | A report theme in the MCAST palette (View → Themes → Browse for themes) |

## Order of work

1. Install Power BI Desktop (Windows). Start the course stack.
2. Run `powerbi_views.sql`; write down the CHECK results.
3. Follow `powerbi_lab_guide.md`, Parts A–G. Save your work as a `.pbip` in `my-work/` (not committed).

## Good to know

- Needs the Week 5 warehouse. The review pages need Week 7 Task 1; without it the review fact is empty.
- Re-running Week 7 Task 1 drops the review views (`CASCADE`): run `powerbi_views.sql` again afterwards.
- Nothing here changes the Superset labs: both paths use the same warehouse.

---
Related: **Week 8**, visualisation principles and Superset (`week08`) · **Week 9**, interactive dashboards and storytelling (`week09`).
