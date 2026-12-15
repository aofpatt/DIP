# PostgreSQL Schema and RLS Design Decisions — Draft Only

**Status: design draft; not applied to Supabase.** This document defines design boundaries and decisions that must be settled before authoring the first SQL migration.

## Data model strategy
- Preserve the 15 legacy collections and all legacy fields in an import-compatible representation first; normalization may add relational structures where behavior requires them.
- Preserve legacy string IDs as `text` during initial import. Do not convert org codes, barcodes, document numbers, or generated IDs to integers/UUIDs.
- Keep `org_id` as text because legacy IDs include leading-zero facility codes and central/global records.
- Keep soft-delete/status semantics and timestamps needed for historical reconciliation.
- Use explicit foreign keys only after profiling orphans and defining delete/restore behavior; do not cascade-delete stock ledger or audit history.
- Numeric quantities and monetary fields should use exact `numeric` types, not floating point. Precision/scale must be chosen after profiling the live export.
- Preserve raw legacy values for malformed or ambiguous date/JSON fields during import; record row-level conversion errors instead of dropping data.

## Initial logical entities
1. `organizations`: tenant registry, organization code/name/address/signatory and notification settings.
2. `app_users`: legacy user profile, org membership, role, status, PIN migration metadata, and Supabase Auth user reference.
3. `medicines`: per-organization medicine/supply catalog, package/unit, min/max, price, barcodes and codes.
4. `inventory_lots`: per-organization lot, expiry, received/current quantity, cost and source metadata.
5. `stock_transactions`: append-only ledger; each line references a lot and request/document.
6. `documents`: metadata and private Storage object key; keep legacy URL only for migration/audit.
7. `procurement_plans`: fiscal year + medicine and legacy plan payload.
8. `audit_logs`: append-only actor/action/before/after/source.
9. `settings`: org-scoped and GLOBAL nonsecret settings only.
10. `registration_states`, `registration_requests`, `line_group_codes`: private registration and LINE linking workflow.
11. `notification_logs`: org-scoped notification and read state.
12. `external_sources`: per-org hospital/supplier source registry.
13. `hospital_requests` + `hospital_request_items`: normalize current repeated header/line rows while retaining legacy item IDs and document number.

## Authentication direction
- Preserve the username/PIN user experience, but do not preserve the legacy unsalted SHA-256 as the new credential format.
- Preferred design to validate: Supabase Auth identity per app user, with a server-only PIN gateway that maps normalized username to an internal synthetic Auth identity and derives a high-entropy Auth password using a server-side pepper/KDF. On first successful legacy verification, create/link the Auth identity and retire the legacy hash.
- Do not place PINs or derived Auth passwords in browser storage, logs, GitHub, or public user metadata.
- RLS must identify the caller using a verified Supabase Auth JWT and resolve org/role from trusted `app_users` rows, not client-provided JWT metadata or request body.
- If Supabase Auth cannot preserve the existing UX within current Free plan limits, stop and compare a custom session model before implementing. Do not quietly weaken RLS.

## RLS boundary
- Enable RLS on every tenant/private table.
- Default deny for `anon`; authenticated policies derive the actor from `auth.uid()` and trusted app-user membership.
- Staff: own organization data only; resource-specific write permissions.
- Org admin: own organization administration and allowed catalog/inventory controls.
- Central admin: cross-organization access only for explicitly permitted operations.
- Global secrets and integration credentials are never selectable by browser clients; only Edge Functions may access secret storage.
- Audit logs are append-only to application roles; no ordinary update/delete policy.
- Registration and LINE webhook tables are inaccessible to ordinary browser clients; use narrowly scoped Edge Functions.
- Edge Functions repeat role and tenant checks even when RLS is enabled.

## Transaction boundaries
- Receive, issue, adjust/expire, and hospital-request receipt updates must be database transactions.
- Use deterministic lot lock ordering, row-level locks, and `quantity >= 0` constraints.
- Persist idempotency keys durably with a unique constraint and canonical request hash.
- Generate document numbers with a transaction-safe sequence keyed by org, document prefix, and fiscal year.
- Audit critical business mutations in the same transaction.
- Use RPC/SQL functions for atomic stock operations; do not perform a multi-step read-modify-write sequence from browser JavaScript.

## Unresolved gates before SQL
1. Inspect live GAS data export and quantify duplicates, nulls, malformed dates, and orphan references.
2. Confirm whether usernames are globally unique; current login searches by username without org-code filtering.
3. Confirm exact roles and permissions for every endpoint.
4. Confirm whether Supabase Auth synthetic identities and session policies work under current project settings and Free plan.
5. Determine quantity/price precision from actual data.
6. Confirm storage size, backup retention and scheduler requirements against current Free quotas.
7. Confirm normalized hospital request mapping and legacy document URL handling.
