-- ============================================================
-- ITCET-706-2402 Business Intelligence and Reporting
-- Week 2 lab, Task 4: slowly changing dimension type 2
-- Run in DBeaver (or psql) against the course PostgreSQL database.
-- The INSERT statements below contain the same rows as
-- dim_customer_initial.csv and customer_changes_day2.csv.
-- ============================================================

CREATE SCHEMA IF NOT EXISTS staging;
CREATE SCHEMA IF NOT EXISTS dw;

-- ------------------------------------------------------------
-- Part 1: create the dimension and load the initial customers
-- ------------------------------------------------------------
DROP TABLE IF EXISTS dw.dim_customer_scd;
CREATE TABLE dw.dim_customer_scd (
    customer_key        INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,  -- surrogate key
    customer_unique_id  TEXT    NOT NULL,                                  -- natural (business) key
    city                TEXT,
    state               CHAR(2),
    valid_from          DATE    NOT NULL,
    valid_to            DATE    NOT NULL DEFAULT DATE '9999-12-31',
    is_current          BOOLEAN NOT NULL DEFAULT TRUE
);

INSERT INTO dw.dim_customer_scd (customer_unique_id, city, state, valid_from) VALUES
    ('c001', 'Campinas',       'SP', DATE '2017-01-15'),
    ('c002', 'Rio De Janeiro', 'RJ', DATE '2017-02-03'),
    ('c003', 'Belo Horizonte', 'MG', DATE '2017-03-21'),
    ('c004', 'Curitiba',       'PR', DATE '2017-05-09'),
    ('c005', 'Salvador',       'BA', DATE '2017-06-30');

SELECT * FROM dw.dim_customer_scd ORDER BY customer_unique_id;   -- expect 5 rows, all current

-- ------------------------------------------------------------
-- Part 2: stage the day-2 extract
-- c001 moved (SP -> RJ), c003 unchanged, c006 is new
-- ------------------------------------------------------------
DROP TABLE IF EXISTS staging.customer_changes;
CREATE TABLE staging.customer_changes (
    customer_unique_id  TEXT NOT NULL,
    city                TEXT,
    state               CHAR(2),
    extract_date        DATE NOT NULL
);

INSERT INTO staging.customer_changes VALUES
    ('c001', 'Rio De Janeiro', 'RJ', DATE '2018-03-01'),
    ('c003', 'Belo Horizonte', 'MG', DATE '2018-03-01'),
    ('c006', 'Recife',         'PE', DATE '2018-03-01');

-- ------------------------------------------------------------
-- Part 3: apply type 2 in ONE transaction (steps 1 and 2)
-- ------------------------------------------------------------
BEGIN;

-- Step 1: close the current row of customers whose tracked attributes changed
UPDATE dw.dim_customer_scd d
SET    valid_to   = s.extract_date - 1,
       is_current = FALSE
FROM   staging.customer_changes s
WHERE  d.customer_unique_id = s.customer_unique_id
  AND  d.is_current
  AND  (d.city  IS DISTINCT FROM s.city OR
        d.state IS DISTINCT FROM s.state);

-- Step 2: insert a new current row for changed and brand-new customers
INSERT INTO dw.dim_customer_scd
       (customer_unique_id, city, state, valid_from, valid_to, is_current)
SELECT s.customer_unique_id, s.city, s.state,
       s.extract_date, DATE '9999-12-31', TRUE
FROM   staging.customer_changes s
LEFT   JOIN dw.dim_customer_scd d
       ON  d.customer_unique_id = s.customer_unique_id
       AND d.is_current
WHERE  d.customer_unique_id IS NULL;

COMMIT;

-- ------------------------------------------------------------
-- Part 4: check
-- Expect 7 rows, 6 current. c001 has two rows:
--   SP valid 2017-01-15 to 2018-02-28 (not current)
--   RJ valid 2018-03-01 to 9999-12-31 (current)
-- ------------------------------------------------------------
SELECT customer_key, customer_unique_id, city, state,
       valid_from, valid_to, is_current
FROM   dw.dim_customer_scd
ORDER  BY customer_unique_id, valid_from;

SELECT COUNT(*) AS total_rows,
       COUNT(*) FILTER (WHERE is_current) AS current_rows
FROM   dw.dim_customer_scd;

-- ------------------------------------------------------------
-- Part 5: idempotency test
-- Run Part 3 again. The counts above must not change, because
-- every staged customer now has a current row that matches.
-- ------------------------------------------------------------

-- ------------------------------------------------------------
-- Extension: which version applied on a given date?
-- (this is the condition used in the surrogate key lookup)
-- ------------------------------------------------------------
SELECT customer_unique_id, state
FROM   dw.dim_customer_scd
WHERE  customer_unique_id = 'c001'
  AND  DATE '2017-12-25' BETWEEN valid_from AND valid_to;   -- expect SP
