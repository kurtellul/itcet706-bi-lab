"""All settings in one place, read from environment variables (defaults match the course stack)."""
import os
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]          # .../itcet706-bi-lab

# Where the data lives. Each setting comes from an environment variable if it is set;
# otherwise the default value after the comma is used.
OLIST_DIR = os.environ.get("OLIST_DIR", str(REPO / "data" / "olist"))
STAGING_DIR = os.environ.get("STAGING_DIR", str(REPO / "data" / "staging"))
WEEK03_DIR = REPO / "week03"                         # olist_schemas.py, holidays file
WEEK04_DIR = REPO / "week04"                         # week04_marts.sql
WEEK05_DIR = REPO / "week05"

# How to connect to PostgreSQL. Inside the course stack the server is called 'postgres'.
PG = dict(host=os.environ.get("PG_HOST", "postgres"),
          dbname=os.environ.get("PG_DB", "warehouse"),
          user=os.environ.get("PG_USER", "bi"),
          password=os.environ.get("PG_PASSWORD", "bi"),
          port=int(os.environ.get("PG_PORT_INTERNAL", "5432")))

DATE_FROM, DATE_TO = "2016-01-01", "2018-12-31"      # range of dim_date

# Quality thresholds: the run FAILS if a check is outside them
# These limits are business decisions: change them only if the business agrees.
MAX_UNKNOWN_SHARE = 0.01                             # at most 1% of a batch may point to an unknown member
REVENUE_TOLERANCE = 0.01                             # R$: fact revenue must match the batch to the cent
