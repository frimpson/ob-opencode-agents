# Railway Service Configuration Guide

## Overview

Each service in Railway is configured through multiple mechanisms: environment variables, secrets, networking, build settings, and deployment configurations. This guide explains how to configure services across the Immersio stack.

## Environment Variables & Secrets

### Where Environment Variables Are Set

Environment variables are configured in Railway at multiple levels:

#### 1. **Service-Level Variables** (Per Service, Per Environment)
- **Location:** Railway Dashboard → Select Project → Select Environment → Click Service → Variables tab
- **Scope:** Only available to that specific service
- **Persistence:** Stored in Railway's encrypted vault
- **Format:** Key-value pairs (plaintext)

Example service variables:
```
PORT=3000
NODE_ENV=development
LOG_LEVEL=debug
REDIS_URL=redis://redis:6379
```

#### 2. **Environment-Level Variables** (Shared Across Services)
- **Location:** Railway Dashboard → Select Project → Select Environment → Environment Settings → Raw Editor
- **Scope:** Available to all services in the environment
- **Use case:** Shared database URLs, API endpoints, feature flags

Example environment variables:
```
DATABASE_URL=postgresql://user:pass@postgres:5432/immersio
MONGODB_URL=mongodb://mongodb:27017/immersio
REDIS_URL=redis://redis:6379
API_VERSION=v1
```

#### 3. **Project-Level Variables** (Across All Environments)
- **Location:** Railway Dashboard → Project Settings → Variables
- **Scope:** Available to all services in all environments of the project
- **Use case:** Global secrets, API keys that don't change per environment

### Where Secrets Are Kept

#### Railway Secrets Vault
- **Storage:** All secrets are encrypted at rest in Railway's secure vault
- **Access:** Environment variables marked as "secret" are masked in logs and UI
- **Retrieval:** Services access via standard environment variables at runtime
- **Rotation:** Manual rotation (no auto-rotation built-in)

#### Marking as Secret
- When adding a variable in Railway, check the "Secret" checkbox
- Secrets appear as `●●●●●●●●` in the dashboard UI
- Secrets are **not** printed in logs or build output
- Secrets are available to the service at runtime via environment variable

#### Sensitive Data to Store as Secrets
```
DATABASE_PASSWORD
JWT_SECRET
API_KEYS (third-party services)
ENCRYPTION_KEY
AWS_SECRET_ACCESS_KEY
GITHUB_TOKEN
SMTP_PASSWORD
STRIPE_SECRET_KEY
```

#### Local .env Files (Development Only)
- **Location:** Each repo root (e.g., `immersio-backend-nestjs/.env`)
- **DO NOT commit to git** — should be in `.gitignore`
- **Load via:** `dotenv` package or shell `source .env` before running locally
- **Railway does not use local .env** — only uses dashboard variables

### Service-Specific Configuration Examples

#### immersio-backend-nestjs (NestJS Backend)

**Required Variables:**
```
NODE_ENV=development|staging|production
PORT=3000
DATABASE_URL=postgresql://user:pass@postgres:5432/immersio_db
MONGODB_URL=mongodb://mongodb:27017/immersio
REDIS_URL=redis://redis:6379
JWT_SECRET=<your-secret-key> [MARK AS SECRET]
LOG_LEVEL=debug|info|warn|error
```

**Network Variables (Internal):**
```
POSTGRES_HOST=postgres
POSTGRES_PORT=5432
MONGODB_HOST=mongodb
MONGODB_PORT=27017
REDIS_HOST=redis
REDIS_PORT=6379
```

#### immersio-frontend-nextjs (Next.js Frontend)

**Required Variables:**
```
NODE_ENV=development|production
NEXT_PUBLIC_API_URL=https://api.example.com (public, exposed to browser)
NEXT_PUBLIC_APP_URL=https://app.example.com
NEXT_RUNTIME=nodejs
```

**Build-Time Variables:**
- Variables prefixed with `NEXT_PUBLIC_` are baked into the build
- Must be set before build, not at runtime
- Available to browser JavaScript

**Example Build-Time Variable:**
```
NEXT_PUBLIC_ANALYTICS_ID=google-analytics-id
```

#### adaptive-learning-django (Python/Django)

**Required Variables:**
```
DJANGO_SETTINGS_MODULE=config.settings.production
SECRET_KEY=<your-secret-key> [MARK AS SECRET]
DEBUG=False
ALLOWED_HOSTS=.example.com,.railway.app
DATABASE_URL=postgresql://user:pass@postgres:5432/adaptive_learning
REDIS_URL=redis://redis:6379
```

**Python-Specific:**
```
PYTHONUNBUFFERED=1 (ensures logs stream in real-time)
PYTHONDONTWRITEBYTECODE=1 (prevents .pyc files)
```

## Network & IP Address Configuration

### Internal Service Discovery

Services within the same Railway environment communicate via internal DNS:

#### Service-to-Service Communication
```
Protocol: HTTP/HTTPS over private network
Format: http://<service-name>:<port>
Example: http://immersio-backend-nestjs:3000
```

**How it works:**
1. Railway provides each service with a private hostname matching the service name
2. Services resolve this hostname to an internal IP within Railway's VPC
3. No public internet exposure required for inter-service communication
4. Zero-trust networking — all communication is encrypted

#### Example Service Dependency
Backend → Database:
```
// In immersio-backend-nestjs, connect to Postgres via:
DATABASE_URL=postgresql://user:password@postgres:5432/immersio_db
// "postgres" is the internal service name, not an IP
```

### External (Public) Networking

#### Public URLs
- **Generated by Railway:** Each service gets a unique public URL
- **Format:** `https://<service-name>-<random-id>.railway.app`
- **Location in Dashboard:** Service → Settings → Domains

Example public URLs:
```
https://immersio-backend-nestjs-prod-abc123.railway.app
https://immersio-frontend-nextjs-prod-xyz789.railway.app
```

#### Custom Domain Mapping
- **Location:** Service → Settings → Domains → Add Custom Domain
- **Requires:** DNS CNAME record pointing to Railway URL
- **Example:**
  ```
  api.immersio.com CNAME → immersio-backend-nestjs-prod-abc123.railway.app
  ```

#### Ports
- **HTTP:** Port 80 (automatically redirected to 443)
- **HTTPS:** Port 443 (automatic SSL/TLS via Let's Encrypt)
- **Custom Ports:** Must be explicitly exposed in service settings
- **Application Port:** Services listen on a local port (e.g., 3000), Railway proxies external traffic to it

### Networking Diagram

```
Public Internet
       ↓
Railway Reverse Proxy (443 HTTPS)
       ↓
Service Load Balancer
       ↓
Service Instance (e.g., port 3000)
       ↓
Internal Network
       ↓
Database / Redis / Other Services
```

## Build Configuration

### Build Process
- **Location:** Service → Settings → Build
- **Trigger:** Git push, manual redeploy, or `railway up`
- **Steps:** Clone → Install deps → Build → Deploy

### Build Settings

#### Build Command
- **For Node.js:** `npm install && npm run build` (or `yarn build`)
- **For Python:** `pip install -r requirements.txt`
- **For Docker:** Uses Dockerfile if present

**Location to set:**
- Service → Settings → Build → Build Command
- Or: Auto-detected from `package.json` (Node.js) or `requirements.txt` (Python)

#### Start Command
- **For Node.js:** `npm start` or `node dist/main.js`
- **For Python:** `gunicorn` or `uvicorn` command
- **For Next.js:** `next start`

**Example Node.js:**
```json
{
  "scripts": {
    "build": "tsc",
    "start": "node dist/main.js"
  }
}
```

**Example Python:**
```
gunicorn -w 4 -b 0.0.0.0:8000 myapp.wsgi
```

#### Dockerfile (Optional)
If a `Dockerfile` exists in the repo, Railway uses it instead of auto-detection:
```dockerfile
FROM node:18-alpine
WORKDIR /app
COPY package*.json ./
RUN npm ci --only=production
COPY . .
RUN npm run build
EXPOSE 3000
CMD ["npm", "start"]
```

**Advantages:**
- Full control over build steps
- Can pre-compile, minimize, or optimize
- Can use multi-stage builds to reduce image size

### Environment Variables During Build

#### Build-Time Variables
Some variables are needed during the build process, not just runtime:

**Next.js Example:**
```
NEXT_PUBLIC_API_URL=https://api.example.com
// Must be set before build (baked into static pages & JS bundles)
```

**NestJS Example:**
```
// Swagger docs generation might need API_URL
API_URL=https://api.example.com (only if needed for build)
```

**Setting Build-Time Variables:**
1. Add to Service → Settings → Variables
2. Railway automatically provides them during build phase
3. After build, variables are available at runtime too

#### Build Arguments (Docker)
If using Dockerfile, pass build args:
```dockerfile
ARG NODE_ENV=production
ENV NODE_ENV=${NODE_ENV}
RUN npm run build
```

## Storage & Volumes

### What Each Service Stores

#### Immersio Backend (NestJS)
- **Logs:** Standard output (captured by Railway, not persisted to disk)
- **Uploads:** Should use external storage (S3, GCS) not local disk
- **Temp files:** `/tmp` (ephemeral, cleared on restart)

#### Frontend Services
- **Logs:** Standard output
- **Build artifacts:** Included in Docker image
- **Cache:** Browser cache (client-side)

#### Databases
- **MongoDB:** Persistent volume (`mongodb-volume`)
- **Postgres:** Persistent volume (`postgres-volume`)
- **Redis:** Persistent volume (`redis-volume`)

### Persistent Volumes

**Location:** Service → Settings → Variables → Volumes

**Typical setup:**
```
Service: postgres
Mount Path: /var/lib/postgresql/data
Volume: postgres-volume
```

**How it works:**
- When a service scales down/restarts, data on volumes persists
- Multiple service instances share the same volume
- Volume size is configured in Railway dashboard

## Health Checks & Readiness

### Automatic Health Checks
- **Location:** Service → Settings → Health Check
- **Default:** Railway pings the service's root path (`/`)
- **Success Criteria:** HTTP 200 response

### Custom Health Check Endpoint
```bash
# Example for NestJS
GET /health
Response: { "status": "ok", "timestamp": "2026-02-27T..." }
```

**Configure in Railway:**
1. Service → Settings → Health Check
2. Set custom path: `/health`
3. Set timeout: 30 seconds
4. Set interval: 10 seconds

### Readiness vs Liveness
- **Readiness:** Service is ready to accept traffic (custom `/ready` endpoint)
- **Liveness:** Service is running without deadlock

**NestJS Example:**
```typescript
@Get('/health')
health() {
  return { status: 'ok' };
}

@Get('/ready')
ready() {
  return { ready: true, db: this.dbService.isConnected };
}
```

## Scaling & Resource Allocation

### CPU & Memory
- **Location:** Service → Settings → Resources
- **Default:** Shared resources (Railway manages)
- **Options:** 
  - Shared (default, cost-effective)
  - Dedicated CPU (guaranteed resources)

### Scaling Replicas
- **Location:** Service → Settings → Deployment
- **Min Instances:** Minimum running copies (usually 1)
- **Max Instances:** Maximum when scaled (usually 2-5)
- **Auto-scaling:** Based on CPU/memory load

### Sleeping Services
Services can be configured to "sleep" (scale to 0) when not needed:
- Saves cost
- First request takes longer to start (cold start ~5-30 seconds)
- Useful for development/feature environments

**Configure:**
- Service → Settings → Sleep
- Set sleep timeout (e.g., 15 minutes of inactivity)

## Common Configuration Patterns

### Development Environment
```
NODE_ENV=development
DEBUG=true
LOG_LEVEL=debug
CORS_ORIGIN=http://localhost:3000
```

### Staging Environment
```
NODE_ENV=staging
DEBUG=false
LOG_LEVEL=info
CORS_ORIGIN=https://staging.example.com
DATABASE_URL=postgresql://... (staging database)
```

### Production Environment
```
NODE_ENV=production
DEBUG=false
LOG_LEVEL=warn
CORS_ORIGIN=https://app.example.com
DATABASE_URL=postgresql://... (production database)
```

## Viewing & Editing Configuration

### Via Railway Dashboard
1. Log in to https://railway.app
2. Select Project → Environment → Service
3. **Variables tab:** Add/edit environment variables
4. **Settings tab:** Build, health checks, domains, resources
5. **Deployments tab:** View deployment history, rollback

### Via Railway CLI
```bash
# Link to service
railway project link --project immersio-production-railway --environment production-ra
railway service link immersio-backend-nestjs

# View environment variables
railway env

# Set a variable
railway env set NODE_ENV=production

# View config
railway service status
```

### Via Code/GitOps (Future)
- Railway supports Infrastructure as Code (coming)
- For now, use dashboard or CLI

## Troubleshooting Configuration Issues

### Service Won't Start
1. **Check logs:** `railway service logs <service-name> --follow`
2. **Common causes:**
   - Missing required environment variable
   - Database connection string incorrect
   - Port already in use
   - Build failed (check Deployment tab for errors)

### Service Crashing
1. **Review logs:** Look for exceptions, stack traces
2. **Check health check:** Service may be failing readiness probe
3. **Verify dependencies:** Is Redis/Postgres running?

### Network Issues
1. **Check internal DNS:** Service name should resolve to private IP
2. **Verify firewall rules:** Services in same environment should communicate
3. **Check public URL:** External traffic should use Railway-provided or custom domain

## Related Documentation
- [Development Environments](./dev-envs.md)
