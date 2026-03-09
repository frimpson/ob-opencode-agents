# Railway Feature Environment — Quick Start

Deploy a new feature branch environment in ~35-50 minutes with 2 manual UI steps.

## Prerequisites

```bash
# Install required tools
brew install railway      # Railway CLI
brew install postgresql   # For pg_dump/pg_restore
brew install jq           # For JSON parsing

# Authenticate with Railway
railway login
```

The script will check that you're logged in and fail immediately if not.

## Deploy a Feature Environment

```bash
cd immersio-opencode-agents
./scripts/deploy-railway-env.sh <branch-name>

# Example
./scripts/deploy-railway-env.sh lesson-qa
```

## Script will guide you through 2 manual UI steps:

### Step 1: Duplicate the environment (30 seconds)

When the script stops and says:
```
✗ Environment feat/lesson-qa does not exist

MANUAL STEP REQUIRED:
1. Go to: https://railway.app/project/78482e7a-e833-4236-aa34-e29841bd7311
2. Click 'base' environment
3. Click the '...' menu → 'Duplicate environment'
4. Name it: feat/lesson-qa
5. Click 'Duplicate'
6. Wait ~30 seconds for all services to copy
7. Come back and run this script again
```

**Do this in Railway UI, then re-run the script.**

### Step 2: Add Postgres (2 minutes, if needed)

If Postgres wasn't included in the duplicate, the script will say:
```
✗ Postgres service NOT found

MANUAL STEP REQUIRED:
1. Go to: https://railway.app/project/.../...
2. Click '+ New' → 'Database' → 'PostgreSQL'
3. Wait for Postgres to initialize
4. Come back and run this script again
```

**Do this in Railway UI, then re-run the script.**

## What happens automatically (after UI steps)

Once you've done the 2 UI steps:

1. **Phase 3: Copy database** (5-20 min) — Copies schema + seed data from base
2. **Phase 4: Run migrations** (1-5 min) — Updates schema to match your branch code
3. **Phase 5: Set deployment triggers** (1 min) — Configures GitHub auto-deploy
4. **Phase 6: Redeploy services** (1 min) — Wakes up services with fresh database

Then services build and deploy (~10-15 min depending on code changes).

## Verify deployment

After the script finishes:

```bash
# Check if services are building
./scripts/wait-for-build.sh feat/lesson-qa

# Check if services are stable
./scripts/wait-for-stability.sh feat/lesson-qa
```

## Access your environment

- **Backend**: `https://immersio-backend-nestjs-feat-lesson-qa.up.railway.app/api`
- **Frontend**: `https://immersio-frontend-nextjs-feat-lesson-qa.up.railway.app`
- **Dashboard**: https://railway.app/project/78482e7a-e833-4236-aa34-e29841bd7311

## Common issues

| Issue | Solution |
|-------|----------|
| "Environment does not exist" | Duplicate it in Railway UI (Step 1) |
| "Postgres service NOT found" | Add Postgres in Railway UI (Step 2) |
| "pg_dump timed out" | Try again later, or manually: `pg_dump ... \| pg_restore ...` |
| "Migrations failed" | Check backend logs, fix migration, re-run script |
| Services crash on startup | Check backend logs: `railway logs -e feat/lesson-qa -s immersio-backend-nestjs` |

## Need help?

See full docs: [dev-envs.md](./dev-envs.md)

Check logs:
```bash
railway logs -e feat/lesson-qa -s <service-name>
```

## Cleanup

Delete the environment when done with the feature:

```bash
# Via Railway dashboard or CLI
railway environment delete feat/lesson-qa
```
