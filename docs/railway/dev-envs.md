# Railway Development & Feature Environments

## Overview

The `immersio-feature-development` Railway project hosts multiple development and feature branch environments. Each environment is an isolated deployment that mirrors the production infrastructure.

## Environment Structure

All feature environments are deployed to the `immersio-feature-development` Railway project.

### Base Environment
- **Name:** `base`
- **Branch:** Serves as the baseline development environment
- **Purpose:** Integration testing of core features before feature branching
- **Services:** All application and infrastructure services (see below)

### Feature Environments
Feature environments are created for feature branches and follow the naming pattern `feat/*`:

Examples:
- `feat/lesson-qa` — Lesson QA testing
- `feat/new-gateway-approach` — Gateway refactoring
- `feat/groq-ai-provider` — Groq AI integration
- `feat/rbac` — Role-based access control

## Services in Each Environment

All environments include the following services:

### Application Services
- **adaptive-learning-django** — Adaptive learning engine (Python/Django)
- **immersio-backend-nestjs** — Main backend API (NestJS/Node.js)
- **immersio-frontend-nextjs** — Main frontend application (Next.js/React)
- **immersio-root-frontend-reactjs** — Root frontend application (React)
- **immersio-ai-service-django** — AI service (Python/Django)

### Infrastructure Services
- **MongoDB** — Document database
- **Redis** — Caching & session store
- **Postgres** — Relational database (with seed data)
- **PgBouncer** — Postgres connection pooling

## Creating a New Feature Environment

### Using the Deploy Script (Recommended)

The `deploy-railway-env.sh` script automates environment creation with full database seeding and schema migration. It requires manual steps in Railway UI for environment duplication (which Railway doesn't expose via API/CLI).

```bash
cd immersio-opencode-agents
./scripts/deploy-railway-env.sh <branch-name>

# Example: Create feat/lesson-qa environment
./scripts/deploy-railway-env.sh lesson-qa
```

**What the script does:**

1. **Phase 1: Sync repos** — Checks out the branch across all repos (creates from main if needed)
2. **Phase 2: Verify environment** — Checks if environment exists with Postgres service (manual UI step required)
3. **Phase 3: Copy database** — Copies schema + seed data from base (1200s timeout, mandatory)
4. **Phase 4: Run migrations** — Updates database schema to match feature branch code
5. **Phase 5: Set deployment triggers** — Configures GitHub deployment triggers
6. **Phase 6: Redeploy services** — Wakes services and sets environment variables

**Requirements:**

- Railway CLI installed and authenticated:
  ```bash
  brew install railway
  railway login
  ```
- `pg_dump` and `pg_restore` installed (`brew install postgresql`)
- `jq` installed (`brew install jq`)

### Step-by-Step Walkthrough

#### Step 1: Log into Railway CLI

```bash
railway login
```

This opens a browser window for authentication. The script will verify you're logged in before proceeding.

#### Step 2: Run the deploy script

```bash
cd immersio-opencode-agents
./scripts/deploy-railway-env.sh lesson-qa
```

#### Step 3: Script will check for environment (Phase 2)

The script will verify the environment `feat/lesson-qa` exists in Railway. If not, you'll see:

```
✗ Environment feat/lesson-qa does not exist

MANUAL STEP REQUIRED:
1. Go to Railway Dashboard: https://railway.app/project/78482e7a-e833-4236-aa34-e29841bd7311
2. Click 'base' environment
3. Click the '...' menu → 'Duplicate environment'
4. Name it: feat/lesson-qa
5. Click 'Duplicate'
6. Wait ~30 seconds for all services to copy
7. Come back and run this script again
```

**Do these steps in Railway UI (takes ~30 seconds), then re-run the script.**

#### Step 4: Script will check for Postgres service

After duplication, the script checks if the Postgres database exists. If the duplication didn't include Postgres, you'll see:

```
✗ Postgres service NOT found in feat/lesson-qa

MANUAL STEP REQUIRED:
1. Go to: https://railway.app/project/78482e7a-e833-4236-aa34-e29841bd7311/e94a713a-3f0e-43c2-a44f-eb7d54e8e9cf
2. Click '+ New' → 'Database' → 'PostgreSQL'
3. Wait for Postgres to initialize
4. Come back and run this script again
```

**Do this step in Railway UI (takes ~2 minutes for Postgres to initialize), then re-run the script.**

#### Step 5: Script runs remaining phases automatically

Once the environment and Postgres service exist, the script runs:
- Phase 3: Copies database schema + seed data (5-20 minutes)
- Phase 4: Runs migrations to update schema
- Phase 5: Sets GitHub deployment triggers
- Phase 6: Redeploys services with the migrated database

**Why these steps are manual:**

Railway's GraphQL API and CLI don't expose environment duplication or service creation. The UI provides a "Duplicate environment" feature that properly copies all services in ~30 seconds, which is faster and more reliable than trying to recreate services individually.

### Manual Environment Creation (Advanced)

If you prefer complete control, you can create the environment entirely in the UI:

1. **Navigate to Railway dashboard**: https://railway.app/project/immersio-feature-development
2. **Click the `base` environment** to open it
3. **Click the `...` menu** in the top-right corner
4. **Select "Duplicate environment"**
5. **Name it**: `feat/lesson-qa`
6. **Click "Duplicate"** and wait ~30 seconds
7. **Verify all services copied** (check that Postgres exists)
8. **Run the deploy script** — it will now handle phases 3-6 automatically

Or, if Postgres wasn't included:
1. **Click `+ New`** in the environment
2. **Select "Database" → "PostgreSQL"**
3. **Wait for Postgres to initialize** (~2 minutes)
4. **Run the deploy script**

## Understanding the Manual UI Steps

### Why are environment/service setup manual?

Railway's API and CLI intentionally don't expose:
- Environment duplication (the `Duplicate environment` feature is UI-only)
- Service creation via GraphQL mutations (for safety/stability)

This is by design — Railway's UI handles complex operations like service cloning reliably. Using the UI for these steps is faster and more reliable than trying to recreate them programmatically.

**What we automate:**
- ✅ Repository branch synchronization
- ✅ Database dump and restore
- ✅ Schema migrations
- ✅ Deployment trigger configuration
- ✅ Service redeployment

**What requires manual UI steps:**
- ⚠️ Environment duplication (~30 seconds in UI)
- ⚠️ Postgres service creation (~2 minutes, only if needed)

**Total time:** ~35-50 minutes (mostly waiting for database operations and service builds)

## Verifying Deployment Success

After running the deploy script and waiting for services to build, verify the environment is ready:

### Build Phase
```bash
./scripts/wait-for-build.sh feat/lesson-qa
```
Waits for backend and frontend to finish building. Exits with error if either crashes.

### Stability Phase
```bash
./scripts/wait-for-stability.sh feat/lesson-qa
```
Verifies both services remain healthy for 2 minutes. Exits with error if either becomes unhealthy.

**Success criteria:**
- Build phase: Both services reach SUCCESS status
- Stability phase: Both services respond to HTTP requests for 2 minutes

## Accessing Environments

### Via Railway CLI

```bash
# Link to a specific environment
cd immersio-backend-nestjs
railway link --project immersio-feature-development --environment feat/lesson-qa

# Check deployment status
railway status

# View logs
railway logs -e feat/lesson-qa -s immersio-backend-nestjs

# Redeploy a service
railway redeploy -s immersio-backend-nestjs -e feat/lesson-qa -y
```

### Via Railway Dashboard

1. Navigate to https://railway.app
2. Select `immersio-feature-development` project
3. Choose the environment from the left sidebar
4. View services, logs, and deployments

## Database & Infrastructure Notes

### Persistence
- All databases (MongoDB, Postgres) have dedicated volumes
- Data persists across service restarts
- Each environment has isolated database instances

### Seed Data
- New environments get a copy of the `base` environment's database
- This includes all seed data (users, courses, settings, etc.)
- Seed data is copied during Phase 3 of the deploy script
- If Phase 3 fails, the backend will crash on startup (by design, to prevent silent failures)

### Schema Migrations
- Feature branches may have new database migrations
- Phase 3b automatically runs migrations to update the schema
- This ensures the database matches the feature branch code
- If Phase 3b fails, the backend may crash if it expects tables that don't exist

### Connection Pooling
- **PgBouncer** manages Postgres connections
- Backend uses `DATABASE_URL='${{PgBouncer.DATABASE_URL}}'` by default
- Falls back to direct Postgres if PgBouncer is unavailable

## Monitoring & Debugging

### Common Commands
```bash
# Check if linked
railway status

# Tail logs from a service
railway logs -e feat/lesson-qa -s immersio-backend-nestjs --follow

# Restart a service
railway redeploy -s immersio-backend-nestjs -e feat/lesson-qa -y

# View environment variables
railway variable list -e feat/lesson-qa -s immersio-backend-nestjs
```

### Debugging Issues

**Backend crashes on startup:**
- Check logs: `railway logs -e feat/lesson-qa -s immersio-backend-nestjs`
- Common causes:
  - Database tables don't exist (Phase 3 failed)
  - Schema doesn't match code (Phase 3b failed or skipped)
  - Missing environment variables
- Solution: Re-run the deploy script or manually run Phase 3b

**Database connection errors:**
- Verify PgBouncer is running: `railway status -e feat/lesson-qa`
- Check DATABASE_URL is set: `railway variable list -e feat/lesson-qa -s immersio-backend-nestjs`
- Try redeploying PgBouncer: `railway redeploy -s PgBouncer -e feat/lesson-qa -y`

**Services not responding:**
- Check if they're still building: `./scripts/wait-for-build.sh feat/lesson-qa`
- Check if they're healthy: `./scripts/wait-for-stability.sh feat/lesson-qa`
- View logs for errors: `railway logs -e feat/lesson-qa -s <service-name>`

**Migrations failed:**
- Check backend logs for migration errors
- Manually run migrations: `railway run -- npm run migrate:deploy`
- Or rollback and try again with a different branch

## Best Practices

1. **Naming conventions**: Use descriptive feature names (e.g., `feat/auth-refactor` not `feat/work`)
2. **Clean up**: Delete old feature environments when features are merged
3. **Database seeding**: Always run Phase 3 to get seed data (don't skip it)
4. **Schema migrations**: Always run Phase 3b to update schema (don't skip it)
5. **Verify deployments**: Run both build and stability scripts to confirm success
6. **Secrets**: Store sensitive data in Railway environment variables, not in code
7. **Branch naming**: Use the same branch name across all repos for consistency

## Troubleshooting

### Phase 2: "Environment does not exist"

**Cause:** You haven't duplicated the environment in Railway UI yet

**Solution:**
1. Open the link provided by the script: `https://railway.app/project/<project-id>`
2. Click the `base` environment
3. Click `...` → `Duplicate environment`
4. Name it `feat/lesson-qa`
5. Wait ~30 seconds, then re-run the script

### Phase 2: "Postgres service NOT found"

**Cause:** The duplication didn't include Postgres, or Postgres hasn't finished initializing

**Solution:**
1. Go to the environment URL provided by the script
2. Click `+ New` → `Database` → `PostgreSQL`
3. Wait ~2 minutes for Postgres to initialize
4. Re-run the script

### Phase 3: "Could not get target DATABASE_PUBLIC_URL"

**Cause:** The Postgres service exists but DATABASE_PUBLIC_URL isn't set yet

**Solution:**
- Wait 1-2 minutes (Postgres is still initializing)
- Re-run the script (Phase 3 will retry)
- Check Railway dashboard to verify Postgres is `Running` status

### Phase 3: "pg_dump timed out" or Phase 3 takes >20 minutes

**Cause:** Database is large or Railway is under load

**Solution:**
- Try again later when the base environment is less loaded
- Or manually copy using:
  ```bash
  BASE_URL="<base-postgres-url>"
  TARGET_URL="<target-postgres-url>"
  pg_dump "$BASE_URL" -Fc | pg_restore -d "$TARGET_URL"
  ```

### Phase 4: "Prisma migrations failed"

**Cause:** The feature branch has migrations that failed to apply

**Check the error:**
1. Look at the migration error in the script output
2. Common causes:
   - Migration syntax errors
   - Incompatible schema changes
   - Duplicate enum values (see below)
   - Missing dependencies

**Solution:**
- Fix the migration in your feature branch
- Re-run the script
- Or manually inspect/fix the database:
  ```bash
  cd immersio-backend-nestjs
  railway link --project immersio-feature-development --environment feat/lesson-qa
  railway run -- npx prisma migrate resolve --rolled-back <migration-name>
  ```

**Common issue: Enum value already exists**

If you see `enum label "COURSE_PLANNER_LESSON_GENERATED" already exists`:
- The base environment DB already has this enum value
- The migration tries to add it again
- Fix: Make migrations idempotent (check if value exists before adding)

### Phase 5: "Could not set deployment triggers"

**Cause:** GitHub integration not fully configured, or trigger already exists

**Solution:**
- Verify Railway GitHub app is installed on your repo
- Manually set triggers via Railway dashboard:
  1. Go to environment settings
  2. Click "Integrations" → "GitHub"
  3. Select the branch and service
  4. Click "Create"

### Build or stability phase fails

**Check the service logs:**
```bash
railway logs -e feat/lesson-qa -s immersio-backend-nestjs
```

**Common causes:**
- Database tables don't exist (Phase 3 or 4 failed)
- Missing environment variables
- Build errors (check `railway logs -e feat/lesson-qa` for all services)

**Solution:**
1. Check logs for the specific error
2. Fix the issue (database, env vars, code)
3. Re-run Phase 3-4 or redeploy the service:
   ```bash
   railway redeploy -s immersio-backend-nestjs -e feat/lesson-qa -y
   ```

### "An environment with that name already exists"

**Cause:** You deleted an environment but Railway reserved the name

**Solution:** Use a different name with a suffix:
```bash
./scripts/deploy-railway-env.sh lesson-qa-v2
```

## Related Documentation
- [Production Deployments](./production-deployments.md)
- [Environment Variables](./env-variables.md)
- [Troubleshooting](./troubleshooting.md)
