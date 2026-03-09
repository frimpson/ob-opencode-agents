#!/usr/bin/env bash
# Clone target repos to a workspace for agent modification.
# Requires: TARGET_BRANCH, REPO_BACKEND, REPO_FRONTEND, REPO_AI_SERVICE, GITHUB_TOKEN
# Exports: WORKSPACE_PATH

set -e

TARGET_BRANCH="${TARGET_BRANCH:-main}"
REPO_BACKEND="${REPO_BACKEND:-Immersio-io/immersio-backend-nestjs}"
REPO_FRONTEND="${REPO_FRONTEND:-Immersio-io/immersio-frontend-nextjs}"
REPO_AI_SERVICE="${REPO_AI_SERVICE:-Immersio-io/immersio-ai-service-django}"
GIT_USER="${GIT_USER:-agent-bot@immersio.local}"
GIT_AUTHOR="${GIT_AUTHOR:-Immersio Agent Bot}"

if [ -z "$GITHUB_TOKEN" ]; then
  echo "Error: GITHUB_TOKEN is required" >&2
  exit 1
fi

WORKSPACE_PATH="/tmp/agent-workspace-$$"
mkdir -p "$WORKSPACE_PATH"
cd "$WORKSPACE_PATH"

# Clone with token for private repos
clone_repo() {
  local repo=$1
  local dir=$2
  local url="https://${GITHUB_TOKEN}@github.com/${repo}.git"
  git clone --depth 1 "$url" "$dir" 2>/dev/null || git clone --depth 1 "$url" "$dir"
  cd "$dir"
  if git checkout "$TARGET_BRANCH" 2>/dev/null; then
    :
  else
    git checkout -b "$TARGET_BRANCH" 2>/dev/null || git checkout -b "$TARGET_BRANCH" main 2>/dev/null || git checkout -b "$TARGET_BRANCH" master 2>/dev/null
  fi
  git config user.email "$GIT_USER"
  git config user.name "$GIT_AUTHOR"
  cd ..
}

echo "Cloning repos to $WORKSPACE_PATH (branch: $TARGET_BRANCH)..."

clone_repo "$REPO_BACKEND" "immersio-backend-nestjs"
clone_repo "$REPO_FRONTEND" "immersio-frontend-nextjs"
clone_repo "$REPO_AI_SERVICE" "immersio-ai-service-django"

echo "WORKSPACE_PATH=$WORKSPACE_PATH"
export WORKSPACE_PATH
