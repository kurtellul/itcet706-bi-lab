"""Load: merge one transformed batch into dw inside ONE PostgreSQL transaction.

1. COPY the batch into temporary work tables (dropped automatically at commit)
2. type 1 upsert of products and sellers          (INSERT ... ON CONFLICT DO UPDATE)
3. SCD type 2 for customers                        (correct / expire / insert)
4. fact upsert with point-in-time key lookups     (idempotent: re-running a batch changes nothing)
5. quality checks: any failure raises, and the whole batch is rolled back
6. rejects and the watermark are written in the SAME transaction, so data and control always agree
"""
import psycopg

# The temporary work tables that receive one batch: for each part of the batch,
# (table name, column definitions in SQL). The keys match the dictionary returned by transform.py.
WORK_TABLES = {
    "customers": ("w_customer", "customer_unique_id varchar(32), zip_code_prefix char(5), city varchar(60), "
                                "state char(2), change_date date"),
    "products": ("w_product", "product_id varchar(32), category_pt varchar(60), category_en varchar(60), "
                              "weight_g numeric(10,1), volume_cm3 numeric(12,1), size_band varchar(10), photos_qty smallint"),
    "sellers": ("w_seller", "seller_id varchar(32), zip_code_prefix char(5), city varchar(60), state char(2)"),
    "facts": ("w_fact", "order_id varchar(32), order_item_id smallint, customer_unique_id varchar(32), "
                        "product_id varchar(32), seller_id varchar(32), purchase_date date, delivered_date date, "
                        "estimated_date date, order_status varchar(12), price numeric(10,2), "
                        "freight_value numeric(10,2), delivery_days integer, days_late integer, is_late boolean"),
    "rejects": ("w_reject", "order_id varchar(32), order_item_id smallint, rule varchar(60), detail text"),
}


# Our own type of error. Raising it inside the transaction makes PostgreSQL roll back.
class CheckFailed(Exception):
    """A data quality check failed: the batch is rolled back."""


def copy_df(cur, df, table):
    """Stream a Spark DataFrame into a PostgreSQL table with COPY (one transaction, no JDBC commit)."""
    # the column names, in order
    cols = df.columns
    # COPY ... FROM STDIN is PostgreSQL's fast bulk load: Python streams the rows to it
    with cur.copy(f"COPY {table} ({', '.join(cols)}) FROM STDIN") as cp:
        # toLocalIterator() brings the Spark rows to Python a few at a time, not all at once
        for row in df.toLocalIterator():
            # send one row: its values in column order
            cp.write_row([row[c] for c in cols])


# Type 1 upsert: insert new products; for a product that already exists (same product_id),
# ON CONFLICT ... DO UPDATE overwrites its attributes. EXCLUDED = the row we tried to insert.
SQL_PRODUCTS = """
INSERT INTO dw.dim_product (product_id, category_pt, category_en, weight_g, volume_cm3, size_band, photos_qty)
SELECT product_id, category_pt, category_en, weight_g, volume_cm3, size_band, photos_qty FROM w_product
ON CONFLICT (product_id) DO UPDATE SET
    category_pt = EXCLUDED.category_pt, category_en = EXCLUDED.category_en, weight_g = EXCLUDED.weight_g,
    volume_cm3 = EXCLUDED.volume_cm3, size_band = EXCLUDED.size_band, photos_qty = EXCLUDED.photos_qty"""

# The same type 1 upsert, for sellers
SQL_SELLERS = """
INSERT INTO dw.dim_seller (seller_id, zip_code_prefix, city, state)
SELECT seller_id, zip_code_prefix, city, state FROM w_seller
ON CONFLICT (seller_id) DO UPDATE SET
    zip_code_prefix = EXCLUDED.zip_code_prefix, city = EXCLUDED.city, state = EXCLUDED.state"""

# SCD type 2, in three statements (the Week 2 pattern)
# IS DISTINCT FROM means 'not equal', but it also treats two NULLs as equal,
# so a change from NULL to a value (or back) is detected too.
SQL_SCD2_CORRECT = """   -- changed on the same day the version started: correct it in place
UPDATE dw.dim_customer d
SET    zip_code_prefix = w.zip_code_prefix, city = w.city, state = w.state
FROM   w_customer w
WHERE  d.customer_unique_id = w.customer_unique_id AND d.is_current
  AND  d.valid_from = w.change_date
  AND  (d.zip_code_prefix, d.city, d.state) IS DISTINCT FROM (w.zip_code_prefix, w.city, w.state)"""

SQL_SCD2_EXPIRE = """    -- changed later: close the current version the day before the change
UPDATE dw.dim_customer d
SET    valid_to = w.change_date - 1, is_current = false
FROM   w_customer w
WHERE  d.customer_unique_id = w.customer_unique_id AND d.is_current
  AND  w.change_date > d.valid_from
  AND  (d.zip_code_prefix, d.city, d.state) IS DISTINCT FROM (w.zip_code_prefix, w.city, w.state)"""

SQL_SCD2_INSERT = """    -- new customers, and new versions of the ones just expired
INSERT INTO dw.dim_customer (customer_unique_id, zip_code_prefix, city, state, valid_from)
SELECT w.customer_unique_id, w.zip_code_prefix, w.city, w.state, w.change_date
FROM   w_customer w
WHERE  NOT EXISTS (SELECT 1 FROM dw.dim_customer d
                   WHERE d.customer_unique_id = w.customer_unique_id AND d.is_current)"""

# The fact upsert:
# - each LEFT JOIN swaps a natural key for a surrogate key; COALESCE(..., -1) gives the unknown member
# - the customer join also checks the dates, to pick the version valid on the purchase date
# - ON CONFLICT on the grain key updates instead of duplicating: re-running a batch changes nothing
# - %(run_id)s is a placeholder that psycopg fills in safely
SQL_FACTS = """
INSERT INTO dw.fact_order_items AS t
      (order_id, order_item_id, purchase_date_key, delivered_date_key, estimated_date_key,
       customer_key, product_key, seller_key, order_status, price, freight_value, item_count,
       delivery_days, days_late, is_late, run_id)
SELECT f.order_id, f.order_item_id,
       COALESCE(dp.date_key, -1), COALESCE(dd.date_key, -1), COALESCE(de.date_key, -1),
       COALESCE(c.customer_key, -1), COALESCE(p.product_key, -1), COALESCE(s.seller_key, -1),
       f.order_status, f.price, f.freight_value, 1, f.delivery_days, f.days_late, f.is_late, %(run_id)s
FROM   w_fact f
LEFT JOIN dw.dim_date dp ON dp.full_date = f.purchase_date
LEFT JOIN dw.dim_date dd ON dd.full_date = f.delivered_date
LEFT JOIN dw.dim_date de ON de.full_date = f.estimated_date
LEFT JOIN dw.dim_customer c ON c.customer_unique_id = f.customer_unique_id        -- point-in-time lookup:
                           AND f.purchase_date BETWEEN c.valid_from AND c.valid_to -- the version valid on the order date
LEFT JOIN dw.dim_product p ON p.product_id = f.product_id
LEFT JOIN dw.dim_seller  s ON s.seller_id  = f.seller_id
ON CONFLICT (order_id, order_item_id) DO UPDATE SET
    purchase_date_key = EXCLUDED.purchase_date_key, delivered_date_key = EXCLUDED.delivered_date_key,
    estimated_date_key = EXCLUDED.estimated_date_key, customer_key = EXCLUDED.customer_key,
    product_key = EXCLUDED.product_key, seller_key = EXCLUDED.seller_key,
    order_status = EXCLUDED.order_status, price = EXCLUDED.price, freight_value = EXCLUDED.freight_value,
    delivery_days = EXCLUDED.delivery_days, days_late = EXCLUDED.days_late, is_late = EXCLUDED.is_late,
    run_id = EXCLUDED.run_id"""


# Run a query that returns one value (for example a COUNT) and return that value
def one(cur, sql, params=None):
    cur.execute(sql, params)
    return cur.fetchone()[0]


# Print a check's result. If it failed, raise CheckFailed: the whole batch is rolled back.
def check(name, ok, detail):
    print(f"   check {name:32s} {'OK' if ok else 'FAILED'}  ({detail})")
    if not ok:
        raise CheckFailed(f"{name}: {detail}")


def load_batch(conn, t, run_id, window_to, unknown_share, revenue_tol, extracted):
    """Merge the transformed batch t into dw. Must be called inside `with conn.transaction():`."""
    # A cursor sends SQL commands over the connection
    cur = conn.cursor()
    # Step 1: create each temporary work table and COPY its part of the batch into it.
    # ON COMMIT DROP: PostgreSQL deletes these tables by itself when the transaction ends.
    for key, (name, cols) in WORK_TABLES.items():
        cur.execute(f"CREATE TEMP TABLE {name} ({cols}) ON COMMIT DROP")
        copy_df(cur, t[key], name)

    # check 1 (before loading): the batch respects the grain
    # rows = all fact rows; keys = distinct (order_id, order_item_id) pairs. Equal = no duplicates.
    rows = one(cur, "SELECT COUNT(*) FROM w_fact")
    keys = one(cur, "SELECT COUNT(*) FROM (SELECT DISTINCT order_id, order_item_id FROM w_fact) k")
    check("grain: unique order items in batch", rows == keys, f"{rows} rows, {keys} distinct keys")

    # Steps 2-4: dimensions first (products, sellers, customers), then the facts
    cur.execute(SQL_PRODUCTS)
    cur.execute(SQL_SELLERS)
    cur.execute(SQL_SCD2_CORRECT)
    cur.execute(SQL_SCD2_EXPIRE)
    # rowcount = how many rows the statement just run has changed
    expired = cur.rowcount
    cur.execute(SQL_SCD2_INSERT)
    inserted = cur.rowcount
    cur.execute(SQL_FACTS, {"run_id": run_id})

    # checks 2-5 (after loading, still inside the transaction)
    # check 2: every row of the batch is now in the fact table (join on the grain key)
    loaded = one(cur, "SELECT COUNT(*) FROM dw.fact_order_items t JOIN w_fact f USING (order_id, order_item_id)")
    check("all batch rows are in the fact", loaded == rows, f"{loaded} of {rows}")
    # check 3: revenue in the fact table = revenue in the batch, to the cent
    rev_fact = float(one(cur, """SELECT COALESCE(SUM(t.price), 0) FROM dw.fact_order_items t
                                 JOIN w_fact f USING (order_id, order_item_id)"""))
    rev_batch = float(one(cur, "SELECT COALESCE(SUM(price), 0) FROM w_fact"))
    check("revenue reconciles", abs(rev_fact - rev_batch) <= revenue_tol, f"fact {rev_fact:,.2f} vs batch {rev_batch:,.2f}")
    # check 4: rows pointing to an unknown member (-1) must stay under the limit in config.py
    unknown = one(cur, """SELECT COUNT(*) FROM dw.fact_order_items t JOIN w_fact f USING (order_id, order_item_id)
                          WHERE t.customer_key = -1 OR t.product_key = -1 OR t.seller_key = -1""")
    share = unknown / rows if rows else 0
    check("unknown members within limit", share <= unknown_share, f"{unknown} rows = {share:.2%}")
    # check 5: the partial unique index already guarantees this; we check it anyway, as evidence
    dupes = one(cur, """SELECT COUNT(*) FROM (SELECT customer_unique_id FROM dw.dim_customer
                        WHERE is_current GROUP BY 1 HAVING COUNT(*) > 1) d""")
    check("one current version per customer", dupes == 0, f"{dupes} customers with two")

    # Step 5: the rejects, and check 6: every extracted row is either loaded or rejected
    rejected = one(cur, "SELECT COUNT(*) FROM w_reject")
    check("extracted = loaded + rejected", extracted == rows + rejected,
          f"{extracted} = {rows} + {rejected}")
    # keep the rejected rows, with this run's id, in etl.rejects
    cur.execute("""INSERT INTO etl.rejects (run_id, order_id, order_item_id, rule, detail)
                   SELECT %(r)s, order_id, order_item_id, rule, detail FROM w_reject""", {"r": run_id})
    # Step 6: move the watermark. It is inside the same transaction,
    # so it only moves if everything above commits.
    cur.execute("""UPDATE etl.watermark SET high_water = %(w)s, run_id = %(r)s, updated_at = now()
                   WHERE source = 'orders'""", {"w": window_to, "r": run_id})
    # numbers for the run log
    return dict(rows_loaded=rows, rows_rejected=rejected, new_customer_versions=inserted, expired_versions=expired)
