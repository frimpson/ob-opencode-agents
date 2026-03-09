# Workflow: Dialog Generation

Generates or updates dialog content via a conversational AI flow. Supports iterative, multi-turn edits.

## References

- **Frontend:** [immersio-frontend-nextjs/docs/course-planner/lesson-detail.md](../../immersio-frontend-nextjs/docs/course-planner/lesson-detail.md) (CoursePlannerOriginalDialogs)
- **Backend:** [immersio-backend-nestjs/docs/course-planner/WORKFLOWS_OVERVIEW.md](https://github.com/Immersio-io/immersio-backend-nestjs/blob/test/playwright/docs/course-planner/WORKFLOWS_OVERVIEW.md) (§6 Dialog Generation)
- **AI Service:** [immersio-ai-service-django/docs/course-planner/course-planner-generate-dialog.md](../../immersio-ai-service-django/docs/course-planner/course-planner-generate-dialog.md)

---

## End-to-End Flow

```
1. User is on lesson detail page, editing "Original dialogs" panel
2. User types instruction (e.g. "Make it more formal") or edits existing dialog
3. Frontend POST /course-planner/generate-dialog with:
   - updated_conversation: [ { role, content } ]
   - lesson, keyVocabulary, grammarFocus, userPrompt, etc.
4. Backend proxies to AI service POST course-planner/generate-dialog
5. AI Service (synchronous):
   - Uses Anthropic chat (not OpenAI)
   - Builds system prompt from lesson context
   - Calls aiChat.chat(updated_conversation, system_prompt)
   - Returns { data: <dialog result> }
6. Backend returns response to frontend
7. Frontend updates dialog display; user can continue editing (next turn)
8. User saves → PATCH /course-planner/lesson-content/:lessonId with originalDialogs
```

---

## Frontend Details

- **Component:** `CoursePlannerOriginalDialogs` — used in lesson detail collapse panel
- **Visibility:** `showsOriginalDialogsInCoursePlanner(usage)` — language courses only
- **API:** `generateDialogByAi` — POST with 240s timeout
- **Flow:** Chat-style; each user message + AI response appended to conversation; next request includes full history

---

## Backend Details

- **Entry:** `POST /course-planner/generate-dialog`
- **Service:** `CoursePlannerAiService.requestAiToGenerateDialog`
- **Proxy:** Synchronous pass-through to AI service; returns AI response directly

---

## AI Service Details

- **Endpoint:** `POST /course-planner/generate-dialog`
- **Request:** `course_data`, `ai_task_inputs.updated_conversation` (required, non-empty)
- **Response:** 200 with `{ data: <dialog result> }` (synchronous)
- **Provider:** Anthropic (AnthropicChatService)
- **Logic:** Multi-turn chat; system prompt from PromptUtilsCoursePlannerConversation; up to 2 retries
