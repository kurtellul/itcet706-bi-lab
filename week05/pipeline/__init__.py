"""ITCET-706-2402 Week 5: a small production-style ETL pipeline for the Olist warehouse.

Modules
    config     settings from environment variables
    extract    read one batch (a time window of orders) from staging
    transform  clean, conform and validate the batch (Spark)
    load       merge the batch into dw inside ONE PostgreSQL transaction, with checks
    run        the entry point: run(), run_next(), init_warehouse(), refresh_marts()
"""
