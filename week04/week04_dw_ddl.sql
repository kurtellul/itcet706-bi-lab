-- ============================================================================
-- ITCET-706-2402 Week 4 · Task 1: create the star schema in the dw schema
-- Run in DBeaver (or psql) against the warehouse database. Safe to re-run:
-- it drops and recreates the dw tables (staging and marts are not touched).
-- ============================================================================

CREATE SCHEMA IF NOT EXISTS dw;

DROP TABLE IF EXISTS dw.fact_order_items CASCADE;   -- CASCADE: also drops marts built on it (Task 4 rebuilds them)
DROP TABLE IF EXISTS dw.dim_date;
DROP TABLE IF EXISTS dw.dim_customer;
DROP TABLE IF EXISTS dw.dim_product;
DROP TABLE IF EXISTS dw.dim_seller;

-- ---------------------------------------------------------------- dimensions
CREATE TABLE dw.dim_date (
    date_key        integer PRIMARY KEY,        -- smart key yyyymmdd; -1 = unknown
    full_date       date,
    year            smallint,
    quarter         smallint,
    month           smallint,
    month_name      varchar(10),
    year_month      char(7),                    -- e.g. 2017-11
    day_of_month    smallint,
    day_of_week     smallint,                   -- 1 = Monday ... 7 = Sunday
    day_name        varchar(10),
    is_weekend      boolean,
    is_holiday      boolean,
    holiday_name    varchar(60)
);

CREATE TABLE dw.dim_customer (
    customer_key        integer PRIMARY KEY,    -- surrogate key; -1 = unknown
    customer_unique_id  varchar(32) NOT NULL,   -- natural key: one per real person
    zip_code_prefix     char(5),
    city                varchar(60),
    state               char(2),
    first_order_date    date,
    order_count         integer
);

CREATE TABLE dw.dim_product (
    product_key         integer PRIMARY KEY,
    product_id          varchar(32) NOT NULL,
    category_pt         varchar(60),
    category_en         varchar(60),
    weight_g            numeric(10,1),
    volume_cm3          numeric(12,1),
    size_band           varchar(10),            -- small / medium / large / unknown
    photos_qty          smallint
);

CREATE TABLE dw.dim_seller (
    seller_key          integer PRIMARY KEY,
    seller_id           varchar(32) NOT NULL,
    zip_code_prefix     char(5),
    city                varchar(60),
    state               char(2)
);

-- ---------------------------------------------------------------- fact table
-- Grain: one row per order item (an order with 3 items has 3 rows)
CREATE TABLE dw.fact_order_items (
    order_id                varchar(32) NOT NULL,   -- degenerate dimension
    order_item_id           smallint    NOT NULL,   -- degenerate dimension
    purchase_date_key       integer NOT NULL REFERENCES dw.dim_date (date_key),
    delivered_date_key      integer NOT NULL REFERENCES dw.dim_date (date_key),
    estimated_date_key      integer NOT NULL REFERENCES dw.dim_date (date_key),
    customer_key            integer NOT NULL REFERENCES dw.dim_customer (customer_key),
    product_key             integer NOT NULL REFERENCES dw.dim_product (product_key),
    seller_key              integer NOT NULL REFERENCES dw.dim_seller (seller_key),
    order_status            varchar(12),
    price                   numeric(10,2),          -- additive
    freight_value           numeric(10,2),          -- additive
    item_count              smallint DEFAULT 1,     -- additive (always 1: makes counting easy)
    delivery_days           integer,                -- additive over rows, but report the average
    days_late               integer,                -- > 0 means late; NULL if not delivered
    is_late                 boolean,
    PRIMARY KEY (order_id, order_item_id)
);

-- Indexes on the foreign keys: the joins every BI query makes
CREATE INDEX ix_foi_purchase_date ON dw.fact_order_items (purchase_date_key);
CREATE INDEX ix_foi_customer      ON dw.fact_order_items (customer_key);
CREATE INDEX ix_foi_product       ON dw.fact_order_items (product_key);
CREATE INDEX ix_foi_seller        ON dw.fact_order_items (seller_key);

-- Check: five empty tables
SELECT table_name FROM information_schema.tables WHERE table_schema = 'dw' ORDER BY 1;
