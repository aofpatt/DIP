# Stock Transaction Business Rules — Source-Traced Contract

Source: `Code DIP Stock(1).txt`, functions `saveReceive` (line 1778), `saveIssue` (line 1925), `saveAdjust` (line 2138), `withIdempotency_` (1713), `findCommittedRequest_` (1734), and `recordTransactionRecoveryIncident_` (1758).

This is a source-derived contract, not an approved SQL implementation.

## Shared transaction invariants
- All three stock mutation functions acquire the global Apps Script lock before processing.
- Each operation authenticates with `requireAuth_` and resolves the organization using `resolveWriteOrg_`; central admin must supply an explicit organization, while other roles are bound to their session organization.
- The request carries `requestId`. The code uses a short-lived cache idempotency wrapper and then searches the durable Transactions ledger for the same `org_id + request_id`.
- Reuse of a request ID for a different action is rejected. If the prior transaction is soft-deleted, the request ID cannot be reused.
- A committed replay returns an idempotent result rather than writing another movement.
- On write failure, the code attempts manual rollback across Sheets and records a recovery incident if rollback itself fails. PostgreSQL implementation must replace this compensating-write pattern with a single ACID transaction; recovery incidents remain for exceptional external side effects only.
- Audit events are written after the main stock writes in the legacy code. The new implementation should make critical audit records atomic with the stock mutation.

## Receive — `saveReceive(token, payload)`
### Request shape observed
- `payload.requestId`
- `payload.orgId`
- `payload.header`: `receive_date`, optional `receive_no`, `source_org`, `receiver`, `delivery_note`
- `payload.items[]`: `medicine_id` and/or `medicine_name`, `quantity`, `price_per_unit`, optional `unit`, `lot_number`, `expiry_date`, `barcode`, optional `hospital_request_item_id`

### Validation and effects
1. Requires an active authenticated session; no explicit role restriction is applied in this function.
2. Resolves active target organization from session/explicit org.
3. Requires a valid ISO receive date (defaults to server date).
4. Requires at least one active medicine in that organization's catalog.
5. Every line quantity must be finite and > 0; unit price finite and >= 0.
6. Medicine must match the organization's catalog by ID or normalized name; if ID supplied, it must match the catalog record.
7. Uses canonical catalog name, ID, and unit; validates expiry date and rejects already-expired lots.
8. Numeric GTIN barcode check digit is validated. A new valid GTIN may be auto-bound to the medicine; a GTIN already bound to another medicine rejects the receive.
9. Creates one Inventory lot and one RECEIVE Transactions row per item. Inventory stores received/current quantity, price, source, receiver, delivery note, receive number and dates; ledger row references the new lot.
10. If a line references a hospital-request item, verifies the request exists, source organization matches, medicine matches, and cumulative received quantity does not exceed requested quantity. Updates received quantity, weighted average hospital price, receive document list, status PARTIAL/RECEIVED, and updated timestamp.
11. On failure, legacy code attempts to remove inserted Inventory/Transactions rows and restore changed HospitalRequests values. New DB implementation must use one transaction.
12. Returns `{doc_no, count}`; idempotent replay returns `{idempotent:true, doc_no, count, transaction_id, message}`.

## Issue — `saveIssue(token, payload)`
### Request shape observed
- `payload.requestId`, `payload.orgId`
- `payload.header`: `issue_date`, `staff_name`, `dept`, `remark`
- `payload.items[]`: `inventory_id`, `quantity`, optional `fefoOverride`, `overrideReason`

### Validation and effects
1. Requires authentication and organization scope; no explicit role restriction is applied in this function.
2. Requires valid ISO issue date (defaults to server date).
3. Validates every lot belongs to the selected org and is active; quantity must be finite and > 0.
4. Rejects expired lots.
5. Aggregates multiple lines against the same lot before checking availability, preventing overdraw within one document.
6. Validates FEFO server-side. Earlier-expiry lots for the same medicine (legacy comparison uses exact `medicine_name`) with positive remaining stock must be consumed first, unless the line has `fefoOverride` and a nonblank `overrideReason`.
7. Creates one ISSUE ledger row per line, referencing the inventory lot; decreases each lot quantity and stores issue date/time, staff, department, price, total, remark, request ID.
8. If a write fails, legacy code attempts to restore previous lot quantities and delete partial ledger rows. New implementation must use a single DB transaction and row locks.
9. FEFO override produces a separate audit event only after the transaction succeeds; main ISSUE audit is also written.
10. Returns `{doc_no, count}`; idempotent replay returns a prior committed result.

## Adjust / expire — `saveAdjust(token, payload)`
### Request shape observed
- `payload.requestId`, `payload.orgId`
- `payload.inventory_id`, `payload.new_quantity`, required `payload.remark`
- optional `payload.action` (`EXPIRE` selects expiry; otherwise `ADJUST`), `payload.staff_name`

### Validation and effects
1. Requires authentication and role CENTRAL_ADMIN or ORG_ADMIN.
2. Requires a nonblank reason; resolves active organization.
3. Finds an active Inventory lot in that organization.
4. New quantity must be finite and >= 0; unchanged quantity is rejected.
5. EXPIRE is allowed only when lot expiry is a valid date strictly before today's Bangkok date, and the new quantity is lower than the current quantity.
6. Creates one ADJUST/EXPIRE ledger row with absolute quantity difference and remark containing the before/after values in `[before→after]`; references the lot.
7. Legacy writes ledger first, then updates lot quantity; on failure it attempts rollback. New implementation must be atomic.
8. Returns the transaction object; duplicate request returns the prior committed movement.

## Target database behavior (design requirements)
- One SQL transaction per document, with stock row locks acquired in deterministic order to reduce deadlocks.
- Lock only the affected lot rows; enforce `quantity >= 0` at database level.
- Persist an idempotency record with unique key scoped to organization and request ID, action type, canonical request hash, result/document ID, and completion status. Same key + same request returns stored result; same key + different payload/action is rejected.
- Check all authorization and tenant scope on the server. Never accept the client-supplied org as authoritative.
- Preserve legacy date/time semantics and Asia/Bangkok display behavior; use timezone-aware timestamps in DB.
- For FEFO, define whether canonical identity is `medicine_id` (preferred) or legacy exact name matching. Do not silently change until duplicate/missing medicine IDs are profiled.
- Hospital-request receipt updates and Inventory/Transactions writes must commit or roll back together.
- Barcode auto-binding is a secondary catalog mutation today; decide whether to keep it in the same transaction and audit it.
- Keep immutable stock ledger history; do not allow ordinary trash/purge flows to erase transactions.
