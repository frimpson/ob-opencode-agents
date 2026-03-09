# Quick Schema Sync Check

## TL;DR - How to Know if Schema is in Sync

### ✅ Quick Check (30 seconds)
```bash
cd immersio-backend-nestjs

# Compare schema commits between branches
git log --oneline main -- prisma/schema.prisma | head -1
git log --oneline feat/lesson-qa -- prisma/schema.prisma | head -1

# If both show the same commit hash → Schema is identical ✓
```

### ✅ Verify Migrations Applied (1 minute)
```bash
cd immersio-backend-nestjs
railway link --project immersio-feature-development --environment feat/lesson-qa
railway run -- npx prisma migrate status

# Output should show: "All migrations have been applied" ✓
```

### ✅ Validate Schema Matches Code (2 minutes)
```bash
cd immersio-backend-nestjs
railway run -- npx prisma generate

# If no errors → Schema matches code ✓
```

---

## Understanding the Three Layers

```
┌─────────────────────────────────────────────────────────────┐
│ Layer 1: Git Repository (Source of Truth)                   │
│ ├─ prisma/schema.prisma (current schema definition)         │
│ └─ prisma/migrations/ (all schema changes)                  │
└─────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────┐
│ Layer 2: Deployment Process                                 │
│ ├─ Phase 3: Copy database from base (pg_dump/pg_restore)   │
│ └─ Phase 3b: Apply migrations (prisma migrate deploy)      │
└─────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────┐
│ Layer 3: Running Database                                   │
│ ├─ Actual tables, indexes, constraints                      │
│ └─ _prisma_migrations table (tracks applied migrations)     │
└─────────────────────────────────────────────────────────────┘
```

---

## Common Scenarios

### Scenario A: Feature branch has NO schema changes
```
main:           schema.prisma commit d906f0ab
feat/lesson-qa: schema.prisma commit d906f0ab  ← Same!

✅ Schema is in sync
```

### Scenario B: Feature branch has NEW schema changes
```
main:           schema.prisma commit d906f0ab
feat/lesson-qa: schema.prisma commit a1b2c3d4  ← Newer!

✅ Schema is in sync (feature branch has its own changes)
```

### Scenario C: Main has NEW schema changes (after branch created)
```
main:           schema.prisma commit a1b2c3d4  ← Newer!
feat/lesson-qa: schema.prisma commit d906f0ab

⚠️  Feature branch is behind main
→ Merge main into feature branch
```

---

## What Each File Tells You

### `prisma/schema.prisma`
- **What it is**: Current schema definition in Prisma DSL
- **What it tells you**: What the schema SHOULD look like
- **How to check**: `git log --oneline -- prisma/schema.prisma`

### `prisma/migrations/`
- **What it is**: Directory of all schema changes
- **What it tells you**: History of how schema evolved
- **How to check**: `ls -la prisma/migrations/`

### `_prisma_migrations` (database table)
- **What it is**: Record of applied migrations
- **What it tells you**: Which migrations have been run
- **How to check**: `npx prisma migrate status`

---

## Deployment Checklist

- [ ] Feature branch created from main
- [ ] Schema changes committed (if any)
- [ ] Migrations created (if schema changed)
- [ ] Deploy environment: `./scripts/deploy-railway-env.sh lesson-qa -y`
- [ ] Phase 3b: Run migrations (select "yes" when prompted)
- [ ] Verify: `npx prisma migrate status` → "All migrations have been applied"
- [ ] Validate: `npx prisma generate` → No errors
- [ ] Test: Access environment and verify functionality

---

## Troubleshooting

### "Schema validation error"
```bash
# Check what migrations are pending
npx prisma migrate status

# Apply pending migrations
npx prisma migrate deploy

# Regenerate Prisma client
npx prisma generate
```

### "Migration failed"
```bash
# Check migration logs
npx prisma migrate status

# View the failed migration SQL
cat prisma/migrations/<migration-id>/migration.sql

# Fix the issue and retry
npx prisma migrate deploy
```

### "Schema mismatch between branches"
```bash
# Merge main into feature branch
git merge main

# Resolve conflicts in prisma/schema.prisma
# Then create a new migration
npx prisma migrate dev --name "merge_main"
```

---

## Key Points

1. **Schema is in Git**: `prisma/schema.prisma` and `prisma/migrations/` are committed
2. **Migrations are automatic**: Phase 3b runs `prisma migrate deploy` automatically
3. **Database tracks state**: `_prisma_migrations` table records which migrations ran
4. **Sync is verified by**: Comparing Git commits and checking migration status
5. **No manual SQL needed**: Prisma handles all schema changes

---

## Related Commands

```bash
# Check schema commit history
git log --oneline -- prisma/schema.prisma

# Compare branches
git diff main...feat/lesson-qa -- prisma/schema.prisma

# Check migration status
npx prisma migrate status

# View pending migrations
npx prisma migrate status --verbose

# Apply migrations
npx prisma migrate deploy

# Create new migration
npx prisma migrate dev --name "description"

# Validate schema
npx prisma generate

# Check database tables
psql -c "\dt"
```

