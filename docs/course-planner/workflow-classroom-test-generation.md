# Workflow: Classroom Test Generation

Generates assessment activities (multiple choice, reading comprehension, listening, etc.) for a lesson.

## References

- **Frontend:** [immersio-frontend-nextjs/docs/course-planner/lesson-test-create.md](../../immersio-frontend-nextjs/docs/course-planner/lesson-test-create.md), [lesson-test-list.md](../../immersio-frontend-nextjs/docs/course-planner/lesson-test-list.md)
- **Backend:** [immersio-backend-nestjs/docs/course-planner/WORKFLOWS_OVERVIEW.md](https://github.com/Immersio-io/immersio-backend-nestjs/blob/test/playwright/docs/course-planner/WORKFLOWS_OVERVIEW.md) (§3 Classroom Test Generation)
- **AI Service:** [immersio-ai-service-django/docs/course-planner/course-planner-lesson-test-generate.md](../../immersio-ai-service-django/docs/course-planner/course-planner-lesson-test-generate.md)

---

## End-to-End Flow

```
1. User opens lesson from edit page → /course-planner/lesson-test/:lessonId
2. User clicks "Create classroom test" → /course-planner/lesson-test/:lessonId/create
3. User selects activity types and counts (filtered by usage: conversation vs skills)
4. User submits → Frontend POST /course-planner/ai/lesson-test/create
5. Backend:
   - Creates CoursePlannerClassroomTest record
   - Fetches lesson context
   - Proxies to AI service POST course-planner/lesson-test/generate with webhook URL
   - Returns { uuid }
6. Frontend shows ClassroomTestGenerationStatus, polls GET /course-planner/ai/polling/lesson-test/:uuid
7. AI Service (async):
   - Sends running status to webhook
   - For each activity in classroomTestActivities: spawns thread
   - Each thread: generates activity, validates, sends to webhook
   - Webhook URL: course-planner/ai/classroom-test/webhook
8. Backend webhook handler (per activity):
   - Receives activity result
   - Stores in MongoDB (course_planner_classroom_test_activity)
   - Updates CourseAssistant
9. Next poll returns completed → Frontend redirects to lesson test list
10. User can edit activities at /course-planner/lesson-test/:lessonId/edit/:testId
```

---

## Frontend Details

- **Create page:** `lesson-test/[id]/create/page.tsx` — form with InputNumber per activity type
- **List page:** `lesson-test/[id]/page.tsx` — table of tests, create/edit/download/delete
- **Edit page:** `lesson-test/[id]/edit/[testId]/page.tsx` — drag-and-drop activities, type-specific editors
- **API:** `generateCoursePlannerClassroomTest`, `pollingClassroomTest` (via ClassroomTestGenerationStatus)
- **Activity types:** Vocabulary MC, Reading, Listening, Grammar MC, Written Short Answer, Matching, Fill in the Blanks (skills)

---

## Backend Details

- **Entry:** `POST /course-planner/ai/lesson-test/create`
- **Service:** `CoursePlannerAiService.createLessonTest`
- **Webhook:** `POST /course-planner/ai/classroom-test/webhook` (per activity)
- **Retrieve:** `GET /course-planner/classroom-tests?coursePlannerLessonId=:id`, `GET /course-planner/classroom-test/:id`
- **Update:** `PATCH /course-planner/classroom-test/:id`, `PATCH /course-planner/classroom-test/:testId/activity/:activityId`

---

## AI Service Details

- **Endpoint:** `POST /course-planner/lesson-test/generate`
- **Request:** `assistant_data`, `course_data`, `ai_task_inputs` (lesson, classroomTestActivities, type)
- **Response:** 200 with empty body; each activity sent separately to webhook
- **Logic:** One thread per activity; uses CoursePlannerDialogServices if lesson has no dialogs; prompts via PromptUtilsCoursePlannerTests; validation via ClassroomTestActivityValidator
