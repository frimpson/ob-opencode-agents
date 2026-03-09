# Course Validation Workflow (including `forced`)

This document explains the runtime workflow behind the NestJS endpoints in `CourseValidationController`, with a focus on:

- `GET /course-validation/forced/:id` (`validateForced`)
- How it differs from `GET /course-validation/:id` (`validate`)
- Where the frontend triggers these calls (UI entry points)
- What happens after an invalid result (AI review queue)

---

## Endpoint summary

All routes are behind `JwtAuthGuard` + `RolesGuard` and require one of:
`INSTRUCTOR`, `ACCOUNT_ADMIN`, `TUTOR`, `SUBDOMAIN_ADMIN`.

| Endpoint | Controller method | Purpose | Notes |
|---|---|---|---|
| `GET /course-validation/:id` | `validate()` | Regular validation for the course builder status bar | Can return `null` when AI is timed out and there was no recent manual activity |
| `GET /course-validation/forced/:id` | `validateForced()` | Always validate and, if invalid, enqueue AI review/repair monitoring | Does **not** do the `null` suppression; may trigger AI review attempts |
| `GET /course-validation/course-level/:id` | `validateCourseLevel()` | Validate without the “recent manual activity” suppression | Similar to `validate()` but always returns a validation object |
| `GET /course-validation/activity-validation/:id` | `validateActivity()` | Boolean “activity is structurally valid” check | Used by AI activity generation polling (see `ai-drill-generation-spec.md`) |

---

## Backend flow: `GET /course-validation/forced/:id`

### 1) Controller entry (`validateForced`)

**File:** `immersio-backend-nestjs/src/modules/courses/controllers/course-validation.controller.ts`

- Calls `courseValidationService.validateCourse(courseId)`
- If the returned `CourseValidation.isValid === false`, it enqueues an AI review monitoring job via `AiReviewQueueService.enqueue(...)`
- Returns the `CourseValidation` object to the client immediately (the AI review work is async/out-of-band)

**Important behavior difference vs non-forced:** the forced endpoint is allowed to enqueue follow-up AI review work when invalid.

---

### 2) Course validation orchestration (`CourseValidationService.validateCourse`)

**File:** `immersio-backend-nestjs/src/modules/courses/services/course-validation.service.ts`

`validateCourse(courseId)` is the main orchestration point. At a high level:

1. Loads the course and all unpublished content (`coursesV2Service.getUnpublishedCourseWithAllContent`)
2. Ensures the course’s owner is active; if not, reassigns the course to an admin (`validateCourseOwnership`)
3. Delegates validation to the correct validator based on course usage:
   - placement → `PlacementTestValidator`
   - evaluation → `EvaluationValidator`
   - pronunciation → `PronounciationCourseValidator`
   - otherwise → `StandardCourseValidator`
4. Persists the results back onto the course:
   - `course.isValid = validationData.isValid`
   - `course.warnings = validationData` (entire object is stored)
5. Attaches AI monitoring info into the response (`knownUpdates`) from `AiUpdateMonitoringQueueService`

This means **validation is not just computed and returned**; it is also **written back** to the course record.

---

### 3) If invalid: enqueue AI review monitoring (`AiReviewQueueService`)

**File:** `immersio-backend-nestjs/src/modules/queues/services/ai-review-queue.service.ts`

When `validateForced()` sees `isValid === false`, it enqueues a job containing:

- `courseId`
- `proxyData` (user + subdomain context)
- `attempts`, `enqueuedAt`

On enqueue, it also bumps the course assistant version and upserts an assistant state labeled `'enqueued'`.

#### Monitoring loop

`AiReviewQueueService` periodically checks whether the course assistant has timed out. When it is timed out, it triggers an AI review attempt:

- max attempts: **5**
- cadence: checks every **45 seconds** (`@Interval(45000)`)
- triggers: `aiReviewService.reviewAiContent(...)`

This is intentionally **decoupled** from the request/response of `/course-validation/forced/:id`.

---

### 4) AI review work (`AiReviewService.reviewAiContent`)

**File:** `immersio-backend-nestjs/src/modules/ai-job/services/ai-review.service.ts`

The review workflow uses *media validation for retry* as its starting point:

1. Fetches course + language context
2. Calls `mediaValidationService.validateMediaForRetry(courseId)` to find issues (missing audio/images, duplicate flashcards, ordering problems)
3. Processes the validation result and triggers repair actions:
   - missing media generation requests
   - duplicate flashcard removal
   - lesson ordering checks and repairs

For the deeper “AI timeout review” behavior and its relationship to course assistants, also see:
[ai-media-timeout-review-workflow.md](./ai-media-timeout-review-workflow.md).

---

## Backend flow: `GET /course-validation/:id` (non-forced)

### Controller gating: why it can return `null`

**File:** `immersio-backend-nestjs/src/modules/courses/controllers/course-validation.controller.ts`

`validate()` checks:

1. `timedOut = aiJobService.timedOut(courseId)`
2. If not timed out, it calls `mediaValidationService.syncWithCourseAssistant(courseId)`
3. It also checks “recent manual activity”:
   - `courseAssistantsService.recentManualActivity(userId, subdomainId)`
4. If **no recent manual activity** *and* AI is **timed out**, it returns `null` instead of a validation payload.

#### What “timed out” and “recent manual activity” mean

- `AiJobService.timedOut(courseId)` delegates to `courseAssistantsService.timeOutByCourseId(courseId)`
  - **File:** `immersio-backend-nestjs/src/modules/ai-job/services/ai-job.service.ts`
- `recentManualActivity(userId, subdomainId)` checks a `manualUpdate` record and requires the timestamp to be within **3 minutes** (180,000 ms)
  - **File:** `immersio-backend-nestjs/src/modules/courses/services/course-assistants.service.ts`

**Practical implication:** for the non-forced endpoint, the UI must tolerate `null` as “no validation payload right now.”

---

## Frontend: where the UI calls validation

### Course builder status bar (forced on mount + poll thereafter)

**File:** `immersio-frontend-nextjs/src/components/molecules/FloatingCourseStatusBar/index.tsx`

This component does two things:

1. **On mount:** calls the forced endpoint once to ensure a full validation result is available immediately:
   - `getCourseValidationDataForced(courseId)` → `GET /course-validation/forced/:id`
2. **Then polls:** the non-forced endpoint every 10 seconds:
   - `getCourseValidationData(courseId)` → `GET /course-validation/:id`

The API functions are in:
`immersio-frontend-nextjs/src/services/courses.api.ts`

---

### Course View / initial validation call (course-level endpoint)

**File:** `immersio-frontend-nextjs/src/app/[locale]/(private)/(dashboard)/dashboard/learning-growth/course-library/course-view/page.tsx`

This page uses:

- `getInitialCourseValidationData(courseId)` → `GET /course-validation/course-level/:id`

This is similar to the regular validation call, but it does **not** contain the `return null` suppression used by `GET /course-validation/:id`.

---

## Relationship to AI activity generation polling

The endpoint `GET /course-validation/activity-validation/:id` is a separate workflow used for **AI drill generation completion** polling (boolean ready/not-ready). It is documented in:

- [ai-drill-generation-spec.md](./ai-drill-generation-spec.md)

That endpoint:

- loads the activity by id
- returns `false` if there are no items, or any item fails `preValidateActivityItem(...)`
- returns `true` once all items exist and pass pre-validation

---

## Mermaid: high-level sequence

```mermaid
sequenceDiagram
  autonumber
  participant UI as Frontend UI
  participant API as NestJS API
  participant CVS as CourseValidationService
  participant Q as AiReviewQueueService
  participant AR as AiReviewService

  UI->>API: GET /course-validation/forced/:courseId
  API->>CVS: validateCourse(courseId)
  CVS-->>API: CourseValidation { isValid, warnings, knownUpdates, ... }
  alt isValid == false
    API->>Q: enqueue(courseId, proxyData, attempts=0)
    Note over Q: Stores job in jobMap and bumps assistant version
  end
  API-->>UI: CourseValidation payload

  Note over Q,AR: Async / interval-driven monitoring
  Q->>Q: handleAiReviewMonitoring (every 45s)
  Q->>AR: reviewAiContent(proxyData, courseId, userId) (when timed out)
```

---

## Version history

| Version | Date | Notes |
|---|---|---|
| 1.0 | 2026-02-24 | Initial doc capturing forced vs non-forced validation and UI entry points |

