# Workflow: Embedding and Document Search

Chunks document text, generates vector embeddings, stores in MongoDB for semantic search during course generation.

## References

- **Backend:** [immersio-backend-nestjs/docs/course-planner/DOCUMENT_SUMMARIZATION_AND_VECTORIZATION.md](https://github.com/Immersio-io/immersio-backend-nestjs/blob/test/playwright/docs/course-planner/DOCUMENT_SUMMARIZATION_AND_VECTORIZATION.md)
- **AI Service:** [immersio-ai-service-django/docs/course-planner/course-planner-generate-embedding.md](../../immersio-ai-service-django/docs/course-planner/course-planner-generate-embedding.md)

---

## End-to-End Flow

```
1. Triggered during course plan creation when user uploads documents
2. Backend (CoursePlannerAiService):
   - Parses PDF/DOCX → raw text
   - Chunks text (RecursiveCharacterTextSplitter: 1024 chars, 200 overlap)
   - Batches chunks (50 per batch)
3. For each batch:
   - Backend POST to AI service course-planner/generate-embedding
   - Payload: { ai_task_inputs: { chunks: [...], include_summary: true } }
4. AI Service:
   - Embeds chunks via OpenAI text-embedding-3-small
   - Optionally generates summary (embedding-aware or map-reduce)
   - Returns { summary, chunks: [{ chunk_index, text, embedding }] }
5. Backend:
   - Transforms response to storage format
   - Bulk inserts into MongoDB DocumentEmbeddings collection
6. Later (during course generation):
   - Backend creates embedding for query text
   - MongoDB $vectorSearch with query vector
   - Returns relevant chunks for AI prompt context
```

---

## Backend Details

- **Chunking:** LangChain RecursiveCharacterTextSplitter (1024, 200)
- **Batch size:** 50 chunks
- **Storage:** MongoDB DocumentEmbeddings; vector index (1536 dims, cosine)
- **Search:** $vectorSearch filtered by coursePlannerId
- **Integration:** Part of `processDocumentEmbeddingsForCoursePlanner`; runs in parallel with document summarization

---

## AI Service Details

- **Endpoint:** `POST /course-planner/generate-embedding`
- **Request:** `ai_task_inputs.chunks` (required, non-empty array)
- **Response:** `{ data: { summary: { text, embedding }, chunks: [...] } }`
- **Provider:** OpenAI text-embedding-3-small only (do not change — affects search)
- **Summary:** Optional; embedding-aware selection or map-reduce; up to 3 retries if chunks empty
