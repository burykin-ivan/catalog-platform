import json
import os
import socket
from pathlib import Path

import psycopg
import redis
from flask import Flask, jsonify

app = Flask(__name__)
cache_ttl = int(os.getenv("CACHE_TTL", "60"))
cache = redis.Redis(
    host=os.getenv("REDIS_HOST", "cache"),
    decode_responses=True,
    socket_connect_timeout=0.5,
    socket_timeout=0.5,
)
instance = socket.gethostname()


def read_products():
    password = Path(os.environ["DB_PASSWORD_FILE"]).read_text(
        encoding="utf-8-sig"
    ).strip()
    with psycopg.connect(
        host=os.getenv("DB_HOST", "db"),
        dbname=os.getenv("DB_NAME", "catalog"),
        user=os.getenv("DB_USER", "catalog"),
        password=password,
        connect_timeout=2,
        options="-c statement_timeout=2000",
    ) as connection:
        rows = connection.execute(
            "SELECT id, name, category, price_rub FROM products ORDER BY id"
        ).fetchall()
    return [
        {"id": item_id, "name": name, "category": category, "price_rub": price}
        for item_id, name, category, price in rows
    ]


def products_response(products, cache_status):
    response = jsonify(items=products)
    response.headers["X-Catalog-Cache"] = cache_status
    response.headers["X-Catalog-Instance"] = instance
    response.headers["Cache-Control"] = "no-store"
    return response


@app.get("/healthz")
def health():
    return jsonify(status="ok")


@app.get("/api/products")
def products():
    cache_key = "catalog:products:v1"
    if cache_ttl > 0:
        try:
            cached = cache.get(cache_key)
            if cached is not None:
                return products_response(json.loads(cached), "HIT")
        except (redis.RedisError, ValueError):
            pass

    try:
        items = read_products()
    except (psycopg.Error, OSError):
        app.logger.exception("Catalog database request failed")
        return jsonify(error="Каталог временно недоступен"), 503

    cache_status = "BYPASS"
    if cache_ttl > 0:
        try:
            cache.setex(cache_key, cache_ttl, json.dumps(items, ensure_ascii=False))
            cache_status = "MISS"
        except redis.RedisError:
            pass
    return products_response(items, cache_status)
