# Course Planner with AI — End-to-end workflow

This document explains how the **Course Planner / Syllabus UI** sends AI generation requests, how those requests flow through the **NestJS backend** to the **Django AI server**, how the AI server handles **prompting + chat**, and how results are **persisted** and reflected back in the UI.

It covers three related workflows:

- **Course planner (syllabus) generation** (async: webhook + polling)
- **Lesson plan content generation** (async: webhook + polling)
- **Dialog update / “chat assistant” for dialogs** (sync request/response chat loop)

---

## Repos and where things live

- **Frontend**: `immersio-frontend-nextjs/`
- **Backend**: `immersio-backend-nestjs/`
- **AI server**: `immersio-ai-service-django/`

---

## Key concepts and storage model

The “course planner” feature stores data in two layers:

- **Course Planner structure (syllabus)** (sections + lessons + basic metadata)
  - Stored in **Postgres** (via Prisma) on the backend.
  - Returned to the UI by `GET /course-planner/:id`.
  - Updated by `PATCH /course-planner/:id`.

- **Lesson plan content (details/enrichment)** (original dialogs, vocab, grammar focus, practice activities, etc.)
  - Stored in **MongoDB** in the `CoursePlannerLessonContent` collection (cluster/key in backend code).
  - Returned to the UI by `GET /course-planner/lesson-content/:lessonId`.
  - Updated by `PATCH /course-planner/lesson-content/:lessonId`.

This split is why some UI edits update the syllabus immediately (sections/lessons metadata) while other edits update a lesson’s “content” document.

---

## Frontend entry points (UI)

### Course planner pages

- **Course planner view**: `immersio-frontend-nextjs/src/app/[locale]/(private)/(dashboard)/dashboard/learning-growth/course-planner/[id]/page.tsx`
  - Fetches the planner via `getCoursePlannerById()`.
  - Links to the edit experience.

- **Course planner edit (syllabus editor)**: `immersio-frontend-nextjs/src/app/[locale]/(private)/(dashboard)/dashboard/learning-growth/course-planner/edit/[id]/page.tsx`
  - Fetches the planner via `getCoursePlannerById()`.
  - Optimistically updates local React state for edits, then persists via:
    - `updateCoursePlanner()` → `PATCH /course-planner/:id`
  - This is the “update syllabus in the UI” path for **sections/lessons ordering/titles/meta**.

### Lesson plan page (detailed lesson content)

- **Lesson plan detail**: `immersio-frontend-nextjs/src/app/[locale]/(private)/(dashboard)/dashboard/learning-growth/course-planner/lesson/[id]/page.tsx`
  - Fetches the lesson content via `getLessonPlannerDetails()` → `GET /course-planner/lesson-content/:lessonId`
  - Generates lesson content via `generateLessonPlannerContent()` → `POST /course-planner/ai/lesson-content/create`
  - Polls generation via `pollingLessonPlannerContent()` → `GET /course-planner/ai/polling/lesson-content/:uuid`
  - Saves changes via `updateLessonContent()` → `PATCH /course-planner/lesson-content/:lessonId`

### Dialog “chat assistant” UI

The dialog assistant is a popup chat used while editing a dialog textarea:

- Component: `immersio-frontend-nextjs/src/components/molecules/ChatbotAssistant/index.tsx`
- Used by: `immersio-frontend-nextjs/src/components/molecules/Inputs/TextAreaEditable.tsx`
- Usually wired into “Original dialogs” editing:
  - `immersio-frontend-nextjs/src/components/organisms/CoursePlanner/CoursePlannerOriginalDialogs.tsx`

Important UX behavior:

- The assistant **does not automatically overwrite** the dialog text.
- It returns an updated conversation; the user clicks **Apply** to apply a specific assistant message’s `dialogContent` into the textarea.
- Applying triggers the parent `onSave`, which ultimately persists via `PATCH /course-planner/lesson-content/:lessonId` (Mongo upsert) from the lesson plan page.

---

## API endpoints (Backend: NestJS)

The course planner controller is:

- `immersio-backend-nestjs/src/modules/course-planner/controllers/course-planner.controller.ts`

Relevant endpoints:

### Course planner generation (async)

- `POST /course-planner/ai/create`
  - Uploads optional files (PDF/DOCX), triggers AI server work, then returns `{ uuid }`.
  - AI server responds later via webhook.

- `POST /course-planner/ai/webhook` (Basic auth)
  - Called by the AI server when generation is complete.

- `GET /course-planner/ai/polling/:uuid`
  - Frontend polls for completion and for the generated planner id/status.

### Lesson plan content generation (async)

- `POST /course-planner/ai/lesson-content/create` → returns `{ uuid }`
- `POST /course-planner/ai/webhook` (same webhook endpoint; type determines handling)
- `GET /course-planner/ai/polling/lesson-content/:uuid`
- `GET /course-planner/lesson-content/:lessonId`
- `PATCH /course-planner/lesson-content/:lessonId`

### Dialog assistant (sync)

- `POST /course-planner/generate-dialog`
  - Calls the AI server and **waits for the response**, returning the AI result directly to the frontend.

Implementation details:

- Controller method `generateDialog()` calls:
  - `CoursePlannerAiService.requestAiToGenerateDialog()`
  - That builds an `AiServiceDto` and calls:
    - `ProxyService.proxyServiceAIWithWaitHaveResponse(method, dto, AI_JOB_URL.COURSE_PLANNER_GENERATE_DIALOG)`
  - Target AI server route: `course-planner/generate-dialog`

---

## Backend → AI server transport (NestJS ProxyService)

The backend acts as the trusted caller to the AI server:

- File: `immersio-backend-nestjs/src/modules/proxy/proxy.service.ts`

Key behaviors:

- **Basic auth**: the backend includes a Basic auth header computed from config.
- **DTO casing**: requests are converted to snake_case using:
  - `aiServiceDtoToSnakeCase()` in `immersio-backend-nestjs/src/helpers/dto-utils.ts`
  - This is why Django expects `course_data`, `assistant_data`, `ai_task_inputs`, etc.

Two important calling styles:

- **Async “fire-and-forget”** (`proxyServiceAI` / `callAndForgetAiServer`)
  - Used when the AI server will call back later via webhook.

- **Sync “wait for response”** (`proxyServiceAIWithWaitHaveResponse`)
  - Used for the dialog assistant (`/course-planner/generate-dialog`), so the UI can stay in a chat loop.

---

## AI server routes (Django)

Routing lives at:

- `immersio-ai-service-django/apps/ai/api/urls.py`

Course planner-related endpoints include:

- `course-planner/generate` (planner generation)
- `course-planner/lesson-content/generate` (lesson content generation)
- `course-planner/generate-dialog` (**dialog assistant chat**)

The dialog assistant view is:

- `immersio-ai-service-django/apps/ai/api/views/course_planner_api_views.py`
  - `generate_course_planner_dialogs()`

Request parsing uses:

- `immersio-ai-service-django/apps/ai/api/serializers/requests_serializer.py`
  - `RequestSerializer` builds a `RequestDataDto` from `course_data`, `assistant_data`, `ai_task_inputs`, etc.

---

## How the AI server builds prompts and runs chat (Dialog assistant)

The dialog assistant flow is implemented in:

- `immersio-ai-service-django/apps/ai/services/course_planner_service.py`
  - `CoursePlannerServices.generate_course_planner_dialogs()`

### 1) Build the system prompt

The system prompt is constructed by:

- `immersio-ai-service-django/apps/ai/prompts/prompt_utils_course_planner_conversation.py`
  - `build_system_prompt_update_course_planner_dialogs(...)`

It uses:

- Course metadata: target language, CEFR level, target profile, learning goal
- Lesson context: title, context, dialog type
- The current dialog content (the “baseline” text being edited)
- Lesson constraints: key vocabulary and grammar focus
- The user prompt (what the instructor asked the assistant to do)

It instructs the model to return a strict JSON shape (referred to in prompt as `dialogJsonFormat`) with:

- `context`
- `dialogType`
- `dialogContent` (updated text, or empty string if no update requested)
- `answer` (if the user asked a question; otherwise empty string)

### 2) Run stateless chat with conversation history

The actual chat call uses:

- `immersio-ai-service-django/apps/ai/api/ai_services/anthropic_chat_services.py`
  - `AnthropicChatService.chat(conversation_history, system_prompt)`

Important runtime behaviors:

- If the client’s `updated_conversation` has no `system` message, the service injects the computed system prompt.
- It **manages the context window** by trimming old turns while trying to preserve recent context (and a single system message).
- It normalizes assistant content to JSON-like text and then parses/cleans it.
- It appends the assistant message (as a structured object) back into `updated_conversation`.

### 3) Return the response contract

The AI server returns a `ChatResponseDto` (serialized to dict):

- File: `immersio-ai-service-django/apps/ai/api/dtos/chat_response_dto.py`
- Contains:
  - `response` (the model’s parsed JSON object)
  - `updated_conversation` (the full chat history including the new assistant turn)
  - `system_prompt`, `model_used`, `estimated_tokens` (plus token details)

This is wrapped by the view as `{ "data": <ChatResponseDto> }`.

On the backend, `proxyServiceAIWithWaitHaveResponse()` returns the Django JSON, and the course planner AI service returns `response.data` so the frontend receives the inner object directly.

---

## Sync dialog assistant workflow (UI → BE → AI → UI → persist)

### Sequence diagram

```mermaid
sequenceDiagram
  participant UI as Frontend (Next.js)
  participant BE as Backend (NestJS)
  participant AI as AI Server (Django)
  participant LLM as LLM Provider (Anthropic)

  UI->>BE: POST /course-planner/generate-dialog\n{ coursePlannerId, lessonId, userPrompt, dialogContent,\n  updated_conversation, keyVocabulary, grammarFocus }
  BE->>AI: POST /course-planner/generate-dialog\nAiServiceDto (snake_case) + BasicAuth
  AI->>AI: Build system prompt\n(build_system_prompt_update_course_planner_dialogs)
  AI->>LLM: chat(updated_conversation + system)\n(AnthropicChatService.chat)
  LLM-->>AI: JSON dialogJsonFormat
  AI-->>BE: { data: { response, updated_conversation, ... } }
  BE-->>UI: { response, updated_conversation, ... }

  Note over UI: UI shows assistant message.\nUser clicks Apply.
  UI->>BE: PATCH /course-planner/lesson-content/:lessonId\n{ originalDialogs: [...updated dialog text...] }
  BE->>BE: Upsert Mongo CoursePlannerLessonContent (lessonId)
  BE-->>UI: Updated lesson content
  UI->>UI: Refetch / re-render with saved content
```

### How the frontend actually applies and saves

- The assistant response is shown in `ChatbotAssistant`.
- “Apply” uses the assistant message’s `dialogContent` string and updates the textarea value.
- That triggers the parent “save” handler, which (in the lesson plan page) calls:
  - `updateLessonContent()` → `PATCH /course-planner/lesson-content/:lessonId`
- On success, the UI refetches and re-renders with the persisted content.

---

## Async generation workflows (high-level)

### A) Generate a course planner (syllabus)

Frontend:

- Calls `generateCoursePlanner(formData)`:
  - `immersio-frontend-nextjs/src/services/course-planner.api.ts`
  - `POST /course-planner/ai/create`
- Receives `{ uuid }`
- Polls:
  - `GET /course-planner/ai/polling/:uuid`
- When complete, the UI fetches:
  - `GET /course-planner/:id`

Backend:

- Receives `POST /course-planner/ai/create`
- Builds an AI job request and calls AI server asynchronously via the proxy layer.
- Later receives AI results via:
  - `POST /course-planner/ai/webhook` (BasicAuth)
- Persists results and updates polling status.

AI server:

- Generates the planner, then posts back to the backend webhook URL (`/course-planner/ai/webhook`).

### B) Generate lesson plan content (per lesson)

Frontend (lesson plan page):

- Calls `POST /course-planner/ai/lesson-content/create` with `{ uuid, coursePlannerLessonId }`
- Polls `GET /course-planner/ai/polling/lesson-content/:uuid`
- Fetches and displays the final lesson content via:
  - `GET /course-planner/lesson-content/:lessonId`

Backend:

- Kicks off an AI job
- Receives webhook results and stores lesson content in Mongo via upsert
- Polling endpoint reports status until completed

---

## “Updating the syllabus in the UI”: what gets updated where

### Updates that change the syllabus structure (sections/lessons)

UI: course planner edit page (`.../course-planner/edit/[id]`)

- Updates local `coursePlannerData.sections` state
- Persists via `updateCoursePlanner()`:
  - `PATCH /course-planner/:id`

This updates:

- Course planner title / overview fields
- Sections list (add/remove, reorder, rename)
- Lessons list (add/remove, reorder, rename)
- Lesson “skeleton fields” stored on the lesson row (e.g., `dialogType`, `context`, `dialogContent` if used in that editor)

### Updates that change lesson plan content (dialogs, vocab, grammar, etc.)

UI: lesson plan page (`.../course-planner/lesson/[lessonId]`)

- Persists via `updateLessonContent()`:
  - `PATCH /course-planner/lesson-content/:lessonId`

This upserts a Mongo document keyed by `lessonId`, updating only provided fields.

---

## Reference: frontend service functions

File: `immersio-frontend-nextjs/src/services/course-planner.api.ts`

Common calls in these workflows:

- `generateCoursePlanner()` → `POST /course-planner/ai/create`
- `pollingCoursePlanner()` → `GET /course-planner/ai/polling/:uuid`
- `getCoursePlannerById()` → `GET /course-planner/:id`
- `updateCoursePlanner()` → `PATCH /course-planner/:id`
- `generateLessonPlannerContent()` → `POST /course-planner/ai/lesson-content/create`
- `pollingLessonPlannerContent()` → `GET /course-planner/ai/polling/lesson-content/:uuid`
- `getLessonPlannerDetails()` → `GET /course-planner/lesson-content/:lessonId`
- `updateLessonContent()` → `PATCH /course-planner/lesson-content/:lessonId`
- `generateDialogByAi()` → `POST /course-planner/generate-dialog` (timeout 240s)

