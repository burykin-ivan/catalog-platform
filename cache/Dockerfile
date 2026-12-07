FROM redis:7-alpine
COPY redis.conf /usr/local/etc/redis/redis.conf
HEALTHCHECK --interval=10s --timeout=3s --retries=3 \
    CMD redis-cli ping | grep -qx PONG
CMD ["redis-server", "/usr/local/etc/redis/redis.conf"]
