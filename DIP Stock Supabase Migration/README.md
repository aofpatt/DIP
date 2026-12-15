# DIP Stock — Supabase Migration

Status: infrastructure bootstrap completed; application migration not yet deployed.
Target: remove Google Apps Script, Google Sheets, and google.script.run from the production system.

## Target architecture

- Frontend: Cloudflare Workers Static Assets (free-tier target; use the current Cloudflare-recommended static app deployment path).
- API/backend: Supabase Edge Functions.
- Database: Supabase PostgreSQL.
- File storage: Supabase Storage (private buckets; signed URLs).
- Source control: this repository, branch `dip-stock-supabase-migration`.
- Secrets: Supabase/Cloudflare server-side secret stores only. Never expose service-role keys or LINE/Gemini secrets to browser code.

## Existing source inventory (uploaded source reviewed 2026-12-15)

- Backend source: `Code DIP Stock(1).txt`, 3,607 lines, 190 declared functions.
- Frontend source: `index DIP Stock.txt`, 5,373 lines.
- Frontend directly calls `google.script.run` (2 occurrences) and must be refactored to a typed API client.
- Existing data tables (15): Organizations, Users, Medicines, Inventory, Transactions, Documents, Procurement, AuditLogs, Settings, RegistrationStates, RegistrationRequests, LineGroupCodes, NotificationLogs, ExternalSources, HospitalRequests.
- Existing application behaviors to preserve: multi-organization scope, staff/org_admin/central_admin roles, username/PIN login, 8-hour sessions, medicine catalog and barcode handling, lot-level inventory, receive/issue/adjust/expiry, FEFO checks, idempotency, transaction recovery, audit logs, procurement, hospital requests, registration, LINE OA integration, notifications, Gemini DIP Buddy, PDF/print and Excel export, backup/health checks, scheduled checks and weekly digests.

## Migration invariants

1. Do not modify or delete the existing GAS deployment, spreadsheets, or Drive backups during migration.
2. Do not enable dual writes. Treat the current Sheets data as read-only migration source until cutover.
3. Preserve all existing business behavior and approved UI structure; do not redesign screens as part of infrastructure migration.
4. Keep identifiers such as organization codes and barcodes as text to preserve leading zeroes.
5. Enforce tenant isolation in PostgreSQL RLS and again in server-side authorization. Never trust client-supplied org_id or role.
6. Implement receive/issue/adjust/expiry as atomic database transactions with row-level concurrency control and idempotency keys.
7. Use cryptographically strong password hashing for new credentials. Provide a controlled compatibility/credential-reset path for existing unsalted SHA-256 PIN hashes; never seed the known legacy default admin PIN.
8. Validate PDF/print and Excel outputs against approved fixtures before release.
9. Validate LINE webhooks using the official signature header and channel secret.
10. Establish an off-platform backup and a tested restore procedure before production cutover.

## Current schema source

The exact column definitions are in the source constant `SCHEMA` in `Code DIP Stock(1).txt`. This migration must map all columns and preserve legacy values, including soft-delete/status fields. The database design should add explicit relational constraints and indexes only after reviewing all read/write paths and legacy data semantics.

## Known security/reliability findings to address

- Legacy PIN hashes are unsalted SHA-256. Do not copy this scheme for new credentials; preserve compatibility only as a temporary migration path.
- Legacy login failure counter is keyed by username alone and can be abused to lock out a user. Replace with progressive throttling/rate limits that do not permit trivial username-only denial of service.
- Legacy browser drafts can remain in localStorage after logout. Clear sensitive transaction drafts on logout and org/account switch.
- Legacy LINE webhook uses a secret query parameter rather than cryptographic LINE signature verification. Replace with signature verification.
- Legacy registration expiry parser fails open for malformed timestamps. Review legacy rows and use fail-closed validation for new records.
- Legacy backup process has no verified restore drill. Implement and test backup/restore.

## Deployment phases

1. Source audit and API/function inventory.
2. PostgreSQL schema, constraints, indexes, RLS, auth model, and migration scripts.
3. Edge Function APIs and transactional stock RPCs.
4. Frontend API-client conversion with UI parity.
5. Storage, LINE, Gemini, reports, scheduled tasks, and backup/restore.
6. Data import, reconciliation, security tests, concurrency tests, and cutover.
7. Retire GAS only after written acceptance and verified rollback/backup.

## Provisioned infrastructure

- Supabase project: `dip-stock`
- Project ref: `eqavgpzncnfdqvkgwywc`
- Region: `ap-southeast-1` (Singapore)
- Organization plan at creation: Free
- Initial database state: healthy, empty public schema
- No schema, secrets, user credentials, or application data have been deployed yet.


## Cross-chat handoff — checkpoint 2026-12-15

### Confirmed user decisions
- Migrate the entire DIP Stock application off GAS.
- Remove GAS, Google Sheets, and google.script.run completely from the final production system.
- Use free plans only. Stop before any action that can incur charges and ask the user first.
- User is experienced with GAS but is a beginner with Supabase, Cloudflare, and GitHub. Give detailed, sequential, beginner-friendly instructions for every step the user must perform.
- Use connected tools/plugins to perform work directly wherever supported. Clearly distinguish completed tool actions from actions that require the user.
- Do not claim migration is complete until the application is implemented, deployed, and tested.
- Preserve the existing DIP Stock UI and all business features; do not redesign or remove features without explicit approval.

### Actual actions completed
1. Supabase organization inspected. Organization ID: hstwhmmclwlawhbjwktk; Free plan.
2. Created Supabase project dip-stock, ref eqavgpzncnfdqvkgwywc, region Singapore ap-southeast-1.
3. Confirmed project status ACTIVE_HEALTHY, PostgreSQL 17.12, and empty public schema (no application tables yet).
4. Ran Supabase health/security/performance issue checks; no issues were returned.
5. Inspected GitHub repository aofpatt/DIP; it is public and default branch is main.
6. Created branch dip-stock-supabase-migration from main.
7. Created this migration README on that branch.
8. No Cloudflare Pages/Workers project has been created or deployed.
9. No database schema, Edge Functions, secrets, or production data have been deployed/imported.
10. Existing GAS source and live data have not been modified or deleted.

### Next actions — resume here
1. Reopen the two exact source files attached in the original conversation: Code DIP Stock(1).txt and index DIP Stock.txt. If the new chat cannot access those attachments, ask the user to attach them again; do not infer unseen source.
2. Perform a full function/API inventory of all 190 backend functions and map every frontend call to its backend endpoint. Inspect the exact SCHEMA constant and all business logic before designing SQL.
3. Create a migration matrix: legacy function → new Edge Function/RPC/service → authorization → inputs/outputs → tests.
4. Design and review SQL schema/RLS policies before applying them. Do not create guessed columns based only on table names.
5. Implement a testable vertical slice (auth + organizations + medicine read) first, then stock receive/issue/adjust with atomic transactions and idempotency.
6. Convert frontend to a typed API client while preserving UI. Add parity tests for reports, print/PDF, Excel, LINE, Gemini, registration, procurement, hospital requests, and notifications.
7. Configure Cloudflare deployment only after the frontend build and API contract are validated. Use free-tier options and verify current quotas before provisioning.
8. Build data migration tooling and reconcile counts, organization IDs (including leading zeros), medicine/barcode keys, lot balances, transactions, and document references.
9. Complete cross-organization/RLS, role, session, concurrency, retry/idempotency, report, webhook signature, backup/restore, and browser security tests.
10. Only then request user approval for cutover. Never delete GAS assets until explicit acceptance and verified recovery.

### How to continue in a new ChatGPT chat
Paste this instruction:
"Continue DIP Stock full migration from GAS to Supabase + Cloudflare. Read the latest DIP Stock Supabase Migration/README.md on GitHub repository aofpatt/DIP, branch dip-stock-supabase-migration, before doing anything. Treat it as the handoff source of truth. Inspect the exact source files before making schema/code decisions. Continue from Next actions — resume here. Use connected tools where possible, free plans only, preserve all features/UI, and explain every user action step-by-step. Do not claim work is complete unless verified."

Repository file:
https://github.com/aofpatt/DIP/blob/dip-stock-supabase-migration/DIP%20Stock%20Supabase%20Migration/README.md
