#!/usr/bin/env bash
# Deploy a feature branch to an existing Railway environment.
# Assumes the environment has already been created and duplicated from base.
#
# Usage: ./deploy-railway-env.sh <environment-name>
# Example: ./deploy-railway-env.sh feat/lesson-qa
#
# PHASE ORDER:
# 1. Sync repos to branch
# 2. Copy database from base (dump/restore)
# 3. Run database migrations (update schema to match branch code)
# 4. Redeploy services

set -e
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
AGENT_REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
WORKSPACE_ROOT="${WORKSPACE_ROOT:-$(cd "$AGENT_REPO_ROOT/.." && pwd)}"

# ============================================================================
# SETUP & VALIDATION
# ============================================================================

RAILWAY_PROJECT_ID="78482e7a-e833-4236-aa34-e29841bd7311"
RAILWAY_BASE_ENV_ID="3e107bb5-fbfc-4b2f-a9c1-d66edb0d7f51"
RAILWAY_TOKEN="${RAILWAY_API_TOKEN}"

if [ -z "$RAILWAY_TOKEN" ]; then
  echo ""
  echo "❌ RAILWAY_API_TOKEN not set"
  echo ""
  echo "Export your token:"
  echo "  export RAILWAY_API_TOKEN=\"your-token\""
  echo ""
  exit 1
fi

# Check for required tools
for cmd in jq pg_dump pg_restore; do
  if ! command -v $cmd &>/dev/null; then
    echo "❌ $cmd not found. Install: brew install postgresql jq"
    exit 1
  fi
done

# Detect timeout command
if command -v gtimeout &>/dev/null; then
  TIMEOUT_CMD="gtimeout"
elif command -v timeout &>/dev/null; then
  TIMEOUT_CMD="timeout"
else
  TIMEOUT_CMD=""
fi

# Parse environment name
ENV_ARG="${1}"
[ -z "$ENV_ARG" ] && { echo "Usage: $0 <environment-name>" >&2; exit 1; }

case "$ENV_ARG" in
  feat/*) ENV_NAME="$ENV_ARG" ;;
  *) ENV_NAME="feat/$ENV_ARG" ;;
esac

# Extract branch name from environment name
BRANCH_NAME="$ENV_NAME"

REPOS=(immersio-backend-nestjs immersio-frontend-nextjs immersio-ai-service-django immersio-root-frontend-reactjs adaptive-learning-django livekit-agents immersio-opencode-agents calcom-schedule-service)

# Helper functions
fail() {
  echo ""
  echo "❌ DEPLOYMENT FAILED: $1"
  echo ""
  exit 1
}

succeed() {
  echo ""
  echo "✅ $1"
  echo ""
}

railway_api() {
  local query="$1"
  local body
  body=$(printf '{"query": %s}' "$(echo -n "$query" | jq -R -s .)")
  curl -s -X POST "https://backboard.railway.app/graphql/v2" \
    -H "Authorization: Bearer $RAILWAY_TOKEN" \
    -H "Content-Type: application/json" \
    -d "$body"
}

echo ""
echo "==> Deploy $ENV_NAME"
echo ""
echo "PHASE ORDER:"
echo "  1. Sync repos to branch"
echo "  2. Copy database from base"
echo "  3. Run database migrations"
echo "  4. Redeploy services"
echo ""

# ============================================================================
# PHASE 1: Sync repos to branch
# ============================================================================
echo "==> PHASE 1: Sync repos to branch"

sync_repo_branch() {
  local dir="$1"
  [ ! -d "$WORKSPACE_ROOT/$dir" ] && { echo "  [SKIP] $dir"; return 0; }
  echo "  [SYNC] $dir"
  cd "$WORKSPACE_ROOT/$dir"
  git fetch origin 2>/dev/null || true
  if git show-ref --verify --quiet "refs/heads/$BRANCH_NAME" 2>/dev/null; then
    git ls-remote --exit-code --heads origin "$BRANCH_NAME" &>/dev/null && { git checkout "$BRANCH_NAME"; git pull origin "$BRANCH_NAME" 2>/dev/null || true; } || { git checkout "$BRANCH_NAME"; git push -u origin "$BRANCH_NAME"; }
  else
    git ls-remote --exit-code --heads origin "$BRANCH_NAME" &>/dev/null && git checkout -b "$BRANCH_NAME" "origin/$BRANCH_NAME" || {
      git show-ref --verify --quiet refs/remotes/origin/main 2>/dev/null && git checkout -b "$BRANCH_NAME" origin/main || git checkout -b "$BRANCH_NAME" origin/master
      git push -u origin "$BRANCH_NAME"
    }
  fi
}

for dir in "${REPOS[@]}"; do sync_repo_branch "$dir"; done
succeed "Phase 1: All repos synced to $BRANCH_NAME"

# ============================================================================
# PHASE 2: Copy database from base
# ============================================================================
echo "==> PHASE 2: Copy database from base"
echo "    Timeout: 1200 seconds (20 minutes)"
echo ""

echo "    Getting base database connection string..."

BASE_POSTGRES_ID=$(railway_api "query { project(id: \"$RAILWAY_PROJECT_ID\") { environments(first: 100) { edges { node { id serviceInstances(first: 100) { edges { node { serviceId serviceName } } } } } } } }" | jq -r ".data.project.environments.edges[] | select(.node.id == \"$RAILWAY_BASE_ENV_ID\") | .node.serviceInstances.edges[] | select(.node.serviceName == \"Postgres\") | .node.serviceId" | head -1)

[ -z "$BASE_POSTGRES_ID" ] && fail "Could not find Postgres in base environment"

BASE_URL=$(railway_api "query { variables(projectId: \"$RAILWAY_PROJECT_ID\", environmentId: \"$RAILWAY_BASE_ENV_ID\", serviceId: \"$BASE_POSTGRES_ID\") }" | jq -r '.data.variables.DATABASE_PUBLIC_URL // empty')

[ -z "$BASE_URL" ] && fail "Could not get DATABASE_PUBLIC_URL from base"
echo "    Base database URL obtained"

echo "    Getting target database connection string..."

ENV_ID=$(railway_api "query { project(id: \"$RAILWAY_PROJECT_ID\") { environments(first: 100) { edges { node { id name } } } } }" | jq -r ".data.project.environments.edges[] | select(.node.name == \"$ENV_NAME\") | .node.id" | head -1)

[ -z "$ENV_ID" ] && fail "Could not find environment $ENV_NAME"

TARGET_POSTGRES_ID=$(railway_api "query { project(id: \"$RAILWAY_PROJECT_ID\") { environments(first: 100) { edges { node { id serviceInstances(first: 100) { edges { node { serviceId serviceName } } } } } } } }" | jq -r ".data.project.environments.edges[] | select(.node.id == \"$ENV_ID\") | .node.serviceInstances.edges[] | select(.node.serviceName == \"Postgres\") | .node.serviceId" | head -1)

[ -z "$TARGET_POSTGRES_ID" ] && fail "Could not find Postgres in $ENV_NAME"

TARGET_URL=""
WAIT_N=0
while [ $WAIT_N -lt 24 ]; do
  TARGET_URL=$(railway_api "query { variables(projectId: \"$RAILWAY_PROJECT_ID\", environmentId: \"$ENV_ID\", serviceId: \"$TARGET_POSTGRES_ID\") }" | jq -r '.data.variables.DATABASE_PUBLIC_URL // empty')
  
  if [ -n "$TARGET_URL" ]; then
    if [ $WAIT_N -gt 0 ]; then
      echo "    Target database URL obtained (${WAIT_N}0s)"
    else
      echo "    Target database URL obtained"
    fi
    break
  fi
  
  WAIT_N=$((WAIT_N + 1))
  echo "    Waiting for target database to initialize... (${WAIT_N}0s)"
  sleep 10
done

[ -z "$TARGET_URL" ] && fail "Could not get target DATABASE_PUBLIC_URL after 240s"

# Wait for target database to be fully initialized
echo "    Waiting for target database to fully initialize..."
echo "    (This can take 2-5 minutes on Railway)"
WAIT_N=0
WAIT_MAX=300  # 5 minutes
while [ $WAIT_N -lt $WAIT_MAX ]; do
  if psql "$TARGET_URL" -c "SELECT 1" &>/dev/null 2>&1; then
    echo "    Target database is ready"
    break
  fi
  WAIT_N=$((WAIT_N + 1))
  if [ $((WAIT_N % 10)) -eq 0 ]; then
    echo "    Still waiting... (${WAIT_N}s)"
  fi
  sleep 1
done

if [ $WAIT_N -ge $WAIT_MAX ]; then
  fail "Target database did not become ready after 5 minutes. It may still be initializing. Try again in a few minutes."
fi

# Dump and restore
DUMP_FILE="/tmp/railway_dump_$$.dump"
echo "    Dumping from base..."
DUMP_START=$(date +%s)

if [ -n "$TIMEOUT_CMD" ]; then
  $TIMEOUT_CMD 1200 pg_dump "$BASE_URL" -Fc -f "$DUMP_FILE" --no-owner --no-privileges || fail "pg_dump failed or timed out"
else
  pg_dump "$BASE_URL" -Fc -f "$DUMP_FILE" --no-owner --no-privileges || fail "pg_dump failed"
fi

DUMP_END=$(date +%s)
DUMP_ELAPSED=$((DUMP_END - DUMP_START))
DUMP_SIZE=$(du -h "$DUMP_FILE" | cut -f1)
echo "    Dump complete ($DUMP_SIZE, ${DUMP_ELAPSED}s)"

echo "    Restoring to target..."
RESTORE_START=$(date +%s)
RESTORE_LOG="/tmp/restore_$$.log"

if [ -n "$TIMEOUT_CMD" ]; then
  if $TIMEOUT_CMD 1200 pg_restore -d "$TARGET_URL" --no-owner --no-privileges --clean --if-exists "$DUMP_FILE" -v 2>&1 | tee "$RESTORE_LOG"; then
    RESTORE_EXIT=0
  else
    RESTORE_EXIT=$?
  fi
else
  if pg_restore -d "$TARGET_URL" --no-owner --no-privileges --clean --if-exists "$DUMP_FILE" -v 2>&1 | tee "$RESTORE_LOG"; then
    RESTORE_EXIT=0
  else
    RESTORE_EXIT=$?
  fi
fi

RESTORE_END=$(date +%s)
RESTORE_ELAPSED=$((RESTORE_END - RESTORE_START))

if [ $RESTORE_EXIT -eq 0 ]; then
  RESTORED_COUNT=$(grep -c "^CREATE\|^ALTER\|^INSERT" "$RESTORE_LOG" 2>/dev/null || echo "?")
  echo "    Restore complete (${RESTORE_ELAPSED}s, ~$RESTORED_COUNT objects)"
else
  echo "    Last 20 lines of restore log:"
  tail -20 "$RESTORE_LOG" 2>/dev/null || echo "    (log file not available)"
  rm -f "$RESTORE_LOG" "$DUMP_FILE"
  fail "pg_restore failed (exit code: $RESTORE_EXIT)"
fi
rm -f "$RESTORE_LOG" "$DUMP_FILE"

succeed "Phase 2: Database copied ($DUMP_SIZE, $RESTORED_COUNT objects)"

# ============================================================================
# PHASE 3: Run database migrations
# ============================================================================
echo "==> PHASE 3: Run database migrations"
echo "    Updates database schema to match branch code"
echo ""

cd "$WORKSPACE_ROOT/immersio-backend-nestjs"

echo "    Running Prisma schema sync (timeout: 1200 seconds / 20 minutes)..."
MIGRATION_LOG="/tmp/migration_$$.log"

# Use db push instead of migrate deploy to avoid migration history conflicts
# The database dump already contains the enum states from previous migrations
# db push compares the schema.prisma against actual DB and syncs without reapplying migrations
# Use --accept-data-loss for dev environments where schema and data may be out of sync
if DATABASE_URL="$TARGET_URL" npx prisma db push --accept-data-loss 2>&1 | tee "$MIGRATION_LOG"; then
  echo "    Schema synced successfully"
else
  MIGRATION_EXIT=$?
  echo "    Last 30 lines of schema sync log:"
  tail -30 "$MIGRATION_LOG" 2>/dev/null || echo "    (log file not available)"
  rm -f "$MIGRATION_LOG"
  fail "Prisma schema sync failed (exit code: $MIGRATION_EXIT)"
fi
rm -f "$MIGRATION_LOG"

succeed "Phase 3: Schema synced (DB schema updated to match $BRANCH_NAME)"

# ============================================================================
# PHASE 4: Complete
# ============================================================================
echo "==> PHASE 4: Ready for deployment"
echo ""

succeed "Phase 4: Services ready to deploy"

# ============================================================================
# DEPLOYMENT COMPLETE
# ============================================================================
echo ""
echo "=================================================================================="
echo "✅ DEPLOYMENT COMPLETE: $ENV_NAME"
echo "=================================================================================="
echo ""
echo "All phases completed successfully:"
echo "  ✅ Phase 1: Repos synced to $BRANCH_NAME"
echo "  ✅ Phase 2: Database copied and restored"
echo "  ✅ Phase 3: Database migrations applied"
echo "  ✅ Phase 4: Environment ready"
echo ""
echo "Next steps:"
echo "  1. Monitor service builds in Railway dashboard"
echo "  2. Or manually trigger service redeployment"
echo ""
