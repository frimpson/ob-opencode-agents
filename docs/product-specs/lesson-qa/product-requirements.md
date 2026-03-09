# Product Requirements Document: Lesson QA Feature

## 1. Overview
The **Lesson QA** feature introduces an AI-driven pedagogical review system for language lessons created within the Immersio platform. It allows instructors and curriculum designers to receive holistic feedback on a generated lesson, identifying potential errors, inconsistencies, or pedagogical weaknesses.

This feature leverages a **shared content mapping system** (abstracted from the existing translation service) to ensure robust and accurate data handling.

It is rolled out in two phases:
- **Phase 1 (MVP):** Generate and display pedagogical suggestions.
- **Phase 2 (Apply):** Interactive chat-driven editing. Users can apply AI suggestions or instruct the AI to make specific changes.

## 2. Problem Statement
Currently, lessons are generated component-by-component (dialogs, drills, vocab) in isolation. This leads to:
1.  **Lack of Cohesion:** Drills might not align perfectly with the dialog context.
2.  **LLM Hallucinations/Errors:** Subtle errors in target language usage or translations.
3.  **Pedagogical Gaps:** Missed opportunities for reinforcing key concepts.

Instructors need a way to "sanity check" the entire lesson at once and efficiently implement fixes.

## 3. User Stories

### Phase 1 (MVP)
- **US 1.1:** As an Instructor, I want to click a "Lesson QA" button to initiate a review of the current lesson content.
- **US 1.2:** As an Instructor, I want to see a holistic summary of pedagogical suggestions to improve lesson quality.
- **US 1.3:** As an Instructor, I want the system to explain *why* a change is recommended.

### Phase 2 (Interactive Apply & Chat)
- **US 2.1:** As an Instructor, I want to interact with the QA assistant via chat (ask questions, clarify suggestions).
- **US 2.2:** As an Instructor, I want to see "Apply" buttons next to specific suggestions to automatically update the lesson content.
- **US 2.3:** As an Instructor, I want to instruct the AI to make a specific change (e.g., "Change the tone to formal") and have it applied automatically.
- **US 2.4:** As an Instructor, I want to reject specific suggestions that I disagree with.

## 4. Functional Requirements

### 4.1. Core: Shared Content Mapping
1.  **Extraction:** The system must use a centralized `LessonContentTraversalService` to extract all localizable/reviewable text from the lesson's complex JSON structure.
2.  **Reconstitution:** The system must use the same service to apply updates back to the lesson structure, ensuring structural integrity is maintained.
3.  **Consistency:** Any new drill type added to the platform must be registered in this service.

### 4.2. Phase 1: Review & Suggestions
1.  **Trigger:** "Lesson QA" button in Lesson Editor header.
2.  **Data Scope:** Context, Introduction, Dialogs, Drills/Activities (via traversal service).
3.  **AI Analysis:** Pedagogical check for grammar, tone, alignment, and cultural appropriateness.
4.  **Output Display:** Read-only Modal with Markdown text.

### 4.3. Phase 2: Interactive Apply
1.  **Chat Interface:** Replace the read-only modal with a stateful chat interface.
2.  **Actionable Suggestions:** AI responses must include structured data (Anchors) that the UI renders as "Apply" buttons.
3.  **User-Driven Updates:** The user can type natural language instructions (e.g., "Fix the typo in drill 2"). The AI must interpret this and return the corresponding update anchor.
4.  **Apply Mechanism:** Clicking "Apply" triggers `LessonContentTraversalService.applyContent()` on the backend with the specific node ID and new value.

## 5. Non-Functional Requirements
-   **Maintainability:** The shared mapping service must be the single source of truth for drill structures.
-   **Reliability:** The "Apply" function must be deterministic and safe—never corrupting the JSON structure.
-   **Scalability:** Support lessons with 20+ drills.

## 6. UI/UX Design (Phase 1)
-   **Entry Point:** Button in `LessonContentHeader`.
-   **Modal:** Standard system modal with Markdown content.

## 7. UI/UX Design (Phase 2)
-   **Chat Window:** Replaces the static modal.
-   **Message Types:**
    -   **User:** Text bubbles.
    -   **AI (Analysis):** Markdown text + interactive "Suggestion Cards" (Diff View: Original vs. Suggested).
-   **Actions:** "Apply" (updates lesson, marks card as applied), "Dismiss" (hides card).
