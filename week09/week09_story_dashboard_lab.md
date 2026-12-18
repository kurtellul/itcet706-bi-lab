# Week 9 lab, part 3: from dashboard to story dashboard in Superset

ITCET-706-2402 Business Intelligence and Reporting · MCAST · Week 9

Last week you built **Olist Customer Experience**: one screen for monitoring. Today you turn it into a
**story dashboard** with three tabs, one per chapter of your storyboard:

1. **Overview**: how are we doing? (the situation and the complication)
2. **Why**: what drives the 1–2 star reviews? (the evidence)
3. **Where to act**: which states first, and how big is the prize? (the answer)

> Superset's labels change a little between versions. The steps use 6.1 names; look for the closest match.

**Time:** about 30 minutes in class (Parts A–D); Part E at home.

---

## Part A: datasets (5 min)

1. Run `week09_story_datasets.sql` once in DBeaver or VS Code. Look at the CHECK results:
   - 5a: the materialized view must add up to the same totals as `v_dashboard_orders`;
   - 5c and 5d: write down the top 3 states and the size of the prize. You need them for your story.
2. Start Superset (`docker compose --profile superset up -d`) and log in at http://localhost:8088.
3. **Datasets → + Dataset**, schema **marts**, and add three datasets:
   - `mv_story_monthly` (in the list it may appear with the views; it is a materialized view);
   - `v_story_states`;
   - `v_story_whatif`.
4. Edit `mv_story_monthly`: **Columns** → tick **Is temporal** for `month_start` (make it the default datetime).
   **Metrics** → **+ Add item**:

| Metric key | SQL expression | D3 format |
| --- | --- | --- |
| `orders` | `SUM(orders)` | `,d` |
| `late_rate` | `SUM(late) * 1.0 / NULLIF(SUM(delivered), 0)` | `.1%` |
| `detractor_rate` | `SUM(detractors) * 1.0 / NULLIF(SUM(reviewed), 0)` | `.1%` |

   These are **sums of the stored parts**, divided at the end: never `AVG(rate)` (Week 4).

## Part B: an annotation layer for real events (5 min)

Context turns a wiggle on a line into an explanation.

1. **Settings → Annotation Layers** (under *Manage*) → **+ Annotation Layer**. Name: `Olist events` → **Save**.
2. Open the layer and add three annotations (**+ Annotation**), from `marts.story_events`:

| Name | Start | End |
| --- | --- | --- |
| Black Friday 2017 | 2017-11-24 | 2017-11-24 |
| Carnival 2018 | 2018-02-09 | 2018-02-14 |
| Truckers' strike | 2018-05-21 | 2018-05-31 |

3. Build a **Line Chart** on `mv_story_monthly`: X-axis `month_start`, time grain **Month**, metrics `late_rate` and
   `detractor_rate`, time range **2017-01-01 to 2018-09-01**. In the **Data** tab, find **Annotations and Layers** →
   **+ Add annotation layer**: type **Event** (or **Interval** for the strike), source **Superset annotation**,
   layer **Olist events** → **Apply**. **Run**.
4. Name it with the message, e.g. **"Unhappy customers rise and fall with late deliveries"**, and save it to the
   dashboard **Olist Customer Experience**.

## Part C: the new charts (10 min)

Save each to **Olist Customer Experience**.

| # | Chart name (the message) | Dataset | Type | Settings |
| --- | --- | --- | --- | --- |
| C1 | The prize: unhappy customers if every order were on time | `v_story_whatif` | **Big Number** | Metric: custom SQL `MAX(detractor_rate_if_on_time)`, format `.1%`; subheader "now: x%" (type your 5d figure) |
| C2 | Up to N fewer unhappy customers | `v_story_whatif` | Big Number | Metric `MAX(detractors_avoidable)`, format `,d` |
| C3 | A few states hold most of the extra unhappy customers | `v_story_states` | **Table** (raw records) | Columns `customer_state`, `region`, `reviewed`, `detractor_rate`, `ci_low`, `ci_high`, `verdict`, `extra_detractors`; order by `extra_detractors` descending; conditional formatting on `extra_detractors` |
| C4 | Late delivery by region | `mv_story_monthly` | **Bar Chart** | X-axis `region`, metric `late_rate`, sort descending. You will **drill by** state from it in Part D |

## Part D: three tabs, a narrator, and guided interactivity (10 min)

1. **Edit Dashboard**. From **Layout elements**, drag **Tabs** to the top of the dashboard. Name the tabs
   **1 Overview**, **2 Why**, **3 Where to act**.
2. Move charts into the tabs:

| Tab | Charts |
| --- | --- |
| 1 Overview | The 4 KPI tiles from Week 8; the annotated line chart (Part B) |
| 2 Why | Week 8 chart 6 (detractors by delivery outcome); Week 8 chart 7 (top categories) or your own |
| 3 Where to act | C1, C2, C3, C4; the Week 8 definitions and freshness at the bottom |

3. At the top of **each tab**, add a **Text / Markdown** element: the headline from your storyboard in bold, then
   one or two sentences that tell the reader what to look at. Example for tab 2:
   ```
   ### Late and missing orders get several times more 1-2 star reviews
   Compare the gold bar with the blue one. This is an association across all orders; Week 7 showed it
   holds inside categories too. **Read next: tab 3, where to act.**
   ```
4. **Filters:** open **+ Add/Edit Filters**. Keep the Week 8 time range filter. For the **Region** filter, open
   **Scoping** and apply it only to the charts in tabs 2 and 3 (a reader exploring the overview should see Brazil).
5. **Dashboard properties** (the **⋮** menu → **Edit properties**): pick one **colour scheme** so the same region has
   the same colour on every chart. **Save**.
6. **Try the guided interactivity:**
   - On C4, right-click a region's bar → **Drill by** → `customer_state`. This is a drill-down path you can show live.
   - Right-click any bar → **Drill to detail**: the rows behind the number (useful when someone asks "show me").
   - **Share → Copy link with current filters** (or **Copy permalink**): the exact view you want to present.

## Part E: tell it (at home, then next week in the clinic)

1. Export your best chart(s) or use the notebook figure (`my-work/week09_story_figure.png`).
2. Rehearse your **3-minute talk** (storyboard section 6) with the dashboard open on tab 1. Time it.
3. Re-run `week09_story_datasets.sql`, or just `REFRESH MATERIALIZED VIEW marts.mv_story_monthly;`, after any new
   pipeline run: the materialized view does not update itself.
4. Export the dashboard ZIP again (**Dashboards** → **Export**) into `my-work/`.

### Story dashboard checklist

- [ ] Each tab has one headline that states a message
- [ ] The tabs follow the story: situation → evidence → action
- [ ] Events are annotated where the data moves
- [ ] The careful wording is used: "associated with" unless cause is shown
- [ ] The size of the prize is on the page, labelled as an upper limit
- [ ] Filters are scoped on purpose; defaults show complete months
- [ ] Colours mean the same thing on every tab
- [ ] Every chart still loads in a few seconds

---

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `relation "marts.v_dashboard_orders" does not exist` | Run Week 8's `week08_dashboard_datasets.sql` first |
| `mv_story_monthly` is missing in **+ Dataset** | Run `week09_story_datasets.sql`; refresh the schema list in the dataset dialog |
| Numbers are old after a new pipeline run | `REFRESH MATERIALIZED VIEW marts.mv_story_monthly;` |
| No **Annotations and Layers** section | It appears on time-series charts (Line Chart): check the chart type and that `month_start` is temporal |
| The annotation does not show | The event must be inside the chart's time range; check the layer is selected and **Run** |
| **Drill by** is not offered | Right-click on a bar (not the axis); the dataset needs other groupable columns (e.g. `customer_state`) |
| A filter changes the overview tab | Edit the filter → **Scoping**: untick the tab 1 charts |
| Review numbers are empty | Week 7 Task 1 loads the reviews; then run the Week 8 and Week 9 SQL files again |
