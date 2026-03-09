# Workflow: Export Course Planner PDF/DOCX

Exports a course plan as a downloadable PDF or DOCX document.

## References

- **Frontend:** [immersio-frontend-nextjs/docs/course-planner/course-planner-list.md](../../immersio-frontend-nextjs/docs/course-planner/course-planner-list.md), [course-planner-edit.md](../../immersio-frontend-nextjs/docs/course-planner/course-planner-edit.md), [overview.md](../../immersio-frontend-nextjs/docs/course-planner/overview.md)
- **Backend:** [immersio-backend-nestjs/docs/course-planner/WORKFLOWS_OVERVIEW.md](https://github.com/Immersio-io/immersio-backend-nestjs/blob/test/playwright/docs/course-planner/WORKFLOWS_OVERVIEW.md) (§7 Export/Download)
- **AI Service:** [immersio-ai-service-django/docs/course-planner/course-planner-download-pdf.md](../../immersio-ai-service-django/docs/course-planner/course-planner-download-pdf.md)

---

## End-to-End Flow

```
1. User clicks "Download" or "Export" (PDF/DOCX dropdown) on list or edit page
2. Frontend GET /course-planner/download-pdf/:id or /course-planner/download-docx/:id
   - responseType: 'blob'
3. Backend (NestJS):
   - Fetches course plan from Prisma
   - Fetches detailed content from MongoDB
   - Builds model for PDF/DOCX
   - CoursePlannerPdfService.generatePdfBuffer() or generateDocxBuffer()
   - Returns blob with Content-Disposition attachment
4. Frontend: FileUtils.downloadPdfFromApiResponse / downloadDocxFromApiResponse
   - Triggers browser download
```

---

## Note on AI Service

The **NestJS backend** implements PDF/DOCX generation locally via `CoursePlannerPdfService` and `CoursePlannerDocumentService`. It does **not** call the AI service for course planner export.

The **AI service** has `GET /course-planner/download-pdf` which uses WeasyPrint and HTML templates. That endpoint is available for direct AI-service usage or alternate integration paths but is not used by the current frontend/backend flow.

---

## Frontend Details

- **List page:** Download button per row
- **Edit page:** Export dropdown (PDF, DOCX)
- **API:** `downloadCoursePlannerPdf({ id })`, `downloadCoursePlannerDocx({ id })`

---

## Backend Details

- **Endpoints:** `GET /course-planner/download-pdf/:id`, `GET /course-planner/download-docx/:id`
- **Services:** CoursePlannerPdfService, CoursePlannerDocumentService
- **Process:** Fetch plan → expand sections/lessons with content → render → return blob
