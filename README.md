# Immersio OpenCode Agents

OpenCode agent definitions and shared documentation for Immersio development.

## Contents

- **agents/** — Agent definitions (feat-tech-lead, feat-staff-engineer, test-developer, etc.)
- **docs/** — Shared product specs, plans, architecture docs, and Railway deployment guides

## Quick Start

```bash
npm install
cp .env.example .env
# Edit .env with your API keys
```

## Running Agents

```bash
# Run a specific agent
npm run agent:staff-engineer
npm run agent:tech-lead
npm run agent:test-developer

# Interactive mode
npm run dev
```

## Workspace Context

Agents operate on target repos (immersio-backend-nestjs, immersio-frontend-nextjs, immersio-ai-service-django). When running locally, ensure the workspace includes those repos as siblings (e.g. open `immysrc/` as the workspace root).

## Railway Deployment

See [docs/railway/dev-envs/implementation-plan.md](docs/railway/dev-envs/implementation-plan.md) for the full implementation plan.
