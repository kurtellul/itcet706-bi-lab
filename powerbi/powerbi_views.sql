-- =====================================================================================================
-- Power BI supplement: views for Power BI Desktop
-- ITCET-706-2402 Business Intelligence and Reporting
--
-- Power BI likes a clean STAR SCHEMA: facts and dimensions joined by keys in its own model.
-- Our warehouse already is one (Weeks 4-5). These views only tidy it for Power BI:
--   marts.v_pbi_dim_date        dim_date WITHOUT the unknown row (-1), so it can be marked as a date table
--   marts.v_pbi_order_review    a second fact at ORDER grain (reviews + delivery outcome), sharing the
--                               conformed dimensions date, customer and product with fact_order_items
--   marts.v_pbi_freshness       when the warehouse was last loaded (Week 5 run log)
-- At the end: CHECK queries, the numbers your Power BI report must match.
--
-- Run the whole file once in DBeaver or VS Code (SQLTools). Safe to run again.
-- Needs: the Week 5 warehouse. Reviews come from Week 7 Task 1 (if not loaded, the review fact is empty).
-- =====================================================================================================

CREATE SCHEMA IF NOT EXISTS marts;

-- The Week 7 review fact; created EMPTY if you have not run Week 7 Task 1, so the views still work.
CREATE TABLE IF NOT EXISTS dw.fact_order_review (
    order_id            varchar(32) PRIMARY KEY,
    review_id           varchar(32) NOT NULL,
    review_score        smallint    NOT NULL CHECK (review_score BETWEEN 1 AND 5),
    review_date_key     integer     NOT NULL REFERENCES dw.dim_date (date_key),
    has_comment         boolean     NOT NULL,
    reviews_for_order   smallint    NOT NULL,
    loaded_at           timestamptz NOT NULL DEFAULT now()
);


-- -----------------------------------------------------------------------------------------------------
-- 1. Date dimension for Power BI: real dates only.
--    "Mark as date table" needs one row per date, no blanks. The unknown member (-1) has no date,
--    so it is left out here. Fact rows that point to -1 simply have no date in Power BI.
-- -----------------------------------------------------------------------------------------------------
DROP VIEW IF EXISTS marts.v_pbi_dim_date;

CREATE VIEW marts.v_pbi_dim_date AS
SELECT date_key, full_date, year, quarter, month, month_name, year_month,
       day_of_month, day_of_week, day_name, is_weekend, is_holiday, holiday_name
FROM   dw.dim_date
WHERE  date_key > 0;


-- -----------------------------------------------------------------------------------------------------
-- 2. A second fact table at ORDER grain: one row per order, with its review and delivery outcome.
--    It carries the SAME keys as fact_order_items (purchase_date_key, customer_key, and the product
--    of the most expensive item), so in Power BI both facts share the conformed dimensions:
--    one slicer on dim_date or dim_customer filters both. (Kimball: a "constellation".)
-- -----------------------------------------------------------------------------------------------------
DROP VIEW IF EXISTS marts.v_pbi_order_review;

CREATE VIEW marts.v_pbi_order_review AS
WITH main_item AS (                          -- the most expensive item decides the order's product
    SELECT DISTINCT ON (order_id) order_id, product_key
    FROM   dw.fact_order_items
    ORDER  BY order_id, price DESC, order_item_id
), orders AS (                               -- roll the items up: ONE row per order
    SELECT order_id,
           MIN(purchase_date_key)   AS purchase_date_key,
           MAX(customer_key)        AS customer_key,
           MAX(order_status)        AS order_status,
           MAX(delivery_days)       AS delivery_days,
           MAX(days_late)           AS days_late
    FROM   dw.fact_order_items
    WHERE  purchase_date_key > 0
    GROUP  BY order_id
)
SELECT o.order_id,
       o.purchase_date_key,
       o.customer_key,
       m.product_key,
       CASE WHEN o.order_status <> 'delivered' OR o.delivery_days IS NULL THEN 'not delivered'
            WHEN o.days_late <= 0 THEN 'on time'
            WHEN o.days_late <= 3 THEN '1-3 days late'
            WHEN o.days_late <= 7 THEN '4-7 days late'
            ELSE '8+ days late' END                                   AS delivery_outcome,
       CASE WHEN o.order_status <> 'delivered' OR o.delivery_days IS NULL THEN 5
            WHEN o.days_late <= 0 THEN 1
            WHEN o.days_late <= 3 THEN 2
            WHEN o.days_late <= 7 THEN 3
            ELSE 4 END                                                AS delivery_outcome_order,  -- for "Sort by column"
       r.review_score,
       CASE WHEN r.review_score IS NOT NULL THEN 1 ELSE 0 END         AS is_reviewed,
       CASE WHEN r.review_score <= 2 THEN 1 ELSE 0 END                AS is_detractor
FROM   orders o
JOIN   main_item m USING (order_id)
LEFT   JOIN dw.fact_order_review r USING (order_id);


-- -----------------------------------------------------------------------------------------------------
-- 3. Freshness: show "data loaded up to" on every report page.
-- -----------------------------------------------------------------------------------------------------
DROP VIEW IF EXISTS marts.v_pbi_freshness;

CREATE VIEW marts.v_pbi_freshness AS
SELECT MAX(finished_at)  AS last_successful_load,
       MAX(window_to)    AS data_loaded_up_to
FROM   etl.run_log
WHERE  status = 'SUCCESS';


-- -----------------------------------------------------------------------------------------------------
-- 4. CHECKS: the numbers your Power BI cards and visuals must show (complete months 2017-01 to 2018-08)
-- -----------------------------------------------------------------------------------------------------

-- 4a. Revenue, orders, AOV (sales = not cancelled or unavailable) and late rate (items)
SELECT ROUND(SUM(f.price) FILTER (WHERE f.order_status NOT IN ('canceled', 'unavailable')), 2)          AS revenue,
       COUNT(DISTINCT f.order_id) FILTER (WHERE f.order_status NOT IN ('canceled', 'unavailable'))      AS orders,
       ROUND(SUM(f.price) FILTER (WHERE f.order_status NOT IN ('canceled', 'unavailable'))
             / NULLIF(COUNT(DISTINCT f.order_id) FILTER (WHERE f.order_status NOT IN ('canceled', 'unavailable')), 0), 2) AS aov,
       ROUND(100.0 * COUNT(*) FILTER (WHERE f.order_status = 'delivered' AND f.delivery_days IS NOT NULL AND f.is_late)
             / NULLIF(COUNT(*) FILTER (WHERE f.order_status = 'delivered' AND f.delivery_days IS NOT NULL), 0), 1) AS pct_late_items
FROM   dw.fact_order_items f
JOIN   dw.dim_date d ON d.date_key = f.purchase_date_key
WHERE  d.full_date >= '2017-01-01' AND d.full_date < '2018-09-01';

-- 4b. Detractor rate by delivery outcome (all periods)
SELECT delivery_outcome,
       SUM(is_reviewed)                                                   AS reviewed_orders,
       ROUND(100.0 * SUM(is_detractor) / NULLIF(SUM(is_reviewed), 0), 1)  AS pct_detractors
FROM   marts.v_pbi_order_review
GROUP  BY delivery_outcome, delivery_outcome_order
ORDER  BY delivery_outcome_order;

-- 4c. Freshness
SELECT * FROM marts.v_pbi_freshness;
