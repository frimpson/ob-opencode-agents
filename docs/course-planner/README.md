# Course Planner — Cross-Repo Workflow Documentation

This folder documents each Course Planner workflow end-to-end across the three repositories:

| Repo | Docs Location | Purpose |
|------|---------------|---------|
| **Frontend** | `immersio-frontend-nextjs/docs/course-planner/` | UI flows, pages, components |
| **Backend** | [immersio-backend-nestjs/docs/course-planner](https://github.com/Immersio-io/immersio-backend-nestjs/blob/test/playwright/docs/course-planner) | NestJS API, webhooks, data storage |
| **AI Service** | `immersio-ai-service-django/docs/course-planner/` | Django AI endpoints, generation logic |

## Workflow Documents

| Workflow | Document |
|----------|----------|
| Course plan generation | [workflow-course-plan-generation.md](./workflow-course-plan-generation.md) |
| Lesson content generation | [workflow-lesson-content-generation.md](./workflow-lesson-content-generation.md) |
| Classroom test generation | [workflow-classroom-test-generation.md](./workflow-classroom-test-generation.md) |
| Dialog generation | [workflow-dialog-generation.md](./workflow-dialog-generation.md) |
| Embedding & document search | [workflow-embedding-and-document-search.md](./workflow-embedding-and-document-search.md) |
| Export course planner PDF/DOCX | [workflow-export-course-planner.md](./workflow-export-course-planner.md) |
| Export classroom test PDF/DOCX | [workflow-export-classroom-test.md](./workflow-export-classroom-test.md) |
| Generate course from plan | [workflow-generate-course-from-plan.md](./workflow-generate-course-from-plan.md) |

## Architecture Summary

```
Frontend (Next.js)
    ↓ HTTP
Backend (NestJS) — Prisma + MongoDB
    ↓ HTTP (Basic Auth)
AI Service (Django) — OpenAI / Anthropic / Gemini
    ↓ Webhook
Backend (webhook handler) — stores result
    ↓ Polling
Frontend — displays result
```
