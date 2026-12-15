# DIP Stock — Domain Model & ERD Proposal

**Status:** Draft v0.1 — design proposal only; not SQL and not deployed.  
**Date:** 2026-12-15  
**Depends on:** `docs/product/02-greenfield-product-spec-ux.md`

## 1. Modeling principles

- Model real domain concepts and lifecycles; do not mirror legacy Sheets.
- Separate platform identity, tenant membership, global medicine references, tenant catalogue configuration, stock lots, business documents, and immutable stock movements.
- Use UUID primary keys for internal entities. Preserve organization codes, medicine codes, barcodes, document numbers, and external IDs as text.
- All tenant-owned rows carry `tenant_id`; database RLS derives access from authenticated membership, never from a client-supplied tenant identifier alone.
- Persist timestamps as `timestamptz` in UTC; interpret/display business dates in `Asia/Bangkok`. Store expiry and document-effective dates as `date` where time-of-day is not meaningful.
- Use explicit numeric precision for quantities and money. Proposed defaults: `numeric(18,3)` for quantities and `numeric(18,4)` for unit prices; validate actual unit/conversion requirements before freezing.
- Historical stock movements are append-only. Corrections are compensating movements, not edits/deletes.
- Denormalized lot balance is a transactionally maintained cache; ledger remains the audit source. Reconciliation detects divergence.
- Separate secrets from ordinary settings. Database stores secret references/metadata only; secret values live in Supabase/Cloudflare secret stores.

## 2. Entity groups

### A. Platform identity and tenancy

| Entity | Purpose | Key relationships |
|---|---|---|
| `tenants` | Registered service unit / organization | 1:N memberships, catalogue settings, locations, lots, documents |
| `user_profiles` | Human identity independent of any one unit | 1:N tenant memberships, sessions/audit actor references |
| `tenant_memberships` | User's membership in a tenant, active state, role and scope | N:1 user, N:1 tenant |
| `platform_roles` / role grants | Central platform privileges, distinct from tenant roles | Assigned to platform identities |
| `auth_security_events` | Login, throttling, credential reset and session security events | N:1 user, optional tenant |
| `invitations` | Single-use, expiring account invitation | N:1 tenant, created/approved by user |

**Identity recommendation:** a human may belong to multiple tenants. The login identifier must be unambiguous. Prefer a tenant-aware sign-in (tenant code + username + credential) unless product owner chooses globally unique usernames. Do not rely on username-only lookup. Supabase Auth remains the identity/token issuer; a server-side credential gateway can preserve a username-oriented UX if required. Final mechanism must be validated against Supabase Free constraints and security review.

### B. Medicine reference and tenant catalogue

| Entity | Purpose | Key relationships |
|---|---|---|
| `medicine_references` | Stable optional global/reference medicine identity | 1:N tenant medicine entries |
| `tenant_medicines` | Tenant's usable catalogue entry and local policy | N:1 tenant; optional N:1 reference |
| `medicine_categories` | Controlled categories, global or tenant scoped | 1:N tenant medicines |
| `medicine_barcodes` | One or more identifiers/GTINs per medicine | N:1 tenant medicine; unique active barcode scope |
| `unit_definitions` | Canonical units and conversion metadata | Referenced by catalogue and movements |
| `medicine_aliases` (optional) | Alternate display/search names | N:1 tenant medicine |

A medicine's stable ID is the relational key. Names are mutable labels and must not be used as a foreign key or FEFO matching key. Decide central catalogue governance (global, tenant-owned, or hybrid) before SQL.

### C. Inventory and stock ledger

| Entity | Purpose | Key relationships |
|---|---|---|
| `stock_locations` | Physical store/room/cabinet within tenant | N:1 tenant; 1:N lots |
| `stock_lots` | Current lot-level balance and expiry/source attributes | N:1 tenant medicine and location; 1:N movements |
| `stock_documents` | Header for receive, issue, adjustment, expiry, opening balance, transfer | N:1 tenant; 1:N lines |
| `stock_document_lines` | Requested/processed quantity and price per document line | N:1 document; optional N:1 medicine/lot |
| `stock_movements` | Immutable signed quantity/value ledger | N:1 tenant, lot, document, line |
| `stock_idempotency_keys` | Durable replay protection for mutation requests | Unique tenant + operation + key |
| `stock_reconciliation_runs` | Balance/ledger comparison results | N:1 tenant; 1:N exceptions |
| `stock_reconciliation_exceptions` | Unbalanced lot or invalid ledger findings | N:1 run, optional lot |

**Core invariants**
1. A lot belongs to exactly one tenant medicine and one tenant location.
2. A movement's tenant, lot, medicine, document, and line references must agree.
3. Movement quantity is signed in a consistent base unit; RECEIVE/OPENING_BALANCE positive, ISSUE/EXPIRE negative, ADJUST sign derived from delta.
4. Lot balance update and movement insert occur in one PostgreSQL transaction.
5. A receive/issue/adjust/expire/opening document cannot be partially committed.
6. Issue transaction locks all affected lots in deterministic order, then rechecks expiry, active status, FEFO and available quantity.
7. FEFO compares canonical medicine identity and eligible lot expiry, not medicine name.
8. Idempotency stores operation and canonical payload hash; same key + same payload returns original result; same key + different payload is rejected.
9. Posted documents and movements are immutable. Reversal creates a linked compensating document/movement.
10. A lot with unknown expiry is explicitly marked unknown; it is not silently treated as a later expiry than all dated lots. Define FEFO behavior for unknown expiry before launch.

**Balance model:** maintain `stock_lots.on_hand_qty` as a cached balance updated only by trusted database functions. A reconciliation query computes the ledger sum per lot and flags differences. Do not allow client direct writes to lots or movements.

### D. Stock count and adjustments

| Entity | Purpose | Key relationships |
|---|---|---|
| `stock_count_sessions` | Count event with scope, snapshot and workflow status | N:1 tenant; 1:N count lines |
| `stock_count_lines` | Expected quantity, counted quantity, variance, evidence and reason | N:1 session, N:1 medicine/optional lot |
| `stock_adjustment_approvals` | Approval decision and actor for controlled variances | N:1 count/document |

Suggested count lifecycle: `DRAFT → IN_PROGRESS → SUBMITTED → APPROVED / REJECTED → POSTED`. Count snapshot semantics must be chosen: freeze expected balance at session start, or compare against balance at final submission with intervening movements shown separately. Recommended: snapshot at start and require reconciliation of movements occurring during the count before posting.

### E. Requisition and procurement

| Entity | Purpose | Key relationships |
|---|---|---|
| `requisitions` | Header for tenant request to a source organization | N:1 requesting tenant; source tenant reference if onboarded |
| `requisition_lines` | Medicine and requested/approved/fulfilled/received quantities | N:1 requisition; N:1 medicine reference/mapping |
| `requisition_events` | Immutable status/approval/fulfillment timeline | N:1 requisition |
| `procurement_plans` | Fiscal-year plan header | N:1 tenant; 1:N plan lines |
| `procurement_plan_lines` | Forecast, suggested quantity, override and rationale | N:1 plan, N:1 medicine |
| `supplier_sources` (optional) | External supplier/source registry | N:1 tenant or shared reference |

Requisition status belongs to the header but quantities/status must be tracked at line level to support partial receipt. Use separate source fulfillment records only if the source-side portal is approved for v1.

### F. Documents, files and audit

| Entity | Purpose | Key relationships |
|---|---|---|
| `document_sequences` | Per-tenant document prefix + fiscal-year sequence | N:1 tenant |
| `stored_files` | Private object metadata, bucket/path, checksum, MIME, size | N:1 tenant; optional document reference |
| `audit_events` | Append-only actor/action/entity/before-after metadata | tenant and actor references where applicable |
| `export_events` | Records sensitive report/document exports | N:1 tenant/user |
| `approval_events` | Step-up approval/dual-control evidence | Related entity and approver |

Document number generation must be transactionally serialized per tenant + document type/prefix + Thai fiscal year. Sequence allocation and document posting must be atomic. Never trust a document number supplied by the browser.

### G. Settings, notifications and integrations

| Entity | Purpose | Key relationships |
|---|---|---|
| `tenant_settings` | Non-secret tenant configuration with typed keys | N:1 tenant; unique tenant + key |
| `platform_settings` | Non-secret global configuration | Platform scoped |
| `notification_rules` | Thresholds, windows, recipients and channels | N:1 tenant |
| `notifications` | In-app messages and read state | N:1 tenant/user |
| `notification_deliveries` | Per-channel delivery attempts/status/retry | N:1 notification |
| `integration_connections` | Integration provider, enabled state, secret reference | Tenant or platform scope |
| `webhook_events` | Verified provider event IDs and processing state | Provider + event ID unique |
| `scheduled_jobs` / `job_runs` | Scheduled task configuration and execution history | Platform/tenant scope |

LINE channel tokens/secrets and AI provider keys must never be stored in client-readable tables. If secret references are stored in PostgreSQL, they point to server-side secret names only.

### H. AI assistant and operational support (phaseable)

| Entity | Purpose |
|---|---|
| `assistant_conversations` | Tenant/user-scoped conversation metadata |
| `assistant_messages` | Messages with retention policy and redaction |
| `ai_usage_events` | Token/cost/limit tracking without exposing provider secrets |
| `backup_runs` | Backup status, checksum, location reference, retention |
| `restore_drills` | Restore test date, environment, result and evidence |
| `system_health_events` | API, DB, storage, webhook and job incidents |

These entities may be deferred from the initial database migration if the corresponding features are phased out of v1.

## 3. Relationship map (conceptual)

```mermaid
erDiagram
  TENANTS ||--o{ TENANT_MEMBERSHIPS : has
  USER_PROFILES ||--o{ TENANT_MEMBERSHIPS : joins
  TENANTS ||--o{ TENANT_MEDICINES : configures
  MEDICINE_REFERENCES ||--o{ TENANT_MEDICINES : referenced_by
  TENANT_MEDICINES ||--o{ MEDICINE_BARCODES : identifies
  TENANTS ||--o{ STOCK_LOCATIONS : owns
  STOCK_LOCATIONS ||--o{ STOCK_LOTS : stores
  TENANT_MEDICINES ||--o{ STOCK_LOTS : stocked_as
  STOCK_DOCUMENTS ||--|{ STOCK_DOCUMENT_LINES : contains
  STOCK_DOCUMENT_LINES ||--o{ STOCK_MOVEMENTS : posts
  STOCK_LOTS ||--o{ STOCK_MOVEMENTS : ledger
  TENANTS ||--o{ STOCK_DOCUMENTS : owns
  TENANTS ||--o{ AUDIT_EVENTS : records
  TENANTS ||--o{ REQUISITIONS : requests
  REQUISITIONS ||--|{ REQUISITION_LINES : contains
  TENANTS ||--o{ PROCUREMENT_PLANS : plans
  PROCUREMENT_PLANS ||--|{ PROCUREMENT_PLAN_LINES : contains
```

The ERD is conceptual. Cardinality, optionality, source-tenant onboarding, and cross-tenant requisition references require policy decisions before implementation.

## 4. Proposed document and movement taxonomy

| Document type | Movement effect | Notes |
|---|---|---|
| `RECEIPT` | Positive | Creates or increases a specific lot; source and cost recorded. |
| `ISSUE` | Negative | Consumes lot quantities using FEFO allocation. |
| `ADJUSTMENT` | Positive or negative | Requires reason and approval policy; records variance. |
| `EXPIRY_WRITE_OFF` | Negative | Only for expired stock; requires evidence/reason. |
| `OPENING_BALANCE` | Positive | First-day counted stock; requires explicit approval and as-of date. |
| `TRANSFER_OUT` / `TRANSFER_IN` | Negative / positive | Defer unless multi-location/tenant transfer is required. |
| `REVERSAL` | Opposite of referenced movement | Corrects posted records without mutation/deletion. |

Document state proposal: `DRAFT`, `POSTED`, `VOIDED` (voiding only through an authorized reversal workflow). Do not permit direct deletion of posted documents.

## 5. RLS and authorization boundary proposal

1. Authenticated requests must carry a verified Supabase Auth JWT.
2. RLS resolves active tenant memberships and platform grants from trusted database rows tied to `auth.uid()`.
3. Client-provided `tenant_id`, role, actor ID, or approval state is never authoritative.
4. Tenant-owned SELECT/INSERT/UPDATE policies are explicit per table; no blanket policy for all tables.
5. Sensitive writes are exposed only through narrowly scoped Edge Functions or SECURITY DEFINER RPCs with fixed operation contracts.
6. Browser clients cannot directly insert stock movements, change lot balances, approve their own privileged action, edit audit events, or access secret references.
7. Central admin cross-tenant reads are separate policies and are logged. Central admin stock mutation is denied by default pending product decision.
8. Service-role credentials remain Edge Function secrets and are never shipped to browser.
9. RLS tests must include cross-tenant ID substitution, inactive membership, role downgrade, revoked session, and attempts to forge actor/tenant IDs.

## 6. Index and constraint candidates (not final)

- `tenant_memberships(user_id, tenant_id)` unique; indexes on active membership and tenant.
- `tenant_medicines(tenant_id, medicine_reference_id)` with carefully chosen nullable/unique semantics.
- `medicine_barcodes(barcode_normalized)` unique within the approved global/tenant scope.
- `stock_lots(tenant_id, tenant_medicine_id, expiry_date)` and lot-number search index.
- `stock_movements(tenant_id, lot_id, effective_date)`; immutable request/document lookup indexes.
- `stock_idempotency_keys(tenant_id, operation, idempotency_key)` unique.
- `document_sequences(tenant_id, document_type, fiscal_year)` unique.
- `tenant_settings(tenant_id, setting_key)` unique.
- `webhook_events(provider, provider_event_id)` unique.
- Check constraints for nonnegative lot balances, positive posted line quantities, valid state transitions, and movement/document type compatibility.
- Partial indexes for active records only where soft deletion is actually needed. Prefer explicit deactivation/state transitions for users and catalogue records over indiscriminate soft-delete flags.

## 7. Decisions still required

1. Login identity and credential form.
2. Global vs tenant-specific medicine catalogue governance.
3. Whether a tenant can have multiple physical stock locations in v1.
4. Base-unit and fractional quantity requirements.
5. Unknown-expiry lot behavior under FEFO.
6. Stock valuation method and whether unit cost is required on every movement.
7. Staff receive/issue permissions and adjustment approval thresholds.
8. Opening-balance approval policy.
9. Requisition source-side fulfillment scope.
10. Procurement plan approval lifecycle.
11. Whether offline operation is required.
12. Central admin's cross-tenant mutation permissions.

## 8. Explicit non-goals for schema v1

- No one-to-one legacy Sheets table replication.
- No import of legacy test users, PIN hashes, API secrets, test settings, or orphan workbook rows.
- No fabricated opening stock or transaction history.
- No generic arbitrary table/function dispatcher.
- No browser-side service-role access.
- No direct client writes to balances or ledger.
- No production SQL deployment until schema, auth and RLS are reviewed.

## 9. Next step

Create a decision register with recommended defaults and identify which choices are safe to defer. Then turn this proposal into a reviewed ERD/data dictionary and SQL migration plan. Keep all schema changes unapplied until review and security checks are complete.
