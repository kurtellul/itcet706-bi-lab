"""Extract: read one batch of orders (purchase time in (window_from, window_to]) and what they reference."""
import os
import sys
from pyspark.sql import functions as F
from . import config

# Let Python also look in the week03 folder, so we can import olist_schemas.py from there
sys.path.append(str(config.WEEK03_DIR))
from olist_schemas import SCHEMAS  # noqa: E402  (shared with Weeks 3 and 4)


def staging(spark, table):
    """Week 3 staging Parquet if it exists, otherwise the CSV file with the same declared schema."""
    # Week 3 saved each staging table as a folder of Parquet files
    path = os.path.join(config.STAGING_DIR, table)
    # If that folder exists, read it
    if os.path.isdir(path):
        return spark.read.parquet(path)
    # Otherwise fall back to the original CSV file, read with the same declared schema
    file, schema = SCHEMAS[table]
    return (spark.read.option("header", True).option("multiLine", True).option("escape", '"')
                 .schema(schema).csv(os.path.join(config.OLIST_DIR, file)))


def extract_batch(spark, window_from, window_to):
    """Return a dict of DataFrames for the orders purchased in (window_from, window_to]."""
    # 1. The orders bought inside the time window:
    #    after window_from (exclusive) and up to window_to (inclusive)
    orders = (staging(spark, "orders")
              .where((F.col("order_purchase_timestamp") > F.lit(window_from).cast("timestamp")) &
                     (F.col("order_purchase_timestamp") <= F.lit(window_to).cast("timestamp"))))
    # 2. Only the rows that belong to those orders.
    #    A left_semi join keeps the rows of the LEFT table that have a match in the right table,
    #    without adding any of the right table's columns: a fast "WHERE id IN (...)".
    items = staging(spark, "order_items").join(orders.select("order_id"), "order_id", "left_semi")
    customers = staging(spark, "customers").join(orders.select("customer_id"), "customer_id", "left_semi")
    products = staging(spark, "products").join(items.select("product_id"), "product_id", "left_semi")
    sellers = staging(spark, "sellers").join(items.select("seller_id"), "seller_id", "left_semi")
    # 3. The category translation table is tiny, so we read all of it
    translation = staging(spark, "category_translation")
    # Return everything in a dictionary: b["orders"], b["items"] and so on
    return dict(orders=orders, items=items, customers=customers, products=products,
                sellers=sellers, translation=translation)
