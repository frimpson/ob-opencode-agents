# Technical Design Document: Lesson QA Feature

## 1. Architecture Overview

The core of the Lesson QA feature is a new **Shared Lesson Content Mapping Service**. This service, `LessonContentTraversalService`, abstracts the complex `DrillType`-specific JSON navigation logic currently embedded in `CourseTranslationService.ts`. This allows us to reuse the same logic for:
1.  **Lesson Translation** (existing feature).
2.  **Lesson QA Analysis** (new feature).
3.  **Lesson QA Application** (new feature, Phase 2).

### High-Level Flow
1.  **Frontend:** User clicks "Lesson QA".
2.  **Backend (NestJS):**
    -   `LessonContentTraversalService.extractContent(lesson)` generates a flattened, normalized view of the lesson (`lessonQaInputV1`).
    -   Adds `activityExplanation` metadata.
    -   Calls AI Service.
3.  **AI Service (Django):**
    -   Analyzes the normalized content using LLM.
    -   Returns pedagogical suggestions + "Anchors" (referencing the extracted paths).
4.  **Frontend:** Displays suggestions.
5.  **Backend (Phase 2):**
    -   `LessonContentTraversalService.applyContent(lesson, updates)` applies AI-suggested changes back to the original JSON structure.

## 2. API Design

### 2.1. Shared Service Interface
```typescript
interface ContentNode {
  id: string; // Unique, stable ID (e.g., "drillId_itemId_question")
  path: string[]; // Path to the value in the object graph
  value: string; // The text content
  type: 'text' | 'html' | 'option' | 'instruction';
  metadata?: Record<string, any>;
}

class LessonContentTraversalService {
  /**
   * extracting all translatable/reviewable text nodes from a lesson.
   */
  extractContent(lesson: PlainLessonContentDto): ContentNode[];

  /**
   * Applying updates to specific nodes in a lesson, returning a new lesson object.
   */
  applyContent(lesson: PlainLessonContentDto, updates: Record<string, string>): PlainLessonContentDto;
}
```

### 2.2. Backend Endpoint (NestJS)
-   **Method:** `POST /lesson-content/:lessonId/lesson-qa`
-   **Payload:** Empty (GET-like semantics but POST for action triggering).
-   **Response:** `LessonQAResponse` (Markdown + Anchors).

### 2.3. Data Contract (Backend <-> AI Service)
The `ai_task_inputs.lessonQaInputV1` is derived directly from the `extractContent` output, structured for readability by the LLM.

#### Request: `ai_task_inputs.lessonQaInputV1`
```json
{
  "lessonContext": { ... },
  "nodes": [
    { "id": "d1_i1_q", "label": "Multiple Choice Question", "value": "What color is the sky?" },
    { "id": "d1_i1_a1", "label": "Option A", "value": "Blue" }
  ]
}
```

#### Response: `data.lessonQaOutputV1`
```json
{
  "suggestionsMarkdown": "...",
  "anchors": [
    { "nodeId": "d1_i1_q", "suggestion": "What color is the sky usually?" }
  ]
}
```

## 3. Implementation Details

### 3.1. Refactoring `CourseTranslationService`
-   Extract the `switch/case` logic for `DrillType` traversal into `LessonContentTraversalService`.
-   Update `CourseTranslationService` to consume the new service instead of implementing the logic itself.
-   Ensure existing translation tests pass (regression testing).

### 3.2. Lesson QA Service
-   Inject `LessonContentTraversalService`.
-   Use `extractContent` to build the AI payload.
-   (Phase 2) Use `applyContent` to handle user-approved changes.

## 4. Security & Permissions
-   Standard `JwtAuthGuard` and `RolesGuard`.
-   Input validation on applied updates to prevent JSON injection or structure corruption.
