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
