# DIP Stock — SQL v1 Foundation & RLS Design

**Status:** Review draft only. Not executable and not applied to Supabase.
**Date:** 2026-12-15
**Confirmed owner decisions:** service-unit code + username + password; hybrid medicine catalogue; staff may receive/issue; admin approval for adjustments; online-only V1; moving weighted-average valuation with per-lot cost retention.

## 1. V1 database boundary

First vertical slice:
- Tenants, user profiles, tenant memberships and platform grants.
- Central medicine reference catalogue.
- Tenant-specific medicine configuration and barcode aliases.
- Tenant stock locations (support multiple; create one default on onboarding).
- Append-only audit events and security/login events.

Stock lots, documents, movements, counts and requisitions follow in the stock vertical slice. Do not import legacy test accounts, PIN hashes, workbook test rows, API secrets or fabricated stock history.

## 2. Proposed PostgreSQL objects

### tenants
UUID primary key; globally unique normalized unit_code; name, address, status (PENDING/ACTIVE/SUSPENDED), created_at, updated_at, activated_at. Unit code is uppercase-normalized and immutable after activation unless a controlled administrative workflow is approved.

### user_profiles
ID references auth.users; full_name, position, status, must_change_password, timestamps and last_login_at. Never store raw passwords, a second reusable password hash, or legacy PIN hashes.

### tenant_memberships
UUID primary key; tenant_id, user_id, tenant-scoped normalized username, role (UNIT_ADMIN/STAFF), status, activation/deactivation timestamps. Unique tenant_id + normalized_username and unique tenant_id + user_id. The same username may exist in different tenants.

### platform_grants
User ID + grant code, granted_by and created_at. PLATFORM_ADMIN is a separate platform grant, not a tenant role and not implicit access to tenant stock.

### medicine_references
Stable central medicine identity: reference_code, generic_name, display_name, dosage_form, strength, category_code, base_unit_code, is_active and timestamps. Centrally governed; tenant policies do not belong here.

### tenant_medicines
Tenant-specific reference link, local_code, local_name, enabled flag, min/max/reorder quantities, base unit, fractional-quantity setting, current_average_cost and valuation_quantity. Unique tenant + medicine reference unless a documented local-variant case is approved. Browser cannot write valuation fields.

### medicine_barcodes
Tenant medicine link, raw and normalized barcode, barcode type, primary/active flags. Enforce uniqueness in the approved tenant/global scope. Validate GTIN check digit only for GTIN-classified values.

### stock_locations
Tenant, location_code, name, default and active flags. Unique tenant + location_code; partial unique index permits at most one active default location per tenant.

### audit_events
Append-only identity key, optional tenant and actor, actor kind, action code, entity type/id, before/after JSON, request ID, source and timestamp. Redact secrets and unnecessary personal data before writing. No browser update/delete permissions.

### auth_security_events
Optional tenant/user, normalized username, event code, keyed source-fingerprint digest and timestamp. Never store raw password or unnecessary raw device/IP data. Rate limits must not create username-only denial-of-service lockouts.

## 3. Authentication design

User enters unit code, username and password. Frontend sends credentials over HTTPS to a dedicated auth-login Edge Function. The function normalizes identifiers, validates tenant and active membership, applies rate limits across account, tenant and source dimensions, then performs a server-controlled Supabase Auth exchange. On success it returns a standard Supabase Auth session. RLS derives identity from auth.uid() and trusted membership rows.

Supabase Auth password sign-in normally expects an email identifier. Do not assume a synthetic email alias is automatically safe or supported. Before implementation, validate a server-side identity mapping from tenant + normalized username to an Auth user and a server-side password grant, or another supported exchange that results in a verifiable Supabase JWT accepted by RLS. Do not store plaintext passwords or invent a custom JWT. If the supported Auth exchange cannot safely support the required UX within the free tier, stop and report the limitation.

Account rules:
- Tenant code is globally unique and resolves to exactly one active tenant.
- Username uniqueness is tenant-scoped.
- Same username may exist in different tenants.
- No legacy password/PIN hash reuse.
- Password change, reset, deactivation and session revocation are server-mediated and audited.

## 4. Role and permission model

Tenant roles: UNIT_ADMIN and STAFF. Platform grant: PLATFORM_ADMIN.

| Operation | UNIT_ADMIN | STAFF | PLATFORM_ADMIN |
|---|---|---|---|
| Read own tenant operational data | Yes | Yes | Cross-tenant overview only by default |
| Manage tenant users/settings | Yes | No | Platform management only |
| Receive stock | Yes | Yes | No direct tenant stock mutation |
| Issue stock | Yes | Yes | No direct tenant stock mutation |
| Enter count / request adjustment | Yes | Allowed if assigned | No |
| Approve/post adjustment or expiry write-off | Yes, with reason | No | No |
| Edit central medicine reference | No | No | Yes |
| Configure tenant catalogue settings | Yes | No | Reference governance only |
| Read tenant audit | Yes | No direct access | Authorized platform events only |

High-risk approval must enforce creator != approver. Platform admin cross-tenant stock mutation is denied by default.

## 5. RLS policy design

Enable RLS on every tenant-owned table before browser access. Small SECURITY DEFINER helpers with fixed search_path may implement:
- is_tenant_member(target_tenant)
- has_tenant_role(target_tenant, allowed_roles)
- has_platform_grant(required_grant)

Helpers derive caller identity only from auth.uid() and trusted membership/grant rows. Review function ownership, search_path, row_security behavior and EXECUTE privileges to avoid recursive RLS or privilege escalation.

Policies:
- Tenant members read only their tenant.
- Tenant admins manage memberships through protected operations, not unrestricted membership table updates.
- Authenticated users read active central medicine references; only platform grant mutates them.
- Tenant members read tenant catalogue, barcodes and locations; unit admins manage them.
- Staff cannot modify catalogue policy or cost valuation fields.
- Browser cannot insert/update/delete audit or security events directly.
- Browser cannot write stock movements or cached lot balances directly.
- Every mutation rechecks tenant active status, membership and role inside the transaction.
- No blanket USING true / WITH CHECK true policies; no client-supplied tenant ID can expand access.

## 6. Moving weighted-average valuation contract

For a posted receipt quantity q at unit cost c, prior valuation quantity Q and prior average A:

new_average = ((Q * A) + (q * c)) / (Q + q)

- Preserve actual receipt unit cost on each lot and receipt line.
- Update tenant medicine valuation quantity and current average cost atomically with receipt posting.
- Issue reduces valuation quantity at current moving average and does not change average cost.
- Returns/reversals use a defined cost basis linked to original movements.
- Quantity adjustments without financial evidence must not invent acquisition cost. Decide positive adjustment cost handling before enabling valuation reports.
- Retain at least four decimal places for average unit cost; round only for presentation.
- If quantity reaches zero, inventory value is zero; preserve last average for audit, and the next positive receipt establishes the new average.
- Lot cost remains available for traceability even though issue valuation uses moving average.

## 7. Fixed stock RPC contracts (future stock slice)

No generic CRUD or arbitrary table dispatcher. Planned fixed operations:
- post_stock_receipt(request_id, header, lines)
- post_stock_issue(request_id, header, allocations)
- submit_stock_adjustment(request_id, payload)
- approve_stock_adjustment(request_id, adjustment_id, reason)
- post_opening_balance(request_id, payload)

Each operation validates JWT, membership, role, tenant status, business rules and durable idempotency; locks affected rows deterministically; writes document, lines, lot balance, ledger, valuation and audit atomically. These are contracts only, not created functions.

## 8. Required security and acceptance tests

- Unknown/inactive tenant; unknown username; wrong password; duplicate usernames across tenants.
- Rate limits resist brute force without trivial account lockout denial of service.
- Inactive membership is denied even with a previously valid JWT.
- Changing tenant_id in request, URL, local storage or user metadata cannot switch tenant.
- Staff cannot approve their own adjustment or edit catalogue settings.
- Unit admin cannot read another tenant's users, stock, settings, audit or files.
- Platform admin cannot mutate tenant stock by default.
- Deactivation/session revocation follows documented immediate-revocation policy.
- Secrets never appear in API responses, logs, audit JSON or frontend bundles.
- RLS tests run as distinct Auth users, not only service role.
- Concurrent receive/issue tests prove no negative stock and exact ledger reconciliation.
- Idempotency replay with same payload returns original result; changed payload under same key is rejected.

## 9. Deployment status and next step

This document has not been applied to Supabase. No Auth users, schema objects, RLS policies or Edge Functions have been created. Supabase remains Free and empty. Next, validate the tenant-aware Supabase Auth exchange and prepare an executable, tested migration. Keep GAS live and untouched.
