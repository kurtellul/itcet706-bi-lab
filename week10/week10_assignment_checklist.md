# Week 10 clinic: self-check and plan for Assignment 03

ITCET-706-2402 Business Intelligence and Reporting · MCAST · Week 10

Use this list to check your own work **before** you submit. It follows the unit's four learning outcomes and the
habits practised each week. It does not replace the official brief and marking criteria: read those first, and if
anything here differs, the brief wins.

---

## 1. Evidence per learning outcome

### LO1: data warehouse concepts
- [ ] The business context and the questions the warehouse answers are stated
- [ ] The architecture is shown: sources → staging → warehouse → marts → dashboard
- [ ] The star schema is drawn, with the grain of each fact written as a sentence
- [ ] Design choices are justified (grain, dimensions, slowly changing dimensions, unknown members), not only described

### LO2: implement the warehouse with ETL and data marts
- [ ] Data is read with a declared schema; the Excel → Parquet step is explained
- [ ] Every data quality issue from the profile has a rule (decision record D3–D8)
- [ ] Rejected rows are kept and counted, not silently dropped
- [ ] Loads are repeatable: re-running does not duplicate rows (upserts or truncate-and-load, justified)
- [ ] Reconciliation: source rows = loaded + rejected; key totals match between staging and the warehouse
- [ ] Marts store additive measures; ratios are built from parts
- [ ] Code is in Git with a README that says how to run it, in what order

### LO3: deep data analysis (no machine learning)
- [ ] KPIs are defined precisely (grain, filters, formula)
- [ ] Descriptive analysis goes beyond totals: trends, distributions, concentration, cohorts or segments
- [ ] At least one diagnostic question is followed from symptom to a supported explanation
- [ ] Comparisons are fair: counts shown, small groups excluded, complete periods, confounders considered
- [ ] Claims use careful wording; limits are stated

### LO4: dashboards that communicate insight
- [ ] The dashboard has a stated audience and a Big Idea
- [ ] KPI tiles have comparisons; every chart title states a message
- [ ] Chart choices follow the principles (zero baselines, no dual axes, one highlight colour)
- [ ] Definitions and data freshness are on the dashboard
- [ ] Dashboard numbers reconcile with SQL checks (show one example)
- [ ] Evidence: screenshots, the exported dashboard ZIP, and, if asked for, the 3-minute story

### Throughout
- [ ] Critical evaluation: what worked, what did not, alternatives you rejected and why
- [ ] Sources cited consistently (dataset: Chen, D. (2012) Online Retail II. UCI. doi:10.24432/C5CG6D)
- [ ] Use of any AI tools follows the MCAST policy and the brief, and is acknowledged as required
- [ ] No passwords, `.env` files or large data files in Git

---

## 2. Plan backwards from the deadline

Fill in your dates. Leave the last week for checking, not building.

| Milestone | Done by (date) | Evidence |
| --- | --- | --- |
| Profile and decision record D1–D9 | | `my-work/week10_design_decisions.md` |
| Staging and star schema loaded once | | Row counts, reconciliation query |
| Pipeline repeatable with checks and run log | | Two runs, same totals |
| KPIs and analyses (descriptive + one diagnostic) | | Notebook or SQL with results |
| Storyboard and dashboard | | Screenshots, ZIP export |
| Report written | | Draft |
| Final checks against this list and the brief | | Submission |

## 3. Questions to bring to the clinic

Write down the two or three questions where you are stuck. Concrete questions get concrete help, e.g.
"My cancellations do not match their original invoices: how should I link them?" rather than "Is my ETL OK?".

1.
2.
3.
