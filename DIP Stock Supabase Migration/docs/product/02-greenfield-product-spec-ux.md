# DIP Stock — Greenfield Product Specification & UX Blueprint

**Status:** Draft v0.1 — source discovery completed to the extent supported by the supplied Code.gs and index.html; product decisions remain reviewable.  
**Date:** 2026-12-15  
**Authority:** Supersedes any instruction to port the legacy UI or reproduce the old Sheets schema.  
**Reference source:** Code DIP Stock(1).txt (3,606 lines) and index DIP Stock.txt (5,372 lines), confirmed by the user as the latest source baseline.

## 1. Product objective

Build a new, production-grade, multi-organization medicine and pharmaceutical inventory platform for health service units. The legacy application is a functional reference, not a codebase/UI to copy. The new product should retain important capabilities while improving workflow clarity, security, traceability, and mobile usability.

### Product principles
1. Transaction integrity first: every stock change is atomic, traceable, and recoverable.
2. Tenant isolation by design: a unit can access only its own operational data unless explicitly authorized for central oversight.
3. Medicine identity is stable and independent of its display name.
4. Lot-level traceability: expiry, source, receipt, issue, and adjustment history must reconcile.
5. Task-oriented UX: common stock tasks should be reachable quickly; complex analytics stay in reports.
6. Responsive web app: desktop/tablet for administration and reports; mobile-first transaction flows with barcode/scanner support.
7. Thai language, Buddhist Era display, Asia/Bangkok timezone, and Thai fiscal-year rules; persist canonical dates/timestamps in database-safe formats.
8. No legacy data import by default. Seed only approved master data; create a controlled opening-stock workflow.

## 2. Actors

| Actor | Purpose |
|---|---|
| Central administrator | Operates the platform, manages service-unit tenants, global reference data and integrations, and has explicitly audited cross-tenant oversight. |
| Unit administrator | Manages the unit's users, catalogue settings, stock policies, and authorized stock controls. |
| Stock staff | Performs permitted receiving, issuing, stock lookup, document preparation, and operational reporting. |
| Read-only/auditor (proposed optional role) | Reviews stock, reports, and audit history without mutation privileges. |
| External requester (future/optional) | Submits or tracks inter-organization requisitions without access to internal stock administration. |

The last two roles are proposed improvements and are not present as distinct legacy roles. They should not be implemented until the product owner confirms they are wanted.

## 3. Proposed application sitemap

### Primary navigation
- **ภาพรวม** — operational dashboard and shortcuts.
- **คลังเวชภัณฑ์**
  - ทะเบียนเวชภัณฑ์
  - รับเข้าคลัง
  - เบิกจ่าย
  - คงคลัง / Lot
  - Lot และวันหมดอายุ
  - ตรวจนับและปรับยอด
  - ประวัติการเคลื่อนไหว
- **จัดหาและเบิกจากหน่วยงาน**
  - แผนจัดหาเวชภัณฑ์
  - คำขอเบิกจากโรงพยาบาล/คลังแม่ข่าย
  - ติดตามการรับของ / รับบางส่วน
- **รายงานและวิเคราะห์**
  - ทะเบียนรับ–จ่าย
  - ใบรับ / ใบเบิก / เอกสารคำขอ
  - Stock Card
  - ยอดคงเหลือ ณ วันที่
  - Lot ใกล้หมดอายุ/หมดอายุ
  - อัตราคงคลัง / Stock Ratio
  - Consumption
  - Safety Stock / จุดสั่งซื้อ
  - สรุปปีงบประมาณและเปรียบเทียบปี
  - รายงานตรวจสอบความถูกต้องคลัง
- **จัดการหน่วยบริการ**
  - ผู้ใช้งานและสิทธิ์
  - ข้อมูลหน่วยบริการ
  - ค่ากำหนดการแจ้งเตือนและนโยบายคลัง
- **ระบบกลาง** (central admin only)
  - หน่วยบริการ
  - บัญชีกลาง/สิทธิ์
  - แม่แบบและข้อมูลอ้างอิงกลาง
  - การเชื่อมต่อ LINE / AI
  - สถานะระบบและงานบำรุงรักษา
- **ประวัติและตรวจสอบ** — audit log, administrative events, export/download history, integration events.
- **คู่มือและช่วยเหลือ**
- **DIP Buddy** — contextual assistant, available only when enabled and authorized.

Navigation is a product proposal, not a commitment to reproduce legacy menu labels. Keep common receiving/issuing actions prominent and avoid overloading the sidebar.

## 4. Screen specifications

### 4.1 Authentication and first-run setup
- Username + password/PIN-compatible sign-in; exact credential policy to be finalized. Do not reuse legacy hashes.
- Resolve duplicate usernames by requiring a unique login identity, such as organization code + username, or a globally unique username. Preferred approach: organization code/selection first, then username and credential, with rate limits applied to both account and source/device dimensions.
- First-run central administrator bootstrap must be one-time, auditable, and use a high-entropy credential.
- Password/PIN change, session list/revocation, logout, and inactivity expiry.
- Never persist transaction drafts or credentials across logout/account switch. If offline drafts are retained, encrypt/partition them and require explicit recovery after re-authentication.

### 4.2 Dashboard
- KPI cards: medicine catalogue count, total on-hand quantity/value (with clear valuation method), low-stock items, near-expiry lots, expired lots, pending requisitions, and recent movements.
- Date/fiscal-year context and unit identity always visible.
- Quick actions: receive, issue, stock lookup, expiry review, create requisition.
- Alerts should deep-link to the filtered records behind each number.
- Central dashboard aggregates only authorized tenant summaries and must avoid accidental cross-tenant detail exposure.

### 4.3 Medicine catalogue
- Search by medicine name, code, category, type, barcode, and status.
- Detail/edit form: canonical medicine identity, display name, category, dosage/form/type, package size, base unit, conversion rules (if supported), min/max stock, reorder policy, default price, barcode aliases, notes, active status.
- Import wizard: upload → map columns → preview/validate → duplicate resolution → commit with import summary and audit record.
- Barcode registry must support one medicine with multiple accepted codes where appropriate; GTIN check-digit validation applies only to GTIN formats.
- Decide centrally managed catalogue vs tenant-specific catalogue before schema freeze.

### 4.4 Receive stock
- Header: receiving date, source/supplier, document/reference number, receiver, note.
- Line entry: medicine, lot/batch, expiry, quantity, unit, unit price, barcode.
- Scanner flow: camera or hardware scanner; manual entry fallback.
- Support multiple lines, draft review, and final confirmation.
- Preview totals and validation errors before commit.
- Final commit creates receipt document, lot balances, immutable RECEIVE ledger entries, audit event, and linked requisition receipt updates in one database transaction.
- Duplicate submit/retry must return the original result using an idempotency key.
- Opening stock is a separate privileged workflow with source, as-of date, counted quantity, lot/expiry details where known, approval, and explicit OPENING_BALANCE ledger event.

### 4.5 Issue stock
- Search/select medicine and enter required quantity.
- Show eligible lots ordered by FEFO with lot, expiry, available quantity, and warning state.
- Default allocation follows FEFO. Any override requires a permitted role, reason, and audit trail.
- Prevent issue from expired/inactive lots and prevent overdraw under concurrent requests.
- Support multiple medicines/lines, department/recipient, issue date, purpose, and remarks.
- Preview document then commit atomically; print issue slip after successful commit.
- Retry-safe submission; never decrement stock twice.

### 4.6 Stock and lot detail
- Search/filter by medicine, category, lot, expiry window, stock status, and source.
- Display on-hand by medicine and lot, reserved/available quantities only if reservation is adopted, unit valuation, and last movement.
- Lot detail timeline: received, issued, adjusted, expired, linked documents, and audit references.
- Reconciliation view compares computed lot balances with ledger totals; differences are exceptions, not silently auto-fixed.

### 4.7 Stock count and adjustment
- Create count session by scope (all items/category/selected items), snapshot time, and responsible staff.
- Enter physical count; show system balance, counted balance, variance, and reason.
- Submit for approval if policy requires it.
- Commit adjustment with before/after quantities and immutable ADJUST ledger event.
- Expired write-off is a distinct EXPIRE event with expiry-date validation and approval policy.
- Never edit or delete historical ledger rows to correct a balance.

### 4.8 Expiry management
- Views for expired, expiring soon, and configurable windows.
- Filter by unit/category/medicine/lot and sort by earliest expiry.
- Actions: inspect, quarantine (if adopted), issue/return/write-off through controlled workflows.
- Notification deduplication and acknowledgement rules must be defined.

### 4.9 Procurement plan
- Plan by Thai fiscal year and medicine.
- Forecast basis: consumption history, current balance, safety stock, lead time, and policy overrides.
- Display formula inputs and allow an authorized user to override suggested quantities with a reason.
- Draft → reviewed → approved → exported states are proposed; exact workflow must be confirmed.
- Avoid presenting a forecast as an official purchase order unless an integration/workflow explicitly supports that.

### 4.10 Hospital/central-store requisition
- Requisition header + line items in the new domain model.
- Select source organization, requested date, requester, approver, reason, and notes.
- Each line tracks requested, approved, dispatched (if source-side fulfillment is in scope), and received quantities.
- Receiving supports partial deliveries and multiple receipt documents.
- Enforce no over-receipt and consistent medicine identity/source mapping.
- Statuses proposed: DRAFT, SUBMITTED, APPROVED, PARTIALLY_FULFILLED, FULFILLED, PARTIALLY_RECEIVED, RECEIVED, REJECTED, CANCELLED. Final lifecycle needs source workflow review.

### 4.11 Reports
- Filter by date range, fiscal year, medicine, category, source/destination, and user as appropriate.
- Report definitions must specify whether they use movement date, document date, or effective date.
- Thai FY is 1 October–30 September; displayed FY year follows Thai Buddhist Era convention.
- Reports include movement register, receive/issue slips, stock card, expiry register, consumption, stock ratio, safety stock, annual summary, annual comparison, and integrity/reconciliation.
- CSV/XLSX and print/PDF outputs should share the same server-calculated dataset and totals.
- Report permissions and export audit events must be explicit.

### 4.12 Users and organization settings
- Unit profile and contact details.
- Invite/create/deactivate users, assign roles, reset credentials, revoke sessions.
- Per-unit stock thresholds, near-expiry windows, alert recipients, document prefixes, and fiscal/report preferences.
- Secrets are not displayed back to the browser after save.
- Organization reassignment must be an audited, high-risk operation and must not silently transfer stock ownership/history.

### 4.13 Central administration
- Create/activate/suspend service units.
- Assign central operators and inspect tenant-level health indicators.
- Manage global reference catalogue policy and integration configuration.
- Cross-tenant data access is purpose-limited, logged, and read-only by default.
- Destructive operations (tenant reset, purge) are not part of routine UI; if ever supported, require step-up auth, preview, dual confirmation, backup, and audit.

### 4.14 Notifications and LINE
- In-app notifications with unread/read state and deep links.
- Configurable low-stock, near-expiry, expired, requisition, and system-health alerts.
- Daily checks and weekly digest are candidate schedules; final schedule/timezone and deduplication policy to be confirmed.
- LINE account/group linking and registration approval.
- Verify webhook signature over raw request body, deduplicate event IDs, and store delivery outcomes without exposing tokens.

### 4.15 DIP Buddy
- Contextual help and data questions within the caller's authorized organization scope.
- No cross-tenant context; redact unnecessary personal data.
- Server-side model key, rate limits, usage limits, and admin enable/disable control.
- AI responses are advisory; never execute stock mutation without a separate explicit user-confirmed workflow.

### 4.16 Audit, documents, and system health
- Search audit events by actor, tenant, action, entity, and time.
- Document vault with private storage, signed URLs, retention policy, and access logs.
- Health screen: DB/API connectivity, scheduled task status, webhook status, backup age, storage usage, and failed jobs.
- Backup and restore runbook with tested restore evidence before production.

## 5. Proposed permission matrix (draft)

Legend: **A** = allowed; **A*** = allowed only within own tenant; **R** = read-only; **Approval** = requires separate approval policy; **—** = denied by default.

| Capability | Central admin | Unit admin | Stock staff | Read-only/auditor |
|---|---:|---:|---:|---:|
| View own tenant dashboard | A | A* | A* | R* |
| View cross-tenant summaries | A | — | — | — |
| Manage service units | A | — | — | — |
| Manage tenant users/roles | A | A* | — | — |
| View medicine catalogue | A | A* | A* | R* |
| Create/edit tenant medicine catalogue | policy-controlled | A* | — | — |
| Receive stock | A* | A* | A* | — |
| Issue stock | A* | A* | A* | — |
| Override FEFO | Approval | Approval | — | — |
| Stock count entry | A* | A* | A* | — |
| Approve/commit adjustment | A* | A* | — | — |
| Expired-stock write-off | Approval | Approval | — | — |
| Create requisition | A* | A* | A* | — |
| Approve requisition | policy-controlled | Approval* | — | — |
| Configure tenant alerts | A* | A* | — | — |
| Configure global integrations/secrets | A | — | — | — |
| View tenant reports | A* | A* | A* | R* |
| Export reports | A* | A* | policy-controlled | policy-controlled |
| View tenant audit log | A* | A* | — | R* |
| View cross-tenant audit | A | — | — | — |
| Backup/restore administration | A | — | — | — |
| Destructive purge/reset | disabled by default; step-up + dual approval if ever enabled | — | — | — |

**Policy note:** This is a safer proposed baseline, not a claim about legacy behavior and not yet approved. The owner must decide whether staff may receive/issue directly, who approves requisitions and adjustments, whether central administrators can mutate tenant stock, and whether a read-only role is needed. Enforce permissions in both Edge Functions and PostgreSQL RLS/RPCs.

## 6. Primary user journeys

### Journey A — First deployment
1. Provision platform and verify free-tier status.
2. Create the first central administrator using a one-time bootstrap secret.
3. Configure global security settings and integrations.
4. Register/activate service units.
5. Create unit administrator accounts.
6. Review/import approved medicine reference data.
7. Configure unit policies and document numbering.
8. Conduct opening-stock count and approval; commit opening balances.
9. Train staff and run UAT before operational use.

### Journey B — Receive stock
1. Staff opens Receive.
2. Select source/date and scans or searches medicine.
3. Enters lot, expiry, quantity, unit, and price.
4. Reviews all lines and validation feedback.
5. Confirms once; server commits receipt, lot, ledger, audit, and requisition effects atomically.
6. Opens/prints receipt document.

### Journey C — Issue stock
1. Staff selects medicine and requested quantity.
2. System proposes FEFO lots and quantities.
3. Staff reviews allocation; authorized override requires reason.
4. Confirms; server locks eligible lots, revalidates balances/expiry/FEFO, and commits all lines atomically.
5. Prints issue slip and sees updated stock.

### Journey D — Count and adjust
1. Admin opens count session and chooses scope.
2. Staff records physical quantities.
3. System calculates variances against snapshot/current policy.
4. Admin reviews evidence and approves.
5. System commits adjustment ledger and audit event.
6. Reconciliation report confirms balance.

### Journey E — Requisition from hospital/central store
1. Unit creates requisition and line quantities.
2. Approver reviews/submits.
3. Source organization processes/fulfills (only if source-side portal is in scope).
4. Unit receives all or part of the delivery.
5. Remaining quantities/status update atomically.
6. Reports show requested vs received quantities and outstanding lines.

## 7. Cross-cutting acceptance criteria

- No user can read or mutate another tenant's records by changing request parameters, URL, IDs, or browser state.
- All mutations are validated server-side; UI validation is convenience only.
- Stock receive/issue/adjust/expire/opening balance are atomic, idempotent, and concurrency-safe.
- Ledger is append-only; corrections are compensating events.
- Lot balance equals the sum of valid ledger movements for that lot; reconciliation detects exceptions.
- Expiry and Thai fiscal-year calculations use Asia/Bangkok rules and deterministic test fixtures.
- Login throttling resists brute force without allowing trivial username-only denial of service.
- Session revocation takes effect immediately; sensitive local drafts are cleared or securely partitioned.
- LINE webhook verifies official signatures and deduplicates retries.
- Secrets never enter browser bundles, public GitHub, logs, or exported reports.
- PDF/print/XLSX totals reconcile with on-screen report data.
- Backup restore is demonstrated in a separate test environment.
- Free-tier usage and quota alerts are monitored; no paid service is enabled without owner approval.

## 8. Open product decisions (must resolve before schema freeze)

1. **Login identity:** organization code + username, or globally unique username?
2. **Credential strength:** numeric PIN, password, or password with optional short PIN unlock on trusted device?
3. **Catalogue governance:** centrally managed national/reference catalogue, tenant-owned catalogue, or hybrid?
4. **Staff permissions:** may staff receive and issue stock, or must one/both be approved?
5. **Stock valuation:** weighted average, FIFO, moving average, or quantity-only for core balances?
6. **Opening stock:** who counts, who approves, and what minimum lot/expiry evidence is mandatory?
7. **Requisition scope:** only unit-to-hospital request/receipt, or full source-organization fulfillment portal too?
8. **Procurement workflow:** forecast only, or draft/review/approve/export stages?
9. **Read-only auditor role:** include in v1 or defer?
10. **Offline mode:** required for receiving/issuing, or online-only with safe retry/idempotency?
11. **LINE:** required in v1 for registration and alerts, or phased after core stock?
12. **DIP Buddy:** required in v1 or optional phase?
13. **File/document retention:** required document types, maximum sizes, retention and export policy?
14. **Central admin stock access:** read-only oversight or permitted operational mutation under explicit scope?

## 9. Recommended delivery sequence

1. Product decisions and permission policy.
2. Domain model + ERD and data dictionary.
3. PostgreSQL schema, RLS and transactional stock RPC design.
4. Auth + tenant onboarding vertical slice.
5. Medicine catalogue vertical slice.
6. Receive/issue/adjust/opening-balance vertical slices.
7. Reports/documents/requisition/procurement.
8. LINE, notifications, DIP Buddy, scheduled jobs.
9. Cloudflare frontend deployment and production hardening.
10. UAT, security/concurrency tests, backup/restore, and explicit release acceptance.

No SQL or application implementation is authorized by this draft alone. No legacy GAS resources should be deleted or disabled.
