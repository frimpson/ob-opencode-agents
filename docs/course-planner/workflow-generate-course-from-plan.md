# Workflow: Generate Course from Plan

Converts a finalized course plan into an actual publishable course in the studio.

## References

- **Frontend:** [immersio-frontend-nextjs/docs/course-planner/course-planner-edit.md](../../immersio-frontend-nextjs/docs/course-planner/course-planner-edit.md), [overview.md](../../immersio-frontend-nextjs/docs/course-planner/overview.md)
- **Backend:** [immersio-backend-nestjs/docs/course-planner/WORKFLOWS_OVERVIEW.md](https://github.com/Immersio-io/immersio-backend-nestjs/blob/test/playwright/docs/course-planner/WORKFLOWS_OVERVIEW.md) (§4 Course Generation from Plan)

---

## End-to-End Flow

```
1. User is on course planner edit page
2. User clicks "Generate course" → ModalPlanGenerateCourse opens
3. User confirms → Frontend POST /course-planner/course/create { coursePlannerId }
4. Backend (CoursePlannerService.generateCourseFromCoursePlanner):
   - Fetches course plan with all sections/lessons
   - Creates Course in Prisma (title, description, language, level, usage)
   - Creates Sections from plan sections
   - Creates Lessons from plan lessons
   - Fetches lesson content from MongoDB
   - Transforms lesson content to studio format:
     - Converts activities to DrillType-based structure
     - Maps vocabulary and metadata
   - Queues AiCoursePlannerToStudioQueue:
     - Generate audio for activities
     - Generate embeddings
     - Create course snapshots
   - Returns generated course object
5. Frontend: refetch; user sees "Go to course" link
6. Course planner becomes read-only (isReadOnly) when linked to course
```

---

## Frontend Details

- **Component:** `ModalPlanGenerateCourse`
- **Trigger:** Button on edit page (disabled if courseId exists or isReadOnly)
- **API:** `createCourseFromPlanner`
- **Post-success:** Refetch course planner; badge/link to course library

---

## Backend Details

- **Entry:** `POST /course-planner/course/create`
- **Service:** `CoursePlannerService.generateCourseFromCoursePlanner`
- **Queue:** AiCoursePlannerToStudioQueue — post-generation processing
- **No AI service call** for the core conversion; AI is used in queued jobs (audio, embeddings)
