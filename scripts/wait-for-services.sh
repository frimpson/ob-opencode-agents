#!/usr/bin/env bash
# Poll until services in the deployed environment are healthy.
# Requires: ENVIRONMENT_URL (frontend base URL, e.g. https://feat-xyz.railway.app)
# Optional: BACKEND_URL (backend URL for /health check; default: ENVIRONMENT_URL/health)
# Optional: TIMEOUT_SEC (default 300)

set -e

ENVIRONMENT_URL="${ENVIRONMENT_URL:-}"
TIMEOUT_SEC="${TIMEOUT_SEC:-300}"

if [ -z "$ENVIRONMENT_URL" ]; then
  echo "Error: ENVIRONMENT_URL is required" >&2
  exit 1
fi

# Strip trailing slash
ENVIRONMENT_URL="${ENVIRONMENT_URL%/}"

# Health check URLs. Override BACKEND_URL if backend has separate domain.
BACKEND_URL="${BACKEND_URL:-${ENVIRONMENT_URL}/health}"
FRONTEND_URL="${FRONTEND_URL:-$ENVIRONMENT_URL}"

echo "Waiting for services (timeout: ${TIMEOUT_SEC}s)..."

start=$(date +%s)
while true; do
  now=$(date +%s)
  elapsed=$((now - start))
  if [ $elapsed -ge $TIMEOUT_SEC ]; then
    echo "Timeout after ${TIMEOUT_SEC}s" >&2
    exit 1
  fi

  backend_ok=0
  frontend_ok=0

  # Check backend health
  if curl -sf -o /dev/null -w "%{http_code}" "$BACKEND_URL" 2>/dev/null | grep -qE '200|301|302'; then
    backend_ok=1
  fi

  # Check frontend (root returns 200)
  if curl -sf -o /dev/null -w "%{http_code}" "$FRONTEND_URL" 2>/dev/null | grep -qE '200|301|302'; then
    frontend_ok=1
  fi

  if [ $backend_ok -eq 1 ] && [ $frontend_ok -eq 1 ]; then
    echo "Services healthy after ${elapsed}s"
    exit 0
  fi

  echo "Waiting... (${elapsed}s elapsed)"
  sleep 5
done
