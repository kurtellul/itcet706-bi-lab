-- =====================================================================================================
-- Week 7: a new fact table for a new business process: customer reviews
-- ITCET-706-2402 Business Intelligence and Reporting
--
-- A diagnostic question ("why are some customers unhappy?") needs data the warehouse does not have yet.
-- Kimball's rule: a new business process gets its OWN fact table at its OWN grain, and reuses the
-- conformed dimensions (here dim_date). The notebook (Task 1) runs this file, then loads the rows.
--
-- Grain: ONE row per order. The source has a few orders with more than one review: the notebook keeps
-- the latest one and records how many there were in reviews_for_order.
-- =====================================================================================================

-- CASCADE also drops views built on this table (marts.v_orders in week07_diagnostic_queries.sql);
-- run that file again after reloading.
DROP TABLE IF EXISTS dw.fact_order_review CASCADE;

CREATE TABLE dw.fact_order_review (
    order_id            varchar(32) PRIMARY KEY,      -- degenerate dimension: links to fact_order_items.order_id
    review_id           varchar(32) NOT NULL,         -- the source review we kept
    review_score        smallint    NOT NULL CHECK (review_score BETWEEN 1 AND 5),
    review_date_key     integer     NOT NULL REFERENCES dw.dim_date (date_key),   -- when the review was created (-1 = unknown)
    has_comment         boolean     NOT NULL,         -- did the customer write a comment?
    reviews_for_order   smallint    NOT NULL,         -- reviews in the source for this order (1 = no duplicates)
    loaded_at           timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX ix_for_review_date ON dw.fact_order_review (review_date_key);
