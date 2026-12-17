"""Unit tests for the transformation rules: small, hand-made DataFrames with known answers.
Run them with:  python -m pytest -q tests        (from the week05 folder)"""
from datetime import datetime
from pyspark.sql import functions as F
from pipeline.transform import clean_city, customers_for_batch, validate


def test_clean_city_conforms_spellings(spark):
    # Arrange: four spellings of two cities
    df = spark.createDataFrame([(" SÃO PAULO ",), ("sao paulo",), ("São Paulo",), ("brasília",)], "city string")
    # Act: apply the rule and collect the results into a Python list
    out = [r[0] for r in df.select(clean_city("city")).collect()]
    # Assert: the expected clean values, in the same order
    assert out == ["Sao Paulo", "Sao Paulo", "Sao Paulo", "Brasilia"]


def test_latest_address_and_first_date_per_person(spark):
    # Arrange: Ana (one person, two customer_ids) ordered twice in the same batch from two addresses
    customers = spark.createDataFrame(
        [("c1", "ana", "01000", "sao paulo", "sp"), ("c2", "ana", "20000", "Rio de Janeiro", "RJ")],
        "customer_id string, customer_unique_id string, customer_zip_code_prefix string, "
        "customer_city string, customer_state string")
    orders = spark.createDataFrame(
        [("c1", datetime(2017, 3, 1, 10)), ("c2", datetime(2017, 3, 20, 9))],
        "customer_id string, order_purchase_timestamp timestamp")
    # Act
    rows = customers_for_batch(orders, customers).collect()
    # Assert
    assert len(rows) == 1                                   # one row per person
    ana = rows[0]
    assert (ana.city, ana.state, ana.zip_code_prefix) == ("Rio De Janeiro", "RJ", "20000")   # latest order
    assert str(ana.change_date) == "2017-03-01"             # first order in the batch


def test_validate_sends_broken_rows_to_rejects(spark):
    # Arrange: one good row, one negative price, one delivered before it was bought
    facts = spark.createDataFrame(
        [("o1", 1, 10.0, "2017-01-05", "2017-01-10"),
         ("o2", 1, -5.0, "2017-01-05", "2017-01-10"),
         ("o3", 1, 20.0, "2017-01-05", "2017-01-01")],
        "order_id string, order_item_id int, price double, purchase_date string, delivered_date string"
    ).select("order_id", "order_item_id", "price", F.to_date("purchase_date").alias("purchase_date"),
             F.to_date("delivered_date").alias("delivered_date"))
    # Act
    good, rejects = validate(facts)
    # Assert: only o1 is good, and each reject carries the right rule
    assert [r.order_id for r in good.collect()] == ["o1"]
    assert {r.order_id: r.rule for r in rejects.collect()} == {
        "o2": "price missing or not positive", "o3": "delivered before purchase"}
