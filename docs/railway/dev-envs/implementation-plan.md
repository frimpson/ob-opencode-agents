# OpenCode Agents on Railway — Implementation Plan

**Status:** Phases 1–6 complete. Agent service deployed at https://immersio-opencode-agents-base.up.railway.app

## Overview

This plan details how to set up OpenCode agents to run on Railway, enabling parallel development across multiple feature branches. Each agent gets its own isolated Railway environment with the full stack (backend, frontend, AI service) running for integration testing.

**Goals:**
- Create a dedicated `immersio-opencode-agents` repository
- Migrate agent definitions and config from `immysrc/.opencode/` to the new repo
- Deploy agents to Railway as a service
- Enable agents to trigger full-stack deployments for testing
- Support local development, workspace usage, and Railway execution

---

## Phase 1: Create New Repository

### 1.1 Create GitHub Repository

**Actions:**
1. Create new repository on GitHub: `immersio-opencode-agents`
2. Set visibility (private recommended)
3. Initialize with:
   - No README (we'll add one)
   - No .gitignore (we'll add one)
   - No license

**Repository settings:**
- Default branch: `main`
- Allow merge commits
- Branch protection: optional (agents may push to feature branches)

### 1.2 Initialize Local Repository

**Directory structure to create:**

```
immersio-opencode-agents/
├── .git/
├── .gitignore
├── .env.example
├── README.md
├── package.json
├── opencode.json
├── Dockerfile
├── agents/
│   └── [all agent .md files]
├── scripts/
│   ├── clone-repos.sh
│   ├── run-agent.sh
│   ├── commit-and-push.sh
│   ├── trigger-deploy.sh
│   ├── wait-for-services.sh
│   └── run-e2e-tests.sh
└── src/
    └── agent-runner.js (optional: Node.js orchestration)
```

**Location:** Create as sibling to other Immersio repos:
```
immysrc/
├── immersio-backend-nestjs/
├── immersio-frontend-nextjs/
├── immersio-ai-service-django/
├── immersio-opencode-agents/    ← NEW
└── .opencode/                   ← SOURCE (to be migrated from)
```

---

## Phase 2: Migrate Files from .opencode

### 2.1 File Migration Map

| Source | Destination (immersio-opencode-agents/) |
|--------|-----------------------------------------|
| `immysrc/.opencode/agents/*.md` | `agents/*.md` |
| `immysrc/.opencode/opencode.json` | `opencode.json` |
| `immysrc/.opencode/package.json` | `package.json` |
| `immysrc/.opencode/.gitignore` | `.gitignore` (merge/adapt) |
| `immysrc/docs/` | `docs/` |

**Files to migrate (14 agent files):**

| Agent File | Purpose |
|------------|---------|
| `e2e-prod-error-analyst.md` | E2E production error analysis |
| `e2e-qa-coordinator.md` | E2E QA coordination |
| `e2e-test-dev-refactor.md` | E2E test dev refactoring |
| `e2e-test-runner-memory.md` | E2E test runner memory |
| `feat-info-architect.md` | Feature info architecture |
| `feat-orchestrator.md` | Feature orchestration |
| `feat-staff-engineer.md` | Feature implementation (Staff Engineer) |
| `feat-tech-lead.md` | Feature technical lead / blueprint |
| `it-prod-error-analyst.md` | Integration test prod error analysis |
| `it-qa-coordinator.md` | Integration test QA coordination |
| `it-test-dev-refactor.md` | Integration test dev refactoring |
| `it-test-runner-memory.md` | Integration test runner memory |
| `test-dev-coordinator.md` | Test dev coordination |
| `test-developer.md` | Test development |

### 2.2 Migration Steps

**Step 2.2.1 — Create new repo directory**
```bash
cd /Users/jacobstone/immersio/immysrc
mkdir immersio-opencode-agents
cd immersio-opencode-agents
git init
```

**Step 2.2.2 — Copy agent files**
```bash
cp -r ../.opencode/agents/* ./agents/
```

**Step 2.2.3 — Copy and adapt config files**
```bash
cp ../.opencode/opencode.json ./
cp ../.opencode/package.json ./
```

**Step 2.2.4 — Create .gitignore**
```gitignore
node_modules/
.env
*.log
.DS_Store
/tmp/
/target-repos/
```

**Step 2.2.5 — Do NOT copy**
- `node_modules/` — will be installed via `npm install`
- `bun.lock` — use `package-lock.json` (npm) or add `bun.lock` if using bun
- `.env` — create from `.env.example` locally

### 2.3 Post-Migration Verification

- [ ] All 14 agent files present in `agents/`
- [ ] `opencode.json` loads without error
- [ ] `npm install` succeeds
- [ ] Agent can be run locally: `npx opencode run agents/feat-staff-engineer.md --help` (or equivalent)

---

## Phase 3: Repository Setup

### 3.1 package.json Updates

**Add scripts for agent execution and Railway workflow:**

```json
{
  "name": "immersio-opencode-agents",
  "version": "1.0.0",
  "description": "OpenCode agents for Immersio development",
  "scripts": {
    "dev": "opencode --watch --interactive",
    "agent:staff-engineer": "opencode run agents/feat-staff-engineer.md",
    "agent:tech-lead": "opencode run agents/feat-tech-lead.md",
    "agent:test-developer": "opencode run agents/test-developer.md",
    "clone-repos": "./scripts/clone-repos.sh",
    "trigger-deploy": "./scripts/trigger-deploy.sh",
    "wait-for-services": "./scripts/wait-for-services.sh",
    "test:e2e": "cd ../immersio-backend-nestjs && yarn test:playwright:q",
    "start": "node src/agent-runner.js"
  },
  "dependencies": {
    "@opencode-ai/plugin": "1.2.10",
    "@openrouter/ai-sdk-provider": "^2.2.3"
  },
  "devDependencies": {},
  "engines": {
    "node": ">=18"
  }
}
```

*Note: Verify OpenCode CLI command syntax — may be `opencode` or `npx opencode` depending on package.*

### 3.2 .env.example

```bash
# OpenCode / AI Providers
OPENCODE_API_KEY=
OPENROUTER_API_KEY=

# Git (for commit & push from agents)
GITHUB_TOKEN=
GIT_USER=agent-bot@immersio.local
GIT_AUTHOR=Immersio Agent Bot

# Target Repositories (GitHub org/repo format)
REPO_BACKEND=your-org/immersio-backend-nestjs
REPO_FRONTEND=your-org/immersio-frontend-nextjs
REPO_AI_SERVICE=your-org/immersio-ai-service-django

# Railway
RAILWAY_API_TOKEN=
RAILWAY_PROJECT_ID=immersio-feature-development

# Agent Configuration
AGENT_MODE=interactive
TARGET_BRANCH=
LOG_LEVEL=info
```

### 3.3 opencode.json

- Keep existing `opencode.json` from migration
- Ensure `{env:OPENCODE_API_KEY}` and `{env:OPENROUTER_API_KEY}` remain
- No structural changes required for Railway

---

## Phase 4: Agent Runner Scripts

### 4.1 scripts/clone-repos.sh

**Purpose:** Clone target repos to `/tmp` for agent modification.

**Inputs:** `TARGET_BRANCH` (env), `REPO_*` (env)

**Logic:**
1. Create `/tmp/agent-workspace-$$`
2. Clone each repo with `--depth 1`
3. Checkout `TARGET_BRANCH` or create it from `main`
4. Set `GIT_CONFIG` for commit author
5. Export `WORKSPACE_PATH` for agent context

### 4.2 scripts/commit-and-push.sh

**Purpose:** Commit changes and push to remote.

**Inputs:** `WORKSPACE_PATH`, `TARGET_BRANCH`, `COMMIT_MSG` (env)

**Logic:**
1. For each repo in workspace: `git add .`, `git status`, `git commit -m "$COMMIT_MSG"`, `git push origin $TARGET_BRANCH`
2. Handle empty commits (no-op)
3. Use `GITHUB_TOKEN` for auth (HTTPS URL with token)

### 4.3 scripts/trigger-deploy.sh

**Purpose:** Trigger Railway deployment for the feature branch environment.

**Inputs:** `RAILWAY_API_TOKEN`, `RAILWAY_PROJECT_ID`, `TARGET_BRANCH` (env)

**Logic:**
1. Call Railway GraphQL API to trigger deployment
2. Environment name: `feat/<branch-name>` or `TARGET_BRANCH` as-is
3. Wait for deployment ID
4. Return deployment ID for status polling

**Railway API reference:** https://docs.railway.app/develop/api

### 4.4 scripts/wait-for-services.sh

**Purpose:** Poll until all services in the environment are healthy.

**Inputs:** `ENVIRONMENT_URL` (base URL of deployed stack), `TIMEOUT_SEC` (default 300)

**Logic:**
1. Poll health endpoints (e.g., `/health` on backend)
2. Check frontend, backend, AI service
3. Exit 0 when all healthy, exit 1 on timeout

### 4.5 scripts/run-e2e-tests.sh

**Purpose:** Run Playwright E2E tests against the deployed environment.

**Inputs:** `BASE_URL` (e.g., `https://feat-auth-refactor-xyz.railway.app`)

**Logic:**
1. `cd` to backend repo (or use env to point to Playwright config)
2. Set `BASE_URL` in env for Playwright
3. Run `yarn test:playwright:q`
4. Capture exit code and output
5. Return exit code for CI

---

## Phase 5: Dockerfile for Railway

### 5.1 Dockerfile

```dockerfile
FROM node:18-alpine

# Install git for clone/push operations
RUN apk add --no-cache git

WORKDIR /app

# Copy package files
COPY package*.json ./
RUN npm ci --only=production

# Copy agent definitions and config
COPY agents/ ./agents/
COPY opencode.json ./
COPY scripts/ ./scripts/

# Copy runner (if using Node.js orchestration)
COPY src/ ./src/

# Make scripts executable
RUN chmod +x scripts/*.sh

# Default: run agent runner
CMD ["npm", "start"]
```

### 5.2 .dockerignore

```
node_modules
.env
.git
*.log
tmp
target-repos
```

---

## Phase 6: Railway Service Configuration

### 6.1 Create Agent Service in Railway

**Project:** `immersio-feature-development` (or create new project `immersio-opencode-agents`)

**Service name:** `immersio-opencode-agents`

**Build:**
- Build command: (use Dockerfile)
- Root directory: `/`
- Dockerfile path: `Dockerfile`

**Start command:** `npm start`

**Environment variables (Railway dashboard):**

| Variable | Secret? | Description |
|----------|---------|-------------|
| `OPENCODE_API_KEY` | Yes | OpenCode API key |
| `OPENROUTER_API_KEY` | Yes | OpenRouter API key |
| `GITHUB_TOKEN` | Yes | GitHub PAT for git push |
| `RAILWAY_API_TOKEN` | Yes | Railway API token |
| `RAILWAY_PROJECT_ID` | No | Project ID for feature development |
| `REPO_BACKEND` | No | `org/immersio-backend-nestjs` |
| `REPO_FRONTEND` | No | `org/immersio-frontend-nextjs` |
| `REPO_AI_SERVICE` | No | `org/immersio-ai-service-django` |
| `GIT_USER` | No | `agent-bot@immersio.local` |
| `GIT_AUTHOR` | No | `Immersio Agent Bot` |
| `LOG_LEVEL` | No | `info` |

### 6.2 Triggering the Agent

**Option A — Webhook (recommended):**
- Expose agent service with public URL
- GitHub webhook or external scheduler POSTs to `/run` with `{ "branch": "feat/auth-refactor", "agent": "feat-staff-engineer" }`
- Agent processes request asynchronously

**Option B — Cron / scheduled:**
- Railway cron or external cron hits webhook on schedule
- Agent picks up queued tasks from a store (e.g., Redis, DB)

**Option C — Manual:**
- Use Railway CLI: `railway run npm run agent:staff-engineer`
- Or trigger redeploy with env override `TARGET_BRANCH=feat/auth-refactor`

---

## Phase 7: GitHub Integration

### 7.1 GitHub Token Permissions

**Personal Access Token or GitHub App:**
- `repo` (full control)
- `workflow` (if triggering GitHub Actions)
- `pull_requests` (read/write for comments)

### 7.2 Webhook Setup (Optional)

**If using webhook trigger:**
1. GitHub repo settings → Webhooks → Add webhook
2. Payload URL: `https://immersio-opencode-agents-xxx.railway.app/webhook`
3. Events: `pull_request`, `push` (filter by branch in handler)
4. Secret: store in Railway env as `WEBHOOK_SECRET`

---

## Phase 8: Local Development & Workspace Usage

### 8.1 Local Development

**Setup:**
```bash
cd immersio-opencode-agents
cp .env.example .env
# Edit .env with real keys
npm install
```

**Run agent interactively:**
```bash
npm run agent:staff-engineer
# or
npm run dev
```

**Context:** Agent runs in current directory. For multi-repo context, agent scripts can clone to `/tmp` or use volume mounts in docker-compose.

### 8.2 Workspace Usage (Cursor)

**Current setup:** Agents live in `.opencode/` and are invoked from Cursor/OpenCode in the workspace.

**After migration:**
- Option A: Keep `.opencode/` as a symlink to `immersio-opencode-agents/` (if both live in `immysrc`)
- Option B: Point OpenCode/Cursor config to `immersio-opencode-agents/agents/`
- Option C: Remove `.opencode/` after migration; always use `immersio-opencode-agents` as the agent source

**Recommended:** Option C — single source of truth. Update Cursor/OpenCode config to use `immersio-opencode-agents/agents/`.

### 8.3 docker-compose for Local Full-Stack Testing (Optional)

If you want to test the agent's full workflow locally (clone → modify → docker-compose up → test):

```yaml
# docker-compose.yml (in agent repo, for local dev only)
version: '3.8'
services:
  agent:
    build: .
    volumes:
      - .:/app
    env_file: .env
    command: npm run dev
```

---

## Phase 9: Deprecate .opencode

### 9.1 Migration Checklist

- [ ] New repo created and pushed to GitHub
- [ ] All agents migrated and verified
- [ ] Railway service deployed and healthy
- [ ] Local dev works from new repo
- [ ] Cursor/OpenCode config updated to new path

### 9.2 Deprecation Steps

1. **Add README to `.opencode/`** (in immysrc if it's tracked):
   ```
   # Deprecated
   Agents have moved to immersio-opencode-agents.
   See: ../immersio-opencode-agents/
   ```

2. **Remove or archive:** Delete `immysrc/.opencode/` contents (or move to archive) once migration is confirmed.

3. **Update immysrc docs:** Any references to `.opencode/` should point to `immersio-opencode-agents/`.

---

## Phase 10: Execution Order & Dependencies

### 10.1 Recommended Implementation Order

| Phase | Description | Depends On |
|-------|-------------|------------|
| 1 | Create GitHub repo | — |
| 2 | Migrate files | Phase 1 |
| 3 | Repository setup (package.json, .env.example) | Phase 2 |
| 4 | Agent runner scripts | Phase 3 |
| 5 | Dockerfile | Phase 4 |
| 6 | Railway service | Phase 5 |
| 7 | GitHub integration | Phase 6 |
| 8 | Local dev verification | Phase 3 |
| 9 | Deprecate .opencode | Phases 1–8 complete |

### 10.2 Parallel Work

- Phases 2 and 3 can be done together
- Phases 4 and 5 can be done in parallel
- Phase 7 (GitHub) can start once Phase 6 is done

---

## Appendix A: Current .opencode File Inventory

```
.opencode/
├── .gitignore
├── package.json
├── package-lock.json
├── bun.lock
├── opencode.json
├── node_modules/          (excluded from migration)
└── agents/
    ├── e2e-prod-error-analyst.md
    ├── e2e-qa-coordinator.md
    ├── e2e-test-dev-refactor.md
    ├── e2e-test-runner-memory.md
    ├── feat-info-architect.md
    ├── feat-orchestrator.md
    ├── feat-staff-engineer.md
    ├── feat-tech-lead.md
    ├── it-prod-error-analyst.md
    ├── it-qa-coordinator.md
    ├── it-test-dev-refactor.md
    ├── it-test-runner-memory.md
    ├── test-dev-coordinator.md
    └── test-developer.md
```

---

## Appendix B: Railway Environment Naming

Railway environments in `immersio-feature-development` follow the pattern:
- `feat/<branch-name>` — e.g., `feat/auth-refactor`, `feat/payment-flow`
- `base` — baseline development

Agent triggers deployment for `feat/<branch>`, and Railway creates or updates that environment with all services on the corresponding branch.

---

## Appendix C: Estimated Effort

| Phase | Effort | Notes |
|-------|--------|-------|
| 1. Create repo | 0.5 hr | GitHub + local init |
| 2. Migrate files | 0.5 hr | Copy + verify |
| 3. Repo setup | 1 hr | package.json, .env.example |
| 4. Scripts | 2–3 hr | 5 shell scripts |
| 5. Dockerfile | 0.5 hr | Simple Dockerfile |
| 6. Railway config | 1 hr | Service + env vars |
| 7. GitHub integration | 1–2 hr | Token, webhook |
| 8. Local dev | 0.5 hr | Verification |
| 9. Deprecate | 0.5 hr | Cleanup |

**Total:** ~8–10 hours
