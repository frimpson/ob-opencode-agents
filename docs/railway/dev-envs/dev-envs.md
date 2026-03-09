# Railway Development & Feature Environments

## Overview

The `immersio-feature-development` Railway project hosts multiple development and feature branch environments. Each environment is an isolated deployment that mirrors the production infrastructure.

## Environment Structure

All feature environments are deployed to the `immersio-feature-development` Railway project.

### Base Environment
- **Name:** `base`
- **Branch:** Serves as the baseline development environment
- **Purpose:** Integration testing of core features before feature branching

### Feature Environments
Feature environments are auto-created for feature branches and follow the naming pattern `feat/*`:

| Environment | Status | Purpose |
|-------------|--------|---------|
| `feat/new-gateway-approach` | Active | Gateway refactoring & new routing approach |
| `feat/groq-ai-provider` | Active | Integration with Groq AI provider |
| `feat/rbac` | Active | Role-based access control implementation |
| `feat/get-published-courses` | Active | Published course listing feature |
| `feat/course-themes` | Active | Course theming system |
| `feat/bug-dialogs` | Active | Dialog/modal bug fixes |
| `feat/translate-studio-course` | Active | Translation studio for courses |
| `feat/shorts` | Active | Short-form content feature |
| `feat/fix-glitch-lesson-editor` | Active | Lesson editor glitch fixes |
| `feat/fix-mobile-redirect` | Active | Mobile redirect fixes |
| `feat/dialog-multiple-audio` | Active | Multi-audio dialog support |
| `feat/bug-create-lesson` | Active | Lesson creation bug fixes |
| `feat/placement-test-crash` | Active | Placement test crash fixes |

## Services in Each Environment

All environments include the following services:

### Application Services
- **adaptive-learning-django** — Adaptive learning engine (Python/Django)
- **immersio-backend-nestjs** — Main backend API (NestJS/Node.js)
- **immersio-frontend-nextjs** — Main frontend application (Next.js/React)
- **immersio-root-frontend-reactjs** — Root frontend application (React)
- **immersio-ai-service-django** — AI service (Python/Django)
- **livekit-agents** — LiveKit voice agents
- **immersio-opencode-agents** — OpenCode deploy agent service
- **calcom-schedule-service** — Scheduling service

### Infrastructure Services
- **MongoDB** — Document database (Online)
- **Redis** — Caching & session store (Online)
- **Postgres** — Relational database (Online)
- **PgBouncer** — Postgres connection pooling (Online)

## Service Status

Services may be in one of these states:

- **Online** — Service is running and healthy
- **Sleeping** — Service is paused/scaled down (will restart on request)
- **Offline** — Service is stopped

Example status from `feat/new-gateway-approach`:
- adaptive-learning-django: Online
- immersio-backend-nestjs: Online
- immersio-frontend-nextjs: Sleeping
- immersio-root-frontend-reactjs: Online

## Accessing Environments

### Deploy a new environment (OpenCode agent)

The recommended way to deploy is via the OpenCode deploy agent:

```bash
cd immersio-opencode-agents
yarn agent:feat-deploy-env:interactive
# Or one-shot: yarn agent:feat-deploy-env
```

Provide a branch name (e.g. `lesson-qa` → creates `feat/lesson-qa`). The agent runs the deploy script and two-phase verification. See `.opencode/agents/devops-deploy-railway-dev.md` for agent details.

### Deploy a new environment (manual script)

To create a feature environment without the agent:

```bash
cd immersio-opencode-agents
./scripts/deploy-railway-env.sh <branch-name> [-y]
# Example: ./scripts/deploy-railway-env.sh lesson-qa -y  (creates feat/lesson-qa)
```

The script:
1. **Phase 1**: Sync branch across all repos (create from main if needed, push if local-only)
2. **Phase 2**: Create Railway environment by duplicating base
3. **Phase 2a**: Set deployment triggers via Railway API (requires `RAILWAY_TOKEN`, `jq`)
4. **Phase 3**: Copy Postgres schema + data from base (requires `pg_dump`, `pg_restore`)
5. **Phase 4**: Fix DB connections, redeploy backend

Use `-y` to skip confirmation prompts.

**Post-deploy verification** (run after deploy script, in order):
1. `./scripts/wait-for-build.sh <env-name>` — Wait until backend/frontend reach SUCCESS (requires `RAILWAY_TOKEN`)
2. `./scripts/wait-for-stability.sh <env-name>` — Poll health for 2 minutes

### Via Railway CLI (link, status, logs)

```bash
# Link to a specific environment
cd immersio-backend-nestjs
railway link --project immersio-feature-development --environment feat/new-gateway-approach

# Check deployment status
railway service status

# View logs
railway service logs <service-name>

# Deploy latest
railway up
```

### Via Railway Dashboard

1. Navigate to https://railway.app
2. Select `immersio-feature-development` project
3. Choose the environment from the left sidebar
4. View services, logs, and deployments

## Deployment Flow

### Automatic Deployments
- Feature branches automatically create corresponding Railway environments
- Deployments are triggered by Git commits to the feature branch
- GitHub integration handles the deployment pipeline

### Manual Deployments
- Use Railway CLI: `railway up` (from repo root)
- Specify environment via project link
- Useful for hotfixes or testing without pushing to git

## Database & Infrastructure Notes

### Persistence
- All databases (MongoDB, Postgres) have dedicated volumes (`mongodb-volume`, `postgres-volume`, `redis-volume`)
- Data persists across service restarts
- Each environment shares infrastructure or has isolated instances depending on configuration

### Connection Pooling
- **PgBouncer** manages Postgres connections to prevent connection exhaustion
- Configure pool mode and max connections in Railway environment variables

## Monitoring & Debugging

### Common Commands
```bash
# Check if linked
railway status

# List services
railway service --help

# Tail logs from a service
railway service logs adaptive-learning-django --follow

# Restart a service
railway service restart immersio-backend-nestjs

# View environment variables
railway env
```

### Debugging Issues
1. Check logs first: `railway service logs <service-name> --follow`
2. Verify environment variables are set correctly
3. Check service health in Railway dashboard
4. Review recent deployments for failed builds

## Best Practices

1. **Naming conventions**: Use descriptive feature names (e.g., `feat/auth-refactor` not `feat/work`)
2. **Clean up**: Delete old feature environments when features are merged
3. **Monitor sleeping services**: Sleeping services restart on first request (may add latency)
4. **Database migrations**: Ensure migrations run on deployment
5. **Secrets**: Store sensitive data in Railway environment variables, not in code

## Related Documentation
- [Agent Service Setup](../agent-service-setup.md) — Deployed agent service, secrets, redeploy
- [Service Configuration](../service-configuration.md)
