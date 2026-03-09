#!/usr/bin/env bash
# Run Playwright E2E tests against the deployed environment.
# Requires: BASE_URL (frontend URL for Playwright, e.g. https://feat-xyz.railway.app)
# Optional: BACKEND_REPO_PATH (path to immersio-backend-nestjs, default: ../immersio-backend-nestjs)

set -e

BASE_URL="${BASE_URL:-}"
BACKEND_REPO_PATH="${BACKEND_REPO_PATH:-}"

# Resolve backend path: env var, or sibling to agent repo
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
AGENT_REPO="$(cd "$SCRIPT_DIR/.." && pwd)"
if [ -z "$BACKEND_REPO_PATH" ]; then
  BACKEND_REPO_PATH="$(cd "$AGENT_REPO/../immersio-backend-nestjs" && pwd)"
fi

if [ ! -d "$BACKEND_REPO_PATH" ]; then
  echo "Error: Backend repo not found at $BACKEND_REPO_PATH" >&2
  exit 1
fi

if [ -z "$BASE_URL" ]; then
  echo "Error: BASE_URL is required" >&2
  exit 1
fi

# Strip trailing slash
BASE_URL="${BASE_URL%/}"

# Playwright expects base URL for the app (typically frontend)
# Adjust env vars if your backend uses different naming
export BASE_URL
export PLAYWRIGHT_BASE_URL="$BASE_URL"

cd "$BACKEND_REPO_PATH"

# Run Playwright quick (skip pretest generation)
yarn test:playwright:q 2>/dev/null || (npx playwright test auth.setup.ts && npx playwright test)
