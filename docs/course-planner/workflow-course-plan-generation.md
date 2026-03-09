# Workflow: Course Plan Generation

Generates a complete course plan (syllabus with sections and lessons) from user input and optional uploaded documents.

## References

- **Frontend:** [immersio-frontend-nextjs/docs/course-planner/course-planner-create.md](../../immersio-frontend-nextjs/docs/course-planner/course-planner-create.md)
- **Backend:** [immersio-backend-nestjs/docs/course-planner/WORKFLOWS_OVERVIEW.md](https://github.com/Immersio-io/immersio-backend-nestjs/blob/test/playwright/docs/course-planner/WORKFLOWS_OVERVIEW.md) (§1 AI Course Plan Generation)
- **AI Service:** [immersio-ai-service-django/docs/course-planner/course-planner-generate.md](../../immersio-ai-service-django/docs/course-planner/course-planner-generate.md)
- **Document processing:** [immersio-backend-nestjs/docs/course-planner/DOCUMENT_SUMMARIZATION_AND_VECTORIZATION.md](https://github.com/Immersio-io/immersio-backend-nestjs/blob/test/playwright/docs/course-planner/DOCUMENT_SUMMARIZATION_AND_VECTORIZATION.md)

---

## End-to-End Flow

```
1. User selects course type (Conversation, Pronunciation, Reading, Skills)
2. [If usage requires] User uploads PDF/DOCX; optionally selects primary document
3. User fills design form: title, learning goal, target profile, lesson count, prompt
4. User submits → Frontend POST /course-planner/ai/create (FormData)
5. Backend:
   - Validates input
   - Parses documents → extracts text (OCR for scanned PDFs)
   - Summarizes documents via AI (process-document) → structuredSummary
   - Chunks text, generates embeddings, stores in MongoDB (see embedding workflow)
   - Creates CourseAssistant record
   - Proxies to AI service POST course-planner/generate with webhook URL
   - Returns { uuid }
6. Frontend polls GET /course-planner/ai/polling/:uuid
7. AI Service (async):
   - Sends running status to webhook
   - Generates base plan (sections, lessons) from prompt + structuredSummary
   - Generates detailed plan (per-lesson jsonData) in parallel
   - Sends result to webhook
8. Backend webhook handler:
   - Parses AI response
   - Stores in Prisma (CoursePlanner, sections, lessons)
   - Stores detailed content in MongoDB
   - Updates CourseAssistant to COMPLETED
9. Next poll returns completed data → Frontend redirects to edit page
```

---

## Frontend Details

- **Page:** `course-planner/create/page.tsx`
- **Steps:** Course type → Upload (conditional) → Design
- **Form:** `CoursePlannerForm`, `CoursePlannerUploadStep`, `CoursePlannerWelcomeStep`
- **Polling:** `CoursePlannerGenerationStatus` — polls every interval until status is completed
- **API:** `generateCoursePlanner(FormData)`, `pollingCoursePlanner({ uuid })`

---

## Backend Details

- **Entry:** `POST /course-planner/ai/create`
- **Service:** `CoursePlannerAiService.requestAiToCreateCoursePlanner`
- **Document flow:** Parse → Summary (AI process-document) → Chunk → Embed → Store
- **Webhook:** `POST /course-planner/ai/webhook` (Basic Auth)
- **Polling:** `GET /course-planner/ai/polling/:uuid`

---

## AI Service Details

- **Endpoint:** `POST /course-planner/generate`
- **Request:** `assistant_data`, `course_data`, `ai_task_inputs` (lessonCount, prompt, structuredSummary, vocabularyLists)
- **Response:** 200 with empty body; result via webhook
- **Logic:** Base plan + parallel per-lesson enrichment; retries; validation via CoursePlannerValidator
