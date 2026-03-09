# Deploy Script Improvements: pg_restore Monitoring

## Problem
The original `deploy-railway-env.sh` script ran `pg_restore` silently, making it impossible to monitor progress during long database restores (5-20 minutes). Users had no visibility into:
- Whether the restore was actually running
- How much progress had been made
- When it would complete
- What was failing if it crashed

This led to timeouts and confusion about whether the process was hung or just slow.

## Solution
Enhanced Phase 3 (database restore) with real-time monitoring and progress tracking:

### Key Improvements

#### 1. **Real-Time Output Streaming**
```bash
pg_restore ... -v 2>&1 | tee "$RESTORE_LOG"
```
- Added `-v` (verbose) flag to `pg_restore` to show object creation statements
- Piped output through `tee` to display on console AND save to a log file
- User sees progress in real-time as objects are restored

#### 2. **Elapsed Time Tracking**
```bash
RESTORE_START=$(date +%s)
# ... restore runs ...
RESTORE_ELAPSED=$((RESTORE_END - RESTORE_START))
```
- Captures start and end timestamps
- Reports total elapsed time after restore completes
- Helps identify if restore is taking longer than expected

#### 3. **Object Count Reporting**
```bash
RESTORED_COUNT=$(grep -c "^CREATE\|^ALTER\|^INSERT" "$RESTORE_LOG")
```
- Counts CREATE, ALTER, and INSERT statements in the restore log
- Provides a rough measure of how many objects were restored
- Helps verify that data was actually restored (not just schema)

#### 4. **Dump Size Reporting**
```bash
DUMP_SIZE=$(du -h "$DUMP_FILE" | cut -f1)
echo "Dump complete ($DUMP_SIZE, ${DUMP_ELAPSED}s elapsed)."
```
- Shows the size of the database dump file
- Reports how long the dump took
- Helps estimate restore time (larger dumps = longer restores)

#### 5. **Better Error Reporting**
```bash
if [ $RESTORE_EXIT -eq 0 ]; then
  # Success
else
  echo "Last 20 lines of restore log:"
  tail -20 "$RESTORE_LOG"
fi
```
- Captures the exit code from `pg_restore`
- On failure, displays the last 20 lines of the restore log
- Makes it easier to diagnose what went wrong

#### 6. **Visual Separators**
```bash
echo "    ─────────────────────────────────────────────────────────────────"
```
- Adds visual markers before and after the restore output
- Makes it clear where the restore output begins and ends
- Easier to scan logs for the restore section

## Usage

The improved script is backward compatible. Run it the same way:

```bash
./scripts/deploy-railway-env.sh lesson-qa -y
```

During Phase 3, you'll now see:

```
==> Phase 3: Copy Postgres schema + data from base
    Dumping from base (this may take 5-20 minutes)...
    Dump complete (245MB, 87s elapsed).
    Restoring to feat/lesson-qa (this may take 5-20 minutes)...
    [NOTE] pg_restore output will stream below. Monitor progress in real-time.
    ─────────────────────────────────────────────────────────────────
    CREATE SCHEMA public
    CREATE TABLE public.users
    CREATE TABLE public.courses
    INSERT 0 1000
    INSERT 0 500
    ... (many more lines) ...
    ─────────────────────────────────────────────────────────────────
    Restore complete (342s elapsed, ~1500 objects restored).
```

## Monitoring Tips

1. **Watch the output**: The verbose output shows each object being created/restored
2. **Check elapsed time**: If it's taking much longer than expected, the database may be large or the connection slow
3. **Look for errors**: If you see error messages in the output, the restore may fail
4. **Check the log file**: If the script exits, check `/tmp/railway_restore_*.log` for details

## Technical Details

### Temporary Files
- `$DUMP_FILE`: `/tmp/railway_base_dump_$$.dump` — Binary dump file (cleaned up after restore)
- `$RESTORE_LOG`: `/tmp/railway_restore_$$.log` — Text log of restore output (cleaned up after script)

### Timeout Handling
- Restore has a 20-minute timeout (1200 seconds)
- If it exceeds this, the script will fail and show the last 20 lines of the log
- You can increase the timeout by modifying the `1200` value in the script

### Exit Codes
- `0`: Restore succeeded
- `124`: Timeout (gtimeout/timeout killed the process)
- Other: pg_restore error (check the log for details)

## Future Enhancements

Possible improvements for future versions:
1. **Progress bar**: Parse pg_restore output to estimate % complete
2. **Parallel restore**: Use `pg_restore -j N` for faster multi-threaded restore
3. **Incremental restore**: Skip restore if target already has data
4. **Compression**: Use `pg_dump -Fc` (already done) for faster transfer
5. **Network optimization**: Use SSH tunnel or direct connection for faster restore

## Related Scripts

- `./scripts/wait-for-build.sh` — Monitor build phase (Phase 2 of verification)
- `./scripts/wait-for-stability.sh` — Monitor stability phase (Phase 3 of verification)
- `./scripts/deploy-railway-env.sh` — Main deploy script (this file)

See `docs/railway/dev-envs/dev-envs.md` for full deployment workflow.
