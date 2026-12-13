#!/usr/bin/env bash
set -euo pipefail

: "${IMAGE_PREFIX:?set IMAGE_PREFIX}"
: "${IMAGE_TAG:?set IMAGE_TAG}"
base_url=${1:-http://127.0.0.1:8080}
deadline=$((SECONDS + 240))

while (( SECONDS < deadline )); do
    ready=true
    for component in proxy web api db cache; do
        service="catalog_$component"
        expected="$IMAGE_PREFIX-$component:$IMAGE_TAG"
        if ! read -r image state < <(docker service inspect --format \
            '{{.Spec.TaskTemplate.ContainerSpec.Image}} {{if .UpdateStatus}}{{.UpdateStatus.State}}{{else}}none{{end}}' "$service"); then
            ready=false
            continue
        fi
        if [[ "$state" == rollback_* || "$state" == paused ]]; then
            echo "$service: $state" >&2
            exit 1
        fi
        if [[ "${image%%@*}" != "$expected" || ( "$state" != completed && "$state" != none ) ]]; then
            ready=false
        fi
    done

    if "$ready" && docker stack services catalog --format '{{.Name}} {{.Replicas}}' |
        sort | diff -u <(printf '%s\n' 'catalog_api 2/2' 'catalog_cache 1/1' \
        'catalog_db 1/1' 'catalog_proxy 2/2' 'catalog_web 2/2') -; then
        if curl -fsS --max-time 6 "$base_url/" > /dev/null &&
            curl -fsS --max-time 6 "$base_url/api/products" |
            python3 -c 'import json, sys; assert len(json.load(sys.stdin)["items"]) == 5'; then
            docker stack services catalog
            echo "Swarm converged and the catalog returned five items."
            exit 0
        fi
    fi
    sleep 5
done
echo "Swarm did not converge to $IMAGE_TAG within 240 seconds." >&2
exit 1
