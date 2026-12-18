# Power BI supplement: the Olist warehouse in Power BI Desktop

ITCET-706-2402 Business Intelligence and Reporting · MCAST · Supplementary (LO4)

The unit teaches dashboards with **Apache Superset** (Weeks 8–9). This guide shows the same ideas in
**Microsoft Power BI Desktop**, a tool you will meet in many workplaces. You build a small but complete report on
the course warehouse: connect, shape, model, measure, visualise and add interactivity.

> **Using Power BI for Assignment 03:** you may build your assignment dashboard in Power BI instead of Superset.
> The same LO4 criteria apply (audience, honest charts, measures defined once, definitions and freshness on the page,
> reconciliation). Check the assignment brief for what to submit (see Part H).

**Time:** about 2–3 hours, in your own time. **Needs:** Windows 10 or 11, the Week 5 warehouse running in Docker,
and (for the review pages) Week 7 Task 1.

> Power BI Desktop's screens change every month. The steps use the names current in late 2026; if a button has moved,
> look for the closest match or search the ribbon.

---

## Part A: install and connect (15 min)

1. **Install Power BI Desktop** (free) from the Microsoft Store (search "Power BI Desktop") or from
   https://www.microsoft.com/power-platform/products/power-bi/desktop. It runs on **Windows only**.
   - **Mac users:** use a college Windows PC, a Windows virtual machine, or stay with Superset.
   - You do **not** need to sign in to build reports. Signing in is only needed to publish online.
2. Start the course stack (`docker compose up -d`). PostgreSQL listens on `localhost:5432`.
   - **Codespaces:** in **VS Code desktop** connected to your codespace, forward port 5432 (Ports tab); Power BI then
     connects to `localhost:5432` on your own computer.
3. Run `powerbi_views.sql` once in DBeaver or VS Code. Write down the CHECK results (4a–4c).
4. In Power BI Desktop: **Home → Get data → More… → PostgreSQL database → Connect**.
   - **Server:** `localhost:5432` · **Database:** `warehouse`
   - **Data Connectivity mode:** **Import** (Power BI copies the data into its fast in-memory engine).
5. Credentials: choose **Database**, user `bi`, password `bi` → **Connect**.
   - If Power BI says it cannot use an **encrypted connection**, click **OK** to connect without encryption. This is
     fine for a local course database; never do it for a real server on a network.

## Part B: choose and shape the data in Power Query (20 min)

1. In the **Navigator**, tick:

| Tick | Becomes (rename in step 3) | Role |
| --- | --- | --- |
| `dw.fact_order_items` | `fact_order_items` | Fact: one row per order item (sales, delivery) |
| `marts.v_pbi_order_review` | `fact_order_review` | Fact: one row per order (reviews, delivery outcome) |
| `marts.v_pbi_dim_date` | `dim_date` | Date dimension (no unknown row) |
| `dw.dim_customer` | `dim_customer` | Customer dimension (SCD type 2) |
| `dw.dim_product` | `dim_product` | Product dimension |
| `dw.dim_seller` | `dim_seller` | Seller dimension |
| `marts.v_pbi_freshness` | `freshness` | Last load date |

2. Click **Transform Data** (not Load): the **Power Query Editor** opens.
3. Rename each query (double-click its name on the left) as in the table. The DAX measures use these names.
4. In `fact_order_items`, remove columns you do not need: select `run_id` → **Remove Columns**. Look at the
   **Applied Steps** pane: every click is a recorded, repeatable step (written in the **M** language).
5. **Add a region** to customers (a Power Query merge):
   - **Home → Enter data**. Name the table `state_region`, two columns `state` and `region`, and type the 27 rows
     (AC N, AL NE, AM N, AP N, BA NE, CE NE, DF CO, ES SE, GO CO, MA NE, MG SE, MS CO, MT CO, PA N, PB NE, PE NE, PI NE,
     PR S, RJ SE, RN NE, RO N, RR N, RS S, SC S, SE NE, SP SE, TO N) → **OK**.
   - Select `dim_customer` → **Home → Merge Queries** → match `state` with `state_region[state]`, join kind
     **Left Outer** → **OK**. Expand the new column and tick only `region`.
   - Right-click `state_region` → untick **Enable load** (it was only needed for the merge).
6. **Home → Close & Apply**. Power BI loads the data.

> **Where should transformations live?** As far upstream as possible (in the warehouse, versioned in Git), and only as
> far downstream (Power Query) as necessary. Here the region mapping would better be a column in `dim_customer`;
> we do it in Power Query to practise merges.

## Part C: the model (20 min)

1. Open **Model view** (left bar). Power BI may have guessed some relationships: check each one
   (**Home → Manage relationships**) and make the model match this table. Drag a key onto the matching key to create one.

| From (many side) | To (one side) | Active? |
| --- | --- | --- |
| `fact_order_items[purchase_date_key]` | `dim_date[date_key]` | **Yes** |
| `fact_order_items[delivered_date_key]` | `dim_date[date_key]` | No (role-playing date) |
| `fact_order_items[estimated_date_key]` | `dim_date[date_key]` | No (role-playing date) |
| `fact_order_items[customer_key]` | `dim_customer[customer_key]` | Yes |
| `fact_order_items[product_key]` | `dim_product[product_key]` | Yes |
| `fact_order_items[seller_key]` | `dim_seller[seller_key]` | Yes |
| `fact_order_review[purchase_date_key]` | `dim_date[date_key]` | Yes |
| `fact_order_review[customer_key]` | `dim_customer[customer_key]` | Yes |
| `fact_order_review[product_key]` | `dim_product[product_key]` | Yes |

   - All relationships: cardinality **Many to one (\*:1)**, cross-filter direction **Single**.
   - Only one relationship between two tables can be active: the purchase date. The others are used in DAX with
     `USERELATIONSHIP` (Part D).
   - The two facts never join each other: they meet through the **conformed dimensions** (date, customer, product).
2. **Mark the date table:** select `dim_date` → **Table tools → Mark as date table** → date column `full_date`.
   Time-intelligence functions (previous month, last year) need this.
3. **Sort by column:** in `dim_date`, select `month_name` → **Column tools → Sort by column → month**.
   In `fact_order_review`, sort `delivery_outcome` by `delivery_outcome_order`.
4. **Hide keys** that readers should not use: right-click each `…_key` column in the facts → **Hide in report view**.
5. **Disable implicit measures** (optional but recommended): select a fact table and, in the model properties, turn
   on **Discourage implicit measures**. Readers then use your defined measures, not ad-hoc sums.

## Part D: measures in DAX (25 min)

1. **Home → Enter data**, name the table `_Measures`, leave one empty column → **Load**. This table holds all
   measures in one place (later, hide its column).
2. Select `_Measures` → **Home → New measure** and paste the measures from `powerbi_measures.dax`, **one at a time**.
   Start with: `Revenue`, `Orders`, `AOV`, `Delivered Items`, `Late Items`, `Late Rate`, `Reviewed Orders`,
   `Detractors`, `Detractor Rate`, `Data Loaded Up To`.
3. Format each measure (**Measure tools**): `Revenue` and `AOV` as currency or decimal with 0–2 decimals;
   `Late Rate` and `Detractor Rate` as **Percentage**, 1 decimal; counts as whole numbers with a thousands separator.
4. Check against SQL: put a **Card** visual for `Revenue`, `Orders` and `Late Rate`, add a slicer on `dim_date[full_date]`
   set to 1 Jan 2017 – 31 Aug 2018, and compare with CHECK 4a. They must match.

**Why measures, not columns?** A *calculated column* is computed once per row when the data loads. A *measure* is
computed for whatever the visual and the filters show: per month, per state, for the whole year. KPIs and rates are
always measures.

## Part E: report pages (35 min)

1. **Apply the course theme:** **View → Themes → Browse for themes** → `mcast_powerbi_theme.json`.
2. **Page 1 "Overview"** (rename the page tab):
   - Four **Card** visuals: `Revenue`, `Orders`, `Late Rate`, `Detractor Rate`.
   - **Line chart:** X-axis `dim_date[year_month]` (or the date hierarchy at month level), Y-axis `Revenue`.
     In the **Analytics** pane, add an **Average line**.
   - **Slicer** on `dim_date[full_date]` (between), and a slicer on `dim_customer[region]`.
   - A **Card** with `Data Loaded Up To` in a corner, and a **Text box** with the definitions (Week 8).
3. **Page 2 "Why"**:
   - **Clustered column chart:** X-axis `fact_order_review[delivery_outcome]`, Y-axis `Detractor Rate`.
     Use **conditional formatting** on the columns' colour (rules on `Detractor Rate`) so the worst bars are gold and
     the rest grey: one highlight, as in Week 8. Title it with the message.
   - **Matrix:** rows `dim_product[category_en]`, columns `fact_order_review[delivery_outcome]`, values `Detractor Rate`;
     **Conditional formatting → Background color** on the values.
4. **Page 3 "Where to act"**:
   - **Table:** `dim_customer[state]`, `Reviewed Orders`, `Detractor Rate`, `Late Rate`, sorted by `Detractor Rate`.
     Add a visual-level filter `Reviewed Orders` is greater than or equal to 500 (minimum group size, Week 6).
   - **Card:** `Detractor Rate if On Time`, titled "Up to … if every order were on time (upper limit)".
5. Compare page 2 with CHECK 4b. They must match.

## Part F: interactivity for a story (25 min)

1. **Cross-filtering:** click a bar on page 2: the other visuals on the page filter or highlight. Change the behaviour
   with **Format → Edit interactions** (filter, highlight or none per visual).
2. **Drill-through:** add a page "State detail". Drag `dim_customer[state]` into the **Drill through** well of the
   page's visualisations pane. Add a line chart of `Late Rate` and `Detractor Rate` by month. On page 3, right-click a
   state → **Drill through → State detail**. (A Back button appears automatically.)
3. **Hierarchy drill-down:** in a bar chart, put `dim_customer[region]` then `dim_customer[state]` on the axis; use the
   drill arrows to go from region to state (Week 7: drill-down).
4. **Navigation:** **Insert → Buttons → Navigator → Page navigator** at the top of each page: tabs as chapters (Week 9).
5. **Bookmarks:** **View → Bookmarks**. Set a slicer (e.g. region = Northeast), then **Add** a bookmark called
   "Northeast". Add a button whose action is that bookmark: a guided step in your story.
6. **Tooltips** (optional): a small page set as a tooltip page shows extra detail when hovering over a visual.

## Part G: quality, performance and version control (15 min)

1. **Reconcile** every card with the SQL checks (4a–4c), as in Week 8. Write the result in your notes.
2. **Optimize → Performance analyzer → Start recording → Refresh visuals:** see how long each visual takes and the DAX
   query behind it.
3. **Refresh:** after a new pipeline run, **Home → Refresh** reloads the data (Import mode).
4. **Save as a Power BI project:** **File → Save as**, type **Power BI project files (\*.pbip)**, into `my-work/`
   (or your own assignment repository). A PBIP is a folder of text files (the model in **TMDL**, the report in JSON), so
   Git shows what changed. Power BI creates a `.gitignore` inside the project that keeps the cached data out of Git.
   A `.pbix` is one binary file: fine to submit, poor for Git.

## Part H: if you use Power BI for Assignment 03

Do the same things the Superset path asks for, in Power BI terms:

| Superset (Weeks 8–9) | Power BI equivalent |
| --- | --- |
| Dataset metrics (SUM/SUM) | DAX measures with `DIVIDE`, in a measures table |
| Views in `marts` | The same views, imported; relationships in the model |
| Native filters, scoping | Slicers; **Edit interactions**; sync slicers across pages |
| Cross-filtering, drill by | Cross-filter/highlight; hierarchies; drill-through pages |
| Tabs as chapters | Pages + **Page navigator**; bookmarks |
| Annotation layers | Text boxes, **Analytics** pane lines, labels; a date table with events |
| Markdown narrator | Text boxes; a dynamic title measure |
| Export ZIP | `.pbix` file or PBIP folder, plus screenshots or a PDF export (**File → Export → Export to PDF**) |

Follow the brief for exactly what to submit. Do not include passwords: the PostgreSQL credentials are stored in your
Windows profile, not in the `.pbix`.

---

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| "We couldn't connect to the data source" | Is Docker running (`docker compose ps`)? Server `localhost:5432`, database `warehouse` |
| Encryption warning | Click **OK** to connect unencrypted (local course database only) |
| Wrong password saved | **File → Options and settings → Data source settings** → select the source → **Edit permissions** or **Clear permissions** |
| `v_pbi_order_review` is missing | Run `powerbi_views.sql`; after re-running Week 7 Task 1 (which drops the review table with CASCADE), run it again |
| "Mark as date table" fails | Use `marts.v_pbi_dim_date` (no unknown row), date column `full_date` |
| Numbers are double what SQL says | A relationship is many-to-many or both directions: check Part C; never relate the two facts directly |
| Months sort alphabetically | **Sort by column**: `month_name` by `month` (or use `year_month`) |
| A rate looks wrong in totals | It must be a measure built with `DIVIDE` of sums, not an average of a rate column |
| Mac | Power BI Desktop is Windows only: use a college PC or a Windows VM |
