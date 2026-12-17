-- =====================================================================================================
-- Week 7: diagnostic analysis in PostgreSQL: why are some customers unhappy?
-- ITCET-706-2402 Business Intelligence and Reporting
--
-- The same analyses as the notebook, in plain SQL, for DBeaver or VS Code (SQLTools).
-- Good practice for Practical 02: no Python, just SQL on the warehouse.
--
-- BEFORE YOU START: run Task 1 of the notebook once. It creates and loads dw.fact_order_review.
-- Run the statements ONE AT A TIME (select a statement, then Ctrl+Enter) and read each result.
-- The minimum group size is 500 orders: search for 500 to change it.
-- A detractor = an order reviewed with 1 or 2 stars.
-- =====================================================================================================


-- -----------------------------------------------------------------------------------------------------
-- 0. One view at ORDER grain, used by every query below.
--    Reviews are per order; fact_order_items is per item. Joining reviews to items would count an
--    order with 3 items three times, so we roll the items up to one row per order first.
-- -----------------------------------------------------------------------------------------------------
CREATE SCHEMA IF NOT EXISTS marts;

CREATE OR REPLACE VIEW marts.v_orders AS
WITH items AS (                                       -- item rows with the attributes we need
    SELECT f.order_id, f.order_item_id, f.order_status, f.price, f.delivery_days, f.days_late,
           d.full_date AS purchase_date, d.year_month,
           c.state AS customer_state, p.category_en, s.seller_id
    FROM   dw.fact_order_items f
    JOIN   dw.dim_date d     ON d.date_key     = f.purchase_date_key
    JOIN   dw.dim_customer c ON c.customer_key = f.customer_key
    JOIN   dw.dim_product p  ON p.product_key  = f.product_key
    JOIN   dw.dim_seller s   ON s.seller_key   = f.seller_key
    WHERE  f.purchase_date_key > 0
), main_item AS (                                     -- the most expensive item of each order
    SELECT DISTINCT ON (order_id) order_id, category_en AS main_category, seller_id AS main_seller
    FROM   items
    ORDER  BY order_id, price DESC, order_item_id     -- DISTINCT ON keeps the FIRST row per order
), orders AS (                                        -- roll up: ONE row per order
    SELECT order_id,
           MIN(purchase_date)        AS purchase_date,
           MIN(year_month)           AS year_month,
           MAX(customer_state)       AS customer_state,
           MAX(order_status)         AS order_status,
           COUNT(*)                  AS n_items,
           COUNT(DISTINCT seller_id) AS n_sellers,
           SUM(price)                AS revenue,
           MAX(delivery_days)        AS delivery_days,
           MAX(days_late)            AS days_late
    FROM   items
    GROUP  BY order_id
)
SELECT o.*, m.main_category, m.main_seller,
       CASE WHEN o.customer_state IN ('AC','AP','AM','PA','RO','RR','TO')           THEN 'N'
            WHEN o.customer_state IN ('AL','BA','CE','MA','PB','PE','PI','RN','SE') THEN 'NE'
            WHEN o.customer_state IN ('DF','GO','MT','MS')                          THEN 'CO'
            WHEN o.customer_state IN ('ES','MG','RJ','SP')                          THEN 'SE'
            WHEN o.customer_state IN ('PR','RS','SC')                               THEN 'S' END AS region,
       -- delivery outcome in 5 levels (drill-down) ...
       CASE WHEN o.order_status <> 'delivered' OR o.delivery_days IS NULL THEN 'not delivered'
            WHEN o.days_late <= 0 THEN 'on time'
            WHEN o.days_late <= 3 THEN '1-3 days late'
            WHEN o.days_late <= 7 THEN '4-7 days late'
            ELSE '8+ days late' END                                       AS outcome,
       -- ... and in 3 levels (fair comparisons)
       CASE WHEN o.order_status <> 'delivered' OR o.delivery_days IS NULL THEN 'not delivered'
            WHEN o.days_late <= 0 THEN 'on time' ELSE 'late' END           AS delivery,
       r.review_score,
       CASE WHEN r.review_score <= 2 THEN 1 ELSE 0 END                     AS is_detractor
FROM   orders o
JOIN   main_item m USING (order_id)
LEFT   JOIN dw.fact_order_review r USING (order_id);

-- Check: orders, reviewed orders, overall detractor rate (our benchmark)
SELECT COUNT(*)                                        AS orders,
       COUNT(review_score)                             AS reviewed_orders,
       ROUND(AVG(review_score), 2)                     AS avg_score,
       ROUND(100.0 * AVG(is_detractor) FILTER (WHERE review_score IS NOT NULL), 1) AS pct_detractors
FROM   marts.v_orders;


-- -----------------------------------------------------------------------------------------------------
-- 1. Profile the new fact table (Task 1)
-- -----------------------------------------------------------------------------------------------------
SELECT review_score, COUNT(*) AS orders,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct
FROM   dw.fact_order_review
GROUP  BY review_score ORDER BY review_score;

SELECT COUNT(*) FILTER (WHERE reviews_for_order > 1) AS orders_that_had_duplicates,
       COUNT(*) FILTER (WHERE review_date_key = -1)  AS unknown_review_date,
       COUNT(*) FILTER (WHERE has_comment)            AS with_comment
FROM   dw.fact_order_review;


-- -----------------------------------------------------------------------------------------------------
-- 2. The symptom over time (Task 2a)
-- -----------------------------------------------------------------------------------------------------
SELECT year_month,
       COUNT(*)                                                                    AS reviewed_orders,
       ROUND(100.0 * AVG(is_detractor), 1)                                         AS pct_detractors,
       ROUND(100.0 * AVG(CASE WHEN delivery <> 'on time' THEN 1 ELSE 0 END), 1)    AS pct_not_on_time
FROM   marts.v_orders
WHERE  review_score IS NOT NULL
GROUP  BY year_month
HAVING COUNT(*) >= 500
ORDER  BY year_month;


-- -----------------------------------------------------------------------------------------------------
-- 3. Mix vs rate decomposition (Task 2b)
--    B = the worst month; A = the three months before it. change = mix effect + rate effect.
-- -----------------------------------------------------------------------------------------------------
WITH monthly AS (
    SELECT year_month, AVG(is_detractor) AS rate,
           ROW_NUMBER() OVER (ORDER BY year_month) AS pos             -- month number in date order
    FROM   marts.v_orders
    WHERE  review_score IS NOT NULL
    GROUP  BY year_month
    HAVING COUNT(*) >= 500
), worst AS (
    SELECT year_month, pos FROM monthly ORDER BY rate DESC LIMIT 1
), periods AS (                                                         -- label each month A or B
    SELECT m.year_month, CASE WHEN m.pos = w.pos THEN 'B' ELSE 'A' END AS period
    FROM   monthly m, worst w
    WHERE  m.pos BETWEEN w.pos - 3 AND w.pos
), g AS (                                                               -- orders and detractors per period and group
    SELECT p.period, o.delivery, COUNT(*) AS n, SUM(o.is_detractor) AS detractors
    FROM   marts.v_orders o JOIN periods p USING (year_month)
    WHERE  o.review_score IS NOT NULL
    GROUP  BY p.period, o.delivery
), t AS (                                                               -- A and B side by side, as shares and rates
    SELECT delivery,
           SUM(n) FILTER (WHERE period = 'A')::numeric / SUM(SUM(n) FILTER (WHERE period = 'A')) OVER () AS w_a,
           SUM(n) FILTER (WHERE period = 'B')::numeric / SUM(SUM(n) FILTER (WHERE period = 'B')) OVER () AS w_b,
           SUM(detractors) FILTER (WHERE period = 'A')::numeric / NULLIF(SUM(n) FILTER (WHERE period = 'A'), 0) AS r_a,
           SUM(detractors) FILTER (WHERE period = 'B')::numeric / NULLIF(SUM(n) FILTER (WHERE period = 'B'), 0) AS r_b
    FROM   g GROUP BY delivery
)
SELECT delivery,
       ROUND(100 * COALESCE(w_a, 0), 1) AS pct_orders_a, ROUND(100 * COALESCE(w_b, 0), 1) AS pct_orders_b,
       ROUND(100 * r_a, 1) AS rate_a, ROUND(100 * r_b, 1) AS rate_b,
       ROUND(100 * (COALESCE(w_b, 0) - COALESCE(w_a, 0)) * COALESCE(r_a, r_b), 2)  AS mix_effect_points,
       ROUND(100 * COALESCE(w_b, 0) * (COALESCE(r_b, 0) - COALESCE(r_a, r_b, 0)), 2) AS rate_effect_points
FROM   t ORDER BY delivery;
-- Add up each effect column: the two totals together are the change in the detractor rate.


-- -----------------------------------------------------------------------------------------------------
-- 4. Drill down: reviews by delivery outcome (Task 3a)
-- -----------------------------------------------------------------------------------------------------
SELECT outcome,
       COUNT(*)                                                       AS orders,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)             AS pct_of_orders,
       ROUND(AVG(review_score), 2)                                    AS avg_score,
       ROUND(100.0 * AVG(is_detractor), 1)                            AS pct_detractors,
       ROUND(100.0 * AVG(CASE WHEN review_score = 5 THEN 1 ELSE 0 END), 1) AS pct_5_stars
FROM   marts.v_orders
WHERE  review_score IS NOT NULL
GROUP  BY outcome
ORDER  BY MIN(CASE outcome WHEN 'on time' THEN 1 WHEN '1-3 days late' THEN 2 WHEN '4-7 days late' THEN 3
                           WHEN '8+ days late' THEN 4 ELSE 5 END);


-- -----------------------------------------------------------------------------------------------------
-- 5. Roll-up: region -> state -> grand total in one query (Task 3b)
--    GROUPING(x) = 1 on the rows where x has been rolled up into a subtotal.
-- -----------------------------------------------------------------------------------------------------
SELECT CASE WHEN GROUPING(region) = 1 THEN 'ALL' ELSE region END                   AS region,
       CASE WHEN GROUPING(customer_state) = 1 THEN '(total)' ELSE customer_state END AS state,
       COUNT(*)                                                                     AS orders,
       ROUND(100.0 * AVG(CASE WHEN delivery <> 'on time' THEN 1 ELSE 0 END), 1)    AS pct_not_on_time,
       ROUND(100.0 * AVG(is_detractor), 1)                                         AS pct_detractors
FROM   marts.v_orders
WHERE  review_score IS NOT NULL
GROUP  BY ROLLUP (region, customer_state)
HAVING COUNT(*) >= 500 OR GROUPING(customer_state) = 1
ORDER  BY GROUPING(region), region, GROUPING(customer_state), pct_detractors DESC;


-- -----------------------------------------------------------------------------------------------------
-- 6. Fair comparison: detractor rate per state with a 95% confidence interval (Task 4)
--    p ± 1.96 × sqrt(p(1 − p) / n). "worse" only if the WHOLE interval is above the overall rate.
-- -----------------------------------------------------------------------------------------------------
WITH overall AS (
    SELECT AVG(is_detractor)::numeric AS p0 FROM marts.v_orders WHERE review_score IS NOT NULL
), st AS (
    SELECT customer_state, COUNT(*) AS n, AVG(is_detractor)::numeric AS p
    FROM   marts.v_orders
    WHERE  review_score IS NOT NULL
    GROUP  BY customer_state
    HAVING COUNT(*) >= 500
), ci AS (
    SELECT st.*, 1.96 * SQRT(p * (1 - p) / n) AS margin, overall.p0 FROM st, overall
)
SELECT customer_state, n,
       ROUND(100 * p, 1)            AS pct_detractors,
       ROUND(100 * (p - margin), 1) AS low,
       ROUND(100 * (p + margin), 1) AS high,
       CASE WHEN p - margin > p0 THEN 'worse than average'
            WHEN p + margin < p0 THEN 'better than average'
            ELSE 'not clearly different' END AS verdict
FROM   ci
ORDER  BY p DESC;


-- -----------------------------------------------------------------------------------------------------
-- 7. Confounding: categories raw vs standardised on the delivery mix (Task 5)
--    Standardised rate = each category's rate INSIDE each delivery group, weighted by the OVERALL
--    share of that group. A missing group uses the overall rate of that group.
-- -----------------------------------------------------------------------------------------------------
WITH r AS (
    SELECT * FROM marts.v_orders WHERE review_score IS NOT NULL
), mix AS (                                                    -- overall share and rate of each delivery group
    SELECT delivery, COUNT(*)::numeric / SUM(COUNT(*)) OVER () AS w, AVG(is_detractor)::numeric AS group_rate
    FROM   r GROUP BY delivery
), cats AS (                                                   -- categories big enough to compare
    SELECT main_category, COUNT(*) AS n, AVG(is_detractor)::numeric AS raw_rate
    FROM   r GROUP BY main_category HAVING COUNT(*) >= 500
), inside AS (                                                 -- rate per category and delivery group
    SELECT main_category, delivery, AVG(is_detractor)::numeric AS rate
    FROM   r GROUP BY main_category, delivery
), std AS (
    SELECT c.main_category, SUM(m.w * COALESCE(i.rate, m.group_rate)) AS std_rate
    FROM   cats c CROSS JOIN mix m
    LEFT   JOIN inside i ON i.main_category = c.main_category AND i.delivery = m.delivery
    GROUP  BY c.main_category
)
SELECT c.main_category, c.n,
       ROUND(100 * c.raw_rate, 1)                  AS raw_pct_detractors,
       ROUND(100 * s.std_rate, 1)                  AS std_pct_detractors,
       ROUND(100 * (c.raw_rate - s.std_rate), 1)   AS explained_by_delivery
FROM   cats c JOIN std s USING (main_category)
ORDER  BY c.raw_rate DESC;


-- -----------------------------------------------------------------------------------------------------
-- 8. Another hypothesis: orders with several sellers, on-time orders only (Task 6a)
-- -----------------------------------------------------------------------------------------------------
SELECT CASE WHEN n_sellers > 1 THEN '2+ sellers' ELSE '1 seller' END AS sellers,
       COUNT(*)                                                      AS orders,
       ROUND(100.0 * AVG(is_detractor), 1)                           AS pct_detractors
FROM   marts.v_orders
WHERE  review_score IS NOT NULL AND delivery = 'on time'
GROUP  BY 1 ORDER BY 1;


-- -----------------------------------------------------------------------------------------------------
-- 9. Size of the prize: if every order were rated like on-time orders (Task 6c). An UPPER limit.
-- -----------------------------------------------------------------------------------------------------
WITH r AS (SELECT * FROM marts.v_orders WHERE review_score IS NOT NULL)
SELECT ROUND(100.0 * AVG(is_detractor), 1)                                     AS pct_detractors_now,
       ROUND(100.0 * (SELECT AVG(is_detractor) FROM r WHERE delivery = 'on time'), 1) AS pct_if_all_like_on_time
FROM   r;
