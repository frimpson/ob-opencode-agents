# Lesson QA - Phase 2: Interactive Apply & Chat

## Overview
Phase 2 builds upon the **Lesson QA** foundation established in Phase 1. While Phase 1 provided static, read-only pedagogical feedback, Phase 2 transforms the feature into an **interactive editing assistant**. Instructors can discuss the feedback with the AI and selectively apply suggested changes with a single click.

## Objectives
1.  **Actionable Feedback:** Convert text-based suggestions into structured "Apply" actions.
2.  **Conversational Refinement:** Allow users to ask for clarifications or request specific changes (e.g., "Make this drill more formal").
3.  **Seamless Integration:** Updates should be applied directly to the lesson structure without manual copy-pasting.

## User Experience (UX)

### 1. The Chat Interface
-   The static modal from Phase 1 is replaced by a **Chat Window**.
-   **Initial State:** The AI analyzes the lesson (same as Phase 1) and presents its findings.
-   **Conversation:** The user can type messages at the bottom. The AI responds with text and/or structured suggestions.

### 2. Suggestion Cards
-   Instead of just bullet points, the AI returns **Suggestion Cards**.
-   **Visual Design:**
    -   **Title:** "Drill 2: Tone Adjustment"
    -   **Context:** "Original: 'Hey there'" -> "Suggested: 'Good morning'"
    -   **Rationale:** "Matches the formal context of the dialog."
    -   **Action:** [Apply] button.
-   **Interaction:** Clicking [Apply] triggers a backend update. The card updates to show "Applied ✓".

### 3. User-Initiated Changes
-   User types: "Change the second option in the multiple choice drill to 'Green'."
-   AI analyzes the request, locates the correct node (using `LessonContentTraversalService`), and returns a Suggestion Card with the proposed change.
-   User clicks [Apply] to confirm.

## Technical Architecture

### 1. Backend (NestJS)
-   **Reuse `LessonContentTraversalService`:**
    -   The core logic for mapping IDs to JSON paths is already built in Phase 1.
    -   New method: `applyUpdate(lessonId, nodeId, newValue)`.
-   **New Endpoint:** `POST /lesson-content/:lessonId/qa/apply`
    -   Payload: `{ nodeId: string, newValue: string }`
    -   Action: Fetches lesson, calls `traversalService.applyContent()`, saves updated lesson to DB.

### 2. AI Service (Django)
-   **Stateful Chat:** The AI service must now handle a conversation history (list of messages).
-   **Tool Use (Function Calling):** The LLM should be instructed to "emit" suggestions using a specific tool/JSON format.
    -   Format: `{ "type": "suggestion", "nodeId": "...", "original": "...", "replacement": "...", "reason": "..." }`
-   **Context Awareness:** The system prompt must include the *current* state of the lesson (or at least the relevant parts) so the AI knows what "Drill 2" refers to.

### 3. Frontend (Next.js)
-   **Chat State:** Manage an array of messages `[{ role: 'user', content: '...' }, { role: 'assistant', content: '...', suggestions: [...] }]`.
-   **Optimistic Updates:** When [Apply] is clicked, update the local lesson state immediately while the backend request processes.

## Implementation Steps

### Step 1: Frontend Chat UI
-   Build `ChatWindow` component.
-   Build `SuggestionCard` component.
-   Integrate with `useChat` hook (or similar) to handle message history.

### Step 2: Backend Apply Logic
-   Implement `POST /qa/apply`.
-   Ensure `LessonContentTraversalService.applyContent` handles partial updates robustly.

### Step 3: AI "Editor" Persona
-   Update System Prompt to support interactive editing.
-   "You are an intelligent editor. When the user asks for a change, identify the specific node ID from the provided context and generate a JSON suggestion."

### Step 4: Integration & Testing
-   Test the full loop: User Request -> AI Proposal -> User Apply -> DB Update -> UI Refresh.

## Risks & Mitigation
-   **Risk:** AI identifies the wrong node (e.g., updates Drill 3 instead of Drill 2).
    -   **Mitigation:** The UI must clearly show the "Original vs. Suggested" diff *before* the user clicks Apply.
-   **Risk:** Concurrent edits (User manually edits while AI is thinking).
    -   **Mitigation:** The backend should check for version conflicts or the frontend should lock manual editing while the QA chat is active. (For Phase 2, we might accept "last write wins" or warn the user).
