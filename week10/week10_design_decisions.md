# Week 10 clinic: design decision record for your warehouse

ITCET-706-2402 Business Intelligence and Reporting · MCAST · Week 10

Professional teams write down **why** they built things the way they did. This template helps you do the same for
your UCI Online Retail II warehouse. Copy it to `my-work/week10_design_decisions.md` and fill it in as you build.
It is not a solution: every decision is yours. For each one, write the options you considered, your choice,
the reason, and how you **checked** it in your pipeline.

> Always follow the official Assignment 03 brief and marking criteria. If this template and the brief differ,
> the brief wins.

---

## How to write one decision

| Field | What to write |
| --- | --- |
| **Decision** | A short title, e.g. "D3: missing customer IDs" |
| **Context** | What you found in the profile (with numbers from `week10_uci_profile.ipynb`) |
| **Options** | At least two realistic options |
| **Choice** | The option you chose |
| **Why** | The reason, linked to the business questions and to a week of the unit |
| **Consequences** | What it changes: which analyses it helps, which it limits |
| **Check** | The SQL or test that proves the rule was applied (counts before/after, reconciliation) |

---

## The decisions to record

### D1. Business questions and audience (LO3, LO4)
Who will use the warehouse, and which 3–5 questions must it answer? Everything else follows from these.

### D2. Grain of the main fact table (LO1, LO2)
What does one row mean? Write it as a sentence: "one row per …". (Weeks 1 and 4.)

### D3. Missing customer IDs (LO2)
Profile: ___ % of lines have no customer. Options: keep with an unknown member (Week 4), drop, or keep only for
sales measures. Consequences for revenue totals and for customer analyses (cohorts, RFM)?

### D4. Cancellations and returns (LO1, LO2)
Profile: ___ cancellation lines. One fact with a flag, a separate fact table, or netted off? How do you report
gross vs net revenue?

### D5. Odd quantities and prices (LO2)
Profile: ___ negative quantities that are not cancellations; ___ prices ≤ 0. Reject (with a rejects table, Week 5),
keep, or flag?

### D6. Non-product stock codes (LO2)
Profile: postage, manual adjustments, fees … Are they sales? Where do they go?

### D7. Duplicates and the overlap between the two sheets (LO2)
Profile: ___ exact duplicates; ___ rows in both sheets. Which rule removes them? How do you prove that only those
rows were removed?

### D8. Product dimension: one description per code (LO1, LO2)
Profile: ___ codes with several descriptions. Which description do you keep (most frequent? latest?), and what
type of slowly changing dimension is that?

### D9. Customer dimension and history (LO1, LO2)
Can a customer's country change? Type 1 or type 2 (Week 5)? What is the natural key?

### D10. Dates and incremental loading (LO2)
Date dimension range; the watermark column; batch size; how a re-run stays idempotent (Week 5).

### D11. Data quality checks and failure rules (LO2)
Which checks run on every load, and which ones fail the run (Week 5)? Write the thresholds.

### D12. KPIs and their definitions (LO3, LO4)
Each KPI with an exact definition: grain, filters, formula (Week 6). Rates as SUM/SUM (Weeks 4 and 8).

### D13. Analyses and how you will avoid misleading results (LO3)
Which descriptive and diagnostic techniques (Weeks 6–7)? Minimum group sizes, complete periods, confounders.

### D14. Dashboard audience, story and layout (LO4)
Storyboard (Week 9): Big Idea, tabs, KPI tiles, filters, freshness and definitions on the page.

### D15. Limitations
What your warehouse cannot answer, and what you would do with more time or data.
