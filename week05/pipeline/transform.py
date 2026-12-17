"""Transform: clean, conform and validate one batch in Spark. No keys here: PostgreSQL looks them up."""
from pyspark.sql import Window
from pyspark.sql import functions as F

ACCENTS, PLAIN = "áàâãäéèêëíìîïóòôõöúùûüçñ", "aaaaaeeeeiiiiooooouuuucn"


def clean_city(col):
    """'  SÃO PAULO ' -> 'Sao Paulo' (same rule as Week 4)."""
    # read from the inside out: trim spaces -> lower case -> remove accents -> Title Case
    return F.initcap(F.translate(F.lower(F.trim(col)), ACCENTS, PLAIN))


def customers_for_batch(orders, customers):
    """One row per person (customer_unique_id) in this batch.
    Attributes come from the person's LATEST order in the batch; change_date is their FIRST order date
    in the batch, so every order of this batch falls inside the new version (one version per batch)."""
    # Join each customer row to its order, to know WHEN each address was used;
    # clean the city and the state at the same time
    co = (customers.join(orders.select("customer_id", "order_purchase_timestamp"), "customer_id")
                   .withColumn("city", clean_city("customer_city"))
                   .withColumn("state", F.upper(F.trim("customer_state"))))
    # A window is a group of rows that a calculation looks at. Here: all rows of one person.
    per_person = Window.partitionBy("customer_unique_id")
    # The same group, sorted newest order first: row_number 1 = the person's latest order
    latest = per_person.orderBy(F.col("order_purchase_timestamp").desc())
    # Keep one row per person (rn = 1) with change_date = their first order date in the batch
    return (co.withColumn("rn", F.row_number().over(latest))
              .withColumn("change_date", F.to_date(F.min("order_purchase_timestamp").over(per_person)))
              .where("rn = 1")
              .select("customer_unique_id",
                      F.col("customer_zip_code_prefix").alias("zip_code_prefix"),
                      "city", "state", "change_date"))


def products_for_batch(products, translation):
    # The same rules as Week 4: English category (or Portuguese, or 'unknown'),
    # volume from the three measurements, and a size band from the weight
    return (products.join(translation, "product_category_name", "left")
        .select("product_id",
                F.col("product_category_name").alias("category_pt"),
                F.coalesce("product_category_name_english", "product_category_name", F.lit("unknown")).alias("category_en"),
                F.col("product_weight_g").alias("weight_g"),
                (F.col("product_length_cm") * F.col("product_height_cm") * F.col("product_width_cm")).alias("volume_cm3"),
                F.when(F.col("product_weight_g").isNull(), "unknown")
                 .when(F.col("product_weight_g") < 500, "small")
                 .when(F.col("product_weight_g") < 5000, "medium")
                 .otherwise("large").alias("size_band"),
                F.col("product_photos_qty").cast("short").alias("photos_qty")))


def sellers_for_batch(sellers):
    # Seller location, cleaned with the same city rule as the customers
    return sellers.select("seller_id", F.col("seller_zip_code_prefix").alias("zip_code_prefix"),
                          clean_city("seller_city").alias("city"),
                          F.upper(F.trim("seller_state")).alias("state"))


def fact_rows(items, orders, customers):
    """Fact rows with NATURAL keys (customer_unique_id, product_id, seller_id, dates)."""
    # Short names for the three dates, because we use them several times
    purchase = F.col("order_purchase_timestamp")
    delivered = F.col("order_delivered_customer_date")
    estimated = F.col("order_estimated_delivery_date")
    # Start from the ITEMS (the grain) and LEFT join, so no item is ever lost.
    # The keys are still NATURAL keys here (product_id, seller_id ...):
    # PostgreSQL swaps them for surrogate keys in load.py.
    return (items.join(orders, "order_id", "left")
                 .join(customers.select("customer_id", "customer_unique_id"), "customer_id", "left")
                 .select("order_id", F.col("order_item_id").cast("short"), "customer_unique_id",
                         "product_id", "seller_id",
                         F.to_date(purchase).alias("purchase_date"),
                         F.to_date(delivered).alias("delivered_date"),
                         F.to_date(estimated).alias("estimated_date"),
                         "order_status",
                         F.round("price", 2).alias("price"),
                         F.round("freight_value", 2).alias("freight_value"),
                         F.datediff(delivered, purchase).alias("delivery_days"),
                         F.datediff(delivered, estimated).alias("days_late"),
                         (F.datediff(delivered, estimated) > 0).alias("is_late")))


# Validation rules: a row breaking any rule goes to etl.rejects instead of the fact table.
# Each rule is (name, condition in SQL). A row that matches a condition is broken.
RULES = [
    ("price missing or not positive", "price IS NULL OR price <= 0"),
    ("purchase date missing", "purchase_date IS NULL"),
    ("delivered before purchase", "delivered_date IS NOT NULL AND delivered_date < purchase_date"),
]


def validate(facts):
    """Split fact rows into (good, rejects). Each reject keeps the first rule it broke."""
    # Build one column holding the name of the FIRST rule a row breaks (NULL if none).
    # We wrap the rules from last to first, so the first rule in the list is checked first.
    rule_col = F.lit(None).cast("string")
    for name, cond in reversed(RULES):
        rule_col = F.when(F.expr(cond), F.lit(name)).otherwise(rule_col)
    # Tag every row with that rule name (NULL = the row is fine)
    tagged = facts.withColumn("_rule", rule_col)
    # Good rows: no rule broken (and the helper column _rule is removed)
    good = tagged.where("_rule IS NULL").drop("_rule")
    # Broken rows: keep the keys, the rule, and the problem values as a short JSON text
    rejects = tagged.where("_rule IS NOT NULL").select(
        "order_id", "order_item_id", F.col("_rule").alias("rule"),
        F.to_json(F.struct("price", "purchase_date", "delivered_date")).alias("detail"))
    return good, rejects


def transform_batch(b, inject_fault=None):
    """Return the cleaned batch. inject_fault is ONLY for the lab's 'break it on purpose' task."""
    # 1. Build the fact rows (still with natural keys)
    facts = fact_rows(b["items"], b["orders"], b["customers"])
    if inject_fault == "bad_prices":            # some rows break a rule -> they are rejected
        facts = facts.withColumn("price", F.when(F.col("order_item_id") == 1, F.lit(-1.0)).otherwise(F.col("price")))
    if inject_fault == "duplicate_items":       # breaks the grain -> the whole run must fail
        facts = facts.unionByName(facts.limit(5))
    # 2. Split them into good rows and rejects
    good, rejects = validate(facts)
    # 3. Everything the load step needs. "extracted" = all rows before validation,
    #    used for the check extracted = loaded + rejected.
    return dict(customers=customers_for_batch(b["orders"], b["customers"]),
                products=products_for_batch(b["products"], b["translation"]),
                sellers=sellers_for_batch(b["sellers"]),
                facts=good, rejects=rejects, extracted=facts)
