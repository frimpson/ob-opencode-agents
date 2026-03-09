# Immersio Language Learning System - Repository Overview

This document provides an overview of all repositories in the Immersio language learning platform.

## Core Application Repositories

### 1. immersio-backend-nestjs
**Technology:** NestJS (Node.js), TypeScript, Prisma ORM, PostgreSQL  
**Purpose:** Main backend API server for the Immersio platform

**Key Features:**
- RESTful API endpoints for all platform functionality
- Database management with Prisma ORM
- Authentication and authorization
- Automated cron jobs for payments, metrics, and subscriptions
- Comprehensive test suite including e2e Playwright tests
- Payment processing integration
- Multi-tenant subdomain architecture

**Running the application:**
```bash
npm run start:dev  # Development mode
npm run start:prod # Production mode
```

---

### 2. immersio-frontend-nextjs
**Technology:** Next.js (React), TypeScript, pnpm  
**Purpose:** Main frontend application for subdomain users (language learners and instructors)

**Key Features:**
- Modern Next.js application with Turbopack
- Course library and lesson editor interfaces
- Interactive learning activities
- Multi-language support
- Mobile app support (iOS/Android via Capacitor)
- Storybook component documentation
- Strict build-time code quality enforcement

**Running the application:**
```bash
pnpm run dev        # Development mode
pnpm run build      # Production build
```

**Requirements:**
- Node.js >20
- pnpm package manager

---

### 3. immersio-root-frontend-reactjs
**Technology:** React.js, Vite, pnpm  
**Purpose:** Root domain registration and landing page frontend

**Key Features:**
- Subdomain registration interface
- Integration with Wordpress landing page
- Pay-As-You-Go (PAYG) plan selection
- reCAPTCHA integration for security

**Running the application:**
```bash
pnpm run dev
```

**Access:** `http://localhost:5173/register?plan=payg`

**Note:** The landing page is built with Wordpress, but the registration functionality is built with React.js

---

## AI & Machine Learning Services

### 4. immersio-ai-service-django
**Technology:** Django (Python 3.12.x)  
**Purpose:** AI-powered features and language processing services

**Key Features:**
- AI model integration for language learning
- Natural language processing endpoints
- Supports development, staging, and production environments
- Comprehensive test coverage

**Running the application:**
```bash
python manage.py runserver
```

**Testing:**
```bash
python manage.py test -v 2
python -m coverage run -m unittest  # Coverage testing
```

---

### 5. livekit-agents
**Technology:** Python 3.8+, LiveKit, OpenAI GPT-4o  
**Purpose:** Real-time AI-powered conversation agents for interactive language practice

**Key Features:**
- Real-time communication via LiveKit
- AI conversation agents using OpenAI models (GPT-4o)
- Modular architecture for easy extension
- Environment-based configuration
- Integration with Google APIs

**Running the application:**
```bash
python ./agents/immytalk.py dev
```

**Key Dependencies:**
- LiveKit server instance
- OpenAI API access
- Google API access

---

### 6. adaptive-learning-django
**Technology:** Django (Python)  
**Purpose:** Adaptive learning algorithms and personalized learning path generation

**Key Features:**
- Aggregate reports for learning progress
- User-specific performance reports
- Adaptive algorithm implementation

**Running the application:**
```bash
python manage.py runserver
```

**Test Endpoints:**
- `http://127.0.0.1:8000/aggregate-report/795`
- `http://127.0.0.1:8000/user-report/795/clu0z4e7j002um7nah3ubits2`

---

## Agent & Tooling

### 7. immersio-opencode-agents
**Technology:** Node.js, OpenCode AI  
**Purpose:** OpenCode agent definitions and shared documentation for Immersio development

**Key Features:**
- Agent definitions (feat-tech-lead, feat-staff-engineer, test-developer, etc.)
- Shared product specs, plans, and architecture docs in `docs/`
- Runs locally or on Railway for parallel feature development
- Reference: [implementation-plan.md](railway/dev-envs/implementation-plan.md) for setup

**Location:** Sibling to other Immersio repos (e.g. in `immysrc/immersio-opencode-agents`)

**Running agents:**
```bash
cd immersio-opencode-agents
npm install
npm run agent:staff-engineer  # or other agent scripts
```

---

## Configuration & Workflow Definitions

### 8. dify-workflows-dsl
**Technology:** YAML DSL  
**Purpose:** Collection of Dify workflow definitions for AI-powered applications

**Available Workflows:**
1. **Spoken Answer Evaluator** (`spoken-answer.yml`)
   - Evaluates student responses in target languages
   - Provides standardized ratings (1-4 scale)
   - Generates exemplar answers with translations
   - Returns structured JSON feedback
   
2. **Immy Talk** (`immy-talk.yml`)
   - [Workflow for conversation practice]

**Usage:**
- Import `.yml` files into Dify
- Configure model settings (default: GPT-4-mini)
- Adjust parameters as needed

---

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                    Root Domain (React)                       │
│              Subdomain Registration & Landing                │
└─────────────────────────────────────────────────────────────┘
                              │
                              ↓
┌─────────────────────────────────────────────────────────────┐
│                  Subdomain Frontend (Next.js)                │
│           Course Library, Lessons, Activities                │
└─────────────────────────────────────────────────────────────┘
                              │
                              ↓
┌─────────────────────────────────────────────────────────────┐
│                   Backend API (NestJS)                       │
│       Authentication, Data, Business Logic, Payments         │
└─────────────────────────────────────────────────────────────┘
                              │
                ┌─────────────┼─────────────┐
                ↓             ↓             ↓
    ┌──────────────┐ ┌──────────────┐ ┌──────────────┐
    │  AI Service  │ │   Adaptive   │ │   LiveKit    │
    │   (Django)   │ │   Learning   │ │   Agents     │
    │              │ │   (Django)   │ │   (Python)   │
    └──────────────┘ └──────────────┘ └──────────────┘
                              │
                              ↓
                    ┌──────────────────┐
                    │ Dify Workflows   │
                    │  (YAML DSL)      │
                    └──────────────────┘
```

---

## Development Setup Summary

### Prerequisites
- **Node.js:** >20 (for frontend and backend)
- **Python:** 3.8+ (for AI services and agents)
- **Package Managers:** 
  - pnpm (for Next.js and React apps)
  - npm/yarn (for NestJS backend)
  - pip (for Python services)
- **Databases:** PostgreSQL (for backend)
- **External Services:**
  - LiveKit server
  - OpenAI API
  - Google APIs

### Quick Start Order
1. Start PostgreSQL database
2. Start `immersio-backend-nestjs` (API server)
3. Start `immersio-frontend-nextjs` (main app)
4. Start `immersio-ai-service-django` (AI features)
5. Start `livekit-agents` (real-time conversation)
6. Optionally: `adaptive-learning-django` and `immersio-root-frontend-reactjs`

---

## Testing

- **Backend:** Jest tests and Playwright E2E tests (run from `immersio-backend-nestjs`)
- **Frontend:** Jest tests and Storybook component tests
- **AI Services:** Django unittest with coverage reports

---

## Additional Resources

- **Shared Docs:** `immersio-opencode-agents/docs/` — product specs, plans, architecture (this repo)
- **Work Logs:** `work-logs/` directory (at workspace root) contains development notes and fixes
- **Cursor Rules:** `.cursor/rules` contains AI-assisted development guidelines
- **Playwright Tests:** `immersio-backend-nestjs/ui-test/e2e-tests`
