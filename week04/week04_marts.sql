-- ============================================================================
-- ITCET-706-2402 Week 4 · Task 4: build the data marts from the star schema
-- Run in DBeaver after the notebook has loaded dw. Safe to re-run.
-- Marts are small, pre-aggregated tables for one subject: fast for Superset.
-- ============================================================================

CREATE SCHEMA IF NOT EXISTS marts;

-- ---------------------------------------------------------------------------
-- Mart 1: sales by month, product category and customer state
-- Additive measures only, so the mart can be rolled up further without error.
-- ---------------------------------------------------------------------------
DROP TABLE IF EXISTS marts.sales_monthly;
CREATE TABLE marts.sales_monthly AS
SELECT d.year_month,
       d.year,
       d.quarter,
       p.category_en,
       c.state                         AS customer_state,
       COUNT(DISTINCT f.order_id)      AS orders,
       SUM(f.item_count)               AS items,
       SUM(f.price)                    AS revenue,
       SUM(f.freight_value)            AS freight
FROM   dw.fact_order_items f
JOIN   dw.dim_date     d ON d.date_key     = f.purchase_date_key
JOIN   dw.dim_product  p ON p.product_key  = f.product_key
JOIN   dw.dim_customer c ON c.customer_key = f.customer_key
WHERE  f.order_status NOT IN ('canceled', 'unavailable')
GROUP  BY d.year_month, d.year, d.quarter, p.category_en, c.state;

-- Note: 'orders' is a distinct count, so it is NOT additive across categories
-- (one order can contain items from two categories). Re-count from dw if you
-- need orders at a higher level; items, revenue and freight can be summed.

-- ---------------------------------------------------------------------------
-- Mart 2: delivery performance by seller state and month
-- Non-additive ratios are stored as their parts (sums and counts).
-- ---------------------------------------------------------------------------
DROP TABLE IF EXISTS marts.delivery_performance;
CREATE TABLE marts.delivery_performance AS
SELECT d.year_month,
       s.state                                   AS seller_state,
       COUNT(*)                                  AS delivered_items,
       SUM(f.delivery_days)                      AS sum_delivery_days,
       SUM(CASE WHEN f.is_late THEN 1 ELSE 0 END) AS late_items
FROM   dw.fact_order_items f
JOIN   dw.dim_date   d ON d.date_key   = f.purchase_date_key
JOIN   dw.dim_seller s ON s.seller_key = f.seller_key
WHERE  f.order_status = 'delivered' AND f.delivery_days IS NOT NULL
GROUP  BY d.year_month, s.state;

-- Ratios are calculated when you query, after grouping:
--   SUM(sum_delivery_days) / SUM(delivered_items)      = average delivery days
--   100.0 * SUM(late_items) / SUM(delivered_items)     = % late

-- ---------------------------------------------------------------------------
-- Mart 3: a view, not a table: always up to date, but computed on every query
-- ---------------------------------------------------------------------------
CREATE OR REPLACE VIEW marts.v_seller_scorecard AS
SELECT s.seller_id,
       s.state,
       COUNT(*)                                        AS items_sold,
       SUM(f.price)                                    AS revenue,
       ROUND(AVG(f.delivery_days)::numeric, 1)         AS avg_delivery_days,
       ROUND(100.0 * AVG(CASE WHEN f.is_late THEN 1 ELSE 0 END), 1) AS pct_late
FROM   dw.fact_order_items f
JOIN   dw.dim_seller s ON s.seller_key = f.seller_key
WHERE  f.order_status = 'delivered'
GROUP  BY s.seller_id, s.state;

-- ---------------------------------------------------------------------------
-- Checks and example questions
-- ---------------------------------------------------------------------------
-- 1. Reconcile: revenue in the mart = revenue in the fact table (same filter)
SELECT (SELECT SUM(revenue) FROM marts.sales_monthly)                  AS mart_revenue,
       (SELECT SUM(price) FROM dw.fact_order_items
         WHERE order_status NOT IN ('canceled', 'unavailable'))         AS fact_revenue;

-- 2. Top 10 categories by revenue in 2017
SELECT category_en, SUM(revenue) AS revenue
FROM   marts.sales_monthly
WHERE  year = 2017
GROUP  BY category_en
ORDER  BY revenue DESC
LIMIT  10;

-- 3. Subtotals with ROLLUP (Week 1): revenue by year and quarter, with totals
SELECT year, quarter, SUM(revenue) AS revenue, GROUPING(quarter) AS is_year_total
FROM   marts.sales_monthly
GROUP  BY ROLLUP (year, quarter)
ORDER  BY year NULLS LAST, quarter NULLS LAST;

-- 4. Late delivery % by seller state (ratio computed after grouping)
SELECT seller_state,
       SUM(delivered_items)                                         AS items,
       ROUND(SUM(sum_delivery_days)::numeric / SUM(delivered_items), 1) AS avg_days,
       ROUND(100.0 * SUM(late_items) / SUM(delivered_items), 1)         AS pct_late
FROM   marts.delivery_performance
GROUP  BY seller_state
HAVING SUM(delivered_items) >= 100
ORDER  BY pct_late DESC;

-- 5. Top 10 sellers by revenue, with their delivery record
SELECT * FROM marts.v_seller_scorecard ORDER BY revenue DESC LIMIT 10;
