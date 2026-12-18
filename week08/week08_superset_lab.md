# Week 8 lab, part 2: the Olist Customer Experience dashboard in Superset

ITCET-706-2402 Business Intelligence and Reporting · MCAST · Week 8

In this part you build a one-screen dashboard in **Apache Superset 6.1** that answers three questions for an
operations manager:

1. **How is the business doing?** Orders, revenue, late deliveries and unhappy customers, month by month.
2. **Where are the problems?** By delivery outcome, region, state and category.
3. **Can I trust it?** Definitions on the page, numbers that match the warehouse, and the date of the last load.

> Superset's screens change a little between versions. The steps below use the 6.1 labels; if a button has a
> slightly different name on your screen, look for the closest match.

**Time:** about 35 minutes in class (Parts A to E); finish F and G at home.

---

## Part A: start Superset and check the connection (5 min)

1. Run `week08_dashboard_datasets.sql` once in DBeaver or VS Code, if you have not done it in part 1.
2. Start the stack **with Superset**:
   ```
   docker compose --profile superset up -d
   ```
   The first start takes 2–4 minutes (Superset creates its own metadata database). Check with `docker compose ps`.
3. Open http://localhost:8088 and log in as `admin` / `admin`.
   - **Codespaces:** open the **Ports** tab and click the globe icon next to port 8088.
4. Go to **Settings → Database Connections**. You should see **warehouse** (the course stack creates it for you).
   If it is missing: **+ Database** → **PostgreSQL** → host `postgres`, port `5432`, database `warehouse`,
   user `bi`, password `bi` → **Connect**.
   - The host is `postgres`, not `localhost`: Superset runs in its own container and reaches the database by
     its service name.

## Part B: check the data in SQL Lab (3 min)

1. Open **SQL → SQL Lab**. Choose database **warehouse**, schema **marts**.
2. Run:
   ```sql
   SELECT COUNT(*) AS orders, SUM(is_reviewed) AS reviewed
   FROM   marts.v_dashboard_orders;
   ```
3. Write the numbers down. If `reviewed` is 0, you have not loaded the review fact: run Task 1 of the Week 7
   notebook, then run `week08_dashboard_datasets.sql` again.

## Part C: the dataset and its metrics, defined ONCE (8 min)

A **dataset** is Superset's name for a table or view it can chart. We define the KPIs **on the dataset**, so
every chart uses the same definition: that is Superset's *semantic layer*.

1. **Datasets → + Dataset**. Database **warehouse**, schema **marts**, table **v_dashboard_orders** → **Add**
   (or **Create dataset and create chart**; close the chart screen if it opens).
2. In the **Datasets** list, hover over `v_dashboard_orders` and click the **edit** (pencil) icon.
3. **Columns** tab: tick **Is temporal** for `purchase_date`, and make it the **Default datetime**.
4. **Metrics** tab: click **+ Add item** for each metric below. Fill in the **Metric key**, the **SQL expression**
   and the **D3 format** (open the row with the arrow to see all fields). Then **Save**.

| Metric key | SQL expression | D3 format | Why written this way |
| --- | --- | --- | --- |
| `orders` | `SUM(is_sale)` | `,d` | Cancelled and unavailable orders are not sales |
| `revenue` | `SUM(revenue)` | `,.0f` | Item prices, without freight (Week 6 definition) |
| `avg_order_value` | `SUM(revenue) / NULLIF(SUM(is_sale), 0)` | `,.2f` | A ratio of two sums |
| `late_rate` | `SUM(is_late) * 1.0 / NULLIF(SUM(is_delivered), 0)` | `.1%` | Late / delivered, NOT an average of rates |
| `detractor_rate` | `SUM(is_detractor) * 1.0 / NULLIF(SUM(is_reviewed), 0)` | `.1%` | 1–2 star reviews / reviewed orders |
| `avg_review_score` | `AVG(review_score)` | `.2f` | Empty reviews are ignored by AVG |

- `* 1.0` makes the division decimal: in PostgreSQL, integer / integer drops the decimals (7 / 100 = 0).
- `NULLIF(x, 0)` avoids a division-by-zero error when a filter leaves no rows.

5. Add the second dataset the same way: **marts.v_dashboard_freshness** (no metrics needed).

## Part D: build the charts (15 min)

For every chart: **Datasets** → click `v_dashboard_orders` → choose the **chart type** (click **View all charts**
if it is not listed) → set the fields → **Run** (or **Update chart**) → **Save**. In the save dialog, type the
dashboard name **Olist Customer Experience** the first time (this creates it) and choose it every time after.

Use one **time range** on every chart: **Custom** → start `2017-01-01`, end `2018-09-01` (complete months only).

| # | Chart name (write the message, not just the data) | Chart type | Settings |
| --- | --- | --- | --- |
| 1 | Revenue (R$) | **Big Number with Trendline** | Temporal X-axis `purchase_date`, time grain **Month**, metric `revenue` |
| 2 | Orders | Big Number with Trendline | as 1, metric `orders` |
| 3 | Late deliveries | Big Number with Trendline | as 1, metric `late_rate` |
| 4 | Unhappy customers (1–2 stars) | Big Number with Trendline | as 1, metric `detractor_rate` |
| 5 | Orders per month | **Line Chart** | X-axis `purchase_date`, time grain Month, metric `orders` |
| 6 | Late and undelivered orders get far more 1–2 star reviews | **Bar Chart** | X-axis `delivery_outcome`, metric `detractor_rate`, sort by the X-axis ascending; no time range (all periods) |
| 7 | Top 10 categories by revenue | Bar Chart | X-axis `main_category`, metric `revenue`, sort by metric descending, row limit 10. **Customize → Bar orientation: Horizontal** |
| 8 | States: late deliveries and unhappy customers | **Table** | Dimensions `customer_state`, `region`; metrics `orders`, `late_rate`, `detractor_rate`; sort by `detractor_rate` descending. **Filters → + Add filter → Custom SQL → HAVING** `SUM(is_sale) >= 500`. **Customize → Conditional formatting** on `detractor_rate` |
| 9 | Data loaded up to | Table | Dataset `v_dashboard_freshness`, **Query mode: Raw records**, columns `data_loaded_up_to`, `last_successful_load` |

**Optional (stretch):** a **Country Map**: country **Brazil**, ISO 3166-2 codes column `state_iso`, metric
`detractor_rate`. Ask first: does the map answer the question better than chart 8? (Week 8 slides: "maps only
when location matters".)

## Part E: lay out the dashboard and add filters (10 min)

1. **Dashboards → Olist Customer Experience → Edit Dashboard**.
2. Arrange the charts in this order (drag them; resize from the bottom-right corner):

```
┌──────────────┬──────────────┬──────────────┬──────────────┐
│ 1 Revenue    │ 2 Orders     │ 3 Late       │ 4 Unhappy    │   KPIs: the answer first
├──────────────┴──────────────┴──────┬───────┴──────────────┤
│ 5 Orders per month                 │ 6 Detractors by      │   trend and the main driver
│                                    │   delivery outcome   │
├────────────────────────────────────┼──────────────────────┤
│ 8 States table                     │ 7 Top 10 categories  │   where: the breakdowns
├────────────────────────────────────┴──────────────────────┤
│ Markdown: definitions        │ 9 Data loaded up to        │   trust
└───────────────────────────────────────────────────────────┘
```

3. From the **Layout elements** tab, drag a **Text / Markdown** element into the last row and write the
   definitions, for example:
   ```
   **Definitions.** Orders exclude cancelled and unavailable orders. Revenue = item prices, without freight (R$).
   Late = delivered after the estimated date, as % of delivered orders. Unhappy = 1 or 2 star reviews, as % of
   reviewed orders. Period: complete months 2017-01 to 2018-08. Source: course warehouse (dw, marts).
   ```
4. **Save**. Then add **native filters**: open the filter bar on the left → **+ Add/Edit Filters**:
   - **Time range** filter on `purchase_date` (name it "Purchase date");
   - **Value** filter on `region` (dataset `v_dashboard_orders`);
   - **Value** filter on `main_category`, with **Allow multiple selections**.
   Leave the scope as **all charts** that use the dataset. **Save**.
5. Try **cross-filtering**: click a bar in chart 7 (a category). The other charts that use the same dataset filter
   to that category. Clear it from the filter bar.
6. Click **Draft** next to the title to **publish** the dashboard.

## Part F: reconcile with the warehouse (5 min, at home)

A dashboard is only useful if its numbers are right. Run the **CHECK** queries (section 3) of
`week08_dashboard_datasets.sql` and compare:

| Dashboard | SQL check | Match? |
| --- | --- | --- |
| KPI tiles 1–4 (whole period) | 3a | |
| Chart 7, top 5 categories | 3b | |
| Chart 6 | 3c | |

If a number does not match, find out why **before** you share the dashboard: a different time range, a filter still
set, a metric defined as `AVG(...)` instead of `SUM(...)/SUM(...)` (query 3d shows how far off that is).

## Part G: review and export (at home)

1. Review your dashboard against the **checklist** below and fix what fails.
2. **Export it**: **Dashboards** list → tick your dashboard (or use the row's **Actions**) → **Export**. Superset
   downloads a ZIP with the dashboard, charts and datasets. Save it in `my-work/` (Git ignores that folder).
   - Someone else can load it with **Dashboards → Import dashboards**.
3. Take a screenshot (dashboard **⋮** menu → **Download** → image or PDF) for your notes.

### Dashboard checklist

- [ ] The title says who it is for and what it is about
- [ ] KPIs first (top left), then trends, then breakdowns, then detail
- [ ] Every chart title states the message or the question, not just "Bar chart of X"
- [ ] Bars start at zero; time on the X axis, left to right; no pie with more than 3 slices
- [ ] One highlight colour at most per chart; nothing depends only on telling red from green
- [ ] Rates are SUM/SUM metrics; small groups are hidden (≥ 500 orders)
- [ ] Definitions and the data date are on the dashboard
- [ ] Numbers reconcile with the SQL checks
- [ ] Filters have clear names and sensible defaults

---

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| http://localhost:8088 does not open | Wait 2–4 minutes after the first start; `docker compose logs superset` shows progress |
| Superset is very slow or stops | It needs about 2 GB of memory: stop other notebooks' kernels; in Docker Desktop raise the memory limit |
| Login fails | User `admin`, password `admin` (or the values in your `.env`) |
| No **warehouse** database | Add it in Part A step 4 (host `postgres`) |
| Schema **marts** has no `v_dashboard_orders` | Run `week08_dashboard_datasets.sql` |
| Review charts are empty | Run Week 7 Task 1, then `week08_dashboard_datasets.sql` again |
| `v_dashboard_orders` disappeared after re-running Week 7 Task 1 | Its `DROP TABLE … CASCADE` also drops this view: run `week08_dashboard_datasets.sql` again |
| A rate shows 0% everywhere | The metric is missing `* 1.0` (integer division) |
| Big Number shows "No data" | Set the time range; check that `purchase_date` is marked **Is temporal** |
| A filter does not affect a chart | Edit the filter → **Scoping**: tick the chart; filters only work on charts from the same dataset |
