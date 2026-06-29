#!/usr/bin/env bash
# Component 8 — smoke. Cheap, fast, blocking.
# Health check + one critical-path request. If either fails, the deploy halts.
set -euo pipefail

: "${BASE_URL:?BASE_URL must be set}"

echo "→ liveness"
curl -fsS --max-time 5 "$BASE_URL/actuator/health/liveness" | jq -e '.status == "UP"'

echo "→ readiness"
curl -fsS --max-time 5 "$BASE_URL/actuator/health/readiness" | jq -e '.status == "UP"'

echo "→ critical path: POST then GET /widgets"
WIDGET_NAME="smoke-$(date +%s)"
curl -fsS --max-time 10 -X POST "$BASE_URL/widgets" \
  -H 'content-type: application/json' \
  -d "{\"name\":\"$WIDGET_NAME\"}" | jq -e '.id != null'
curl -fsS --max-time 10 "$BASE_URL/widgets" | jq -e --arg n "$WIDGET_NAME" \
  'map(.name) | any(. == $n)'

echo "✓ smoke passed"
