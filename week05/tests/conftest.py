import sys
from pathlib import Path
import pytest
from pyspark.sql import SparkSession

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))   # so "import pipeline" works


@pytest.fixture(scope="session")
def spark():
    s = SparkSession.builder.master("local[2]").appName("week05-tests").getOrCreate()
    s.sparkContext.setLogLevel("ERROR")
    yield s
    s.stop()
