# DIP Stock — Legacy Reference Requirements Catalogue

**Status:** Initial source-derived discovery; not final product approval.  
**Source baseline:** `Code DIP Stock(1).txt` (3,606 lines) and `index DIP Stock.txt` (5,372 lines), supplied by the user as the latest legacy version.  
**Purpose:** Extract product capabilities and domain rules for a new application. This is not a porting checklist and does not require old UI/schema parity.

## 1. Product context

Legacy application header describes DIP Stock as a multi-organization medicine and pharmaceutical stock management system. Source code contains three roles: `staff`, `org_admin`, and `central_admin`. The frontend has multiple application modules and invokes 57 literal backend operation names, plus four dynamic maintenance operations.

Treat the following as candidate product requirements. Each item must be converted into a new user story, permission rule, acceptance criterion, and UX design before implementation.

## 2. Candidate feature domains

### A. Organization and identity administration
- Multi-organization service-unit registry.
- Central administrator can manage organizations and inspect organization-level summaries.
- Organization administrators manage users within their organization.
- Staff and organization-admin roles.
- User activation/deactivation, organization reassignment, and account lifecycle.
- Username/PIN login and PIN change in the legacy design.
- Session verification and logout.
- Audit events for login and administrative actions.

**New design requirement:** define a unique login identity that resolves reused usernames across organizations. Workbook profiling found duplicate usernames across organizations, while the legacy login implementation searches by username alone. The new UX must make organization context unambiguous. Do not reproduce the legacy ambiguity.

### B. Medicine catalogue
- Organization-scoped medicine catalogue.
- Medicine type/category, package size, unit, minimum/maximum stock, unit price, medicine code, barcode, notes, and active/deleted state.
- Medicine import.
- Barcode normalization and GS1 GTIN check-digit validation.
- Duplicate medicine code/barcode checks.
- Medicine rename propagation to dependent data.

**New design requirement:** decide which catalog data is centrally governed versus organization-specific. Use stable medicine identity and explicit barcode relations rather than relying on exact display-name matching.

### C. Lot-level inventory and stock ledger
- Receive stock into individually traceable lots.
- Store lot number, expiry, received date, current quantity, received quantity, unit price, source, receiver, delivery note, and receive document reference.
- Issue stock from selected lots.
- Stock adjustments and expired-stock write-off.
- Immutable movement ledger with RECEIVE / ISSUE / ADJUST / EXPIRE event types.
- Stock balance and historical stock-as-of/range queries.
- FEFO (first-expiry-first-out) enforcement.
- Authorized FEFO override with a mandatory reason.
- Inventory integrity audit.
- Request idempotency and duplicate-submit protection.
- Document number generation by organization, prefix, and Thai fiscal year.

**Source-derived rules to preserve or consciously revise:**
- Receive quantity must be positive; price must be nonnegative.
- Received medicine must belong to the target organization's catalogue.
- Reject expired lots at receipt.
- Validate numeric GTIN check digits; reject a barcode already bound to another medicine.
- Issue only active lots belonging to the selected organization; reject expired lots and overdraw.
- Aggregate duplicate issue lines for the same lot before checking availability.
- Enforce FEFO server-side, not only in the browser.
- Adjustment requires an administrative role and a reason; resulting quantity cannot be negative or unchanged.
- EXPIRE is allowed only for a lot whose expiry date is before the current Bangkok date, and only when reducing quantity.
- A request ID is scoped by organization; replay of the same committed request must not create another movement. Reuse with a different action or payload must be rejected.

**New design requirement:** implement each stock document as one atomic PostgreSQL transaction with row-level locking, deterministic lock order, durable idempotency, and atomic audit events. No compensating multi-write rollback pattern.

### D. Procurement and planning
- Annual/fiscal-year medicine procurement plans.
- Plan data stored as structured data associated with medicine and fiscal year.
- Plan summaries and management views.

**Open discovery:** inspect exact frontend forms and calculations before deciding procurement workflow, approval states, and whether plans are organization-level or centrally consolidated.

### E. Hospital requisition / inter-organization requests
- Request medicines from a source organization/hospital.
- Multi-line request documents.
- Track requested and received quantities, partial receipt, final receipt status.
- Track requester, approver, source, dates, document references, and prices.
- Catalog supplied by the source organization.
- Receiving stock can update linked requisition item status and received quantities.

**Source-derived rules:** receiving a linked request item validates source organization and medicine identity, prevents received quantity exceeding requested quantity, updates weighted average hospital price and receipt document references, and marks request PARTIAL or RECEIVED.

**New design requirement:** use a normalized request header + request-line model if confirmed by detailed UI/domain review. The workbook's extra `HospitalRequestItems` sheet contains only one orphan test row and is not proof of a valid deployed model.

### F. Registration and LINE OA
- LINE-based user registration initiation.
- Temporary registration token/link.
- Applicant details and organization selection.
- Admin approval/rejection and role assignment.
- LINE user account linkage.
- LINE group connection using claimable group codes.
- LINE notifications and message delivery.
- Webhook event handling.

**New security requirements:** verify LINE webhook signature using the official signature header and raw request body; enforce token expiry fail-closed; prevent replay and duplicate event processing; keep channel secrets/access tokens server-side.

### G. Notifications and scheduled alerts
- In-app notification log and read/unread state.
- Stock low-level, near-expiry, expired-stock and other configured alerts.
- Organization-specific alert thresholds and recipients.
- Daily scheduled checks.
- Weekly digest.
- Manual test-send and operational status checks.

**Open discovery:** extract exact threshold semantics, message templates, alert deduplication, schedule timezone, and recipient rules from source before implementation.

### H. DIP Buddy / AI assistant
- Chat interface backed by Gemini.
- Organization-scoped context assembled from current system data.
- Conversation history passed from frontend.
- Rate limiting.
- Gemini configuration/status checks.

**New security requirements:** API key server-side only; strict tenant scoping; minimize context; prevent prompt injection from stored data; do not expose secrets or cross-organization information.

### I. Reports and analytics
- Dashboard statistics.
- Central multi-organization overview.
- Stock usage summaries.
- Stock balance as-of a date and stock movement date range.
- Fiscal-year summary.
- Inventory integrity report.
- Transaction history.
- Audit logs.
- LINE usage and system health/readiness views.

**New design requirement:** define report formulas and Thai fiscal-year/date rules explicitly, then validate calculations with deterministic test fixtures. Do not assume legacy report output is correct without checking formulas.

### J. Settings and operational administration
- Organization-specific notification and operational settings.
- Global AI/LINE configuration.
- Scanner URL/configuration.
- Setup/readiness checks.
- User health checks.
- Data repair tools in the legacy implementation.
- Backup creation and retention.
- Scheduled triggers and manual maintenance controls.
- Trash/soft-delete, restore, and purge for selected resources.
- Organization data reset preview and execution.

**New design requirement:** separate ordinary application settings from secrets; maintenance and destructive operations must be strongly authorized, confirmed, audited, and preferably unavailable to routine users. Backup/restore must be designed and tested before production.

### K. Documents and exports
- Receive/issue/adjust document numbers.
- Printable/PDF workflows and report print layouts.
- Spreadsheet export.
- File/document metadata and Drive-backed storage in legacy implementation.

**Open discovery:** inspect frontend output generation and all document templates to define the new document service and storage model. Do not assume old Drive URLs can be carried forward.

## 3. Legacy authorization observations (not yet final new policy)

Roles observed: `staff`, `org_admin`, `central_admin`.

The legacy implementation visibly restricts:
- organization administration to central admin;
- user administration to organization-level scope with additional central-admin behavior;
- medicine catalogue writes through the generic write handler to org_admin;
- stock adjustment to org_admin or central_admin;
- settings writes to org_admin or central_admin, with global secrets protected from org_admin;
- other sensitive areas (registration decisions, trash, backup, reset, global integration settings) have separate gates that need individual route tracing.

The legacy `saveReceive` and `saveIssue` bodies require authentication and tenant scope but have no explicit role check in the inspected functions. This is a behavior observation, not a recommendation that all users should retain those permissions. Define a new permission matrix with the user before implementation.

## 4. Known legacy weaknesses that the new design should not inherit

- PIN hashes use unsalted SHA-256.
- Login lockout is keyed by username only.
- Username is not globally unique in the data snapshot, but login does not require organization context.
- Sensitive drafts can remain in browser localStorage after logout.
- LINE webhook uses a query-string secret rather than official signature verification.
- Malformed registration expiry can fail open.
- Audit writes are not uniformly atomic with business mutations.
- Stock mutations use a global Apps Script lock and manual compensating rollback.
- Generic `writeRecord` and table-name-based restore/purge interfaces are too broad for a new public API.
- Legacy backup lacks a verified restore drill.

## 5. Data starting point

The user confirmed the legacy system has not been used operationally and that `Inventory` and `Transactions` are genuinely empty. The workbook is a test/reference snapshot, not a migration source.

- No historical stock ledger or lot balances are required.
- No automatic bulk import of test workbook rows.
- Candidate organization and medicine master data require cleanup and approval.
- New accounts and credentials must be created/reset securely.
- New-system opening stock must be entered through an explicit, auditable workflow.

## 6. Requirements still to extract before product specification is frozen

1. Full frontend sitemap, screen-by-screen actions, forms, filters, and user journeys.
2. Exact role/permission matrix for every operation.
3. Full field-level validation and status transition rules for procurement and hospital requests.
4. Report formulas, Thai fiscal-year boundaries, rounding, and export templates.
5. Notification thresholds, scheduling, deduplication, and delivery failure handling.
6. LINE registration conversation and group-link flows.
7. DIP Buddy prompt/context boundaries and rate-limit behavior.
8. Document numbering, printable templates, and file retention requirements.
9. Offline scanner/queue behavior and whether offline capability is required in the new product.
10. Backup, restore, monitoring, and support workflows.

## 7. Next step

Use this catalogue to create a product requirements specification with:
- actor/user stories;
- new permission matrix;
- primary workflows;
- new domain entities and relationships;
- UX sitemap and page specifications;
- acceptance criteria and test cases;
- explicit open decisions.

Only after that should the new PostgreSQL schema and frontend architecture be finalized.
