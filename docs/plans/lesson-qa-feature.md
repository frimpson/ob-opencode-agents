# Lesson QA Feature

## Main Idea

A language instructor/curriculum designer has just generated a second language learning lesson for students to use on their phones. However, LLM is prone to error. Also, the generation of the lesson was granular, with each drill/activity being created in its own sandbox.

We will create a new feature. The feature will ask the LLM to review the entire lesson holistically. The LLM will make recommmendations, and then, in chat with the human instructor/curriculum designer, make changes to the drills/activities. The chat will also allow the user to ask questions, request additional recommendations as well as apply questions.

So build this feature

## Process

Add a "Lesson QA" button below "Manage Evaluation tests" on the lesson editor. The button triggers a sync request that:
1. Backend fetches lesson content (dialogs + drills)
2. Extracts text and adds `activityExplanation` for each drill type
3. Sends to Django AI server
4. AI generates pedagogical suggestions via chat
5. Frontend displays suggestions in a modal with OK button (Phase 1)

Phase 1 also returns **machine-addressable anchors** alongside the suggestion text, so Phase 2 can support "Apply" (with explicit user permission) without redesigning the dataflow. The Phase 1 UI may ignore anchors.

---

## Reference documentation

- **[docs/activity-generation-with-ai/course-json-structure.md](../activity-generation-with-ai/course-json-structure.md)** — Defines the JSON shape of course and lesson content (PlainLessonContentDto, dialogs, drills, PlainActivityDto, PlainDialogDto, etc.). Use it to know which lesson/dialog/drill fields to fetch and include when building the payload for the AI.
- **[docs/course-planner-with-ai/dialog-edit-chat.md](../course-planner-with-ai/dialog-edit-chat.md)** — Describes the sync dialog-assistant flow (frontend → NestJS proxy → Django AI → Anthropic chat) and how to build prompts and call chat. Use it as the pattern for the Lesson QA sync request and for prompting/chat in the Django AI server.

---

## Architecture Flow

```mermaid
sequenceDiagram
    participant FE as Frontend (Lesson Editor)
    participant BE as NestJS Backend
    participant LQA as LessonQualityAssurance Service
    participant AI as Django AI Server
    participant LLM as Anthropic Chat

    FE->>BE: POST /lesson-content/:lessonId/lesson-qa
    BE->>LQA: runLessonQA(lessonId)
    LQA->>LQA: Fetch lesson (getUnpublishedLessonContent)
    LQA->>LQA: Build lesson JSON (lessonQaInputV1) + activityExplanation
    LQA->>AI: proxyServiceAIWithWaitHaveResponse
    AI->>AI: Build system prompt for pedagogical QA
    AI->>LLM: chat(lessonQaInputV1)
    LLM-->>AI: suggestionsMarkdown + anchors[]
    AI-->>BE: { data: lessonQaOutputV1 }
    BE-->>FE: lessonQaOutputV1
    FE->>FE: Show modal with OK button
```

---

## Data Contract (Phase 1, refine later)

We will use the existing `AiServiceDto` contract for Backend ↔ AI server communication.

### Important casing note

The NestJS backend converts the **top-level** `AiServiceDto` keys to snake_case (e.g. `course_data`, `assistant_data`, `ai_task_inputs`), but keys **inside** `ai_task_inputs` are **not** deep-converted. Therefore, the Lesson QA payload keys in `ai_task_inputs` must be treated as a stable contract and used verbatim by Django.

### Request: `ai_task_inputs.lessonQaInputV1`

NestJS will send a versioned, LLM-friendly but addressable JSON structure. The core requirement is:
- **Readable** as a language lesson (context, dialogs, drills)
- **Addressable** for future Apply: every suggested change must cite stable IDs (not array indices)

Shape (conceptual):
- `schemaVersion: 1`
- `taskName: "LESSON_QA"`
- `lesson`: `{ lessonId, title, context, introduction?, instructionalLanguageCode, targetLanguageCode }`
- `activityExplanations`: `Record<DrillType, string>`
- `dialogs[]` (ordered for readability) and `dialogsById` (stable addressing)
  - dialog: `{ dialogId, index, context, introduction?, lines[] }`
  - line: `{ lineId, index, characterId?, content, explanation? }`
- `drills[]` (ordered) and `drillsById` (stable addressing)
  - drill: `{ drillId, type, index, instruction?, items[] }`
  - item: `{ itemId, index, normalized?, raw }`
    - `normalized`: optional best-effort extraction for LLM readability (e.g. prompt/options/correctAnswer when obvious)
    - `raw`: passthrough `{ data, jsonData }` so no drill detail is lost in Phase 1
- `addressingRules.primaryKeys = ["dialogId", "lineId", "drillId", "itemId"]`

### Response: `data.lessonQaOutputV1` (text + anchors)

Django returns an `AiServiceDto` response whose `data` contains:
- `schemaVersion: 1`
- `suggestionsMarkdown: string` (Phase 1 UI displays this)
- `anchors: LessonQaAnchorV1[]` (Phase 1 UI may ignore; Phase 2 Apply will use)

Anchor shape (v1):
- `id: string` (unique within response, e.g. "A1")
- `severity: "info" | "warn" | "critical"`
- `kind`: one of:
  - `dialog_line`
  - `drill_instruction`
  - `drill_item_prompt`
  - `drill_item_option`
  - `drill_item_correct_answer`
  - `drill_item_other`
- `target` (stable IDs only; no array indices):
  - `lessonId`
  - dialog: `dialogId`, `lineId`
  - drill: `drillId`, `itemId`
  - `optionIndex?` when `kind === "drill_item_option"`
- `fieldPath: string` (stable path into the ID-mapped payload, e.g. `drillsById.<drillId>.itemsById.<itemId>.raw.jsonData.correctAnswer`)
- `currentText?: string`
- `suggestedText?: string`
- `rationale: string`

## 1. Frontend Changes

### 1.1 Add Lesson QA button in LessonContentHeader.tsx

- Add a "Lesson QA" button below the Manage Evaluation tests button.
- Placement: within the existing `{hasLessonEvaluation(...)}` block, add a flex column/wrapper so both buttons appear; or place Lesson QA in a new row below the title row. The Manage Evaluation button is in the right-aligned area—add Lesson QA as a second button in that column, or in the badge row below.
- **Recommended**: Add a wrapper `div` with `flex flex-col gap-2` for the button area, placing "Lesson QA" below "Manage Evaluation tests".
- Button triggers `onLessonQAClick` callback passed from parent (editor page).

### 1.2 Wire button in editor/page.tsx

- Add state: `lessonQAModalOpen`, `lessonQASuggestionsMarkdown`, `lessonQAAnchors`, `lessonQALoading`.
- Add `onLessonQAClick` handler that calls `requestLessonQA(lessonId)` (new API), sets `suggestionsMarkdown` (and optionally stores `anchors[]`), opens modal.
- Pass `onLessonQAClick` and `isLessonQALoading` to `LessonContentHeader`.

### 1.3 New API in lesson-content.api.ts

```ts
export async function requestLessonQA(lessonId: string): Promise<{ suggestionsMarkdown: string; anchors: any[] }>
// POST /lesson-content/:lessonId/lesson-qa
```

### 1.4 New Modal Component

- Create `ModalLessonQASuggestions` (or reuse `ModalConfirm` / antd `Modal`).
- Props: `open`, `onClose`, `suggestionsMarkdown: string`, `isLoading?: boolean`.
- Content: display `suggestionsMarkdown` (possibly with `white-space: pre-wrap` for formatting).
- Single "OK" button to close.
- Add i18n key: `lesson_creator.lesson_qa` for button label.

---

## 2. Backend (NestJS) Changes

### 2.1 New endpoint in lesson-content.controller.ts

```ts
@Post(':lessonId/lesson-qa')
@UseGuards(JwtAuthGuard, RolesGuard)
@Roles(Role.INSTRUCTOR, Role.ACCOUNT_ADMIN, Role.SUBDOMAIN_ADMIN)
async requestLessonQA(@Req() req, @Param('lessonId', ParseIntPipe) lessonId: number) {
  checkSubdomain(req.subdomainId);
  return this.lessonQualityAssuranceService.runLessonQA(lessonId, req.subdomainId);
}
```

### 2.2 New service: LessonQualityAssuranceService

- **File**: `immersio-backend-nestjs/src/modules/lesson-content/services/lesson-quality-assurance.service.ts`
- **Dependencies**: `LessonContentService`, `CoursesV2Service`, `ProxyService`.
- **Responsibilities**:
  - Call `lessonContentService.getUnpublishedLessonContent(lessonId, subdomainId)`.
  - Build payload:
    - **Dialogs**: `context`, `introduction`, and each line's `content` (per course-json-structure.md).
    - **Drills**: per-drill `instruction`, `type`, and text from `data`/`jsonData` (question, options, etc.).
  - Add **activityExplanation** map: `Record<DrillType, string>` describing the pedagogical purpose of each drill type. Define a static map in the service or a helper (e.g. flashCards → "Vocabulary recall", multipleChoices → "Comprehension check", etc.).
- Build `AiServiceDto` with `courseData` (language, level), `aiTaskInputs: { lessonQaInputV1 }` (see Data Contract section).
  - Call `proxyService.proxyServiceAIWithWaitHaveResponse('POST', dto, AI_JOB_URL.LESSON_CONTENT_LESSON_QA, 120000)`.
- Return `lessonQaOutputV1` from `response.data` (inner `data`, contains `suggestionsMarkdown` + `anchors[]`).

### 2.3 Register service and constant

- Add `LESSON_CONTENT_LESSON_QA = 'lesson-content/lesson-qa'` to ai-job-constants.ts.
- Register `LessonQualityAssuranceService` in lesson-content.module.ts and inject into LessonContentController.

---

## 3. Django AI Server Changes

### 3.1 New route in urls.py

```python
path('lesson-content/lesson-qa', lesson_content_api_views.lesson_qa),
```

### 3.2 New view and service

- **View** (e.g. `lesson_content_api_views.py`): Parse request (reuse `RequestSerializer` if payload matches, or add minimal custom parsing). Call new service, return `{ data: lessonQaOutputV1 }`.
- **Service** (e.g. `lesson_content_qa_service.py` or in `course_planner_service.py`):
  - Build system prompt instructing the model to act as a pedagogical expert and return **(1)** `suggestionsMarkdown` and **(2)** an `anchors[]` array that cites stable ids/field paths (see Data Contract section).
  - Use `AnthropicChatService.chat()` with a single-turn flow:
    - `conversation = [{"role": "user", "content": json.dumps(lessonQaInputV1)}]`
    - Include `activityExplanations` in the system prompt so the model knows each drill type's purpose.
  - Parse response and return `lessonQaOutputV1` in `data` (see Data Contract section).
- **Prompt**: Reference dialog-edit-chat.md for structure. The prompt should:
  - Describe the lesson (dialogs, drills, activity purposes).
  - Ask for pedagogical feedback and improvement suggestions.
  - Specify output format (plain text or simple JSON).

---

## 4. Activity Explanation Mapping

Define a static map in the backend service (or shared helper):

| DrillType           | Purpose (example)                          |
|---------------------|--------------------------------------------|
| flashCards          | Vocabulary recall and recognition          |
| multipleChoices     | Reading comprehension check                |
| listeningMultipleChoices | Listening comprehension              |
| spokenAnswer        | Speaking practice and production           |
| dialogs             | Conversational context and modeling        |
| lessonInput         | Vocabulary and phrase introduction         |
| presentation        | Structured presentation practice           |
| trueOrFalses        | Comprehension verification                 |
| matching            | Association and recall                     |
| ...                 | (extend per DrillType enum)                |

This map is included in `activityExplanations` sent to the AI.

---

## 5. Key Files Summary

| Layer   | File | Change |
|---------|------|--------|
| Frontend | LessonContentHeader.tsx | Add Lesson QA button |
| Frontend | editor/page.tsx | State, handler, pass props |
| Frontend | lesson-content.api.ts | requestLessonQA() |
| Frontend | New modal component | Display suggestions + OK |
| Frontend | en.json (locales) | lesson_qa key |
| Backend | lesson-content.controller.ts | New POST endpoint |
| Backend | lesson-quality-assurance.service.ts | New service |
| Backend | lesson-content.module.ts | Register service |
| Backend | ai-job-constants.ts | New URL constant |
| Django  | urls.py | New route |
| Django  | New view + service | Parse, prompt, chat, return |

---

## 6. Error Handling

- Backend: catch errors from proxy/Django, return 500 with message.
- Frontend: on API error, show toast and do not open modal.
- Loading: disable button and/or show spinner while request is in flight.

---

## 7. Phase 1 Scope (No Apply)

Phase 1 only displays suggestions in a modal with OK. No "Apply" or persistence of suggestions.
