-- =====================================================================================================
-- Week 9: datasets for the story dashboard
-- ITCET-706-2402 Business Intelligence and Reporting
--
-- Week 8 built ONE dataset (marts.v_dashboard_orders) for an operational dashboard.
-- A story dashboard needs a few more, each prepared for one chapter of the story:
--   marts.mv_story_monthly   monthly totals by region and category (a MATERIALIZED view: fast)
--   marts.v_story_states     detractor rate per state with a 95% interval and "extra" unhappy customers
--   marts.v_story_whatif     the size of the prize: detractor rate now vs. if every order were on time
--   marts.story_events       real events to annotate on time charts (Black Friday, carnival, strike)
--
-- Run the whole file once in DBeaver or VS Code (SQLTools). It is safe to run again.
-- Needs: Week 8's week08_dashboard_datasets.sql (the view marts.v_dashboard_orders).
-- =====================================================================================================


-- -----------------------------------------------------------------------------------------------------
-- 1. Monthly totals, stored as a MATERIALIZED view.
--    A normal view runs its query every time a chart asks. A materialized view stores the result,
--    so charts read a few thousand rows instead of rolling up 100,000 orders each time.
--    The price: it does not update by itself. After each pipeline run:
--        REFRESH MATERIALIZED VIEW marts.mv_story_monthly;
--    Rates are NOT stored: we store the parts (late, delivered ...) and divide in Superset (Week 4).
-- -----------------------------------------------------------------------------------------------------
DROP MATERIALIZED VIEW IF EXISTS marts.mv_story_monthly;

CREATE MATERIALIZED VIEW marts.mv_story_monthly AS
SELECT date_trunc('month', purchase_date)::date AS month_start,      -- Superset's time column
       year_month,
       region,
       customer_state,
       main_category,
       SUM(is_sale)        AS orders,
       SUM(revenue)        AS revenue,
       SUM(is_delivered)   AS delivered,
       SUM(is_late)        AS late,
       SUM(is_reviewed)    AS reviewed,
       SUM(is_detractor)   AS detractors
FROM   marts.v_dashboard_orders
GROUP  BY 1, 2, 3, 4, 5;

CREATE INDEX ix_mv_story_monthly_month ON marts.mv_story_monthly (month_start);


-- -----------------------------------------------------------------------------------------------------
-- 2. States: where to act first (Week 7, Task 4, as a dataset).
--    extra_detractors = how many MORE unhappy customers than if the state were at the overall rate:
--    size x gap, so big states with a small gap can matter more than small states with a big one.
-- -----------------------------------------------------------------------------------------------------
DROP VIEW IF EXISTS marts.v_story_states;

CREATE VIEW marts.v_story_states AS
WITH overall AS (
    SELECT SUM(is_detractor)::numeric / NULLIF(SUM(is_reviewed), 0) AS p0
    FROM   marts.v_dashboard_orders
), st AS (
    SELECT customer_state, MAX(region) AS region,
           SUM(is_reviewed)  AS reviewed,
           SUM(is_detractor) AS detractors,
           SUM(is_detractor)::numeric / NULLIF(SUM(is_reviewed), 0) AS p,
           SUM(is_late)::numeric / NULLIF(SUM(is_delivered), 0)      AS late_rate
    FROM   marts.v_dashboard_orders
    GROUP  BY customer_state
    HAVING SUM(is_reviewed) >= 500                         -- small states are not compared (MIN_N)
)
SELECT st.customer_state,
       'BR-' || st.customer_state                                        AS state_iso,
       st.region,
       st.reviewed,
       st.detractors,
       ROUND(st.p, 4)                                                    AS detractor_rate,
       ROUND(st.late_rate, 4)                                            AS late_rate,
       ROUND(st.p - 1.96 * SQRT(st.p * (1 - st.p) / st.reviewed), 4)     AS ci_low,
       ROUND(st.p + 1.96 * SQRT(st.p * (1 - st.p) / st.reviewed), 4)     AS ci_high,
       CASE WHEN st.p - 1.96 * SQRT(st.p * (1 - st.p) / st.reviewed) > o.p0 THEN 'worse than average'
            WHEN st.p + 1.96 * SQRT(st.p * (1 - st.p) / st.reviewed) < o.p0 THEN 'better than average'
            ELSE 'not clearly different' END                             AS verdict,
       ROUND((st.p - o.p0) * st.reviewed)                                AS extra_detractors
FROM   st, overall o;


-- -----------------------------------------------------------------------------------------------------
-- 3. The size of the prize (Week 7, Task 6c), as a one-row dataset for a Big Number.
--    If late and undelivered orders were rated like on-time orders: an UPPER limit.
-- -----------------------------------------------------------------------------------------------------
DROP VIEW IF EXISTS marts.v_story_whatif;

CREATE VIEW marts.v_story_whatif AS
WITH r AS (
    SELECT * FROM marts.v_dashboard_orders WHERE is_reviewed = 1
)
SELECT COUNT(*)                                                                      AS reviewed_orders,
       ROUND(AVG(is_detractor), 4)                                                   AS detractor_rate_now,
       ROUND((SELECT AVG(is_detractor) FROM r WHERE delivery_outcome = '1 on time'), 4) AS detractor_rate_if_on_time,
       ROUND(AVG(is_detractor)
             - (SELECT AVG(is_detractor) FROM r WHERE delivery_outcome = '1 on time'), 4) AS max_improvement,
       ROUND(SUM(is_detractor)
             - COUNT(*) * (SELECT AVG(is_detractor) FROM r WHERE delivery_outcome = '1 on time')) AS detractors_avoidable
FROM   r;


-- -----------------------------------------------------------------------------------------------------
-- 4. Events to annotate on time charts. Context turns a wiggle into an explanation.
--    You copy these into a Superset annotation layer in the lab (Part 3); the notebook reads them directly.
-- -----------------------------------------------------------------------------------------------------
DROP TABLE IF EXISTS marts.story_events;

CREATE TABLE marts.story_events (
    start_date   date PRIMARY KEY,
    end_date     date NOT NULL,
    name         varchar(60) NOT NULL,
    description  text
);

INSERT INTO marts.story_events VALUES
    ('2017-11-24', '2017-11-24', 'Black Friday 2017',  'Retail event: the busiest day of orders in the data'),
    ('2018-02-09', '2018-02-14', 'Carnival 2018',      'National holiday period: carriers and sellers work less'),
    ('2018-05-21', '2018-05-31', 'Truckers'' strike',  'Nationwide truck drivers'' strike in Brazil: road freight stopped for about ten days');


-- -----------------------------------------------------------------------------------------------------
-- 5. CHECKS
-- -----------------------------------------------------------------------------------------------------

-- 5a. The materialized view must add up to the same totals as the order view (reconciliation)
SELECT 'mv_story_monthly' AS source, SUM(orders) AS orders, SUM(late) AS late, SUM(detractors) AS detractors
FROM   marts.mv_story_monthly
UNION ALL
SELECT 'v_dashboard_orders', SUM(is_sale), SUM(is_late), SUM(is_detractor)
FROM   marts.v_dashboard_orders;

-- 5b. Late rate per month (complete months), with the events next to it
SELECT m.year_month,
       ROUND(100.0 * SUM(m.late) / NULLIF(SUM(m.delivered), 0), 1) AS pct_late,
       MAX(e.name)                                                 AS event_in_month
FROM   marts.mv_story_monthly m
LEFT   JOIN marts.story_events e ON date_trunc('month', e.start_date)::date = m.month_start
WHERE  m.month_start BETWEEN '2017-01-01' AND '2018-08-01'
GROUP  BY m.year_month
ORDER  BY m.year_month;

-- 5c. Where to act: states ranked by extra unhappy customers
SELECT customer_state, reviewed, ROUND(100 * detractor_rate, 1) AS pct_detractors, verdict, extra_detractors
FROM   marts.v_story_states
ORDER  BY extra_detractors DESC;

-- 5d. The size of the prize
SELECT * FROM marts.v_story_whatif;
