#!/usr/bin/env bash
# Smoke del stack LEVANTADO (make up): API, frontend, proxy y worker.
set -euo pipefail

echo "==> API /health"
curl -fsS http://localhost:8000/health; echo

echo "==> API /api/v1/carriers"
curl -fsS http://localhost:8000/api/v1/carriers; echo

echo "==> Frontend /health (Nitro)"
curl -fsS http://localhost:3000/health; echo

echo "==> Frontend /api/v1/carriers (proxy Nitro -> api)"
curl -fsS http://localhost:3000/api/v1/carriers; echo

echo "==> Worker Celery (colas ingesta, conocimiento, simulacion)"
docker compose exec -T worker celery -A app.worker:celery_app inspect ping

echo "Smoke OK."
