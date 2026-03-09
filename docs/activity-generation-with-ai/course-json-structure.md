## Course JSON Structure (Backend + Frontend Contract)

This document describes the JSON shape of a **Course** as returned by the backend Courses endpoints, and how that relates to **Lesson Content** JSON returned by Lesson Content endpoints (which the frontend consumes via `src/services/lesson-content.api.ts`).

It focuses on the production shapes implied by:
- `GET /courses/:id` (draft/unpublished vs published snapshot logic)
- `GET /lesson-content/:id` (editor-facing lesson content)
- `GET /lesson-content/lesson-flow/:courseId/:lessonId` (student runtime “lesson flow”)

---

## Key idea: `GET /courses/:id` returns one of two sources

### Endpoint
- `GET /courses/:id?useSnapshot={true|false}`

### Source-selection logic (high level)
- Backend checks if the course is published in MongoDB (published snapshot).
- If **published** and `useSnapshot` is not `"false"`:
  - returns **MongoDB snapshot** course + lessons (published view)
- Otherwise:
  - returns **Postgres draft** course + lesson content merged in (editing view)

Implication: the top-level course JSON is always “Course + Sections + Lessons”, but the **data source and pricing semantics** differ.

---

## Top-level shape: `PlainCourseDto` (Course JSON)

The course payload returned by `/courses/:id` is shaped like `PlainCourseDto`.

### Course (selected fields)
```json
{
  "id": 123,
  "uuid": "uuid-string-or-null",
  "subdomainId": "subdomain-id",
  "instructorId": 456,

  "title": "Course title",
  "description": "Course description (nullable)",
  "learningOutcome": "Nullable",
  "requirement": "Nullable",

  "courseType": "FREE | PAID | ...",
  "usage": "COURSE",
  "isPublished": true,
  "isValid": false,
  "isFree": false,

  "courseLanguageId": 1,
  "instructionalLanguageId": 2,
  "courseLanguageCode": "es",
  "instructionalLanguageCode": "en",

  "thumbnailId": "file-id-or-null",
  "thumbnail": { "/* ... */": "optional object; may be null" },

  "instructionVideoId": "file-id-or-null",
  "instructionVideoType": "UPLOAD | URL | ...",
  "instructionVideoUrl": "nullable",
  "instructionVideo": { "/* ... */": "optional object; may be null" },

  "coInstructors": [111, 222],

  "courseSettings": {
    "freeNavigation": false,
    "theme": ""
  },

  "lessonCount": 10,

  "sections": ["/* PlainCourseSectionDto[] */"],

  "coursePricing": { "/* ... */": "optional, enriched" },
  "premiumCourseSubscriptions": ["/* ... */"],
  "publishedPricingSnapshot": { "/* ... */": "published-only semantics" },

  "updatedAt": "2026-01-01T00:00:00.000Z",
  "publishedAt": "2026-01-02T00:00:00.000Z",

  "warnings": "{}"
}
```

### Notes
- **`sections`** is the primary structure for course content navigation.
- **`warnings`** is commonly a **stringified JSON object** (e.g. `"{}"`).
- **Pricing fields**:
  - For published courses, pricing may be derived from `publishedPricingSnapshot` when snapshots are used.
  - For draft/editing views, pricing may reflect current Postgres state.

---

## Section shape: `PlainCourseSectionDto`

Each course has ordered sections:

```json
{
  "id": 10,
  "index": 0,
  "courseId": 123,
  "title": "Section title",
  "lessonCount": 3,
  "isDeleted": false,
  "coursePlannerSectionId": "nullable",
  "lessons": ["/* lesson objects */"]
}
```

### Notes
- `lessonCount` may be derived from `_count.lessons` (lazy-loading scenarios) or from `lessons.length` when fully loaded.
- `index` controls ordering within the course.

---

## Lesson-in-course shape: `PlainLessonContentDto` (course view)

Inside `course.sections[].lessons[]`, lessons are represented using a lesson-content-like DTO (the backend ultimately models these as `PlainLessonContentDto` / “outline” usage in services).

Typical lesson fields you should expect:

```json
{
  "id": 999,
  "uuid": "lesson-uuid",
  "parentLessonId": null,

  "courseId": 123,
  "courseSectionId": 10,
  "index": 0,
  "title": "Lesson title",

  "usage": "COURSE",
  "hasContent": true,

  "context": "",
  "introduction": null,

  "instructionalLanguageCode": "en",
  "targetLanguageCode": "es",

  "lessonSettings": {
    "includeImmyTalk": true,
    "reviewItemCount": 25,
    "lessonId": 999
  },

  "vocabularies": ["/* PlainLessonItemDto[] */"],
  "dialogs": ["/* PlainDialogDto[] */"],
  "drills": ["/* PlainActivityDto[] */"],

  "phrases": [],
  "grammars": [],

  "subLessons": []
}
```

### Draft vs published snapshots
- **Draft/unpublished** (`findOneUnpublishedById`):
  - the service explicitly fetches lesson content per lesson and merges in `vocabularies`, `dialogs`, and `drills`.
- **Published snapshot** (`getCourseAndLessonInfo` from MongoDB):
  - lessons come from MongoDB “LessonLevelData” documents (also lesson-content-shaped) and are re-grouped into sections.

Result: in practice, both paths yield a very similar “lesson with content arrays” shape inside the course.

---

## Lesson Content (editor): `GET /lesson-content/:id`

Frontend call:
- `getLessonContentById(id)` → `GET /lesson-content/:id`

Returns a lesson-content object (editor-facing), conceptually the same “lesson with drills/dialogs/vocab” shape shown above.

This endpoint is what the Course Library editor uses for a single lesson, and what course-fetching may reuse/compose behind the scenes.

---

## Lesson Flow (student runtime): `GET /lesson-content/lesson-flow/:courseId/:lessonId`

Frontend call:
- `getLessonContentForStudent(courseId, lessonId)` → `GET /lesson-content/lesson-flow/:courseId/:lessonId`

Returns a “lesson flow” object:
- base lesson content fields, plus
- `lessonSequence` and `courseTracking`, plus
- convenience arrays that group items by drill/activity type (e.g. `flashCards`, `multipleChoices`, etc.)

Backend DTO reference is `PlainLessonFlowDto` (and the frontend calls `unobfuscateAnswers(...)` after receiving this payload).

Typical shape (selected):

```json
{
  "id": 999,
  "title": "Lesson title",
  "usage": "COURSE",

  "vocabularies": [],
  "dialogs": [],
  "drills": [],

  "lessonSequence": {
    "courseId": 123,
    "lessonId": 999,
    "lessonSequenceMap": {
      "VOCABULARY": ["/* sequence items */"],
      "DRILLS": ["/* sequence items */"]
    },
    "lessonStartPage": ["/* start-page items */"]
  },

  "courseTracking": {
    "lessonId": 999,
    "courseId": 123,
    "indexStep": 0,
    "lessonIndex": 0,
    "highestLessonId": 999,
    "highestIndexStep": 0,
    "highestLessonIndex": 0,
    "highestItemType": "..."
  },

  "flashCards": ["/* activity items */"],
  "multipleChoices": ["/* activity items */"],
  "trueOrFalses": ["/* activity items */"],
  "spokenAnswer": ["/* activity items */"],

  "instructionalLanguageCode": "en",
  "targetLanguageCode": "es"
}
```

### Note on answers / obfuscation
The frontend applies `unobfuscateAnswers(...)` to the lesson-flow response, implying that some correct-answer material may be obfuscated in transit for student views.

---

## Drill / Activity structure: `PlainActivityDto`

A “drill” is an activity container in a lesson.

```json
{
  "id": "activity-id-string",
  "lessonId": 999,

  "type": "multipleChoices | flashCards | ... (DrillType enum)",
  "index": 0,
  "lessonPosition": 0,

  "instruction": "Do the thing",
  "isDeleted": false,

  "usage": "COURSE",

  "jsonData": {
    "lessonFlowGroup": 10000
  },

  "data": ["/* PlainActivityItemDto[] */"]
}
```

### Key points
- `type` is the activity kind (DrillType).
- `data[]` are the per-question / per-card items.
- `jsonData` is activity-type-specific, and commonly carries runtime/editor metadata (like grouping).

---

## Drill item structure: `PlainActivityItemDto`

Items represent the per-question/card data inside a drill.

```json
{
  "id": "item-id-string",
  "drillId": "activity-id-string",

  "index": 0,

  "mediaId": "nullable",
  "mediaUrl": "nullable",

  "data": ["option A", "option B", "option C"],

  "jsonData": {
    "/* ... */": "drill-type-specific payload (answers, prompt, etc.)"
  },

  "activityType": "nullable",
  "usage": "COURSE"
}
```

### Key points
- `data[]` is often used for option lists / visible strings, but exact meaning varies by drill type.
- `jsonData` is the primary “typed payload” for the drill item and varies significantly per drill type.

---

## Dialog structure: `PlainDialogDto` + `PlainDialogLineDto`

Dialogs are lesson elements that can be “regular dialog” or “dialog video” depending on `fromVideo`.

Dialog:

```json
{
  "id": 1,
  "lessonId": 999,
  "index": 0,
  "lessonPosition": 0,

  "fromVideo": false,

  "context": "",
  "introduction": "",

  "thumbnailId": "nullable",
  "instructionVideoId": "nullable",

  "dialogVideoId": "nullable",
  "dialogVideoUrl": "nullable",
  "dialogVideoType": "UPLOAD | ...",
  "dialogVideo": null,

  "lines": ["/* dialog lines */"],

  "activityType": "nullable",
  "usage": "COURSE"
}
```

Dialog line:

```json
{
  "id": 100,
  "index": 0,
  "dialogId": 1,

  "characterId": 5,
  "content": "Line of dialog",
  "explanation": null,

  "voiceId": "nullable",

  "jsonData": { "/* ... */": "dialog-line-specific" },

  "activityType": "nullable",
  "usage": "COURSE"
}
```

---

## Vocabulary / lesson items: `PlainLessonItemDto`

Used in arrays like `vocabularies`, `phrases`, `grammars`:

```json
{
  "id": "string-id",
  "lessonId": 999,
  "index": 0,

  "value": "hola",
  "phonetic": null,
  "explanation": "hello",

  "medias": ["/* files */"],

  "lessonPosition": 0,
  "activityType": "vocabularies",
  "usage": "COURSE"
}
```

---

## Practical guidance: what to rely on

- Use `course.id` and `lesson.id` as stable identifiers for routing and fetching.
- Treat `sections[].index` and `lessons[].index` as the canonical ordering controls.
- For editor use-cases:
  - fetch course structure from `/courses/:id`
  - fetch per-lesson editable content from `/lesson-content/:lessonId`
- For student runtime:
  - use `/lesson-content/lesson-flow/:courseId/:lessonId` and follow `lessonSequence` / grouped arrays

---

## Where this is defined in code (pointers)

- Course endpoint & published snapshot selection:
  - `immersio-backend-nestjs/src/modules/courses/controllers/courses.controller.ts` (`findOne`)
- Draft/unpublished course assembly:
  - `immersio-backend-nestjs/src/modules/courses/services/courses.v2.service.ts` (`findOneUnpublishedById`)
- Published snapshot assembly:
  - `immersio-backend-nestjs/src/modules/courses/services/course-mongodb-snapshot.service.ts` (`getCourseAndLessonInfo`)
- Lesson content endpoints:
  - `immersio-backend-nestjs/src/modules/lesson-content/controllers/lesson-content.controller.ts`
- Frontend API usage:
  - `immersio-frontend-nextjs/src/services/lesson-content.api.ts`
  - `immersio-frontend-nextjs/src/interfaces/lesson-content.interface.ts`
  - `immersio-frontend-nextjs/src/interfaces/lesson-flow.interface.ts`

