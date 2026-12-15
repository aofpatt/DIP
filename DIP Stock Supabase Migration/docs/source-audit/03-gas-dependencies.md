# DIP Stock source audit — GAS dependency inventory

Source: `Code DIP Stock(1).txt`. Lexical occurrence counts:

| GAS service / global | Occurrences | Migration concern |
|---|---:|---|
| SpreadsheetApp | 12 | Replace Sheets CRUD, metadata, spreadsheet creation and formatting with PostgreSQL/storage/import services. |
| DriveApp | 2 | Replace Drive file/backup handling with private object storage and signed URLs; preserve references. |
| PropertiesService | 1 | Move secrets/config to server-side secret stores; distinguish global vs organization settings. |
| CacheService | 3 | Replace with deliberate server cache or omit until measured; DB remains source of truth. |
| LockService | 11 | Replace script-wide lock with transactional SQL, row-level locking and idempotency. |
| ScriptApp | 18 | Replace triggers/scheduled work with supported scheduled functions/cron; inspect every handler. |
| UrlFetchApp | 2 | Replace outbound HTTP integrations with server-side fetch. |
| HtmlService | 4 | Remove GAS HTML serving; serve static frontend through Cloudflare. |
| ContentService | 6 | Replace webhook/API responses with HTTP Edge Function responses. |
| Utilities | 33 | Map each use individually (hashing, dates, encoding, blobs, compression, etc.). |

## Entry points requiring detailed tracing

- Web app: `doGet` uses `HtmlService` and injects query parameters into HTML. Preserve registration deep-link/query behavior.
- LINE webhook: `doPost` and helpers process webhook payloads; new endpoint must validate LINE signature with official header and channel secret.
- Scheduled work: `installTrigger`, `doTrigger`, `dailyCheck`, `weeklyDigest`, `weeklyBackup`, related helpers need scheduler replacement and retry/observability.
- Backup: `createBackupManual`, `weeklyBackup`, `doBackup`, `pruneBackups_` require lifecycle plus a verified restore drill.
- LINE and Gemini credentials remain server-side; never put credentials in browser JS or public Git history.

Occurrence counts are discovery aids, not a replacement specification. Trace each use and data format individually.
