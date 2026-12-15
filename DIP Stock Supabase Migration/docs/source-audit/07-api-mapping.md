# Frontend-to-Backend API Mapping

- Static scan of frontend `srv/srvRaw/srvT` calls found **57 literal names**.
- `srv()` prepends the session token; `srvRaw()` does not. `srvT()` is a timeout wrapper around `srv()`.
- New API must use explicit routes and validated request schemas, never arbitrary function-name dispatch.

| Legacy API | Frontend call count | Backend signature | Backend line | Match |
|---|---:|---|---:|---|
| `askDipBuddy` | 1 | `askDipBuddy(token, message, history, requestedOrgId)` | 2758 | yes |
| `bootstrap` | 2 | `bootstrap(token, requestedOrgId)` | 1039 | yes |
| `changeOwnPin` | 1 | `changeOwnPin(token, oldPin, newPin)` | 762 | yes |
| `connectLineGroup` | 1 | `connectLineGroup(token, code, explicitOrgId)` | 3318 | yes |
| `decideRegistration` | 2 | `decideRegistration(token, id, approve, role, note)` | 3432 | yes |
| `deleteInventoryLot` | 1 | `deleteInventoryLot(token, id, explicitOrgId)` | 2254 | yes |
| `deleteOrganization` | 1 | `deleteOrganization(token, orgId)` | 881 | yes |
| `deleteUser` | 1 | `deleteUser(token, id)` | 991 | yes |
| `doBackup` | 1 | `doBackup(token)` | 3048 | yes |
| `doTrigger` | 1 | `doTrigger(token)` | 2658 | yes |
| `getAuditLogs` | 1 | `getAuditLogs(token, requestedOrgId, limit)` | 795 | yes |
| `getCentralOverview` | 2 | `getCentralOverview(token)` | 2344 | yes |
| `getDashboardStats` | 1 | `getDashboardStats(token, requestedOrgId)` | 1659 | yes |
| `getFiscalSummary` | 3 | `getFiscalSummary(token, requestedOrgId, fy)` | 1381 | yes |
| `getGeminiStatus` | 2 | `getGeminiStatus(token)` | 2784 | yes |
| `getGlobalLineStatus` | 2 | `getGlobalLineStatus(token, verify)` | 3561 | yes |
| `getHospitalRequestCatalog` | 1 | `getHospitalRequestCatalog(token, requestedOrgId)` | 1938 | yes |
| `getHospitalRequests` | 3 | `getHospitalRequests(token, requestedOrgId)` | 1967 | yes |
| `getInventoryIntegrityAudit` | 1 | `getInventoryIntegrityAudit(token, requestedOrgId)` | 1146 | yes |
| `getLineUsage` | 1 | `getLineUsage(token)` | 3530 | yes |
| `getNotifications` | 2 | `getNotifications(token, limit)` | 3491 | yes |
| `getRegistrationInfo` | 1 | `getRegistrationInfo(regToken)` | 3347 | yes |
| `getResetPreview` | 1 | `getResetPreview(token)` | 2950 | yes |
| `getStockRange` | 1 | `getStockRange(token, requestedOrgId, fromDate, toDate)` | 1334 | yes |
| `getSystemHealth` | 2 | `getSystemHealth(token)` | 3057 | yes |
| `getTransactionsRange` | 4 | `getTransactionsRange(token, requestedOrgId, fromDate, toDate)` | 1265 | yes |
| `getTrash` | 1 | `getTrash(token, requestedOrgId)` | 2274 | yes |
| `getUsageSummary` | 1 | `getUsageSummary(token, requestedOrgId)` | 1094 | yes |
| `importMedicines` | 1 | `importMedicines(token, payload)` | 1619 | yes |
| `listOrganizations` | 4 | `listOrganizations(token, includeDeleted)` | 820 | yes |
| `listRegistrations` | 1 | `listRegistrations(token, requestedOrgId)` | 3420 | yes |
| `listUsers` | 1 | `listUsers(token, requestedOrgId)` | 913 | yes |
| `loginUser` | 1 | `loginUser(username, pin)` | 651 | yes |
| `logoutUser` | 1 | `logoutUser(token)` | 700 | yes |
| `markAllNotificationsRead` | 1 | `markAllNotificationsRead(token)` | 3517 | yes |
| `markSetupComplete` | 1 | `markSetupComplete(token)` | 3078 | yes |
| `ping` | 1 | `ping(NOT FOUND)` | 3087 | yes |
| `purgeRecord` | 1 | `purgeRecord(token, sheetName, id)` | 2315 | yes |
| `reassignUserOrg` | 1 | `reassignUserOrg(token, userId, newOrgId)` | 1010 | yes |
| `resetOrgData` | 1 | `resetOrgData(token, opts)` | 2959 | yes |
| `restoreRecord` | 1 | `restoreRecord(token, sheetName, id)` | 2289 | yes |
| `saveAdjust` | 4 | `saveAdjust(token, payload)` | 2138 | yes |
| `saveGeminiSettings` | 1 | `saveGeminiSettings(token, obj)` | 2792 | yes |
| `saveGlobalLineSettings` | 1 | `saveGlobalLineSettings(token, obj)` | 3577 | yes |
| `saveHospitalRequest` | 1 | `saveHospitalRequest(token, payload)` | 1979 | yes |
| `saveIssue` | 1 | `saveIssue(token, payload)` | 2017 | yes |
| `saveOrganization` | 1 | `saveOrganization(token, rec)` | 831 | yes |
| `savePlan` | 1 | `savePlan(token, payload)` | 2385 | yes |
| `saveReceive` | 2 | `saveReceive(token, payload)` | 1778 | yes |
| `saveScannerUrl` | 1 | `saveScannerUrl(token, url)` | 2768 | yes |
| `saveSettings` | 2 | `saveSettings(token, obj)` | 2210 | yes |
| `saveUser` | 1 | `saveUser(token, rec)` | 925 | yes |
| `submitRegistration` | 1 | `submitRegistration(regToken, form)` | 3361 | yes |
| `testLineNow` | 1 | `testLineNow(token, explicitOrgId)` | 2585 | yes |
| `testWeeklyDigestNow` | 1 | `testWeeklyDigestNow(token, explicitOrgId)` | 2635 | yes |
| `verifySession` | 1 | `verifySession(token)` | 758 | yes |
| `writeRecord` | 6 | `writeRecord(token, payload)` | 1512 | yes |

## Dynamic maintenance dispatch
- `repairStructure`: backend line 2908; invoked through `mtRun_(fn,...)`.
- `getReadinessCheck`: backend line 2858; invoked through `mtRun_(fn,...)`.
- `syncLineWebhook`: backend line 2852; invoked through `mtRun_(fn,...)`.
- `checkUserHealth`: backend line 2984; invoked through `mtRun_(fn,...)`.

## Offline transaction queue
The frontend persists a function name and payload in the offline queue, then replays via `srvT(it.fn, 90000, it.payload)`. Do not expose a generic arbitrary-function dispatcher. Implement a strict allowlist for `saveReceive`, `saveIssue`, and `saveAdjust`; explicitly inspect, expire, or safely migrate legacy queued payloads on cutover.

## Generic write endpoint
Legacy `writeRecord(token,payload)` accepts sheet/mode/record semantics. Replace with resource-specific operations, server-side field allowlists, role checks, tenant scoping, and transactional audit events.
