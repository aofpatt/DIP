# Authentication, Authorization, and Tenant Scope — Source-Traced Contract

Source functions: `loginUser` (651), `requireAuth_` (705), `requireRole_` (728), `resolveOrgScope_` (732), `assertActiveOrg_` (737), `resolveWriteOrg_` (748), `verifySession` (759), `changeOwnPin` (762), and relevant resource handlers.

## Roles observed
- `staff`
- `org_admin`
- `central_admin`

## Login behavior
- Login accepts username and PIN; username comparison is case-insensitive.
- User lookup is over active Users rows; the legacy selection chooses the first matching username and does not include org code in the login request.
- PIN hash comparison uses `hashPin_(orgIdForHash, username, pin)`; central admin uses an empty org ID, other users use their org ID.
- After 5 failed attempts for a username, cache blocks login for 600 seconds. The failure key is username-only, creating a targeted lockout risk.
- Non-central users must have an org_id and that organization must be active.
- Login marks a default PIN when central PIN matches legacy defaults 12345/1234, or a non-central user's PIN equals a 5-digit org_code.
- Session contains token, userId, orgId, role, username, fullName, mustChangePin; TTL constant is 8 hours.
- Successful login updates last_login and writes LOGIN audit.

## Session validation
- Session is retrieved from CacheService using token.
- Every authenticated call re-reads the user record and rejects missing/inactive users.
- It invalidates session if role or org_id differs from the session snapshot.
- Non-central sessions also require the linked organization to remain active.
- The function re-inserts the same cached session with the full 8-hour TTL on every successful authenticated request. Therefore the observed behavior is an **8-hour inactivity timeout (sliding TTL)**, not a strict 8-hour absolute session lifetime.
- `verifySession` simply wraps `requireAuth_`.

## Tenant resolution
- For central_admin, `resolveOrgScope_` returns the explicitly requested org ID or empty when none is selected.
- For non-central users, `resolveOrgScope_` ignores requested org ID and returns session org ID.
- `resolveWriteOrg_` requires central_admin to specify an org, while other roles always write to their session org; target org must be active.
- This must become server-side session-derived tenant scope plus RLS. Client org IDs may be hints only, never authority.

## Role restrictions visible in inspected handlers
- Medicine catalog mutations through `writeRecord` require ORG_ADMIN; central_admin is not permitted to edit medicine catalog via that path.
- `saveAdjust` requires CENTRAL_ADMIN or ORG_ADMIN.
- `saveSettings` requires CENTRAL_ADMIN or ORG_ADMIN and filters accepted keys; organization admins cannot change global secrets/sequence settings.
- `saveHospitalRequest`, `saveReceive`, and `saveIssue` do not apply explicit role checks beyond authentication and org scope in the inspected function bodies.
- User/org administration, registration decisions, audit/trash, global settings, and backup have additional role checks that must be traced individually before route implementation.

## Target security model
1. Prefer Supabase Auth with server-managed identity and session lifecycle, or a carefully designed custom PIN auth service if the operational constraints require PIN-only login. Do not assume a Supabase Auth password flow is equivalent to current username+PIN UX.
2. Store a modern KDF hash with per-user salt and version metadata; support controlled legacy upgrade/reset without copying unsalted SHA-256 as the new scheme.
3. Use short-lived access tokens plus refresh/session records with explicit absolute and inactivity expiry. Decide whether to preserve the current sliding inactivity semantics or introduce a stricter absolute cap.
4. RLS policies must use server-verified identity/claims and trusted membership records. Edge Functions must independently enforce role/resource permissions.
5. Rate limit using multiple signals; do not lock an account solely because an attacker knows its username.
6. Clear sensitive local drafts and offline queue entries on logout and organization/account switch; handle pending transactions with a safe user-visible resolution path.
7. Treat registration and LINE webhook flows as separate trust boundaries; verify LINE signature over raw body and enforce token expiry fail-closed.
