# Apache Superset 6.1 with the PostgreSQL driver (the 6.1.0 image ships without database drivers)
FROM apache/superset:6.1.0
USER root
RUN . /app/.venv/bin/activate && uv pip install --no-cache psycopg2-binary
COPY superset_config.py /app/pythonpath/superset_config.py
COPY --chmod=755 start.sh /app/start.sh
USER superset
CMD ["/app/start.sh"]
