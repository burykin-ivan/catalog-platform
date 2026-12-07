FROM postgres:16-alpine
COPY init.sql /docker-entrypoint-initdb.d/10-catalog.sql
HEALTHCHECK --interval=10s --timeout=3s --start-period=15s --retries=3 \
    CMD pg_isready -h 127.0.0.1 -U "$POSTGRES_USER" -d "$POSTGRES_DB"
