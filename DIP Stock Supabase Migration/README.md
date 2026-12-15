# DIP Stock — New System Development

**Authoritative project direction (confirmed by user, 2026-12-15): this is a greenfield rebuild, NOT a migration/re-host of the legacy application.**

Status: a test deployment is live on Cloudflare Pages and the Supabase database foundation is deployed. The application is NOT production-accepted: first-owner bootstrap and browser-level acceptance tests remain outstanding.
The legacy GAS/Sheets application is a reference for requirements, workflows, domain rules, and feature discovery only. Build a new database model, backend, and new web UI. Do not mechanically port the old schema or preserve the old UI.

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


## Continuous development and future maintenance standard

This repository and this migration branch are the durable project handoff. A chat conversation is not the source of truth.

### Required repository structure (create incrementally; do not invent source before audit)

- `README.md`: current project status, decisions, verified checkpoint, next actions, risks, and new-chat handoff.
- `docs/source-audit/`: source inventory, function/API map, data dictionary, behavior notes, and parity checklist.
- `supabase/migrations/`: ordered, timestamped SQL migrations. Never rewrite an already-applied migration; add a forward migration.
- `supabase/functions/`: Edge Functions, one clearly bounded API responsibility per function.
- `src/`: frontend and typed API client, preserving the approved legacy UI.
- `tests/`: authorization, tenant isolation, business rules, concurrency, idempotency, and UI/API parity tests.
- `scripts/`: repeatable, non-destructive import, reconciliation, backup, and restore tooling.
- `CHANGELOG.md`: user-visible changes grouped by release.
- `docs/operations/`: deployment, secrets rotation, backup/restore, rollback, incident response, and release runbooks.

### Branch and release rules

1. Keep `main` as the stable production/source baseline. Continue migration work on `dip-stock-supabase-migration`; use short-lived feature branches for isolated changes when practical.
2. Every change must be committed with a meaningful message. Never overwrite the only known-good version.
3. Database changes must be additive/forward-only migrations with preconditions and rollback/recovery notes. Test against a disposable/test environment before production.
4. Require source review, automated tests, security checks, and a backup checkpoint before release.
5. Tag verified releases (for example `v1.0.0`, then semantic version increments). Record the deployed commit SHA and database migration version.
6. Keep a deployment ledger: date, environment, commit SHA, migration version, test result, operator, and rollback target.
7. Never store secrets, service-role keys, LINE credentials, Gemini keys, PINs, or real facility/patient data in this public repository.

### Mandatory end-of-session checkpoint

Before ending any substantial work session or changing chats, update this README with:
- current milestone and exact status (planned / in progress / implemented / tested / deployed);
- files changed and commit SHA;
- tests run and their actual results;
- decisions made and unresolved questions/risks;
- exact next action, including required user action if blocked;
- current Supabase project state and Cloudflare deployment state;
- confirmation that legacy GAS remains untouched.

A new chat must first read this README from the migration branch, inspect the current repository state and exact source files, then continue from the recorded next action. Do not rely on chat memory or an old summary when repository evidence is available.

### Verified source audit checkpoint — 2026-12-15

The exact two source attachments were reopened and inspected in this session:
- `Code DIP Stock(1).txt`: 3,606 physical lines, 210,328 characters; 189 top-level named function declarations found by the current declaration scan.
- `index DIP Stock.txt`: 5,372 physical lines, 439,127 characters; exactly 2 textual `google.script.run` occurrences, both in the server bridge `srvRaw()`.
- The README's earlier count of 190 backend functions does not match this scan (189 declarations). This discrepancy must be reconciled by checking other declaration forms/callbacks before treating either number as final.
- Confirmed source SCHEMA contains 15 logical collections: Organizations, Users, Medicines, Inventory, Transactions, Documents, Procurement, AuditLogs, Settings, RegistrationStates, RegistrationRequests, LineGroupCodes, NotificationLogs, ExternalSources, HospitalRequests. Exact columns must be extracted into the data dictionary and checked against every read/write path.
- Confirmed backend references GAS services including SpreadsheetApp, DriveApp, PropertiesService, CacheService, LockService, ScriptApp, UrlFetchApp, HtmlService, ContentService, and Utilities. Each dependency needs an explicit replacement/retirement mapping.
- Confirmed Supabase public schema is still empty at this checkpoint. No schema or application data has been deployed.
- No Cloudflare project/deployment has been created. No credentials or production data have been migrated. GAS remains untouched.

### Immediate next action

Complete the source audit before designing or applying SQL: extract every SCHEMA column, trace all backend reads/writes and frontend `srv()/srvRaw()` call names, identify dynamic dispatch and background triggers, then publish a verified function-to-API matrix and data dictionary. Do not apply database changes until that review is complete.


### Source audit — API bridge and exact schema extraction (continued 2026-12-15)

The frontend bridge has three call wrappers: `srvRaw(fn)`, `srv(fn)`, and `srvT(fn, ms)`. `srv()` prepends the session token. The frontend's statically discoverable call set contains 58 names, including a generic `fn` parameter; this is not yet a complete endpoint inventory because calls can be dynamically dispatched.

A critical dynamic path was confirmed: the offline transaction queue persists a function name in each queued item and later calls `srvT(it.fn, 90000, it.payload)`. Therefore, migration must preserve an explicit allowlisted mapping for queued receive/issue/adjust operations and a safe migration/expiry strategy for old browser-local queued payloads. Do not implement a generic arbitrary-function HTTP dispatcher.

The exact legacy SCHEMA column counts are:
- Organizations (18): org_id, org_code, org_name, org_address, head_name, head_position, officer_name, officer_position, near_expiry_days, notify_low, notify_near, notify_exp, line_token, line_userid, line_group_id, status, created_at, deleted_at.
- Users (15): id, org_id, username, full_name, position, duty, role, pin_hash, status, created_at, last_login, deleted_at, line_user_id, email, phone.
- Medicines (17): id, org_id, type, medicine_name, category, medicine_type, package_size, unit, min_stock, max_stock, price_per_unit, barcode, medicine_code, note, transaction_date, status, deleted_at.
- Inventory (20): id, org_id, type, medicine_id, medicine_name, barcode, lot_number, expiry_date, receive_date, quantity, received_qty, price_per_unit, unit, source_org, receiver, delivery_note, receive_no, transaction_date, status, deleted_at.
- Transactions (21): id, org_id, type, action, medicine_id, medicine_name, quantity, unit, lot_number, expiry_date, staff_name, dept, price_per_unit, total_value, remark, doc_no, ref_id, transaction_date, status, deleted_at, request_id.
- Documents (9): id, org_id, type, doc_name, file_url, category, transaction_date, status, deleted_at.
- Procurement (9): id, org_id, type, fiscal_year, medicine_id, plan_data_json, transaction_date, status, deleted_at.
- AuditLogs (12): id, ts, org_id, user_id, user_name, role, action, module, record_id, before_json, after_json, source.
- Settings (3): org_id, key, value.
- RegistrationStates (6): token, line_user_id, line_display_name, created_at, used, used_at.
- RegistrationRequests (14): id, line_user_id, line_display_name, full_name, position, org_id, duty, username, pin_hash, status, requested_at, decided_at, decided_by, note.
- LineGroupCodes (6): code, group_id, created_at, claimed, claimed_org_id, claimed_at.
- NotificationLogs (9): id, ts, org_id, level, title, message, module, link_page, read.
- ExternalSources (6): id, org_id, name, status, created_at, deleted_at.
- HospitalRequests (26): id, org_id, doc_no, request_date, fiscal_year, source_org, category, requester, approver, notes, medicine_id, medicine_name, package_size, unit, stock_qty, avg_monthly, suggested_qty, request_qty, received_qty, catalog_price, hospital_price, receive_doc_nos, status, created_at, updated_at, deleted_at.

These are legacy sheet headers, not a proposed SQL schema. SQL types, nullability, primary keys, uniqueness, foreign keys, indexes, enum/check constraints, and RLS remain undecided until all code paths and existing data semantics are traced.


## Source audit checkpoint — 2026-12-15 (continued)

### Files added to the migration branch
- `docs/source-audit/01-function-inventory.md` — lexical named-function inventory and preliminary operation groups.
- `docs/source-audit/02-frontend-api-bridge.md` — exact legacy bridge behavior, literal frontend operation names, and offline queue dynamic-dispatch risk.
- `docs/source-audit/03-gas-dependencies.md` — GAS service occurrence counts and replacement concerns.

Commits:
- Function inventory: `42614561912dbd7fdd7a7b313c90b8e6cc6a57ce`
- Frontend API bridge: `4cc93ff4e3d5de59bde4d756585ea9cabc9ee264`
- GAS dependencies: `5a4178c598ed1471ad459a9c9084ca47211968f8`

### Verified additional findings
- Both exact uploaded source files are accessible in the current session runtime; no re-upload was required.
- Backend source is 3,606 physical lines / 265,225 bytes in the current mounted attachment.
- Frontend source is 5,372 physical lines / 527,002 bytes in the current mounted attachment.
- Current lexical scan finds 190 named `function name(...)` declarations across all scopes. A line-anchored scan finds 68; nested declarations account for why that narrower scan is not a complete count. The previous 189 count is superseded by the current 190 lexical result, but declarations still need classification into public operations, nested helpers, and callbacks.
- Static frontend scan finds 57 unique literal bridge operation names. Variable-based invocation is also present.
- GAS service occurrence counts in the backend: SpreadsheetApp 12, DriveApp 2, PropertiesService 1, CacheService 3, LockService 11, ScriptApp 18, UrlFetchApp 2, HtmlService 4, ContentService 6, Utilities 33.
- The offline queue replays persisted function names dynamically; migration requires an explicit allowlist and compatibility handling, never a generic arbitrary-function dispatcher.

### Status and boundaries
- Source audit: **in progress**, not complete.
- SQL schema/RLS: **not designed or applied**.
- Edge Functions: **not implemented or deployed**.
- Frontend conversion: **not started**.
- Cloudflare: **no project/deployment**.
- Supabase: existing Free project remains provisioned; no application schema/data/secrets deployed.
- GAS: **untouched**.

### Next exact actions
1. Trace each of the 57 frontend operation names to its backend function: arguments, output shape, authorization, org scope, tables read/written, errors, and side effects.
2. Inspect all offline queue producers and confirm exact allowed operations/payload format.
3. Trace every backend read/write path against the 15 SCHEMA collections; extract a verified data dictionary including field semantics, null/blank behavior, identifiers, and soft-delete/status behavior.
4. Trace all GAS service call sites, scheduled triggers, LINE webhook, PDF/print/Excel generation, Drive backup behavior, and Gemini calls.
5. Publish the complete function-to-API matrix and parity checklist. Only then propose PostgreSQL schema/RLS for review.
6. Before the next substantial checkpoint, update this README with exact progress, tests, commit SHAs, and any blockers.



## API signature audit checkpoint — 2026-12-15

### New artifact
- `docs/source-audit/04-api-signature-map.md` maps all 57 unique literal frontend operation names to their backend signatures and source line numbers, plus frontend call-site line numbers.
- Commit: `4a80a55d8dea8bdf6973b1a54e6541ff8018f9c2`.

### Additional verified risks
- `writeRecord(token, payload)` is a generic table/mode/record mutation interface; do not reproduce as unrestricted generic database write.
- `restoreRecord` and `purgeRecord` accept a sheet/table name; enforce strict allowlists or replace with typed operations.
- `getRegistrationInfo` and `submitRegistration` are public registration-token flows, distinct from authenticated session operations.
- `loginUser` is a credential entry point without session token; design credential migration and throttling separately.
- `ping` is unauthenticated and exposes legacy DB readiness metadata; reassess public health response.
- `doBackup`, `doTrigger`, `resetOrgData`, and global configuration functions are high-impact and require verified role gates, audit and confirmation.
- Backend `markNotificationRead` exists but was not found in the 57 literal frontend operation names; determine whether unused, dynamic or obsolete.

### Current milestone
- Function declaration inventory: **implemented as lexical index; semantic classification still in progress**.
- Frontend API bridge inventory: **implemented**.
- Literal API signature/call-site map: **implemented**.
- GAS dependency occurrence inventory: **implemented**.
- Full behavior/data access audit: **in progress**.
- Database schema/RLS/API implementation: **not started**; no SQL has been applied.
- Supabase and Cloudflare state unchanged; no application data or secrets deployed.
- Legacy GAS remains untouched.

### Next exact action
Trace the 57 operations' complete implementations for authorization, organization scope, read/write tables, input validation, return shapes, idempotency and external side effects. Then trace the remaining backend-only functions and each individual GAS service call site. Continue with the verified data dictionary and test/parity matrix. Do not apply SQL until this evidence is complete.


## Full static source-audit checkpoint — 2026-12-15 (continued)

### Verified source scan
- Reopened the exact uploaded backend and frontend attachments through Files.
- Backend source: 3,606 physical lines; parser found 190 unique top-level named function declarations.
- Frontend source: 5,372 physical lines; 57 distinct literal names in `srv()`, `srvRaw()`, and `srvT()` calls.
- Four additional dynamic maintenance names are dispatched through `mtRun_()`: `repairStructure`, `getReadinessCheck`, `checkUserHealth`, and `syncLineWebhook`.
- Extracted exact column headers for all 15 legacy SCHEMA collections.
- Confirmed offline queue replays a stored function name; migration must use a strict allowlist for stock operations, not generic dispatch.

### New audit artifacts
- `docs/source-audit/05-full-function-catalog.md`
- `docs/source-audit/06-data-dictionary.md`
- `docs/source-audit/07-api-mapping.md`
- `docs/source-audit/08-gas-replacement-matrix.md`
- `docs/source-audit/09-risk-register.md`

### Scope and limits
These are static source inventories and migration planning artifacts, not a claim that every business rule has been fully behavior-tested. In particular, live data profiling, full read/write semantic tracing, output fixture capture, and end-to-end test evidence remain outstanding. No SQL schema has been applied.

### Next work
1. Complete semantic tracing of every data mutation and all role/tenant checks, especially stock receive/issue/adjust, organization/user administration, registration, LINE webhook, backup, and reset.
2. Produce route contracts with request/response schemas and authorization rules.
3. Profile actual legacy data (without modifying it) before choosing SQL types/constraints.
4. Review and approve normalized PostgreSQL schema and RLS before applying migrations.

### Infrastructure status
- Supabase project remains `dip-stock` (`eqavgpzncnfdqvkgwywc`); no application schema/data has been deployed.
- Cloudflare remains unprovisioned.
- No paid resources were created.
- Legacy GAS deployment and Sheets remain untouched.


## Business-rule trace checkpoint — 2026-12-15

Added source-traced contracts:
- `docs/source-audit/10-stock-transaction-contract.md`: receive, issue, adjust/expire, idempotency, hospital request receipt effects, rollback behavior, and target ACID requirements.
- `docs/source-audit/11-auth-session-contract.md`: PIN login, session invalidation, tenant resolution, role checks, and target security requirements.

Important source findings:
- Current session TTL is refreshed on every authenticated request; it is an 8-hour inactivity/sliding timeout, not a strict absolute 8-hour lifetime.
- `saveReceive` and `saveIssue` have no explicit role check in their function bodies beyond authentication and organization scope; `saveAdjust` requires org_admin or central_admin.
- Medicine catalog writes through `writeRecord` require org_admin; central_admin is not allowed through that path.
- Legacy stock writes rely on a global ScriptLock and compensating rollback. Target implementation must use PostgreSQL ACID transactions and row-level locks.
- Legacy FEFO comparison uses exact medicine name matching; decide canonical medicine identity only after profiling duplicates and missing IDs.
- Hospital request received quantities and statuses are updated inside the receive workflow and must be atomic with inventory/ledger writes.

No SQL schema or data has been deployed. Supabase currently reports ACTIVE_HEALTHY with no public tables, no Edge Functions, and no migrations. Cloudflare remains unprovisioned. GAS remains untouched.


## Data-access trace checkpoint — 2026-12-15

Added `docs/source-audit/12-data-access-mutation-matrix.md`, a static trace of authentication markers, explicit role gates, literal collection references, and write primitives across backend functions. This is a discovery aid, not a final authorization proof; indirect helper access and dynamic table references still require manual review.

Current verified infrastructure remains unchanged: Supabase ACTIVE_HEALTHY, public schema empty, no Edge Functions, no migrations; Cloudflare not provisioned; no paid resources created; GAS remains untouched.


## Route parity and schema design checkpoint — 2026-12-15

Added:
- `docs/source-audit/13-route-and-feature-parity-test-plan.md`: route groups, legacy workflows, negative authorization tests, and PDF/print/Excel/UI parity gates.
- `docs/source-audit/14-postgres-schema-rls-design-draft.md`: logical model, tenant/RLS boundaries, auth direction, ACID transaction requirements, and explicit blockers before SQL.

The schema document is intentionally a draft and has not been applied. The missing prerequisite is a non-destructive export/profile of actual GAS rows. Without it, SQL type precision, uniqueness, nullability, foreign keys, malformed legacy values, and import mappings cannot be verified. Do not fabricate those facts or cut over on an unprofiled schema.


## Free-tier and data-access checkpoint — 2026-12-15

Added operations documents:
- `docs/operations/15-free-tier-operational-limitations.md`
- `docs/operations/16-legacy-data-export-import-runbook.md`

A Supabase development branch cost quote returned US$0.01344/hour, so no branch was created under the user's free-only rule. Supabase Free excludes automatic backups and branching and may pause after one week of inactivity; application-managed backup/restore and operational checks are mandatory. Cloudflare static asset delivery can remain on the free path; avoid Worker proxy logic unless needed.

**Live workbook profile is now available:** see `docs/operations/17-live-workbook-data-profile.md`. The user confirmed that `Inventory` and `Transactions` are genuinely empty because the system has not entered operational use and has only undergone limited exploratory testing. This is expected, not an incomplete export. No stock-lot or transaction history needs to be migrated; do not fabricate rows. Plan an approved opening-balance workflow for the future operational start. Remaining blockers include duplicate usernames, duplicate Settings keys, orphan/test references, and reconciling the extra sheets/columns against deployed source.


## Live workbook profiling checkpoint — 2026-12-15

The user supplied `ระบบ DIP Stock.xlsx`. The workbook was opened and profiled read-only. Raw values, credentials, PIN hashes, personal details, and organization identifiers were not copied into this public repository.

### New artifact
- `docs/operations/17-live-workbook-data-profile.md`
- Commit: `2ec6ee5d415c530b8e833fe85220ec436973bbe6`

### Verified aggregate findings
- Workbook has 18 visible sheets: the 15 legacy collections plus `HospitalRequestItems`, `Staff`, and `Org`.
- Row counts: Organizations 14; Users 27; Medicines 213; AuditLogs 280; Settings 1,504; RegistrationStates 4; RegistrationRequests 4; LineGroupCodes 1; NotificationLogs 4; ExternalSources 1; HospitalRequestItems 1. HospitalRequests, Inventory, Transactions, Documents, Procurement, Staff, and Org contain zero data rows.
- Inventory and Transactions are empty, and the extra `Medicines.initial_stock` column is blank for all 213 medicine rows. Therefore this workbook does not establish any current lot balances, on-hand stock, or transaction history.
- There are two case-insensitive duplicate username groups (10 user rows total), each spanning two organizations; all rows in those groups are org_admin. Username cannot be treated as globally unique without changing/disambiguating the legacy login behavior.
- Users has 27 populated legacy PIN hashes; RegistrationRequests has 4 more. Four Users rows have blank org_id; one populated Users org reference does not match an Organizations row.
- Settings has 20 distinct keys, 29 blank org_id rows, and 88 duplicate (org_id,key) pairs (84 tenant, 3 GLOBAL, 1 blank scope). Four duplicate pairs have conflicting values.
- The workbook contains non-empty LINE channel secret, LINE access token, and Gemini API key values. Values were not disclosed or committed. Treat credentials as sensitive; rotate if active.
- One HospitalRequestItems row is orphaned from the empty HospitalRequests parent sheet and stores org_id as a number rather than text.
- Medicines has no populated barcode or medicine_code values; all 213 records belong to one organization.
- AuditLogs JSON values inspected were valid. Medicine unit prices have one- or two-decimal precision; the single HospitalRequestItems avg_monthly_use value has 16 decimal places. A small number of user profile values have non-string types.
- Header additions were found in Medicines, Inventory, and HospitalRequests; three additional sheets need source-code usage tracing.

### Consequences
- Do not finalize stock table constraints, balances, stock import, or production cutover from this workbook.
- Confirm whether the empty Inventory and Transactions tabs genuinely reflect the live GAS spreadsheet at export time or whether the export is incomplete.
- Resolve duplicate usernames, duplicate Settings keys, orphan references, and the additional sheets before finalizing schema and import rules.
- Do not upload the original workbook or raw data to public GitHub.

### Status after profiling
- Live workbook structural/data-quality profile: **implemented** (read-only; aggregate report only).
- PostgreSQL schema/RLS: **draft only; not applied**.
- Supabase: existing Free project remains provisioned; no application tables/data/secrets deployed.
- Cloudflare: no project/deployment.
- Legacy GAS and Google Sheets: untouched.
- No paid resources created.

### Next exact action
Ask the user to confirm whether Inventory and Transactions were truly empty in the live spreadsheet at export time. If not, request a corrected minimized export with stock lots and transaction ledger present and all credentials, PIN hashes, personal contact details, and LINE identifiers removed. If they were genuinely empty, establish a separate approved opening-balance and historical-import strategy before any stock cutover.


## User confirmation and data-profile checkpoint — 2026-12-15

The user confirmed that the live `Inventory` and `Transactions` sheets are genuinely empty: DIP Stock has only recently been completed, is not yet in operational use, and has only undergone limited exploratory testing. This is expected, not an export failure.

### Updated migration decision
- No stock lots, on-hand balances, or transaction history need to be migrated from the current workbook.
- Do not create synthetic Inventory or Transactions rows.
- Migrate only validated master/configuration data and approved account data.
- Define an explicit opening-balance workflow for the point when the unit begins using the new production system.
- Keep test/orphan rows quarantined until their intended disposition is confirmed.

### Current remaining data blockers
1. Resolve the two duplicate username groups and define an unambiguous login identity across organizations.
2. Resolve duplicate `Settings(org_id,key)` pairs, including conflicting values, before defining uniqueness/upsert rules.
3. Decide the disposition of the orphan `HospitalRequestItems` row and test-scope user/settings records.
4. Trace `HospitalRequestItems`, `Staff`, `Org`, and workbook-only columns against the exact deployed source and UI.
5. Complete the typed import mapping and credential-reset/migration design.

### Current status
- Live workbook profile: **implemented** (read-only; sanitized aggregate report).
- Empty Inventory/Transactions confirmation: **confirmed by user**.
- PostgreSQL schema/RLS: **draft only; not applied**.
- Edge Functions/frontend migration: **not implemented**.
- Supabase: Free project remains provisioned; public schema remains empty; no application data or secrets deployed.
- Cloudflare: no project/deployment.
- Legacy GAS and Google Sheets: **untouched**.
- No paid resources created.

### Next exact action
Continue source tracing for the extra sheets and schema drift, then resolve identity/settings/test-record policies before preparing the first SQL migration. Do not ask for another stock export; the user has confirmed the stock sheets are intentionally empty.


## Workbook schema-drift trace checkpoint — 2026-12-15

Added `docs/operations/18-workbook-schema-drift-trace.md` (commit: 5b88433a768327f29e1436dc8f5592476b2da937). Compared the 18-sheet workbook against the exact supplied Code.gs `SCHEMA` and frontend/backend source using static exact-name searches.

### Verified findings
- `HospitalRequestItems`, `Staff`, and `Org` are workbook-only sheets; no exact-name references were found in the supplied Code.gs or index.html.
- `initial_stock`, `image_base64`, and the extra HospitalRequests columns `request_type`, `destination`, and `remark` are workbook-only relative to the supplied Code.gs SCHEMA; no exact-name references were found in the supplied application source.
- `HospitalRequestItems` has one orphan test row; the other two extra sheets are empty.
- The supplied Code.gs uses a flat HospitalRequests data model. Do not model the new database around the workbook-only HospitalRequestItems sheet without a newer authoritative source version or explicit product decision.

### Decision boundary
This is a static comparison to the exact files supplied in this conversation, not a runtime test or proof about unpublished/newer deployed code. Confirm that these files are the authoritative deployed version before freezing the schema. No SQL, Supabase data, Cloudflare deployment, or GAS changes were made.

### Next exact action
Continue tracing the 57 frontend API operations and their full backend behavior, then draft the normalized SQL schema/RLS from the confirmed source contract and validated data. Keep workbook-only test residue quarantined.


## Authoritative scope decision — greenfield rebuild (2026-12-15)

The user clarified the intended work:

> Build a new DIP Stock system. The existing system has not been used operationally; the supplied legacy files are for reference when creating a new system with a new database and a new website/UI. This is not a request to migrate the old system as-is.

This section supersedes earlier migration wording wherever it conflicts.

### What the legacy files are for
- `Code DIP Stock(1).txt` and `index DIP Stock.txt` are the latest source files supplied in this chat and are the reference baseline.
- Read them to discover required workflows, business rules, roles, validations, reports, integrations, and useful feature behavior.
- Re-evaluate and improve the data model, API boundaries, security, and UX for the new system.
- Do not treat legacy Google Sheets headers or the old DOM/CSS/layout as mandatory specifications.

### New system scope
- New PostgreSQL schema designed around the actual domain and workflows, not a one-to-one copy of Sheets.
- New web application UI/UX; old UI is reference material only.
- New backend/API using Supabase Edge Functions and transactional database operations.
- Cloudflare-hosted web frontend, subject to free-tier-only constraints.
- Preserve important business capabilities after confirming them from the supplied source; improve known security and reliability weaknesses.

### Data strategy
- The old application has not entered operational use; the user confirmed Inventory and Transactions are genuinely empty and only limited exploratory testing was performed.
- No operational stock history or transaction ledger needs to be migrated.
- Do not bulk-import the workbook as a production migration. Treat it as a reference/test snapshot.
- Seed only approved reference/master data (for example, service units and medicine catalog) after cleanup and validation.
- Do not reuse legacy PIN hashes or import API secrets. Establish fresh credentials and secret configuration for the new system.
- Keep any test/orphan records quarantined or discard them only after an explicit disposition decision.
- Design a controlled opening-stock entry workflow for the new system's first operational day; do not fabricate opening balances.

### Superseded assumptions
- “Preserve the existing UI exactly” is no longer a requirement.
- “Migrate all legacy data” is no longer a requirement.
- “Reproduce the old 15-sheet schema” is no longer a requirement.
- Legacy GAS/Sheets remain untouched and can stay available as a reference until the new system is accepted. No cutover or deletion work is implied by this rebuild.

### Development principles
1. Finish source-based feature and business-rule discovery, then define the new product requirements and domain model.
2. Design the new UX and architecture before implementing the application.
3. Implement in vertical slices with acceptance criteria and tests.
4. Use free plans only; ask before any action that may create charges.
5. Never claim a feature is complete until implemented and verified.

### Current exact next action
Complete a structured requirements extraction from the supplied backend/frontend sources: feature catalogue, user journeys, business rules, roles/permissions, entities/relationships, integrations, reports, and operational requirements. Then produce a new-system product specification and domain model for review before writing production schema or application code.


## Initial requirements discovery checkpoint — 2026-12-15

Added `docs/product/01-legacy-reference-requirements.md` (commit: e18309e858d59313f22a441d663f98ed3cda6154). This is an initial source-derived feature/domain catalogue for the greenfield build, not a decision to port every legacy feature unchanged. It covers organizations/identity, medicine catalogue, lot inventory/ledger, procurement, hospital requests, LINE registration, notifications/scheduled alerts, DIP Buddy, reports, administration, documents/exports, authorization observations, known weaknesses, and remaining discovery work.

### Source/runtime check
The exact source attachments are present in the current runtime:
- `/mnt/data/Code DIP Stock(1).txt` — 3,606 lines, 265,225 bytes.
- `/mnt/data/index DIP Stock.txt` — 5,372 lines, 527,002 bytes.
- `/mnt/data/ระบบ DIP Stock.xlsx` — available for reference only.

No re-upload is needed in this session. The user explicitly confirmed these source files are the latest version. No GAS code, spreadsheet, Supabase schema/data, or Cloudflare deployment was changed by this requirements checkpoint.

### Next exact action
Complete screen-by-screen frontend discovery and detailed permission/workflow extraction. Then prepare the new product specification, target sitemap and UX, and domain model for approval before implementation.


## Greenfield product/UX discovery checkpoint — 2026-12-15

The user clarified the intended outcome: build a new DIP Stock product with a new database and new web application. The supplied GAS/HTML files are the latest reference sources only; do not mechanically migrate code, copy the Sheets schema, or preserve the old UI. The user also confirmed that Inventory and Transactions are genuinely empty because the legacy application has not been used operationally. No historical stock import is required; the new system needs an auditable opening-stock workflow.

### Source files re-accessed and verified
The two exact source files were retrieved from the user's Library (no re-upload required):
- `Code DIP Stock(1).txt`: 265,225 bytes, 3,606 lines.
- `index DIP Stock.txt`: 527,002 bytes, 5,373 physical lines in this retrieval (the prior checkpoint counted 5,372; line-ending/trailing-line counting explains the one-line difference).
The supplied source files remain the authoritative reference baseline as confirmed by the user.

### Screen/navigation discovery
The legacy frontend's current navigation was inspected. It contains:
- Overview/dashboard.
- Medicine catalogue, receiving, issuing, stock, lot/expiry, and stock count.
- Reports.
- User administration, unit settings, central administration, and audit log.
- User guide.
The report catalogue includes movement register, issue/receipt slips, hospital requisition, stock card, expiry, procurement plan, stock ratio, consumption, safety stock, fiscal-year summary, and fiscal-year comparison.

This is source discovery only. The new application sitemap is deliberately reorganized around tasks and workflows rather than copied one-for-one.

### New artifact
- `docs/product/02-greenfield-product-spec-ux.md`
- Commit: `f656c7b4a0b35a694502f0deab0d8bc44d43b20e`

The draft includes product principles, actors, proposed sitemap, detailed screen specifications, receive/issue/count/requisition journeys, a draft role matrix, acceptance criteria, open decisions, and recommended delivery sequence. It explicitly marks unapproved choices and does not authorize SQL or application implementation by itself.

### Current milestone/status
- Legacy source feature catalogue: **implemented as initial source-derived discovery**.
- Frontend navigation/report catalogue: **inspected**.
- Greenfield product/UX specification: **drafted; not approved**.
- Permission policy: **proposed draft; owner decisions outstanding**.
- Domain model/ERD: **not yet drafted/finalized**.
- PostgreSQL schema/RLS: **not implemented or applied**.
- Supabase Edge Functions: **none deployed**.
- Frontend application: **not implemented**.
- Cloudflare: **no project/deployment**.
- Supabase project remains Free and empty; no paid resources created.
- Legacy GAS deployment, source, Sheets, and backups: **untouched**.

### Corrections to previous handoff wording
- Do not ask the user to reconfirm that the source files are latest; the user has already confirmed this.
- Do not request another workbook/export. The existing workbook is a reference/test snapshot only, not a production migration source.
- This is a greenfield rebuild, not a production data migration or UI-preserving port.
- The user wants detailed, beginner-friendly instructions only for actions they must personally perform; use connected tools for supported work.

### Next actions — resume here
1. Continue from `docs/product/02-greenfield-product-spec-ux.md`; do not repeat source discovery.
2. Prepare a normalized domain model/ERD proposal with entities, relationships, lifecycle states, and invariants. Treat the legacy schema only as evidence, not as the design.
3. Produce a decision register separating safe defaults from product-owner decisions. Avoid blocking all progress on optional integrations.
4. After the domain model and permission policy are sufficiently resolved, prepare SQL migration v1 and RLS/RPC design for review. Do not apply schema until reviewed.
5. Implement the first vertical slice (auth + tenant onboarding + medicine catalogue) with tests, then stock transactions.
6. Keep all infrastructure on verified free tiers. Ask before any action that could incur a charge.
7. Keep GAS live and untouched. Do not disable, delete, or replace it until the new system passes acceptance and the user explicitly authorizes any transition.


## Domain model checkpoint — 2026-12-15

Added `docs/architecture/03-greenfield-domain-model.md` (commit: `67a4b5c97fa48e35816363a0ca5a11574db5644a`).

The proposal separates:
- platform identities, tenant memberships, and platform grants;
- global medicine references and tenant catalogue configuration;
- stock locations, lots, documents, document lines, immutable movements, and idempotency;
- count sessions and adjustment approvals;
- requisitions and procurement plans;
- document sequences, private files, audit/export events;
- settings, notifications, LINE/webhook events, scheduled jobs, AI usage, backups, and health events.

It includes conceptual ERD, movement taxonomy, core stock invariants, RLS boundaries, index/constraint candidates, open decisions, and explicit schema v1 non-goals. It is a design proposal only. No SQL migration has been written or applied.

### Current milestone/status
- Source-derived feature catalogue: **implemented as discovery documentation**.
- Frontend navigation/report discovery: **inspected**.
- Greenfield product/UX: **drafted**.
- Normalized domain model/ERD: **drafted; not approved**.
- Permission matrix: **proposed; owner policy choices remain**.
- SQL/RLS: **not implemented or applied**.
- Edge Functions/frontend: **not implemented**.
- Supabase Free project remains provisioned and empty; Cloudflare remains unprovisioned.
- No paid resources created; legacy GAS remains untouched.

### Next actions — resume here
1. Create a decision register with recommended defaults, required owner choices, and safe deferrals.
2. Refine the ERD and permission policy based on those decisions.
3. Prepare SQL migration v1 and RLS/RPC design for review; do not apply before review.
4. Build auth + tenant onboarding + medicine catalogue as the first tested vertical slice.
5. Continue to use free-tier services only; ask before any action that may incur charges.
6. Keep legacy GAS live and untouched until new-system acceptance and explicit owner authorization.


## Product decision register checkpoint — 2026-12-15

Added `docs/product/04-decision-register.md` (commit: `106e938432d9ecbeb6d70bde589867a401259350`).

The register proposes safe defaults for login identity, credential strength, catalogue governance, locations, quantity precision, stock valuation, FEFO handling for unknown expiry, central-admin scope, staff receive/issue permissions, opening stock, requisitions, procurement, count snapshots, offline behavior, approvals, and feature phasing. These are explicitly recommendations, not approved product decisions.

The five foundational owner choices before SQL v1 are:
1. Unit code + username + strong password login.
2. Hybrid catalogue (central reference + tenant-specific settings).
3. Staff may receive/issue; admins approve adjustments/expiry write-offs.
4. Moving weighted-average valuation, with lot costs retained.
5. Online-only core v1; LINE, DIP Buddy, full offline mutations, and source-side fulfillment phased later.

### Current status
- Product/UX specification: **drafted**.
- Domain model/ERD: **drafted**.
- Decision register: **drafted; awaiting owner decisions**.
- SQL/RLS/API: **not implemented or deployed**.
- Supabase remains Free and empty; Cloudflare not provisioned.
- No paid resources created; legacy GAS remains untouched.

### Next actions — resume here
1. Obtain/record the five foundational decisions above (the owner may accept all recommended defaults in one reply or change individual items).
2. Update product specification/domain model based on confirmed choices.
3. Prepare SQL v1, RLS policies and narrowly scoped transactional RPC contracts for review.
4. Only after review, apply the first schema migration to the existing Free Supabase project and verify it.
5. Build and test auth + tenant onboarding + medicine catalogue before stock transactions.
6. Preserve the legacy GAS system unchanged until new-system acceptance and explicit authorization.


## Owner decision confirmation + SQL/RLS design checkpoint — 2026-12-15

The product owner explicitly confirmed all five foundational decisions:
1. Login: service-unit code + username + password.
2. Medicine catalogue: central reference catalogue + tenant-specific configuration.
3. Staff: may receive and issue; stock adjustments require Admin approval.
4. Valuation: Moving Weighted Average, while retaining acquisition cost per lot.
5. V1: online-only core inventory first; LINE, DIP Buddy and offline capabilities are deferred.

Updated `docs/product/04-decision-register.md` to mark these choices confirmed.
- Decision register commit: `9fda4259faf7dc515f05f4db2f59687032213711`

Added `docs/architecture/05-sql-v1-auth-rls-design.md` (commit: `6942edee9d40fbda4f324e9dc2f6ddb693d5d111`). It specifies the initial PostgreSQL object boundary, tenant-aware authentication requirements, role model, RLS policy boundaries, moving weighted-average valuation contract, fixed stock RPC contracts, and security acceptance tests.

### Important implementation notes
- Supabase Auth password sign-in normally expects an email identifier. The design explicitly requires validating a secure server-side mapping/exchange for unit-code + username login before implementation; no unsupported custom JWT or unsafe synthetic identity assumption.
- Weighted average is stored at tenant-medicine level; actual receipt/lot costs remain preserved.
- Staff receive/issue permissions and admin approval for adjustments are confirmed and must be enforced server-side and by database policies.
- LINE, DIP Buddy and offline stock mutation are out of V1 scope; do not add their secrets, jobs or offline queue to the initial release.
- Multiple stock locations remain supported in the model, with one default location at tenant onboarding; finer policies can be finalized during the stock slice.

### Current milestone/status
- Owner's five foundational decisions: **confirmed**.
- Product/UX specification: **drafted; update to reflect confirmed scope is pending**.
- Domain model/ERD: **drafted; update to reflect confirmed scope is pending**.
- SQL v1 + Auth/RLS design: **review draft created; not executable/applied**.
- Supabase: **Free, existing project, schema still empty**.
- Edge Functions: **none deployed**.
- Cloudflare: **not provisioned**.
- Legacy GAS: **unchanged and remains available**.
- No paid resources or branches created.

### Next actions — resume here
1. Validate supported Supabase Auth flow for unit-code + username + password, without inventing a custom JWT or exposing service-role credentials.
2. Refine the first migration's exact constraints, enum definitions, helper-function ownership and RLS tests.
3. Produce an executable SQL migration v1 and automated policy tests for review; do not apply until review.
4. After review, apply schema to the existing Free Supabase project and verify with least-privilege test identities.
5. Build auth + tenant onboarding + medicine catalogue vertical slice, then stock transactions.
6. Keep Cloudflare/Supabase on free plans only. Ask before any action that may incur charges.
7. Do not modify, disable or delete legacy GAS until the new system passes acceptance and the owner explicitly authorizes transition.


## Implementation checkpoint — 2026-12-15 (foundation deployed)

### Confirmed owner decisions in force
- Login: service-unit code + username + password.
- Central medicine reference catalogue + tenant-specific settings.
- Staff may receive/issue; stock adjustments require Admin approval.
- Moving Weighted Average valuation with actual cost retained per lot.
- Online-only V1; LINE, DIP Buddy and offline mutation deferred.
- Greenfield rebuild. Legacy GAS/Sheets are reference only and remain untouched.

### Implemented and deployed
- Supabase project remains the existing Free project `eqavgpzncnfdqvkgwywc`, Singapore.
- Applied database migrations:
  - `foundation_v1`: 11 public tables, indexes, triggers, tenant membership/RLS model, bootstrap gate and login throttling functions.
  - `lock_valuation_columns`: browser roles cannot update average cost or valuation quantity.
  - `lock_identity_audit_tables`: browser roles cannot update memberships, insert audit events, or read platform grants/security events.
  - `private_rls_helpers`: moved SECURITY DEFINER authorization helpers to private schema and consolidated policies.
- Verified after migration:
  - 11/11 public tables have RLS enabled.
  - 20 RLS policies exist.
  - Authenticated cannot update `current_average_cost` or `valuation_quantity`.
  - Authenticated cannot insert audit events or update memberships.
  - Supabase issue checks returned no warning/critical findings at the latest check.
- Deployed Supabase Edge Functions:
  - `auth-login` v1 (JWT verification disabled by design for credential exchange; function performs its own credential checks).
  - `bootstrap-owner` v1 (JWT verification disabled by design; requires a one-time bootstrap secret).
- Added initial static web files in `web/`: `index.html`, `styles.css`, `app.js`, `config.js`. Public publishable key only; no service-role/secret key in frontend.
- Added SQL smoke-check script and migration files in repository.

### Implemented but not yet runtime-verified
- Tenant-aware login using the internal Supabase Auth identity mapping.
- First-owner bootstrap flow.
- Browser session and tenant workspace.
- Medicine catalogue read view.
- Frontend navigation and session behavior.

### Blockers / limitations (do not claim production-ready)
1. Edge Function secrets have not been configured. Required server-side values:
   - `SUPABASE_URL`
   - `SUPABASE_PUBLISHABLE_KEYS` (or supported legacy anon key variable)
   - `SUPABASE_SECRET_KEYS` (or legacy service-role variable)
   - `LOGIN_RATE_LIMIT_SECRET`
   - `ALLOWED_ORIGINS`
   - `BOOTSTRAP_SECRET` (bootstrap function only)
   The current connected Supabase toolset does not expose a secrets-management action. Do not place secrets in GitHub or frontend files.
2. Cloudflare Pages project creation was attempted for `dip-stock` but Cloudflare API returned HTTP 500 / unknown error. No Pages project or deployment is confirmed. Cloudflare docs recommend Workers Static Assets for new static sites; decide on the deployment route after the account/API failure is resolved.
3. No first owner, tenant, or medicine reference data has been created.
4. Auth/RLS have not yet been tested with distinct least-privilege user sessions. SQL structural/privilege checks passed; this is not equivalent to end-to-end tenant-isolation testing.
5. Frontend has not been browser-tested or deployed. No claim of a working production app.
6. Current first-admin bootstrap flow and rate-limit path require a full review/test before opening to users. Bootstrap secret must be strong, one-time and rotated/removed after setup.

### Repository files added
- `supabase/migrations/20261215000100_foundation.sql`
- `supabase/migrations/20261215000200_lock_valuation_columns.sql`
- `supabase/migrations/20261215000300_lock_identity_audit_tables.sql`
- `supabase/migrations/20261215000400_private_rls_helpers.sql`
- `supabase/functions/auth-login/index.ts`
- `supabase/functions/bootstrap-owner/index.ts`
- `tests/sql/foundation_security_smoke.sql`
- `web/config.js`, `web/index.html`, `web/styles.css`, `web/app.js`

### Exact next actions
1. Resolve Cloudflare Pages/Workers API provisioning failure; use the free static-assets route only. No paid service or add-on.
2. Configure Supabase Edge Function secrets through a supported secure dashboard/CLI path; never commit them.
3. Review and test bootstrap + login with a test tenant and least-privilege identities.
4. Fix any runtime issues, add tenant-isolation tests, and browser-test login/workspace/catalogue.
5. Continue stock domain migration: locations, lots, documents, immutable movements, atomic receive/issue, moving-average valuation, adjustments and approvals.
6. Add medicine reference seed/import only from a validated source; do not import legacy test accounts, stock, PIN hashes or secrets.
7. Keep README updated at each milestone. Do not retire or alter legacy GAS/Sheets without explicit approval.

### Infrastructure and safety status
- Supabase: Free, ACTIVE_HEALTHY; foundation deployed; no production users/data; no paid branches.
- Cloudflare: account connected; Pages project creation failed with HTTP 500; no deployment.
- GitHub: public repository; no secrets or private user/patient data committed.
- Legacy GAS, spreadsheets and backups: untouched.
- Cost: no paid resources intentionally created.


## Release checkpoint — 2026-12-15 (operational web build deployed)

### Current deployment
- Cloudflare Pages project: `dip-stock` (Free static hosting).
- Stable project URL: `https://dip-stock.pages.dev`.
- Latest production deployment: `248b5a89-a8e3-4cf1-8d5f-8e8436eb5a5f` (verified `success`).
- Deployment status verified: `success`.
- Latest uploaded assets: `index.html`, `styles.css`, `app.js` (55,387 bytes), `config.js`.
- Supabase project: `eqavgpzncnfdqvkgwywc` (Free, Singapore).
- Latest database state: 27 public tables; RLS enabled on all 27; 62 policies.
- Active Edge Functions: `auth-login` v6, `bootstrap-owner` v3, `manage-user` v3.
- Database migrations through `20261215001600` have been applied.

### Functional areas implemented in the current web build
- First-owner bootstrap form (one-time secret is carried in URL fragment and removed from browser address after loading).
- Login with service-unit code + username + password, Supabase Auth session stored in sessionStorage.
- Tenant dashboard and medicine catalogue.
- Central catalogue creation for the first platform administrator; unit-level catalogue linking.
- Multi-line stock receiving and issuing forms.
- Server-side FEFO issue allocation, moving weighted average valuation, lot costs, idempotent posting keys.
- Opening stock workflow for unit admins.
- Stock-on-hand, lot/expiry lists, expiry write-off request and dual-control approval.
- Adjustment request and approval with requester/approver separation.
- Hospital requisition multi-line form and request tracking.
- User administration (create, deactivate, role changes, password reset endpoint).
- Unit profile, report signatories, source settings, audit log.
- Twelve legacy report families are represented in the report hub; print/PDF and XLSX export pathways are present.

### Important limitations — not yet accepted as production-ready
- No tenant, owner account, medicine master data, or real inventory has been created. The first-owner setup is deliberately not completed with guessed service-unit information.
- Browser-level end-to-end testing with real test users and two tenants has not been completed. Do not treat the UI deploy status as proof that all business workflows pass.
- The current first release supports core stock workflows; stock count sessions, full requisition partial-receipt lifecycle, document archive uploads, barcode scanning, complete fiscal reconciliation and some report-specific filters still need implementation/verification.
- XLSX export and print views have been implemented but have not yet been validated against representative real records.
- Supabase lint currently reports six warnings for authenticated users executing SECURITY DEFINER RPCs. These RPCs are intentionally callable only because each performs its own `auth.uid()`, tenant-membership and role checks; they require continued security review and authenticated-session tests.
- No production backup/restore drill has been completed. Legacy GAS remains untouched.

### First-use setup
- The owner must complete the one-time bootstrap using the private setup URL delivered directly in the ChatGPT conversation. Never add that URL/token to GitHub, documentation, screenshots, or shared chats.
- During setup, enter the real service-unit code and name, choose the initial username and a strong password (12+ characters). The bootstrap credential is deleted from the database after successful setup.
- After successful setup, sign in through the stable project URL. The one-time bootstrap link must not be reused or shared.

### Safety / billing
- Only existing Supabase Free project and Cloudflare Pages Free static hosting are used.
- No paid Supabase branches, Workers add-ons, storage buckets, or other paid services were intentionally created.
- Legacy GAS project and its spreadsheets remain unchanged.


### Final verification checkpoint — 2026-12-15 07:23 UTC
- Re-deployed latest web assets to Cloudflare Pages; latest deployment ID `248b5a89-a8e3-4cf1-8d5f-8e8436eb5a5f`, stage `deploy=success`.
- Verified Supabase: 27/27 public tables have RLS; 62 RLS policies.
- Verified browser role cannot insert/update stock ledger rows or directly update tenant medicine valuation quantity / average cost.
- Verified three Edge Functions are active: `auth-login` v6, `bootstrap-owner` v3, `manage-user` v3.
- Verified no tenant or stock transactions exist yet; one hashed one-time bootstrap credential is present. Plaintext token is not stored in the database or repository.
- Remaining release gate: owner completes one-time setup, then execute real browser tests with owner/staff accounts, tenant isolation, stock receipt/issue, approval, reports, XLSX/print, and backup/restore before declaring full production acceptance.


## Cross-chat verification checkpoint — 2026-12-15 08:27 UTC

### Live infrastructure re-checked through connected services
- Git branch `dip-stock-supabase-migration` head: `e8131e95a1a6ee73108619e2ec12fc8e839a4962`.
- Supabase project `eqavgpzncnfdqvkgwywc`: `ACTIVE_HEALTHY`, PostgreSQL 17.12.
- Supabase public schema: 27 tables; all 27 report RLS enabled. Table row counts remain zero for tenant, identity, catalogue and stock data; `bootstrap_credentials` contains one row (do not expose its hash).
- Applied database migrations: 16, through `20261215001600_consume_bootstrap_secret`.
- Active Supabase Edge Functions: `auth-login` v6, `bootstrap-owner` v3, `manage-user` v3.
- Supabase issue scan: 6 warning findings for authenticated execution of six public SECURITY DEFINER RPCs. The current function definitions were inspected; each has a tenant-role check (and the stock posting functions also check `auth.uid()`). This is not a substitute for authenticated-session, cross-tenant, negative-authorization and concurrency tests. Keep this as an explicit security review gate; do not dismiss the warnings.
- Cloudflare Pages project `dip-stock` exists; stable URL `https://dip-stock.pages.dev`; production deployment `75f5f25e-3fb8-4be2-ad60-b54e19a15915` reports deploy stage `success`.
- Deployment metadata reports commit `5121c4eb58274c91d29f3560bac0562445bff7dd`, while the migration branch head is `e8131e95a1a6ee73108619e2ec12fc8e839a4962`. Verify deployed asset provenance before the next release; do not assume these SHAs are identical.
- Frontend config contains only the Supabase publishable key (public client key); no service-role key was found in that file.
- Bootstrap UI accepts the one-time secret in the form or via the URL fragment `#bootstrap=...`, and removes the fragment from browser history after loading. Bootstrap requires a real unit code/name, initial username, full name, and a password of at least 12 characters.
- No first tenant/owner has been created. Production acceptance tests have not been run.
- Legacy GAS, Sheets and Drive backups remain untouched. No paid resource was intentionally created.

### Security review observations
- The six current Supabase warnings concern: `approve_stock_adjustment`, `create_hospital_requisition`, `post_stock_issue`, `post_stock_receipt`, `submit_stock_adjustment`, and `submit_stock_expiry`.
- The inspected definitions enforce membership/role checks in their bodies. Before production use, test each RPC with no session, staff, unit admin, a different tenant's identity, and invalid tenant IDs; confirm no unauthorized reads or writes.
- Review idempotency under concurrent duplicate requests, especially adjustment/expiry submission paths, before claiming retry safety.
- No database changes were made during this verification checkpoint.

### Exact next actions — resume here
1. Owner completes the one-time first-owner bootstrap on `https://dip-stock.pages.dev` using the private one-time setup link/secret already delivered in the original conversation. If it is no longer available, stop and arrange a controlled one-time secret rotation; never paste the secret into GitHub, this README, screenshots, or public chat.
2. After bootstrap, confirm the owner can sign in and the tenant workspace/catalogue load correctly.
3. Create a separate least-privilege STAFF test user through the owner account; test owner/staff role boundaries and cross-tenant denial.
4. Run browser acceptance tests for receipt, issue, FEFO, idempotent retries, adjustments and expiry approvals, hospital requisitions, report filters, print/PDF and XLSX export. Use test data only.
5. Resolve or formally document the six SECURITY DEFINER advisor warnings after tests; run Supabase issue checks again.
6. Verify the deployed asset source/commit SHA against the migration branch before any further production deployment.
7. Continue implementing missing parity items and backup/restore drill. Keep all services within free quotas.
8. Do not cut over, disable or delete GAS until written owner acceptance and explicit authorization.

### Actions not taken in this checkpoint
- No bootstrap performed; no user/tenant/data created.
- No SQL migration or Edge Function redeployed.
- No Cloudflare deployment changed.
- No GAS, Sheets or Drive asset modified.
