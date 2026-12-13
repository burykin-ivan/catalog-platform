#!/usr/bin/env bash
set -euo pipefail

base_url=${1:-http://127.0.0.1:8080}
work_dir=$(mktemp -d)
trap 'rm -rf -- "$work_dir"' EXIT

curl -fsS --max-time 10 "$base_url/" > "$work_dir/index.html"
grep -q 'Каталог товаров' "$work_dir/index.html"
docker compose -p catalog-ci exec -T cache redis-cli DEL catalog:products:v1 > /dev/null

for request in first second; do
    curl -fsS --max-time 10 -D "$work_dir/$request.headers" \
        -o "$work_dir/$request.json" "$base_url/api/products"
done

grep -Eiq '^X-Catalog-Cache: MISS[[:space:]]*$' "$work_dir/first.headers"
grep -Eiq '^X-Catalog-Cache: HIT[[:space:]]*$' "$work_dir/second.headers"
cmp "$work_dir/first.json" "$work_dir/second.json"
python3 - "$work_dir/first.json" <<'PYTHON'
import json
import sys
from pathlib import Path

items = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))["items"]
assert [item["id"] for item in items] == [1, 2, 3, 4, 5], items
assert all(item["name"] and item["price_rub"] > 0 for item in items), items
PYTHON
echo "Frontend, five PostgreSQL products and Redis MISS/HIT verified."
