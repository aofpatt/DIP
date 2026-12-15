# DIP Stock — Product Decision Register

**Status:** Foundational decisions D-01, D-03, D-06, D-10, and D-15 confirmed by the product owner on 2026-12-15. Other recommendations remain proposals.  
**Date:** 2026-12-15  
**Related:** `docs/product/02-greenfield-product-spec-ux.md`, `docs/architecture/03-greenfield-domain-model.md`

## 1. Confirmed foundational decisions (owner approval — 2026-12-15)

| ID | Confirmed decision | Implementation consequence |
|---|---|---|
| D-01 | Login uses service-unit code + username + password | Login identity is unique within a tenant; server resolves tenant code + normalized username and issues a verified Supabase Auth session. |
| D-03 | Hybrid medicine catalogue: central reference + tenant-specific settings | Separate central medicine reference records from tenant medicine configuration; tenant controls local availability, thresholds, local code, price and notes. |
| D-06 | Moving Weighted Average valuation, while retaining cost per lot | Each receipt/lot preserves actual acquisition unit cost; tenant-medicine current average cost is recalculated transactionally on receipt and used for inventory valuation. Issue valuation follows the approved moving-average policy; lot cost remains available for traceability. |
| D-10 | Staff may receive and issue; stock adjustments require Admin approval | Staff can post receive/issue within own tenant; adjustments and expiry write-offs require authorized admin approval and immutable audit evidence. |
| D-15 | V1 is online-only core stock; LINE, DIP Buddy and offline are later phases | No offline mutation queue in V1. Build safe online retries/idempotency. Defer LINE, AI assistant, and offline mutation infrastructure. |

## 2. Remaining recommendations (not yet approved)

## 1. Decisions that affect the database/security foundation

| ID | Topic | Recommended default | Why | Needed before |
|---|---|---|---|---|
| D-01 | Login identity | Unit code + username + password; unit code may be selected/remembered but must be visible at login | Resolves duplicate usernames across tenants without a global rename project; identity scope is explicit | Auth/schema |
| D-02 | Credential | Strong password (minimum length and breached-password checks); optional short PIN unlock only as a later trusted-device feature | Legacy 5-digit PIN and unsalted hash are weak; no legacy hashes should be reused | Auth |
| D-03 | Catalogue governance | Hybrid: centrally curated reference catalogue; tenant medicine entries control local availability, min/max, price, local code and notes | Supports consistent medicine identity while allowing local operational differences | Catalogue/schema |
| D-04 | Tenant locations | Support multiple locations in schema; create one default store per tenant at onboarding | Avoids redesign if a unit later separates main store, vaccine fridge, emergency stock, etc. | Inventory/schema |
| D-05 | Quantity precision | Base quantity supports 3 decimal places; disallow fractional quantities for catalogue items configured as indivisible units | Supports liquids/partial packs while retaining practical validation | Inventory/schema |
| D-06 | Cost valuation | Moving weighted-average unit cost for inventory valuation; preserve actual receipt cost on each lot/movement | Straightforward current valuation; lot-level cost remains auditable | Reports/schema |
| D-07 | FEFO with missing expiry | Dated eligible lots first; unknown-expiry lots are not auto-selected and require explicit authorized selection/reason | Avoids silently treating unknown expiry as safe or as a future date | Issue RPC |
| D-08 | Stock movement | Immutable ledger with cached lot balance; all posted mutations through database RPC only | Atomicity, traceability, and concurrency safety | SQL/RPC |
| D-09 | Central admin | Cross-tenant overview/read-only by default; tenant stock mutation requires explicit delegated support mode and is audited | Reduces blast radius of central credentials | RLS/permissions |
| D-10 | Staff receiving/issuing | Staff may receive and issue within own tenant; adjustment/expiry write-off/FEFO override require admin approval | Preserves operational usability while reserving higher-risk actions | RLS/UI |

## 3. Workflow decisions

| ID | Topic | Recommended default | Why | Needed before |
|---|---|---|---|---|
| D-11 | Opening stock | Admin creates opening-stock session; staff can count; unit admin reviews/approves before posting | Clear first-day baseline and audit trail; no invented balances | First production use |
| D-12 | Requisition scope | V1 supports tenant creating request and tracking receipt/partial receipt; source-side fulfillment portal is a later phase | Delivers the unit's workflow without immediately requiring a two-sided network | Requisition schema |
| D-13 | Procurement | V1 forecast/planning only with editable suggested quantities and rationale; approval/export can be phased | Avoids pretending forecast is a purchase order | Procurement schema |
| D-14 | Stock count | Count session snapshots expected balances at start; show intervening movements and reconcile before posting | Prevents a count session from overwriting valid concurrent movements | Count workflow |
| D-15 | Offline mode | Online-only v1 with idempotent retry and clear pending/error state; full offline mutation queue deferred | Offline replay increases security and stale-payload complexity | Frontend/API |
| D-16 | Physical transfers | Defer inter-location transfer until multi-location use case is confirmed; model movement types extensibly | Avoids shipping unnecessary workflow in first release | Stock RPC |
| D-17 | Approval | Separate creator and approver for high-risk adjustments/expiry write-off; prevent self-approval | Basic separation of duties | Permissions |
| D-18 | Documents | Generate PDF/print from server-validated document snapshots; XLSX/CSV from the same report dataset | Prevents UI/export totals drifting apart | Reporting |

## 4. Feature phasing

| Feature | Recommended release | Reason |
|---|---|---|
| Auth, tenant onboarding, membership, roles | V1 foundation | Required for all secure workflows |
| Medicine catalogue + barcode | V1 | Required for stock |
| Receive, issue, stock, lot/expiry, count/adjust/opening balance | V1 core | Main operational purpose |
| Core reports, stock card, receipt/issue print | V1 core | Operational accountability |
| Hospital requisition create + partial receipt tracking | V1.1 or V1 if owner confirms it is essential | Useful but adds cross-tenant relationship complexity |
| Procurement planning | V1.1 | Depends on consumption history and policy |
| Notifications/in-app alerts | V1.1 | Can follow reliable stock core |
| LINE registration and alerts | V1.2 | External integration and secret/webhook operations |
| DIP Buddy | V1.2 or later | Optional AI feature; adds cost/quota and data governance |
| Advanced central analytics / source-side fulfillment | Later | Requires wider operational policy and tenant adoption |
| Full offline stock mutation | Later, only with explicit requirement | High complexity and replay safety risk |
| Read-only auditor role | Defer; implement if requested | Can be covered initially by tightly scoped report/audit permissions |

## 5. Free-tier and operating assumptions

- Supabase Free remains the target. Keep database, storage, Edge Function, and egress usage within current free quotas.
- Cloudflare static hosting should serve built assets directly; avoid an always-on Worker proxy unless a specific requirement demands it.
- No custom paid domain, paid add-on, Supabase branch, paid AI usage, or plan upgrade without explicit approval.
- Free Supabase projects may pause after inactivity and do not include managed automatic backups/PITR; production suitability requires a documented backup/restore process and a conscious availability decision.
- External providers (LINE, Gemini) may have their own quotas or fees. Keep them disabled until the owner approves provider setup and cost/usage limits.
- No secret values belong in the public GitHub repository.

## 6. Deferred product decisions

The five foundational choices listed above have been confirmed. Remaining decisions (multiple locations, fractional units, unknown-expiry FEFO behavior, opening-stock approval, requisition fulfillment scope, procurement approval lifecycle, count snapshot details, auditor role, and central-admin mutation scope) remain open. They should be resolved before the affected feature is implemented, but do not block the first auth + tenant + catalogue vertical slice. Do not apply database migrations until the schema and RLS review is complete.
