#!/usr/bin/env bash
# Wait until backend and frontend deployments reach SUCCESS, or exit on CRASHED/FAILED.
# Phase 1 of deploy verification: "Are the services built?"
# Usage: ./wait-for-build.sh <env-name>
# Example: ./wait-for-build.sh feat/lesson-qa
#
# Requires: jq, curl, RAILWAY_API_TOKEN.
# Run from immersio-opencode-agents (or set SCRIPT_DIR).

set -e

ENV_NAME="${1:-}"
[ -z "$ENV_NAME" ] && { echo "Usage: $0 <env-name>" >&2; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
AGENT_REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
POLL_INTERVAL="${POLL_INTERVAL:-15}"

# Requires RAILWAY_API_TOKEN (Account/Workspace Token)
RAILWAY_TOKEN="${RAILWAY_API_TOKEN}"

[ -z "$RAILWAY_TOKEN" ] && { echo "RAILWAY_API_TOKEN required for build status. Get an Account Token from Railway Dashboard → Account Settings → Tokens." >&2; exit 1; }

cd "$AGENT_REPO_ROOT"

# Query Railway API directly for environment and service info
RAILWAY_API_URL="https://backboard.railway.app/graphql/v2"

STATUS_JSON=$(curl -s -X POST "$RAILWAY_API_URL" \
  -H "Authorization: Bearer $RAILWAY_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"query": "query { projects(first: 100) { edges { node { id name environments(first: 100) { edges { node { id name serviceInstances(first: 100) { edges { node { serviceId serviceName domains { serviceDomains { domain } } } } } } } } } } } } }"}') || { echo "Could not query Railway API" >&2; exit 1; }

PROJECT_ID=$(echo "$STATUS_JSON" | jq -r '.data.projects.edges[]?.node | select(.name == "immersio-feature-development") | .id' | head -1)
ENV_ID=$(echo "$STATUS_JSON" | jq -r --arg n "$ENV_NAME" '.data.projects.edges[]?.node | select(.name == "immersio-feature-development") | .environments.edges[]?.node | select(.name == $n) | .id' | head -1)

[ -z "$PROJECT_ID" ] && { echo "Could not find project 'immersio-feature-development'" >&2; exit 1; }
[ -z "$ENV_ID" ] && { echo "Could not find environment $ENV_NAME" >&2; exit 1; }

BACKEND_SVC_ID=$(echo "$STATUS_JSON" | jq -r --arg eid "$ENV_ID" '
  .data.projects.edges[]?.node | select(.name == "immersio-feature-development") | .environments.edges[]?.node | select(.id == $eid) | .serviceInstances.edges[]?.node |
  select(.serviceName == "immersio-backend-nestjs") | .serviceId
' | head -1)
FRONTEND_SVC_ID=$(echo "$STATUS_JSON" | jq -r --arg eid "$ENV_ID" '
  .data.projects.edges[]?.node | select(.name == "immersio-feature-development") | .environments.edges[]?.node | select(.id == $eid) | .serviceInstances.edges[]?.node |
  select(.serviceName == "immersio-frontend-nextjs") | .serviceId
' | head -1)

[ -z "$BACKEND_SVC_ID" ] && { echo "Could not find backend service for $ENV_NAME" >&2; exit 1; }
[ -z "$FRONTEND_SVC_ID" ] && { echo "Could not find frontend service for $ENV_NAME" >&2; exit 1; }

get_deployment_status() {
  local svc_id="$1"
  local body
  body=$(jq -n \
    --arg env "$ENV_ID" --arg proj "$PROJECT_ID" --arg svc "$svc_id" \
    '{query: "query deploymentStatus($input: DeploymentListInput!) { deployments(input: $input, first: 1) { edges { node { status } } } }", variables: {input: {environmentId: $env, projectId: $proj, serviceId: $svc}}}')
  curl -s -X POST "https://backboard.railway.app/graphql/v2" \
    -H "Authorization: Bearer $RAILWAY_TOKEN" \
    -H "Content-Type: application/json" \
    -d "$body" 2>/dev/null | jq -r '.data.deployments.edges[0].node.status // empty'
}

echo "Waiting for backend and frontend to finish building (env: $ENV_NAME)..."
echo ""

while true; do
  backend_status=$(get_deployment_status "$BACKEND_SVC_ID")
  frontend_status=$(get_deployment_status "$FRONTEND_SVC_ID")

  # CRASHED or FAILED → exit immediately
  if [[ "$backend_status" =~ ^(CRASHED|FAILED)$ ]]; then
    echo "BUILD FAILED: Backend $backend_status"
    exit 1
  fi
  if [[ "$frontend_status" =~ ^(CRASHED|FAILED)$ ]]; then
    echo "BUILD FAILED: Frontend $frontend_status"
    exit 1
  fi

  # Both SUCCESS (or SLEEPING for idle services) → build complete
  if [[ "$backend_status" =~ ^(SUCCESS|SLEEPING)$ ]] && [[ "$frontend_status" =~ ^(SUCCESS|SLEEPING)$ ]]; then
    echo "Build complete. Backend=$backend_status Frontend=$frontend_status"
    exit 0
  fi

  echo "  Building... Backend=$backend_status Frontend=$frontend_status"
  sleep $POLL_INTERVAL
done
