# AI Media Timeout Review Workflow (NestJS ↔ Django AI ↔ Webhook Persistence)

## Purpose

This document explains the **full automatic recovery workflow** used when AI generation “times out” and we need to **review course content, detect missing media, regenerate it via the Django AI service, and persist the results via the AI webhook**.

Scope: the **media retry** path (audio/image), not the initial activity/dialog generation spec (see [ai-drill-generation-spec.md](./ai-drill-generation-spec.md)).

---

## High-level sequence

```text
Nest triggers any AI job (dialog/activity/media)
  │
  ├─ ProxyService.triggerReviewQueue()  ← registers courseId for monitoring
  │
  ▼
AiReviewQueueService.jobMap[courseId] contains AiReviewJob
  │
  ▼ (every 45s)
AiReviewQueueService.handleAiReviewMonitoring()
  ├─ CourseAssistantsService.timeOutByCourseId(courseId)
  └─ if timed out (and attempts < 5):
        AiReviewService.reviewAiContent(proxyData, courseId, userId)
            │
            ├─ MediaValidator.validateMediaForRetry(courseId)
            │    └─ returns CourseValidation.lessons[].missingMedia[]
            │
            └─ for each missingMedia item:
                 request media generation again (Django AI)
                    │
                    ▼
                 Django AI generates media and calls back:
                 POST /ai-job/webhook
                    │
                    ▼
                 AiJobService.handleAiServiceWebhook()
                   ├─ upload media to S3
                   └─ persist reference to DB (dialog lines / activity items)
```

---

## 1) How a course gets enrolled in timeout monitoring

### The “review queue” is triggered on outbound AI calls

Any time Nest calls the Django AI service through `ProxyService`, the request first calls:

- `ProxyService.triggerReviewQueue(proxyData, aiServiceDto)`

If `aiServiceDto.courseData.courseId` is set, an `AiReviewJob` is enqueued into `AiReviewQueueService` and stored in its in-memory `jobMap`, keyed by `courseId`.

**Key files**
- `immersio-backend-nestjs/src/modules/proxy/proxy.service.ts`
  - `callAndForgetAiServer()` (fire-and-forget)
  - `proxyServiceAI()` (fire-and-forget)
  - both call `triggerReviewQueue()`
- `immersio-backend-nestjs/src/modules/queues/services/ai-review-queue.service.ts`
  - `enqueue()` stores job in `jobMap`

### What “timed out” means

The review monitor checks:

- `CourseAssistantsService.timeOutByCourseId(courseId)`

This is the canonical timeout signal used by the review loop (implementation lives outside this doc).

---

## 2) The monitoring loop that calls `reviewAiContent()`

### `AiReviewQueueService.handleAiReviewMonitoring()`

Runs on a schedule:

- `@Interval(45000)` (every 45 seconds)

For each monitored course:
- checks `timeOutByCourseId(courseId)`
- if timed out, retries up to **5 attempts** (tracked per course job in `jobMap`)
- calls:

```ts
this.aiReviewService.reviewAiContent(job.proxyData, job.courseId, job.proxyData.userId);
```

**Key file**
- `immersio-backend-nestjs/src/modules/queues/services/ai-review-queue.service.ts`

Operational notes:
- The review queue is **in-memory** (`jobMap` + `queue` arrays). Restarting the Nest process clears it.
- `cleanUp()` removes `jobMap` entries after 20 minutes (`@Interval(30000)` + `> 1200000ms`).

---

## 3) What `reviewAiContent()` does (finding “errors”)

### Entry: `AiReviewService.reviewAiContent(proxyData, courseId, userId)`

Steps:
1) Load course + language:
   - `getCourseById(prisma, subdomainId, courseId)`
   - `CourseLanguagesService.findOne(course.courseLanguageId)`
2) Run a retry-focused media validation pass:
   - `MediaValidator.validateMediaForRetry(courseId)`
3) Process the resulting validation data:
   - missing media
   - duplicate flashcards
   - lesson ordering repair

**Key file**
- `immersio-backend-nestjs/src/modules/ai-job/services/ai-review.service.ts`

### How missing media is detected: `MediaValidator.validateMediaForRetry()`

`MediaValidator` builds a `CourseValidation` structure by iterating lessons and checking:

- **Dialog lines**:
  - If a dialog line has **no medias**, it flags **both**:
    - `AI_MEDIA_TARGET.DIALOG_AUDIO`
    - `AI_MEDIA_TARGET.DIALOG_IMAGE`
  - If it has exactly one media (audio-only or image-only), it flags the missing counterpart.
- **Activities**:
  - Uses `validateActivityMediaForAiRetry(activity, activityItem, lessonValidityData)` to append missing-media items (audio/image) per drill type rules.
- **Duplicate flashcards**:
  - `findDuplicateFlashcards(activity, lessonValidityData)` for flashcards.

**Key file**
- `immersio-backend-nestjs/src/modules/courses/services/validators/media-validator.ts`

---

## 4) How `reviewAiContent()` retries missing media via the Django AI service

### Core idea

`reviewAiContent()` does not “repair” media locally. It **re-issues the same kind of media-generation requests** used in the normal pipeline, but scoped to the missing items.

It marks retries with:
- `aiServiceDto.metadata.isRetry = AI_JOB_EVENT.AI_RETRY_CONTENT`

That metadata is useful for observability/analytics, but persistence happens the same way as normal: via the AI webhook.

### Missing media processing (routing)

`AiReviewService` routes by `mediaItem.type`:

- **Dialog audio** (`AI_MEDIA_TARGET.DIALOG_AUDIO`)
  - only if `isVoiceSupportedLanguage(language.code)` is true
  - builds an `AiServiceDto` and calls:
    - `DialogsAiService.call_ai_for_media_generation(dialog, aiServiceDto, proxyData)`

- **Dialog image** (`AI_MEDIA_TARGET.DIALOG_IMAGE`)
  - builds an `AiServiceDto` and calls:
    - `DialogsAiService.call_ai_for_media_generation(...)`

- **Activity audio** (`AI_MEDIA_TARGET.ACTIVITY_AUDIO`)
  - only if `isVoiceSupportedLanguage(language.code)` is true
  - calls:
    - `ActivitiesMediaService.processActivityAudio(proxyData, activityForMedia, aiServiceDto)`

- **Activity image** (`AI_MEDIA_TARGET.ACTIVITY_IMAGE`)
  - calls:
    - `ActivitiesMediaService.processActivityImage(proxyData, aiServiceDto, activityItem)`

**Key file**
- `immersio-backend-nestjs/src/modules/ai-job/services/ai-review.service.ts`

### How these calls reach the Django AI server

In all cases, the retry path ultimately goes through:

1) `FilesService.requestAiToCreateAudio()` or `FilesService.requestAiToCreateImages()`
2) which enqueues an `AiMediaRequestJob` into `AiMediaRequestQueueService`
3) which calls `ProxyService.proxyServiceAI(proxyData, aiServiceDto, targetUrl)`
4) which issues an HTTP request to:

`{URL_SERVICE_DJANGO_AI}/{endpoint}`

with:
- Basic auth header from `AI_DJANGO_API_BASIC_AUTH_CREDENTIAL`
- snake_case payload (`aiServiceDtoToSnakeCase`)
- axios timeout set to **120s**

**Key files**
- `immersio-backend-nestjs/src/modules/files/files.service.ts`
  - `requestAiToCreateAudio()` → enqueues `AI_JOB_URL.VOICE_GENERATE`
  - `requestAiToCreateImages()` → enqueues `AI_JOB_URL.IMAGE_GENERATE`
- `immersio-backend-nestjs/src/modules/queues/services/ai-media-request-queue.service.ts`
  - in-memory queue that calls `proxyService.proxyServiceAI(...)`
- `immersio-backend-nestjs/src/modules/proxy/proxy.service.ts`
  - constructs Django URL from `URL_SERVICE_DJANGO_AI`

---

## 5) Django → Nest webhook → persistence (the “send to backend to persist” part)

### Webhook endpoint

Django sends results back to Nest via:

- `POST /ai-job/webhook`

The payload includes an event `type` (examples):
- `ai.image_generated`
- `ai.voice_generated`
- `ai.voice_generated_dialog` (segmented dialog audio path)

**Key files**
- `immersio-backend-nestjs/src/modules/ai-job/controllers/ai-job.controller.ts`
- `immersio-backend-nestjs/src/modules/ai-job/services/ai-job.service.ts`

### Webhook parsing

`AiJobController.receiveAiResponse()` supports:
- JSON payloads
- `multipart/form-data` payloads (e.g., with base64 audio)

It constructs an `AiServiceDto` and passes it to:
- `AiJobService.handleAiServiceWebhook(aiServiceResponseDto)`

### Webhook dispatch

`AiJobService.handleAiServiceWebhook()` routes by `aiServiceResponseDto.type`:
- `ai.image_generated` → image pipeline
- `ai.voice_generated` → audio pipeline
- `ai.voice_generated_dialog` → dialog audio segment pipeline (see below)

---

## 6) How webhook persistence actually happens

There are two persistence layers:
1) **Media file persistence**: upload the returned file(s) to S3 and create `File` records.
2) **Content reference persistence**: attach that file to the right dialog line(s) or activity item field(s).

### 6.1 Media file persistence (S3 + `File` records)

For `ai.image_generated` and `ai.voice_generated`:
- `_handleMediaGeneratedByAi(aiServiceResponseDto, fileType)`:
  - uploads the returned media (image URL download → S3, or audio buffer → S3)
  - updates the `AiJob` row to `COMPLETED`
  - then calls `_handleContentMediaReferences(...)` to attach the uploaded media to content

**Key file**
- `immersio-backend-nestjs/src/modules/ai-job/services/ai-job.service.ts`

### 6.2 Content reference persistence (dialog vs activity)

The webhook payload determines *what* to update via:
- `aiServiceResponseDto.aiTaskInputs.mediaTask` (aka `MEDIA_TASK`)

#### Dialog media

For dialog media tasks:
- `AI_MEDIA_TARGET.DIALOG_AUDIO`
- `AI_MEDIA_TARGET.DIALOG_AUDIO_BULK`
- `AI_MEDIA_TARGET.DIALOG_IMAGE`

Persistence happens immediately in the webhook handler:
- `_handleDialogLinesMedia(...)`
  - calls `DialogsV2Service.handleUpdateForDialogLineMediaRelations(...)`
  - which connects the uploaded `File` record(s) to the `DialogLine` media relation(s)

#### Activity media

For activity tasks:
- `AI_MEDIA_TARGET.ACTIVITY_AUDIO`
- `AI_MEDIA_TARGET.ACTIVITY_IMAGE`

Persistence is *queued* to ensure ordering and avoid race conditions:
- `_handleActivityMedia(...)` enqueues an `ActivityMediaPersistJob` containing:
  - `activityId` (activity item id)
  - `mediaFor` (which field, e.g. `listeningPrompt`, `imagePrompt`, etc.)
  - `activityMediaItem` (metadata such as `voice`, `language`, `optionIndex`, etc.)

That queue is processed by BullMQ:
- `ActivityMediaPersistProcessor` (`@Processor("activity-media-persist")`)
  - calls `ActivitiesV2Service.updateActivityItemMedia(...)`

**Key files**
- Webhook routing + enqueue:
  - `immersio-backend-nestjs/src/modules/ai-job/services/ai-job.service.ts`
- Queue + worker:
  - `immersio-backend-nestjs/src/modules/queues/services/activity-media-persist-queue.service.ts`
  - `immersio-backend-nestjs/src/modules/queues/processors/activity-media-persist.processor.ts`

---

## 7) Special case: `ai.voice_generated_dialog` (segmented dialog audio)

Some dialog audio paths deliver audio **in segments** (`index`ed chunks) via:
- `type = ai.voice_generated_dialog`

In that case:
- `AiJobService._handleDialogAudioGeneratedByAiQueued()` uploads the segment to S3
- enqueues a `dialog-audio-generation` job to update the segment in the `AiJob.element.audioSegments[]`
- a follow-up finalize job combines all segments and uploads the final audio

**Key files**
- `immersio-backend-nestjs/src/modules/ai-job/services/ai-job.service.ts`
- `immersio-backend-nestjs/src/modules/queues/processors/dialog-audio-generation.processor.ts`

---

## 8) What “media errors fixed” means in practice

In this system, a “media error” is typically one of:
- a dialog line missing audio and/or image media relations
- an activity item missing required `jsonData.mediaData.*` fields (e.g., audio/image prompts) and/or missing `File` references

`reviewAiContent()` “fixes” these by:
- re-requesting generation
- allowing the webhook pipeline to re-attach the new media

On the next validation pass (`validateMediaForRetry()`), those items should no longer appear in `missingMedia`.

---

## 9) Debugging checklist (fast path)

### When retries should be happening but aren’t
- Confirm the course got enrolled for monitoring:
  - `ProxyService.triggerReviewQueue()` requires `aiServiceDto.courseData.courseId`
- Confirm the monitor is running and sees timeout:
  - `AiReviewQueueService.handleAiReviewMonitoring()` and `CourseAssistantsService.timeOutByCourseId(courseId)`
- Confirm attempt limit hasn’t been exhausted:
  - max **5 attempts** per monitored job in `AiReviewQueueService`

### When Django generates media but it doesn’t show up in the course
- Confirm webhook hits:
  - `POST /ai-job/webhook` (`AiJobController.receiveAiResponse()`)
- Confirm the webhook type matches:
  - `ai.image_generated` / `ai.voice_generated` / `ai.voice_generated_dialog`
- Confirm upload succeeded:
  - `_handleMediaGeneratedByAi()` uploads and creates `File` records
- Confirm correct persistence branch:
  - dialog tasks update dialog line relations directly
  - activity tasks enqueue `activity-media-persist` and must be processed by `ActivityMediaPersistProcessor`

### Common “expected” skips
- **Unsupported TTS language**: `FilesService.requestAiToCreateAudio()` exits early if `isVoiceSupportedLanguage(...)` is false.
- **Dialog retry de-dupe**: `AiReviewService` uses `dialogFlagged` to avoid retrying dialog media multiple times in the same pass.


