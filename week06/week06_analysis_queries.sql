-- ============================================================================
-- ITCET-706-2402 Week 6 · the same analyses in SQL (PostgreSQL)
-- Run each query on its own in DBeaver or VS Code (select it, then Ctrl + Enter
-- in DBeaver, or Ctrl + E twice in VS Code). Needs the Week 5 warehouse.
-- Useful for Practical 02: no internet, and SQL is all you need.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 0. A view with the rows we count as SALES (same definition as the notebook)
-- ----------------------------------------------------------------------------
CREATE SCHEMA IF NOT EXISTS marts;
CREATE OR REPLACE VIEW marts.v_sales AS
SELECT f.*, d.full_date AS purchase_date, d.year_month, d.day_name, d.is_holiday,
       c.customer_unique_id, c.state AS customer_state,
       p.category_en, s.seller_id
FROM   dw.fact_order_items f
JOIN   dw.dim_date d     ON d.date_key     = f.purchase_date_key
JOIN   dw.dim_customer c ON c.customer_key = f.customer_key
JOIN   dw.dim_product p  ON p.product_key  = f.product_key
JOIN   dw.dim_seller s   ON s.seller_key   = f.seller_key
WHERE  f.purchase_date_key > 0                              -- real purchase dates only
  AND  f.order_status NOT IN ('canceled', 'unavailable');   -- sales that did not happen are excluded

-- ----------------------------------------------------------------------------
-- 1. Monthly KPIs with month-on-month growth and a 3-month moving average
--    A window function calculates over related rows WITHOUT collapsing them
--    into one row (unlike GROUP BY).
-- ----------------------------------------------------------------------------
WITH monthly AS (                                           -- WITH: a named sub-query, read first
    SELECT year_month,
           COUNT(DISTINCT order_id) AS orders,
           SUM(price)               AS revenue
    FROM   marts.v_sales
    GROUP  BY year_month
)
SELECT year_month, orders, revenue,
       ROUND(revenue / orders, 2)                                  AS aov,          -- average order value
       LAG(revenue) OVER (ORDER BY year_month)                     AS prev_revenue, -- last month
       ROUND(100 * (revenue - LAG(revenue) OVER (ORDER BY year_month))
                 / LAG(revenue) OVER (ORDER BY year_month), 1)     AS mom_growth_pct,
       ROUND(AVG(revenue) OVER (ORDER BY year_month
                                ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 2) AS revenue_3m_avg,
       SUM(revenue) OVER (ORDER BY year_month)                     AS running_total -- revenue so far
FROM   monthly
ORDER  BY year_month;

-- ----------------------------------------------------------------------------
-- 2. Distribution of delivery days: mean vs median and percentiles
--    percentile_cont(0.5) WITHIN GROUP (ORDER BY x) = the median of x
-- ----------------------------------------------------------------------------
SELECT COUNT(*)                                                         AS deliveries,
       ROUND(AVG(delivery_days), 1)                                     AS mean_days,
       percentile_cont(0.25) WITHIN GROUP (ORDER BY delivery_days)      AS p25,
       percentile_cont(0.50) WITHIN GROUP (ORDER BY delivery_days)      AS median,
       percentile_cont(0.75) WITHIN GROUP (ORDER BY delivery_days)      AS p75,
       percentile_cont(0.90) WITHIN GROUP (ORDER BY delivery_days)      AS p90,
       MAX(delivery_days)                                               AS max_days
FROM   marts.v_sales
WHERE  order_status = 'delivered' AND delivery_days IS NOT NULL;

-- ----------------------------------------------------------------------------
-- 3. Pareto: cumulative share of revenue by seller, biggest first
-- ----------------------------------------------------------------------------
WITH seller_rev AS (
    SELECT seller_id, SUM(price) AS revenue
    FROM   marts.v_sales
    GROUP  BY seller_id
), ranked AS (
    SELECT seller_id, revenue,
           ROW_NUMBER() OVER (ORDER BY revenue DESC)                    AS rnk,
           COUNT(*)     OVER ()                                         AS n_sellers,     -- OVER () = all rows
           SUM(revenue) OVER (ORDER BY revenue DESC
                              ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
             / SUM(revenue) OVER ()                                     AS cum_share
    FROM   seller_rev
)
SELECT ROUND(100.0 * MAX(cum_share), 1) AS pct_revenue_from_top_20pct_sellers
FROM   ranked
WHERE  rnk <= 0.2 * n_sellers;

-- ----------------------------------------------------------------------------
-- 4. Cohorts: people by first-order month, and how many return in later months
-- ----------------------------------------------------------------------------
WITH person_orders AS (
    SELECT DISTINCT customer_unique_id, order_id, purchase_date
    FROM   marts.v_sales
), with_first AS (
    SELECT *,
           MIN(purchase_date) OVER (PARTITION BY customer_unique_id) AS first_date   -- per person
    FROM   person_orders
), numbered AS (
    SELECT to_char(first_date, 'YYYY-MM') AS cohort,
           customer_unique_id,
           (EXTRACT(YEAR FROM purchase_date) * 12 + EXTRACT(MONTH FROM purchase_date))
         - (EXTRACT(YEAR FROM first_date)    * 12 + EXTRACT(MONTH FROM first_date)) AS month_n
    FROM   with_first
)
SELECT cohort,
       COUNT(DISTINCT customer_unique_id) FILTER (WHERE month_n = 0) AS cohort_size,
       COUNT(DISTINCT customer_unique_id) FILTER (WHERE month_n = 1) AS back_month_1,
       COUNT(DISTINCT customer_unique_id) FILTER (WHERE month_n = 2) AS back_month_2,
       COUNT(DISTINCT customer_unique_id) FILTER (WHERE month_n = 3) AS back_month_3
FROM   numbered
GROUP  BY cohort
ORDER  BY cohort;

-- ----------------------------------------------------------------------------
-- 5. Repeat rate: share of people with more than one order
-- ----------------------------------------------------------------------------
SELECT COUNT(*)                                     AS people,
       COUNT(*) FILTER (WHERE orders > 1)           AS repeat_people,
       ROUND(100.0 * COUNT(*) FILTER (WHERE orders > 1) / COUNT(*), 1) AS repeat_pct
FROM  (SELECT customer_unique_id, COUNT(DISTINCT order_id) AS orders
       FROM   marts.v_sales
       GROUP  BY customer_unique_id) per_person;

-- ----------------------------------------------------------------------------
-- 6. Correlation: corr(x, y) is Pearson's r, built into PostgreSQL
-- ----------------------------------------------------------------------------
SELECT ROUND(corr(p.weight_g, f.freight_value)::numeric, 3) AS weight_vs_freight,
       ROUND(corr(f.price, f.freight_value)::numeric, 3)    AS price_vs_freight
FROM   dw.fact_order_items f
JOIN   dw.dim_product p ON p.product_key = f.product_key
WHERE  p.weight_g IS NOT NULL;
