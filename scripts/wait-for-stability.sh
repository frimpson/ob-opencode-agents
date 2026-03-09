#!/usr/bin/env bash
# Wait until backend and frontend have been healthy for 2 minutes.
# Phase 2 of deploy verification: "Do the services remain stable after build?"
# Run this AFTER wait-for-build.sh succeeds.
# Usage: ./wait-for-stability.sh <env-name>
# Example: ./wait-for-stability.sh feat/lesson-qa
#
# Requires: jq, curl, RAILWAY_API_TOKEN.
# Run from immersio-opencode-agents (or set SCRIPT_DIR).

set -e

ENV_NAME="${1:-}"
[ -z "$ENV_NAME" ] && { echo "Usage: $0 <env-name>" >&2; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
AGENT_REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
STABILITY_SEC="${STABILITY_SEC:-120}"
POLL_INTERVAL="${POLL_INTERVAL:-10}"

# Use RAILWAY_API_TOKEN (Account/Workspace Token)
RAILWAY_TOKEN="${RAILWAY_API_TOKEN}"
[ -z "$RAILWAY_TOKEN" ] && { echo "RAILWAY_API_TOKEN required. Get an Account Token from Railway Dashboard → Account Settings → Tokens." >&2; exit 1; }

cd "$AGENT_REPO_ROOT"

# Query Railway API directly for environment info
RAILWAY_API_URL="https://backboard.railway.app/graphql/v2"

STATUS_JSON=$(curl -s -X POST "$RAILWAY_API_URL" \
  -H "Authorization: Bearer $RAILWAY_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"query": "query { projects(first: 100) { edges { node { id name environments(first: 100) { edges { node { id name serviceInstances(first: 100) { edges { node { serviceId serviceName domains { serviceDomains { domain } } } } } } } } } } } }"}') || { echo "Could not query Railway API" >&2; exit 1; }

ENV_ID=$(echo "$STATUS_JSON" | jq -r --arg n "$ENV_NAME" '
  .data.projects.edges[]?.node | select(.name == "immersio-feature-development") | .environments.edges[]?.node | select(.name == $n) | .id
' | head -1)

[ -z "$ENV_ID" ] && { echo "Could not find environment $ENV_NAME in Railway API response" >&2; exit 1; }

BACKEND_URL=$(echo "$STATUS_JSON" | jq -r --arg eid "$ENV_ID" '
  .data.projects.edges[]?.node | select(.name == "immersio-feature-development") | .environments.edges[]?.node | select(.id == $eid) | .serviceInstances.edges[]?.node |
  select(.serviceName == "immersio-backend-nestjs" and (.domains.serviceDomains | length > 0)) |
  "https://" + .domains.serviceDomains[0].domain
' | head -1)
FRONTEND_URL=$(echo "$STATUS_JSON" | jq -r --arg eid "$ENV_ID" '
  .data.projects.edges[]?.node | select(.name == "immersio-feature-development") | .environments.edges[]?.node | select(.id == $eid) | .serviceInstances.edges[]?.node |
  select(.serviceName == "immersio-frontend-nextjs" and (.domains.serviceDomains | length > 0)) |
  "https://" + .domains.serviceDomains[0].domain
' | head -1)

[ -z "$BACKEND_URL" ] && { echo "Could not find backend URL for $ENV_NAME" >&2; exit 1; }
[ -z "$FRONTEND_URL" ] && { echo "Could not find frontend URL for $ENV_NAME" >&2; exit 1; }

BACKEND_CHECK="${BACKEND_URL}/api"
echo "Stability check: backend and frontend must be healthy for ${STABILITY_SEC}s..."
echo "Backend: $BACKEND_URL  Frontend: $FRONTEND_URL"
echo ""

stable_seconds=0
while true; do
  backend_ok=0
  frontend_ok=0

  if curl -sf -o /dev/null -w "%{http_code}" --max-time 15 "$BACKEND_CHECK" 2>/dev/null | grep -qE '^200$'; then
    backend_ok=1
  fi
  if curl -sf -o /dev/null -w "%{http_code}" --max-time 15 "$FRONTEND_URL" 2>/dev/null | grep -qE '^(200|301|302|307)$'; then
    frontend_ok=1
  fi

  if [ $backend_ok -eq 0 ] || [ $frontend_ok -eq 0 ]; then
    echo "STABILITY FAILED: Service unhealthy. Backend=$backend_ok Frontend=$frontend_ok"
    exit 1
  fi

  stable_seconds=$((stable_seconds + POLL_INTERVAL))
  echo "  OK (${stable_seconds}s stable)"
  if [ $stable_seconds -ge $STABILITY_SEC ]; then
    echo "All services stable for ${STABILITY_SEC}s. Deploy success."
    exit 0
  fi
  sleep $POLL_INTERVAL
done
