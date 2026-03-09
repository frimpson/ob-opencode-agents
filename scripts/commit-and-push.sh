#!/usr/bin/env bash
# Commit and push changes from workspace to remote.
# Requires: WORKSPACE_PATH, TARGET_BRANCH, COMMIT_MSG, GITHUB_TOKEN
# Run after clone-repos.sh and agent modifications.

set -e

WORKSPACE_PATH="${WORKSPACE_PATH:-}"
TARGET_BRANCH="${TARGET_BRANCH:-main}"
COMMIT_MSG="${COMMIT_MSG:-Agent updates}"

if [ -z "$WORKSPACE_PATH" ] || [ ! -d "$WORKSPACE_PATH" ]; then
  echo "Error: WORKSPACE_PATH must be set and point to a valid directory" >&2
  exit 1
fi

if [ -z "$GITHUB_TOKEN" ]; then
  echo "Error: GITHUB_TOKEN is required" >&2
  exit 1
fi

push_repo() {
  local dir=$1
  cd "$dir"
  if [ -z "$(git status --porcelain)" ]; then
    echo "No changes in $dir, skipping"
    cd ..
    return 0
  fi
  git add .
  git commit -m "$COMMIT_MSG"
  repo=$(git remote get-url origin | sed 's|.*github.com[:/]||' | sed 's|\.git$||')
  git push "https://x-access-token:${GITHUB_TOKEN}@github.com/${repo}.git" "HEAD:${TARGET_BRANCH}"
  echo "Pushed $dir"
  cd ..
}

cd "$WORKSPACE_PATH"

for dir in immersio-backend-nestjs immersio-frontend-nextjs immersio-ai-service-django; do
  if [ -d "$dir" ]; then
    push_repo "$dir"
  fi
done

echo "Done."
