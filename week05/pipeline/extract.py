"""Extract: read one batch of orders (purchase time in (window_from, window_to]) and what they reference."""
import os
import sys
from pyspark.sql import functions as F
from . import config

sys.path.append(str(config.WEEK03_DIR))
from olist_schemas import SCHEMAS  # noqa: E402  (shared with Weeks 3 and 4)


def staging(spark, table):
    """Week 3 staging Parquet if it exists, otherwise the CSV file with the same declared schema."""
    path = os.path.join(config.STAGING_DIR, table)
    if os.path.isdir(path):
        return spark.read.parquet(path)
    file, schema = SCHEMAS[table]
    return (spark.read.option("header", True).option("multiLine", True).option("escape", '"')
                 .schema(schema).csv(os.path.join(config.OLIST_DIR, file)))


def extract_batch(spark, window_from, window_to):
    """Return a dict of DataFrames for the orders purchased in (window_from, window_to]."""
    orders = (staging(spark, "orders")
              .where((F.col("order_purchase_timestamp") > F.lit(window_from).cast("timestamp")) &
                     (F.col("order_purchase_timestamp") <= F.lit(window_to).cast("timestamp"))))
    items = staging(spark, "order_items").join(orders.select("order_id"), "order_id", "left_semi")
    customers = staging(spark, "customers").join(orders.select("customer_id"), "customer_id", "left_semi")
    products = staging(spark, "products").join(items.select("product_id"), "product_id", "left_semi")
    sellers = staging(spark, "sellers").join(items.select("seller_id"), "seller_id", "left_semi")
    translation = staging(spark, "category_translation")
    return dict(orders=orders, items=items, customers=customers, products=products,
                sellers=sellers, translation=translation)
