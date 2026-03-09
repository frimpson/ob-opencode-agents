#!/usr/bin/env bash
# Trigger Railway deployment for the feature branch environment.
# Requires: RAILWAY_API_TOKEN, RAILWAY_PROJECT_ID, TARGET_BRANCH
# Note: If Railway is connected to GitHub, push already triggers deploy.
# This script triggers an explicit redeploy via Railway API.

set -e

RAILWAY_API_TOKEN="${RAILWAY_API_TOKEN:-}"
RAILWAY_PROJECT_ID="${RAILWAY_PROJECT_ID:-}"
TARGET_BRANCH="${TARGET_BRANCH:-main}"

if [ -z "$RAILWAY_API_TOKEN" ]; then
  echo "Warning: RAILWAY_API_TOKEN not set. Skipping explicit deploy trigger." >&2
  echo "If Railway is connected to GitHub, push will trigger deploy automatically." >&2
  exit 0
fi

# Environment name: feat/<branch> for feature branches, else base
if [[ "$TARGET_BRANCH" == feat/* ]]; then
  ENV_NAME="$TARGET_BRANCH"
elif [[ "$TARGET_BRANCH" == "main" ]] || [[ "$TARGET_BRANCH" == "base" ]]; then
  ENV_NAME="base"
else
  ENV_NAME="feat/${TARGET_BRANCH}"
fi

if [ -z "$RAILWAY_PROJECT_ID" ]; then
  echo "Warning: RAILWAY_PROJECT_ID not set. Skipping deploy trigger." >&2
  exit 0
fi
if ! command -v jq >/dev/null 2>&1; then
  echo "Warning: jq not installed. Skipping explicit deploy trigger." >&2
  exit 0
fi

# Railway GraphQL v2 endpoint
ENDPOINT="https://backboard.railway.app/graphql/v2"

# Query project and environment
QUERY='{"query":"query { project(id: \"%s\") { environments { edges { node { id name } } } } }"}'
RESPONSE=$(curl -s -X POST "$ENDPOINT" \
  -H "Authorization: Bearer $RAILWAY_API_TOKEN" \
  -H "Content-Type: application/json" \
  -d "$(printf "$QUERY" "$RAILWAY_PROJECT_ID")")

# Extract environment ID for ENV_NAME
ENV_ID=$(echo "$RESPONSE" | jq -r --arg env "$ENV_NAME" '.data.project.environments.edges[]?.node | select(.name == $env) | .id' | head -1)

if [ -z "$ENV_ID" ]; then
  echo "Warning: Could not find environment. Response: $RESPONSE" >&2
  exit 0
fi

# Query services in environment
SVC_QUERY="{\"query\":\"query { environment(id: \\\"$ENV_ID\\\") { services { edges { node { id } } } } }\"}"
SVC_RESPONSE=$(curl -s -X POST "$ENDPOINT" \
  -H "Authorization: Bearer $RAILWAY_API_TOKEN" \
  -H "Content-Type: application/json" \
  -d "$SVC_QUERY")

# Trigger deploy for one service (first service in the selected environment)
SVC_ID=$(echo "$SVC_RESPONSE" | jq -r '.data.environment.services.edges[]?.node.id // empty' | head -1)

if [ -n "$SVC_ID" ]; then
  DEPLOY_MUTATION="{\"query\":\"mutation { serviceInstanceRedeploy(serviceId: \\\"$SVC_ID\\\") }\"}"
  curl -s -X POST "$ENDPOINT" \
    -H "Authorization: Bearer $RAILWAY_API_TOKEN" \
    -H "Content-Type: application/json" \
    -d "$DEPLOY_MUTATION"
  echo "Triggered redeploy for $ENV_NAME"
else
  echo "Note: Could not find services to redeploy. Push may trigger deploy via GitHub." >&2
fi
