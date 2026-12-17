"""Declared schemas for the nine Olist CSV files (ITCET-706-2402, reused every week).

SCHEMAS maps a staging table name to (csv file name, schema).
Zip-code prefixes are strings so leading zeros are kept.
Product measurements are doubles because some exports write them as 40.0 rather than 40.
"""
from pyspark.sql.types import (StructType, StructField, StringType, IntegerType,
                               DoubleType, TimestampType)

S, I, D, T = StringType(), IntegerType(), DoubleType(), TimestampType()


def _schema(*cols):
    return StructType([StructField(name, typ, True) for name, typ in cols])


orders_schema = _schema(
    ("order_id", S), ("customer_id", S), ("order_status", S),
    ("order_purchase_timestamp", T), ("order_approved_at", T),
    ("order_delivered_carrier_date", T), ("order_delivered_customer_date", T),
    ("order_estimated_delivery_date", T))

items_schema = _schema(
    ("order_id", S), ("order_item_id", I), ("product_id", S), ("seller_id", S),
    ("shipping_limit_date", T), ("price", D), ("freight_value", D))

customers_schema = _schema(
    ("customer_id", S), ("customer_unique_id", S), ("customer_zip_code_prefix", S),
    ("customer_city", S), ("customer_state", S))

products_schema = _schema(
    ("product_id", S), ("product_category_name", S),
    ("product_name_lenght", D), ("product_description_lenght", D),   # sic: Olist's spelling
    ("product_photos_qty", D), ("product_weight_g", D), ("product_length_cm", D),
    ("product_height_cm", D), ("product_width_cm", D))

sellers_schema = _schema(
    ("seller_id", S), ("seller_zip_code_prefix", S), ("seller_city", S), ("seller_state", S))

payments_schema = _schema(
    ("order_id", S), ("payment_sequential", I), ("payment_type", S),
    ("payment_installments", I), ("payment_value", D))

reviews_schema = _schema(
    ("review_id", S), ("order_id", S), ("review_score", I), ("review_comment_title", S),
    ("review_comment_message", S), ("review_creation_date", T), ("review_answer_timestamp", T))

geolocation_schema = _schema(
    ("geolocation_zip_code_prefix", S), ("geolocation_lat", D), ("geolocation_lng", D),
    ("geolocation_city", S), ("geolocation_state", S))

translation_schema = _schema(
    ("product_category_name", S), ("product_category_name_english", S))

SCHEMAS = {
    "orders":               ("olist_orders_dataset.csv", orders_schema),
    "order_items":          ("olist_order_items_dataset.csv", items_schema),
    "customers":            ("olist_customers_dataset.csv", customers_schema),
    "products":             ("olist_products_dataset.csv", products_schema),
    "sellers":              ("olist_sellers_dataset.csv", sellers_schema),
    "payments":             ("olist_order_payments_dataset.csv", payments_schema),
    "reviews":              ("olist_order_reviews_dataset.csv", reviews_schema),
    "geolocation":          ("olist_geolocation_dataset.csv", geolocation_schema),
    "category_translation": ("product_category_name_translation.csv", translation_schema),
}

# Row counts of the public Kaggle release (used for reconciliation)
EXPECTED_ROWS = {
    "orders": 99_441, "order_items": 112_650, "customers": 99_441, "products": 32_951,
    "sellers": 3_095, "payments": 103_886, "reviews": 99_224, "geolocation": 1_000_163,
    "category_translation": 71,
}
