# Data Access and Mutation Matrix — Static Trace

Source: exact backend attachment `Code DIP Stock(1).txt` (3,606 lines). The matrix is a static regex-assisted trace and must be checked against the full function body before final API design. Sheet names are listed only where literal references were found; indirect helper access can be missing.

- Function declarations parsed: 190.
- Functions with detected auth, sheet access, or write operations: 108.
- Roles are extracted from literal `requireRole_` calls. An empty role column does **not** prove unrestricted access: authorization may be enforced by helper calls, caller context, or entrypoint behavior.

| Line | Function | Auth marker | Explicit role gate | Literal collections referenced | Detected write primitives |
|---:|---|---|---|---|---|
| 68 | `assertOwner_()` | owner-only | not statically detected | indirect/none | none detected |
| 84 | `doGet(e)` | webhook/entry | not statically detected | indirect/none | none detected |
| 97 | `setupOnce()` | owner-only | not statically detected | indirect/none | setProperty, deleteProperty |
| 155 | `seedDefaultOrgAndAdmin_()` | no direct auth call | not statically detected | Organizations, Users | appendRow_ |
| 192 | `dedupeOrganizations()` | owner-only | not statically detected | Organizations | clearContents |
| 218 | `dedupeUsers()` | owner-only | not statically detected | Users | clearContents |
| 246 | `getSS_()` | no direct auth call | not statically detected | indirect/none | setProperty, deleteProperty |
| 255 | `ensureSheets_()` | no direct auth call | not statically detected | indirect/none | insertSheet |
| 283 | `settingsCols_()` | no direct auth call | not statically detected | Settings | none detected |
| 287 | `upsertSettings_(orgId, obj)` | no direct auth call | not statically detected | Settings | appendRowsText_, setValue |
| 324 | `seedSettings_()` | no direct auth call | not statically detected | Settings, Organizations | none detected |
| 389 | `orgFixMap_()` | no direct auth call | not statically detected | Organizations | none detected |
| 436 | `appendRowsText_(sh, rows)` | no direct auth call | not statically detected | indirect/none | appendRowsText_ |
| 460 | `appendRow_(sh, row)` | no direct auth call | not statically detected | indirect/none | appendRow_, appendRowsText_ |
| 480 | `repairTextData()` | owner-only | not statically detected | indirect/none | none detected |
| 584 | `readSettingsFor_(orgId)` | no direct auth call | not statically detected | Settings | none detected |
| 613 | `nextDocNo_(prefix, orgId, dateStr)` | no direct auth call | not statically detected | Settings | none detected |
| 640 | `findOrgByCode_(code)` | no direct auth call | not statically detected | Organizations | none detected |
| 651 | `loginUser(username, pin)` | no direct auth call | not statically detected | Users, Organizations | setCell_ |
| 704 | `requireAuth_(token)` | auth | not statically detected | Users, Organizations | none detected |
| 737 | `assertActiveOrg_(orgId)` | no direct auth call | not statically detected | Organizations | none detected |
| 758 | `verifySession(token)` | auth | not statically detected | indirect/none | none detected |
| 762 | `changeOwnPin(token, oldPin, newPin)` | auth | not statically detected | Users | setCell_ |
| 784 | `logAudit_(session, action, module, recordId, before, after, source)` | no direct auth call | not statically detected | AuditLogs | appendRow_ |
| 795 | `getAuditLogs(token, requestedOrgId, limit)` | auth | CENTRAL_ADMIN, ORG_ADMIN | AuditLogs | none detected |
| 807 | `setCell_(sh, head, row, field, value)` | no direct auth call | not statically detected | indirect/none | setCell_, setValue |
| 820 | `listOrganizations(token, includeDeleted)` | auth | CENTRAL_ADMIN | Organizations | none detected |
| 835 | `saveOrganizationLocked_(token, rec)` | auth | CENTRAL_ADMIN | Organizations | appendRow_, setCell_ |
| 881 | `deleteOrganization(token, orgId)` | auth | CENTRAL_ADMIN | Organizations | setCell_ |
| 896 | `restoreOrganization(token, orgId)` | auth | CENTRAL_ADMIN | Organizations | setCell_ |
| 913 | `listUsers(token, requestedOrgId)` | auth | CENTRAL_ADMIN, ORG_ADMIN | Users | none detected |
| 929 | `saveUserLocked_(token, rec)` | auth | CENTRAL_ADMIN, ORG_ADMIN | Users | appendRow_, setCell_ |
| 991 | `deleteUser(token, id)` | auth | CENTRAL_ADMIN, ORG_ADMIN | Users | setCell_ |
| 1010 | `reassignUserOrg(token, userId, newOrgId)` | auth | CENTRAL_ADMIN | Organizations, Users | setCell_ |
| 1039 | `bootstrap(token, requestedOrgId)` | auth | not statically detected | Organizations, Transactions, Inventory, Medicines, Documents, Procurement, ExternalSources | setProperty |
| 1094 | `getUsageSummary(token, requestedOrgId)` | auth | not statically detected | Transactions | none detected |
| 1146 | `getInventoryIntegrityAudit(token, requestedOrgId)` | auth | CENTRAL_ADMIN, ORG_ADMIN | Organizations, Inventory, Medicines, Transactions | none detected |
| 1265 | `getTransactionsRange(token, requestedOrgId, fromDate, toDate)` | auth | not statically detected | Transactions | none detected |
| 1284 | `getStockAsOf(token, requestedOrgId, asOfDate)` | auth | not statically detected | Inventory, Transactions | none detected |
| 1334 | `getStockRange(token, requestedOrgId, fromDate, toDate)` | auth | not statically detected | Inventory, Transactions | none detected |
| 1381 | `getFiscalSummary(token, requestedOrgId, fy)` | auth | not statically detected | Inventory, Transactions | none detected |
| 1488 | `checkMedCode_(orgId, rec)` | no direct auth call | not statically detected | Medicines | none detected |
| 1497 | `checkMedBarcodes_(orgId, rec)` | no direct auth call | not statically detected | Medicines | none detected |
| 1512 | `writeRecord(token, payload)` | auth | CENTRAL_ADMIN, ORG_ADMIN | Medicines | appendRow_, setCell_ |
| 1619 | `importMedicines(token, payload)` | auth | ORG_ADMIN | Medicines | appendRowsText_ |
| 1659 | `getDashboardStats(token, requestedOrgId)` | auth | not statically detected | Medicines, Transactions, Inventory | none detected |
| 1734 | `findCommittedRequest_(orgId, requestId, expectedAction)` | no direct auth call | not statically detected | Transactions | none detected |
| 1778 | `saveReceive(token, payload)` | auth | not statically detected | Inventory, Transactions, Medicines, HospitalRequests | appendRowsText_, setCell_, deleteRows |
| 1930 | `ensureHospitalRequestsSheet_()` | no direct auth call | not statically detected | HospitalRequests | insertSheet |
| 1938 | `getHospitalRequestCatalog(token, requestedOrgId)` | auth | not statically detected | Medicines, Inventory, Transactions | none detected |
| 1967 | `getHospitalRequests(token, requestedOrgId)` | auth | not statically detected | HospitalRequests | none detected |
| 1979 | `saveHospitalRequest(token, payload)` | auth | not statically detected | ExternalSources, Medicines, HospitalRequests | appendRowsText_ |
| 2017 | `saveIssue(token, payload)` | auth | not statically detected | Inventory, Transactions | appendRowsText_, setValue, deleteRows |
| 2138 | `saveAdjust(token, payload)` | auth | CENTRAL_ADMIN, ORG_ADMIN | Inventory, Transactions | appendRow_, setValue, deleteRows |
| 2210 | `saveSettings(token, obj)` | auth | CENTRAL_ADMIN, ORG_ADMIN | Organizations | setCell_ |
| 2254 | `deleteInventoryLot(token, id, explicitOrgId)` | auth | CENTRAL_ADMIN, ORG_ADMIN | Inventory | setCell_ |
| 2274 | `getTrash(token, requestedOrgId)` | auth | CENTRAL_ADMIN, ORG_ADMIN | indirect/none | none detected |
| 2289 | `restoreRecord(token, sheetName, id)` | auth | CENTRAL_ADMIN, ORG_ADMIN | Medicines | setCell_ |
| 2315 | `purgeRecord(token, sheetName, id)` | auth | CENTRAL_ADMIN | indirect/none | deleteRow |
| 2344 | `getCentralOverview(token)` | auth | CENTRAL_ADMIN | Organizations, Medicines, Inventory, Settings | none detected |
| 2385 | `savePlan(token, payload)` | auth | not statically detected | Procurement | none detected |
| 2454 | `setAlertFingerprint_(key, value)` | no direct auth call | not statically detected | indirect/none | setProperty, deleteProperty |
| 2457 | `dailyCheckOrg_(org)` | no direct auth call | not statically detected | Inventory, Medicines | none detected |
| 2572 | `triggerOnly_(e)` | owner-only | not statically detected | indirect/none | none detected |
| 2576 | `dailyCheck(e)` | no direct auth call | not statically detected | Organizations | none detected |
| 2585 | `testLineNow(token, explicitOrgId)` | auth | CENTRAL_ADMIN, ORG_ADMIN | Organizations | none detected |
| 2596 | `weeklyDigestOrg_(org)` | no direct auth call | not statically detected | Medicines, Inventory, Transactions | none detected |
| 2627 | `weeklyDigest(e)` | no direct auth call | not statically detected | Organizations | none detected |
| 2635 | `testWeeklyDigestNow(token, explicitOrgId)` | auth | CENTRAL_ADMIN, ORG_ADMIN | Organizations | none detected |
| 2645 | `installTrigger()` | owner-only | not statically detected | indirect/none | none detected |
| 2658 | `doTrigger(token)` | auth | CENTRAL_ADMIN | indirect/none | none detected |
| 2704 | `buddyContext_(orgId)` | no direct auth call | not statically detected | Medicines, Inventory, Organizations, Transactions | none detected |
| 2758 | `askDipBuddy(token, message, history, requestedOrgId)` | auth | not statically detected | indirect/none | none detected |
| 2768 | `saveScannerUrl(token, url)` | auth | CENTRAL_ADMIN | indirect/none | none detected |
| 2784 | `getGeminiStatus(token)` | auth | CENTRAL_ADMIN | indirect/none | none detected |
| 2792 | `saveGeminiSettings(token, obj)` | auth | CENTRAL_ADMIN | indirect/none | none detected |
| 2820 | `webhookKey_()` | no direct auth call | not statically detected | indirect/none | setProperty |
| 2829 | `syncLineWebhook_()` | no direct auth call | not statically detected | indirect/none | setProperty |
| 2852 | `syncLineWebhook(token)` | auth | CENTRAL_ADMIN | indirect/none | none detected |
| 2858 | `getReadinessCheck(token)` | auth | CENTRAL_ADMIN | Users, Organizations, Medicines | none detected |
| 2908 | `repairStructure(token)` | auth | CENTRAL_ADMIN | indirect/none | setProperty |
| 2950 | `getResetPreview(token)` | auth | ORG_ADMIN | Organizations | none detected |
| 2959 | `resetOrgData(token, opts)` | auth | ORG_ADMIN | Settings | none detected |
| 2984 | `checkUserHealth(token)` | auth | CENTRAL_ADMIN | Users, Organizations, RegistrationRequests | none detected |
| 3020 | `createBackupManual()` | owner-only | not statically detected | indirect/none | none detected |
| 3021 | `createBackupManual_()` | no direct auth call | not statically detected | indirect/none | setProperty |
| 3048 | `doBackup(token)` | auth | CENTRAL_ADMIN | indirect/none | none detected |
| 3057 | `getSystemHealth(token)` | auth | CENTRAL_ADMIN | Organizations | none detected |
| 3078 | `markSetupComplete(token)` | auth | CENTRAL_ADMIN | indirect/none | none detected |
| 3107 | `doPost(e)` | webhook/entry | not statically detected | indirect/none | setProperty |
| 3128 | `regOrgs_()` | no direct auth call | not statically detected | Organizations | none detected |
| 3165 | `regIssueLink_(replyToken, lineUserId, sess)` | no direct auth call | not statically detected | RegistrationStates | appendRow_ |
| 3187 | `regStart_(ev)` | no direct auth call | not statically detected | Users, RegistrationRequests | none detected |
| 3196 | `regHandleText_(ev, text, sess)` | no direct auth call | not statically detected | Users, RegistrationRequests | none detected |
| 3215 | `handleLineEvent_(ev)` | no direct auth call | not statically detected | Users | none detected |
| 3308 | `getOrCreateGroupCode_(groupId)` | no direct auth call | not statically detected | LineGroupCodes | appendRow_ |
| 3318 | `connectLineGroup(token, code, explicitOrgId)` | auth | CENTRAL_ADMIN, ORG_ADMIN | LineGroupCodes | setCell_ |
| 3347 | `getRegistrationInfo(regToken)` | no direct auth call | not statically detected | RegistrationStates, Organizations | none detected |
| 3365 | `submitRegistrationLocked_(regToken, form)` | no direct auth call | not statically detected | RegistrationStates, Users, RegistrationRequests | appendRow_, setCell_ |
| 3420 | `listRegistrations(token, requestedOrgId)` | auth | CENTRAL_ADMIN, ORG_ADMIN | RegistrationRequests | none detected |
| 3432 | `decideRegistration(token, id, approve, role, note)` | auth | CENTRAL_ADMIN, ORG_ADMIN | RegistrationRequests, Users | appendRow_, setCell_ |
| 3484 | `recordNotification_(orgId, level, title, message, module, linkPage)` | no direct auth call | not statically detected | NotificationLogs | appendRow_ |
| 3491 | `getNotifications(token, limit)` | auth | not statically detected | NotificationLogs | none detected |
| 3501 | `markNotificationRead(token, id)` | auth | not statically detected | NotificationLogs | setCell_ |
| 3517 | `markAllNotificationsRead(token)` | auth | not statically detected | NotificationLogs | setCell_ |
| 3530 | `getLineUsage(token)` | auth | CENTRAL_ADMIN | Organizations | none detected |
| 3561 | `getGlobalLineStatus(token, verify)` | auth | CENTRAL_ADMIN | indirect/none | none detected |
| 3577 | `saveGlobalLineSettings(token, obj)` | auth | CENTRAL_ADMIN | indirect/none | none detected |

## Interpretation and follow-up
1. Review every `no direct auth call` item and every indirect helper to determine whether it is private/internal, trigger-only, webhook-only, or callable by a user.
2. Resolve all sheet names accessed through variables, generic helpers, constants, and dynamic dispatch.
3. Trace write order and rollback for each multi-resource mutation; convert business mutations to atomic SQL transactions.
4. Use this matrix to build an explicit route allowlist; never expose all 190 declarations as HTTP endpoints.
5. Confirm each API's input validation, output shape, tenant scope, audit event, and negative authorization cases in a route contract.
