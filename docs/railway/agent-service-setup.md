# Agent Service on Railway

The `immersio-opencode-agents` service is deployed to **immersio-feature-development** (base environment).

**URL:** https://immersio-opencode-agents-base.up.railway.app

**Health check:** `GET /health` → `{"status":"ok","service":"immersio-opencode-agents"}`

## Required Secrets (add via Railway Dashboard)

Add these in Railway → immersio-opencode-agents → Variables (mark as **Secret**):

| Variable | Purpose |
|----------|---------|
| `OPENCODE_API_KEY` | OpenCode AI API |
| `OPENROUTER_API_KEY` | OpenRouter models |
| `GITHUB_TOKEN` | Git clone/push (needs `repo` scope) |

## Optional (for trigger-deploy script)

| Variable | Purpose |
|----------|---------|
| `RAILWAY_API_TOKEN` | Explicit redeploy via API |

## Already Set

- `REPO_BACKEND`, `REPO_FRONTEND`, `REPO_AI_SERVICE` — Immersio-io org
- `GIT_USER`, `GIT_AUTHOR` — Commit attribution
- `RAILWAY_PROJECT_ID` — Injected by Railway

## Redeploy

From the agent repo:

```bash
railway link --project immersio-feature-development --environment base
railway service link immersio-opencode-agents
railway up
```
