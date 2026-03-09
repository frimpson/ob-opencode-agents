# Sprint Plan: Lesson QA Feature

## Sprint Goal (Phase 1)
Deliver a functional MVP (Phase 1) with robust, maintainable architecture for lesson content traversal.

## Deliverables
- **Core Refactor:** New `LessonContentTraversalService` shared between Translation and QA.
- **Backend:** New API endpoint (`POST /lesson-content/:lessonId/lesson-qa`) leveraging the traversal service.
- **AI Service:** New service logic using the normalized lesson view.
- **Frontend:** "Lesson QA" button and modal.

---

## Phase 1: Task Breakdown (Immediate Sprint)

### 1. Core Architecture (Shared Service)
-   **[BE-1] Design Traversal Schema:** Define `DrillType` mapping configuration.
-   **[BE-2] Implement `LessonContentTraversalService`:**
    -   `extractContent(lesson)`: Implement deep traversal logic.
    -   `applyContent(lesson, updates)`: Implement deep update logic.
    -   Unit tests covering all Drill Types.
-   **[BE-3] Refactor `CourseTranslationService`:**
    -   Update to use `LessonContentTraversalService`.
    -   Regression test existing translation functionality.

### 2. Backend (NestJS)
-   **[BE-4] Create `LessonQualityAssuranceService`:**
    -   Inject `LessonContentTraversalService`.
    -   Implement `runLessonQA(lessonId)`.
    -   Build `lessonQaInputV1` payload using extracted nodes.
-   **[BE-5] Create Controller Endpoint:**
    -   `POST /lesson-content/:lessonId/lesson-qa`.
    -   Wire up permissions and guards.

### 3. AI Service (Django)
-   **[AI-1] Implement AI View & Service:**
    -   Handle `lesson-content/lesson-qa` request.
    -   Prompt engineering for "Pedagogical Expert" using normalized node input.
    -   Format output with Markdown + Anchors (referencing node IDs).

### 4. Frontend (Next.js)
-   **[FE-1] API Integration:** `requestLessonQA(lessonId)`.
-   **[FE-2] UI Components:** Button in `LessonContentHeader`, `ModalLessonQA`.
-   **[FE-3] State Management:** Loading/Error/Success states.

### 5. QA & Polish
-   **[QA-1] End-to-End Testing:** Verify QA flow.
-   **[QA-2] Regression Testing:** Verify Translation feature still works correctly.
-   **[QA-3] Prompt Tuning:** Evaluate AI feedback quality on sample lessons.

## Estimates (Phase 1)
-   **Core Refactor:** 2 Days
-   **Backend QA Logic:** 2 Days
-   **AI Service:** 2 Days (concurrent)
-   **Frontend:** 2 Days
-   **QA/Polish:** 1 Day

**Total Phase 1 Effort:** ~2 Weeks

---

## Phase 2: Interactive Apply (Future Sprint)

*This phase begins only after Phase 1 is delivered and stable.*

### 1. Frontend (Next.js)
-   **[FE-4] Implement Chat UI:** Replace static modal with interactive chat (Message List, Input Area).
-   **[FE-5] Suggestion Cards:** Design and implement "Diff View" cards for AI suggestions (Original vs. New Text).
-   **[FE-6] Apply Logic:**
    -   Click "Apply" -> Call Backend `POST /lesson-content/:id/apply-qa` (or similar).
    -   Update local editor state optimistically or re-fetch lesson.

### 2. Backend (NestJS)
-   **[BE-6] Implement Apply Endpoint:**
    -   `POST /lesson-content/:id/qa-apply`.
    -   Accepts `{ nodeId, newValue }`.
    -   Uses `LessonContentTraversalService.applyContent(lesson, { [nodeId]: newValue })`.
    -   Persists updated lesson to DB.

### 3. AI Service (Django)
-   **[AI-2] Update Prompt for Chat Mode:**
    -   Enable conversational context (history).
    -   Instruct AI to handle user requests ("Make drill 2 harder") by generating new anchors/suggestions dynamically.

### 4. Integration
-   **[INT-1] Interactive Flow Test:** Verify "Chat -> Suggestion -> Apply -> DB Update -> UI Refresh" loop.

## Estimates (Phase 2)
-   **Frontend Chat:** 3 Days
-   **Backend Apply:** 1 Day
-   **AI Chat Logic:** 2 Days
-   **QA/Polish:** 2 Days

**Total Phase 2 Effort:** ~1.5 Weeks
