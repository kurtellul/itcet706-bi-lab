import os

SECRET_KEY = os.environ.get("SUPERSET_SECRET_KEY", "change-this-course-only-secret")
# Superset's own metadata lives in SQLite inside the superset_home volume
SQLALCHEMY_DATABASE_URI = "sqlite:////app/superset_home/superset.db"
FEATURE_FLAGS = {"DASHBOARD_CROSS_FILTERS": True}
WTF_CSRF_ENABLED = True
