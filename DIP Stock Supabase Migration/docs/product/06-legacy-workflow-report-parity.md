# DIP Stock — Legacy Workflow & Report Parity Matrix

**Baseline:** Latest DIP Stock v7 Code.gs + index.html supplied by owner.  
**Purpose:** Preserve the useful operational workflows and report outputs while rebuilding the implementation on Supabase + Cloudflare. This is a requirements map, not a statement that the new app already implements them.

## 1. Main navigation to preserve

| Legacy area | New application destination | Required capability |
|---|---|---|
| ภาพรวม | Dashboard | Stock KPIs, low stock, expiry alerts, recent activity, monthly checklist, quick actions |
| ทะเบียนเวชภัณฑ์ | Medicine catalogue | Search, category/type, barcode aliases, min/max, import/export, bulk tools |
| รับเข้าคลัง | Receiving | Multi-line receipt, source, date, lot, expiry, quantity, unit cost, documents, opening balance |
| เบิกจ่าย | Issuing | Multi-line issue, FEFO allocation, recipient/department, purpose, print slip |
| คงคลัง | Stock on hand | Current balance by item/location/lot, value, filters, transaction drill-down |
| Lot และวันหมดอายุ | Lot & expiry | Lot detail, expired/near-expiry windows, traceability, controlled write-off |
| ตรวจนับสต๊อก | Stock count | Count sessions, physical count, variance, approval and reconciliation |
| รายงานทั้งหมด | Reports hub | All report families below; filters, print/PDF, Excel |
| ตั้งค่าผู้ใช้งาน | User administration | Create/deactivate/reset, role, registration review, session security |
| ตั้งค่าหน่วยบริการ | Tenant settings | Header/signatory data, address, alert windows, stock thresholds, sources |
| ตั้งค่าระบบกลาง | Platform administration | Tenant lifecycle, reference catalogue, integrations, health, backups |
| Audit Log / ตรวจสอบ | Audit & integrity | Searchable immutable audit trail, integrity checks, administrative actions |
| คู่มือ | Help center | Guided setup by role, task walkthroughs, searchable help |

## 2. Report catalogue — all legacy report families

| Report key | Thai report name | Required dataset / logic | Output |
|---|---|---|---|
| register | ทะเบียนรับ-จ่ายเวชภัณฑ์ | Date range; receipt/issue/adjust/expire/opening events; document no., medicine, lot, in/out, value, actor, department | Table, Excel, print/PDF |
| issueslip | ใบเบิกเวชภัณฑ์ | Group by issue document; line items, lot, expiry, qty, requester, recipient, approver, unit header | Document preview, print/PDF |
| recvslip | ใบรับเวชภัณฑ์ | Group by receipt document; source, line items, lot, expiry, qty, unit cost, receiver | Document preview, print/PDF |
| hospitalreq | ใบเบิกจากโรงพยาบาล | Requisition cover, item detail, emergency request, request/received quantities, source hospital, history, partial receipts | Multi-sheet Excel, print forms, history |
| stockcard | สต๊อกการ์ด (บัญชีคุมเวชภัณฑ์) | One medicine; opening balance as of date, chronological movements, lot, in/out, running balance, actor | Table, Excel, print/PDF |
| expiry | บัญชีคุมหมดอายุ | Expired/near-expiry lot balances and configurable threshold | Table, Excel, print/PDF |
| plan | แผนจัดหาเวชภัณฑ์ | Fiscal-year planning, historical consumption, current stock, editable suggested quantities | Editable plan, Excel, print/PDF |
| ratio | อัตราคงคลัง (Stock Ratio) | On-hand / average monthly consumption; months of stock; configurable status bands | Table, Excel, print/PDF |
| consume | สรุปการบริโภค | Monthly issue quantities, up to 12 months, medicine/category filters and totals | Table, Excel |
| safety | Safety Stock & จุดสั่งซื้อ | Average consumption, lead time, safety factor, reorder point, suggested replenishment | Table, Excel, print/PDF |
| fiscal | สรุปปีงบประมาณ | Thai FY 1 Oct–30 Sep; opening, receipts, issues, adjustments, closing; quarterly and medicine breakdown | Table, Excel, print/PDF |
| fycmp | เทียบปีงบประมาณ | Two Thai FYs; compare receipts/issues/closing and per-medicine/quarter differences | Table, Excel, print/PDF |

## 3. Core workflows

### A. First-time unit setup
1. Platform creates/activates tenant.
2. Unit admin account is created securely.
3. Unit profile and report signatories are configured.
4. Unit admin reviews global medicine catalogue and enables needed medicines.
5. Local aliases, barcodes, min/max and reorder rules are configured.
6. Stock locations and external supply sources are configured.
7. Opening count is entered by lot; unknown lot/expiry must be explicitly marked as unknown with reason.
8. Opening stock is submitted/approved and posted as immutable opening ledger events.
9. Dashboard shows readiness and missing setup items.

### B. Receive stock
1. Select receipt date, source, reference document, receiver.
2. Scan/search and add multiple medicine lines.
3. Enter lot/batch, expiry, quantity, unit, actual unit cost.
4. Validate dates, duplicate lots, positive quantities, units and total.
5. Preview and confirm once.
6. One database transaction writes receipt, lots, movements, moving-average valuation, audit and linked requisition receipt quantities.
7. Print/export receipt document; retry returns the same result (idempotency).

### C. Issue stock
1. Select recipient/department, issue date and purpose.
2. Search/scan medicine and enter requested quantity.
3. System proposes lot allocation using FEFO (earliest valid expiry first).
4. User reviews lot allocation; FEFO override requires authorized role and reason.
5. Server locks/rechecks balances and expiry; no overdraw or expired-lot issue.
6. One transaction writes issue document and immutable movements; valuation uses moving average at posting time.
7. Print/export issue slip.

### D. Stock count and adjustment
1. Admin opens a count session and chooses all/category/selected items.
2. Staff enters physical counts; system balance and variance are visible.
3. Count is submitted with reason/evidence.
4. Admin reviews and approves; requester cannot approve their own request.
5. Posting writes adjustment movements; old ledger rows are never edited/deleted.
6. Reconciliation verifies lot totals against ledger.

### E. Expiry and write-off
1. Dashboard and expiry page group expired, expiring soon and later-expiry lots.
2. Filters by medicine/category/location/date window.
3. Staff flags affected lots and submits write-off request with reason.
4. Admin approves; posting writes EXPIRE movement and audit.
5. Reports show the affected lot and source document.

### F. Requisition from hospital/central store
1. Draft request with source organization, request date, requester and line items.
2. Suggested quantity can be accepted or overridden with reason.
3. Submit/approve and track status.
4. Receive full or partial deliveries against one or multiple receipt documents.
5. Prevent over-receipt; remaining balance stays visible.
6. Preserve cover letter, item form, emergency form and history exports.

## 4. UX and workload reduction requirements
- Keep primary tasks to one obvious action per screen; default values and sensible presets reduce typing.
- Global search supports medicine, barcode, lot and document number.
- Scanner supports camera, hardware scanner and manual fallback.
- Multi-line forms use inline validation and a review screen before posting.
- Draft recovery is account-scoped and cleared on logout; no sensitive data is retained across accounts.
- Common reports have saved filters, one-click export and consistent print layout.
- Dashboard alerts deep-link to actionable filtered lists.
- Mobile receive/issue flows prioritize large controls and minimal fields; desktop tables support bulk operations.
- Use Thai labels and Buddhist Era display; store canonical timestamps and dates.
- Avoid duplicate entry: medicine/source/signatory/settings data are reused across forms and reports.

## 5. New product improvements
- Immutable ledger with compensating corrections; no destructive stock edits.
- Moving Weighted Average for stock value, with actual unit cost preserved per lot.
- Concurrency-safe posting and idempotency keys.
- Tenant isolation enforced by PostgreSQL RLS and server-side authorization.
- Approval separation for adjustments and write-offs.
- Reconciliation and exception queue.
- Searchable document archive with private storage.
- In-app notifications and scheduled digests can be phased after core workflows.
- Export and print output must reconcile exactly with on-screen report totals.

## 6. Release gates
A release is not ready for staff use until all primary workflows, all 12 report families, role/tenant isolation, concurrent posting, idempotent retries, print/Excel totals, mobile browser behavior, backup and restore have passed test cases. A visually complete screen with placeholder data is not acceptance.
