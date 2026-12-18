# Week 10 Lab: Integration and Assignment Clinic

ITCET-706-2402 Business Intelligence and Reporting · MCAST · Week 10 · All learning outcomes

> **In the course repository** this folder arrives with `git pull`. It moves from Olist to **your** assignment
> dataset, UCI Online Retail II. The data goes in `data/uci/` and is **not** committed (it is in `.gitignore`).

## What is in this folder

| File | What it is |
| --- | --- |
| `week10_uci_profile.ipynb` | Downloads UCI Online Retail II (or uses your copy), converts the Excel file to Parquet once, reads it with Spark and profiles it: grain, missing values, cancellations, odd codes, duplicates, sheet overlap |
| `week10_design_decisions.md` | A decision record template (D1–D15): options, choice, reason, consequences and the check for each design decision |
| `week10_assignment_checklist.md` | A self-check by learning outcome, a backwards plan to the deadline, and space for your clinic questions |

## Order of work

1. Run `week10_uci_profile.ipynb` (the Excel conversion takes 1–2 minutes the first time). Note the numbers.
2. Copy `week10_design_decisions.md` to `my-work/` and start D1–D9 with your profile numbers.
3. Fill in the plan in `week10_assignment_checklist.md`; bring your questions to the clinic.

## Getting the data

The notebook tries to download it from https://archive.ics.uci.edu/dataset/502/online+retail+ii.
If that fails, download it by hand, unzip it, and put `online_retail_II.xlsx` in `data/uci/`.
Licence: CC BY 4.0. Cite: Chen, D. (2012) *Online Retail II* [Dataset]. UCI Machine Learning Repository.
https://doi.org/10.24432/C5CG6D

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `ModuleNotFoundError: openpyxl` | The first cell installs it; if your network blocks pip, run `pip install openpyxl` in a terminal in the container |
| Automatic download failed | Download by hand (see above) |
| The Excel step is slow | Normal the first time (about a million rows); afterwards the notebook reads the Parquet file |
| `data/uci` files appear in GitHub Desktop | Pull the latest `.gitignore` (it ignores `data/uci/`) |
| Spark runs out of memory | Close other notebooks; Docker Desktop → Settings → Resources: give it at least 4 GB |

---
Previous: **Week 9**, interactive dashboards and storytelling (`week09`).
