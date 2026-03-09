# Workflow: Export Classroom Test PDF/DOCX

Exports a classroom test as a downloadable PDF or DOCX document.

## References

- **Frontend:** [immersio-frontend-nextjs/docs/course-planner/lesson-test-list.md](../../immersio-frontend-nextjs/docs/course-planner/lesson-test-list.md), [lesson-test-edit.md](../../immersio-frontend-nextjs/docs/course-planner/lesson-test-edit.md)
- **Backend:** [immersio-backend-nestjs/docs/course-planner/WORKFLOWS_OVERVIEW.md](https://github.com/Immersio-io/immersio-backend-nestjs/blob/test/playwright/docs/course-planner/WORKFLOWS_OVERVIEW.md) (§7 Classroom Test Export)
- **AI Service:** [immersio-ai-service-django/docs/course-planner/course-planner-classroom-test-download-pdf.md](../../immersio-ai-service-django/docs/course-planner/course-planner-classroom-test-download-pdf.md)

---

## End-to-End Flow

```
1. User clicks "Download" or "Export" (PDF/DOCX dropdown) on lesson test list or edit page
2. Frontend GET /course-planner/classroom-test/download-pdf/:id or download-docx/:id
   - responseType: 'blob'
3. Backend (NestJS):
   - Fetches classroom test by ID
   - Fetches lesson and course planner context
   - ClassroomTestPdfService.generatePdfBuffer() or generateDocxBuffer()
   - Optional: withAnswers query param (default true)
   - Returns blob with Content-Disposition attachment
4. Frontend: FileUtils.downloadPdfFromApiResponse / downloadDocxFromApiResponse
```

---

## Note on AI Service

The **NestJS backend** implements classroom test PDF/DOCX generation locally via `ClassroomTestPdfService`. It does **not** call the AI service.

The **AI service** has `GET /course-planner/classroom-test/download-pdf` which generates HTML via Gemini. That endpoint returns AI-generated HTML, not a PDF, and is not used by the current frontend/backend flow.

---

## Frontend Details

- **List page:** Download button per row
- **Edit page:** Export dropdown (PDF, DOCX)
- **API:** `downloadClassroomTestPdf({ id })`, `downloadClassroomTestDocx({ id })`

---

## Backend Details

- **Endpoints:** `GET /course-planner/classroom-test/download-pdf/:id`, `GET /course-planner/classroom-test/download-docx/:id`
- **Service:** ClassroomTestPdfService
- **Process:** Fetch test → normalize model → generate buffer → return blob
