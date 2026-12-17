import sys
from pathlib import Path
import pytest
from pyspark.sql import SparkSession

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))   # so "import pipeline" works


# A fixture is shared set-up for tests. This one starts one small Spark session (2 cores)
# for all the tests, and stops it at the end (the code after 'yield').
@pytest.fixture(scope="session")
def spark():
    s = SparkSession.builder.master("local[2]").appName("week05-tests").getOrCreate()
    s.sparkContext.setLogLevel("ERROR")
    yield s
    s.stop()
