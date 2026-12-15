# Route Inventory and Feature-Parity Test Plan

This plan is based on the existing frontend's literal bridge calls and backend source. It is a migration acceptance checklist, not proof that the new implementation exists.

## Route groups

### Authentication and bootstrap
- `loginUser`, `logoutUser`, `verifySession`, `changeOwnPin`, `ping`, `bootstrap`
- Preserve username/PIN UX, must-change-default-PIN state, session expiry, role and tenant scope, startup payload, and offline reconnect behavior.
- Tests: unknown user, wrong PIN, rate limit, inactive user/org, role changed mid-session, org reassignment, session expiry, logout invalidation, bootstrap central-admin org selection.

### Organizations and users
- `listOrganizations`, `saveOrganization`, `deleteOrganization`, `listUsers`, `saveUser`, `deleteUser`, `reassignUserOrg`
- Preserve central-admin-only organization management, org-admin user management scope, no self-delete, role transitions, temporary PIN handling, and org code immutability of org_id.
- Tests: duplicate org code including deleted rows, cross-org access, role escalation attempts, central-admin role transition, org move invalidates sessions, deleted-record behavior.

### Catalog and generic resource operations
- `writeRecord`, `importMedicines`, `savePlan`, `saveSettings`, `saveScannerUrl`, `saveGeminiSettings`, `saveGlobalLineSettings`
- Do not implement a generic writeRecord equivalent. Split by resource and operation. Preserve medicine name/code/barcode validation and rename propagation; preserve Procurement semantics.
- Tests: duplicate names, medicine code validation, GTIN normalization/check digit, barcode uniqueness per org, imports with invalid rows, unauthorized field injection, settings allowlist.

### Inventory and ledger
- `saveReceive`, `saveIssue`, `saveAdjust`, `deleteInventoryLot`, `getStockRange`, `getTransactionsRange`, `getFiscalSummary`, `getUsageSummary`, `getInventoryIntegrityAudit`
- Preserve lot tracking, FEFO, override reason, expiry cutoff, request ID idempotency, document numbering, transaction ledger, and integrity audit.
- Tests: all scenarios in `10-stock-transaction-contract.md`; concurrency, rollback, duplicate replay, duplicate request ID with different action/payload, zero/negative/decimal quantities, multiple lines for one lot, earlier-expiry stock, expired lot, expired-date boundary, Bangkok date boundary.

### Hospital requests
- `getHospitalRequestCatalog`, `getHospitalRequests`, `saveHospitalRequest`
- Preserve one document with multiple medicine lines, source organization validation, requested quantities, partial receipts, weighted average hospital price, receive document references, and final RECEIVED state.
- Tests: invalid source, invalid category, zero quantity, partial receipt, over-receipt, wrong medicine, wrong source, retry after successful receive, atomic rollback with stock receipt.

### Registration and LINE
- `getRegistrationInfo`, `submitRegistration`, `listRegistrations`, `decideRegistration`, `connectLineGroup`, `getLineUsage`, `getGlobalLineStatus`, `testLineNow`, `testWeeklyDigestNow`
- Preserve LINE chat registration steps, link token expiry, approval/rejection, username uniqueness, LINE user linkage, group code claim, notifications and message templates.
- Tests: expired/malformed/replayed token, duplicate username, approval creates exactly one user, rejection, duplicate webhook event, invalid signature, invalid LINE ID, group code replay, provider failure/retry.

### Notifications and AI
- `getNotifications`, `markAllNotificationsRead`, `askDipBuddy`, `getGeminiStatus`
- Preserve org-specific notifications, unread state, rate limits, DIP Buddy context and response handling; API keys remain server-only.
- Tests: cross-org notification isolation, read state, rate limit, Gemini timeout/invalid key, prompt/context boundary and secret leakage checks.

### Reports, audit, trash, maintenance, backup
- `getDashboardStats`, `getCentralOverview`, `getAuditLogs`, `getTrash`, `restoreRecord`, `purgeRecord`, `getResetPreview`, `resetOrgData`, `getSystemHealth`, `getReadinessCheck`, `getLineUsage`, `doBackup`, `doTrigger`, `markSetupComplete`, `repairStructure`, `checkUserHealth`, `syncLineWebhook`
- Preserve report calculations and Thai Buddhist fiscal-year rules. Maintenance and backup operations must be internal/admin-only, not generic public routes.
- Tests: report totals against legacy fixtures, audit immutability, trash scope, restore uniqueness, transaction purge prohibition, reset preview/confirmation, backup integrity/restore, scheduler duplicate prevention and failure alerts.

## Output parity
- PDF/print: compare page size, margins, Thai text/font, headers/signatures, item order, totals, and date formats.
- Excel: compare worksheets, headers, number formats, leading-zero identifiers, formulas/totals, and filenames.
- UI: compare all pages, responsive layouts, menu order, dialogs, loading/error states, and keyboard/scanner workflows. The migration must replace only the server bridge unless an explicit UI change is approved.

## Release evidence
Every test case must record test ID, environment, commit SHA, migration version, input fixture, expected result, actual result, and pass/fail. Do not mark feature parity complete from static inspection alone.
