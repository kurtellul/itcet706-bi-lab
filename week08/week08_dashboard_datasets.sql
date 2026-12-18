-- =====================================================================================================
-- Week 8: datasets for the Superset dashboard
-- ITCET-706-2402 Business Intelligence and Reporting
--
-- A dashboard tool should read CLEAN, READY-MADE views, not raw tables with joins in every chart.
-- This file creates two views in the marts schema that Superset uses as datasets:
--   marts.v_dashboard_orders     one row per order: dates, place, category, sales, delivery, review
--   marts.v_dashboard_freshness  when the warehouse was last loaded (from the Week 5 run log)
-- At the end there are CHECK queries: the numbers your dashboard must match (reconciliation).
--
-- Run the whole file once in DBeaver or VS Code (SQLTools), or with psql. It is safe to run again.
-- Needs: the Week 5 warehouse. Review columns are filled if you ran Week 7 Task 1; otherwise they are empty.
-- =====================================================================================================

CREATE SCHEMA IF NOT EXISTS marts;

-- The review fact from Week 7. If you have not run Week 7 Task 1 yet, this creates it EMPTY
-- so the views below still work (review charts will simply show no data until you load it).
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
-- 1. One row per order, with everything the dashboard needs.
--    Flags are 0/1 integers so that Superset metrics can ADD them up:
--    a rate is then SUM(flag) / SUM(denominator flag): ratios built from parts, as in Week 4.
-- -----------------------------------------------------------------------------------------------------
-- CASCADE also drops the Week 9 story views built on this one: run week09_story_datasets.sql again afterwards.
DROP VIEW IF EXISTS marts.v_dashboard_orders CASCADE;

CREATE VIEW marts.v_dashboard_orders AS
WITH items AS (
    SELECT f.order_id, f.order_item_id, f.order_status, f.price, f.freight_value,
           f.delivery_days, f.days_late,
           d.full_date AS purchase_date, d.year_month,
           c.state AS customer_state, p.category_en
    FROM   dw.fact_order_items f
    JOIN   dw.dim_date d     ON d.date_key     = f.purchase_date_key
    JOIN   dw.dim_customer c ON c.customer_key = f.customer_key
    JOIN   dw.dim_product p  ON p.product_key  = f.product_key
    WHERE  f.purchase_date_key > 0
), main_item AS (                                   -- category of the most expensive item in each order
    SELECT DISTINCT ON (order_id) order_id, category_en AS main_category
    FROM   items
    ORDER  BY order_id, price DESC, order_item_id
), orders AS (                                      -- roll the items up: ONE row per order
    SELECT order_id,
           MIN(purchase_date)      AS purchase_date,
           MIN(year_month)         AS year_month,
           MAX(customer_state)     AS customer_state,
           MAX(order_status)       AS order_status,
           COUNT(*)                AS items,
           SUM(price)              AS item_value,
           SUM(freight_value)      AS freight,
           MAX(delivery_days)      AS delivery_days,
           MAX(days_late)          AS days_late
    FROM   items
    GROUP  BY order_id
)
SELECT o.order_id,
       o.purchase_date,                                                -- Superset's time column
       o.year_month,
       o.customer_state,
       'BR-' || o.customer_state                                       AS state_iso,     -- for the Country Map
       CASE WHEN o.customer_state IN ('AC','AP','AM','PA','RO','RR','TO')           THEN 'North'
            WHEN o.customer_state IN ('AL','BA','CE','MA','PB','PE','PI','RN','SE') THEN 'Northeast'
            WHEN o.customer_state IN ('DF','GO','MT','MS')                          THEN 'Center-West'
            WHEN o.customer_state IN ('ES','MG','RJ','SP')                          THEN 'Southeast'
            WHEN o.customer_state IN ('PR','RS','SC')                               THEN 'South'
            ELSE 'Unknown' END                                         AS region,
       COALESCE(m.main_category, 'unknown')                            AS main_category,
       o.order_status,
       o.items,
       -- sales: cancelled and unavailable orders are not sales (the Week 6 definition)
       CASE WHEN o.order_status IN ('canceled', 'unavailable') THEN 0 ELSE 1 END              AS is_sale,
       CASE WHEN o.order_status IN ('canceled', 'unavailable') THEN 0 ELSE o.item_value END   AS revenue,
       o.freight,
       -- delivery
       CASE WHEN o.order_status = 'delivered' AND o.delivery_days IS NOT NULL THEN 1 ELSE 0 END AS is_delivered,
       CASE WHEN o.order_status = 'delivered' AND o.days_late > 0 THEN 1 ELSE 0 END             AS is_late,
       o.delivery_days,
       CASE WHEN o.order_status <> 'delivered' OR o.delivery_days IS NULL THEN '5 not delivered'
            WHEN o.days_late <= 0 THEN '1 on time'
            WHEN o.days_late <= 3 THEN '2 1-3 days late'
            WHEN o.days_late <= 7 THEN '3 4-7 days late'
            ELSE '4 8+ days late' END                                  AS delivery_outcome,  -- number = sort order
       -- review (Week 7)
       r.review_score,
       CASE WHEN r.review_score IS NOT NULL THEN 1 ELSE 0 END          AS is_reviewed,
       CASE WHEN r.review_score <= 2 THEN 1 ELSE 0 END                 AS is_detractor
FROM   orders o
LEFT   JOIN main_item m USING (order_id)
LEFT   JOIN dw.fact_order_review r USING (order_id);

COMMENT ON VIEW marts.v_dashboard_orders IS
    'Week 8: one row per order for Superset. Rates = SUM(flag) / SUM(denominator flag).';


-- -----------------------------------------------------------------------------------------------------
-- 2. Data freshness: when was the warehouse last loaded successfully? (Week 5 run log)
--    A dashboard should always tell its users how up to date it is.
-- -----------------------------------------------------------------------------------------------------
DROP VIEW IF EXISTS marts.v_dashboard_freshness;

CREATE VIEW marts.v_dashboard_freshness AS
SELECT MAX(finished_at)                       AS last_successful_load,
       MAX(window_to)                         AS data_loaded_up_to,
       COUNT(*)                               AS successful_runs
FROM   etl.run_log
WHERE  status = 'SUCCESS';


-- -----------------------------------------------------------------------------------------------------
-- 3. CHECKS: the numbers your dashboard must show. Run them and write the results down.
--    In the lab you compare every Superset chart against these (reconciliation).
-- -----------------------------------------------------------------------------------------------------

-- 3a. The headline KPIs for all complete months (2017-01 to 2018-08)
SELECT SUM(is_sale)                                                    AS orders,
       ROUND(SUM(revenue), 2)                                          AS revenue,
       ROUND(SUM(revenue) / NULLIF(SUM(is_sale), 0), 2)                AS avg_order_value,
       ROUND(100.0 * SUM(is_late) / NULLIF(SUM(is_delivered), 0), 1)   AS pct_late,
       ROUND(100.0 * SUM(is_detractor) / NULLIF(SUM(is_reviewed), 0), 1) AS pct_detractors
FROM   marts.v_dashboard_orders
WHERE  purchase_date >= '2017-01-01' AND purchase_date < '2018-09-01';

-- 3b. Top 5 categories by revenue (same period)
SELECT main_category, ROUND(SUM(revenue), 0) AS revenue
FROM   marts.v_dashboard_orders
WHERE  purchase_date >= '2017-01-01' AND purchase_date < '2018-09-01'
GROUP  BY main_category
ORDER  BY revenue DESC
LIMIT  5;

-- 3c. Detractor rate by delivery outcome (all periods)
SELECT delivery_outcome,
       SUM(is_reviewed)                                                  AS reviewed_orders,
       ROUND(100.0 * SUM(is_detractor) / NULLIF(SUM(is_reviewed), 0), 1) AS pct_detractors
FROM   marts.v_dashboard_orders
GROUP  BY delivery_outcome
ORDER  BY delivery_outcome;

-- 3d. A WRONG way to compute the late rate on a dashboard: the average of monthly rates.
--     Compare with pct_late in 3a: they differ, because small and big months get the same weight.
SELECT ROUND(AVG(monthly_pct_late), 1) AS average_of_monthly_rates
FROM  (SELECT year_month, 100.0 * SUM(is_late) / NULLIF(SUM(is_delivered), 0) AS monthly_pct_late
       FROM   marts.v_dashboard_orders
       WHERE  purchase_date >= '2017-01-01' AND purchase_date < '2018-09-01'
       GROUP  BY year_month) m;

-- 3e. Freshness
SELECT * FROM marts.v_dashboard_freshness;
