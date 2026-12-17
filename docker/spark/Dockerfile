# JupyterLab + PySpark for ITCET-706-2402. Versions are pinned so every student runs the same stack.
FROM python:3.12-slim-bookworm

ARG SPARK_VERSION=4.1.2
ARG PG_JDBC_VERSION=42.7.14
ARG USER_UID=1000

# Java 17 (supported by Spark 4), plus curl, git (for VS Code's Source Control) and the PostgreSQL client
RUN apt-get update \
 && apt-get install -y --no-install-recommends openjdk-17-jre-headless curl git postgresql-client procps \
 && rm -rf /var/lib/apt/lists/*

COPY requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir pyspark==${SPARK_VERSION} -r /tmp/requirements.txt

# PostgreSQL JDBC driver, baked in so the labs (and Practical 02) work without internet
RUN mkdir -p /opt/jars \
 && curl -fsSL -o /opt/jars/postgresql-${PG_JDBC_VERSION}.jar \
    https://repo1.maven.org/maven2/org/postgresql/postgresql/${PG_JDBC_VERSION}/postgresql-${PG_JDBC_VERSION}.jar \
 && ln -s /opt/jars/postgresql-${PG_JDBC_VERSION}.jar /opt/jars/postgresql.jar

COPY spark-defaults.conf /opt/spark-conf/spark-defaults.conf
ENV SPARK_CONF_DIR=/opt/spark-conf \
    PG_JDBC_JAR=/opt/jars/postgresql.jar \
    PG_JDBC_DOWNLOAD=0 \
    PYSPARK_PYTHON=python3

RUN useradd -m -u ${USER_UID} -s /bin/bash student
USER student
WORKDIR /workspace
EXPOSE 8888 4040 4041

CMD ["sh", "-c", "jupyter lab --ip=0.0.0.0 --port=8888 --no-browser --ServerApp.root_dir=/workspace --IdentityProvider.token=\"${JUPYTER_TOKEN}\""]
