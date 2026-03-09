# Workflow: Lesson Content Generation

Generates detailed lesson content (objectives, vocabulary, dialogs, grammar, activities) for a single lesson.

## References

- **Frontend:** [immersio-frontend-nextjs/docs/course-planner/lesson-detail.md](../../immersio-frontend-nextjs/docs/course-planner/lesson-detail.md)
- **Backend:** [immersio-backend-nestjs/docs/course-planner/WORKFLOWS_OVERVIEW.md](https://github.com/Immersio-io/immersio-backend-nestjs/blob/test/playwright/docs/course-planner/WORKFLOWS_OVERVIEW.md) (§2 AI Lesson Content Generation)
- **AI Service:** [immersio-ai-service-django/docs/course-planner/course-planner-lesson-content-generate.md](../../immersio-ai-service-django/docs/course-planner/course-planner-lesson-content-generate.md)

---

## End-to-End Flow

```
1. User opens lesson from edit page → /course-planner/lesson/:lessonId
2. User clicks "Generate" or "Regenerate" (modal if content exists)
3. Frontend POST /course-planner/ai/lesson-content/create { uuid, coursePlannerLessonId }
4. Backend:
   - Validates lesson exists
   - Fetches lesson context from Prisma/MongoDB
   - Proxies to AI service POST course-planner/lesson-content/generate with webhook URL
   - Returns { uuid }
5. Frontend polls GET /course-planner/ai/polling/lesson-content/:uuid
6. AI Service (async):
   - Sends running status to webhook
   - Generates dialog examples (CoursePlannerDialogServices)
   - Generates full lesson content using dialog examples
   - Sends result to webhook
7. Backend webhook handler:
   - Parses lesson content
   - Stores in MongoDB (course_planner_lesson_content)
   - Updates CourseAssistant
8. Next poll returns completed → Frontend refetches lesson detail
9. User edits objectives, vocabulary, dialogs, etc. via PATCH /course-planner/lesson-content/:lessonId
```

---

## Frontend Details

- **Page:** `course-planner/lesson/[id]/page.tsx`
- **Actions:** Generate (first time), Regenerate (with confirmation modal)
- **Polling:** Every 10s while `isGenerating`; refetch on completion
- **Editable panels:** Lesson objectives, setting, key vocabulary, essential phrases, practice activities, grammar focus, language tips, original dialogs
- **API:** `generateLessonPlannerContent`, `pollingLessonPlannerContent`, `updateLessonContent`

---

## Backend Details

- **Entry:** `POST /course-planner/ai/lesson-content/create`
- **Service:** `CoursePlannerAiService.requestAiToCreateCoursePlannerLessonContent`
- **Webhook:** Handles `COURSE_PLANNER_LESSON_CONTENT_GENERATED`
- **Retrieve:** `GET /course-planner/lesson-content/:id`
- **Update:** `PATCH /course-planner/lesson-content/:id`

---

## AI Service Details

- **Endpoint:** `POST /course-planner/lesson-content/generate`
- **Request:** `assistant_data`, `course_data`, `ai_task_inputs` (lesson, lessonId, coursePlannerId, coursePlannerLessonId, keyVocabulary)
- **Response:** 200 with empty body; result via webhook
- **Logic:** Dialog examples first (CoursePlannerDialogServices), then lesson content; up to 4 retries; validation via CoursePlannerValidator
