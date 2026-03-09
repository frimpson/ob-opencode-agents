# Agent Service via Jenkins (Railway)

The agent service deploys to **Railway** (immersio-feature-development), not k8s.

## Flow

Push to GitHub → Railway auto-deploys (if connected). Jenkins job optionally runs `scripts/trigger-deploy.sh` for explicit redeploy when `RAILWAY_API_TOKEN` and `RAILWAY_PROJECT_ID` are set in Jenkins credentials.

## Jenkins Setup

1. **Jenkins job** — Create pipeline (or multibranch) for `immersio-opencode-agents` that triggers on push.
2. **Optional credentials** — Add `RAILWAY_API_TOKEN` and `RAILWAY_PROJECT_ID` to Jenkins for explicit redeploy.
3. **GitHub webhook** — Add webhook for `Immersio-io/immersio-opencode-agents` → `https://jk.devtools.immersioapp.com/github-webhook/`

## Railway

See [docs/railway/agent-service-setup.md](railway/agent-service-setup.md) for Railway deployment details.
