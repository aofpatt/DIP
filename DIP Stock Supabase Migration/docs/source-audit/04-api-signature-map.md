# DIP Stock source audit — literal API signature map

Sources: exact current uploaded backend and frontend source files. Backend signature line numbers are physical source lines. Frontend line numbers are physical source lines. This is a signature/call-site index, not a security approval or final REST design.

| Frontend operation | Backend signature | Backend line | Frontend call-site lines |
|---|---|---:|---|
| askDipBuddy | `askDipBuddy(token, message, history, requestedOrgId)` | 2758 | 1386 |
| bootstrap | `bootstrap(token, requestedOrgId)` | 1039 | 1504, 1591 |
| changeOwnPin | `changeOwnPin(token, oldPin, newPin)` | 763 | 1489 |
| connectLineGroup | `connectLineGroup(token, code, explicitOrgId)` | 3318 | 5263 |
| decideRegistration | `decideRegistration(token, id, approve, role, note)` | 3432 | 5204, 5218 |
| deleteInventoryLot | `deleteInventoryLot(token, id, explicitOrgId)` | 2254 | 2621 |
| deleteOrganization | `deleteOrganization(token, orgId)` | 881 | 4616 |
| deleteUser | `deleteUser(token, id)` | 991 | 4504 |
| doBackup | `doBackup(token)` | 3048 | 4855 |
| doTrigger | `doTrigger(token)` | 2658 | 4863 |
| getAuditLogs | `getAuditLogs(token, requestedOrgId, limit)` | 796 | 4702 |
| getCentralOverview | `getCentralOverview(token)` | 2344 | 1574, 4870 |
| getDashboardStats | `getDashboardStats(token, requestedOrgId)` | 1659 | 2092 |
| getFiscalSummary | `getFiscalSummary(token, requestedOrgId, fy)` | 1381 | 3948, 3982 |
| getGeminiStatus | `getGeminiStatus(token)` | 2784 | 1414, 1441 |
| getGlobalLineStatus | `getGlobalLineStatus(token, verify)` | 3561 | 4849, 5280 |
| getHospitalRequestCatalog | `getHospitalRequestCatalog(token, requestedOrgId)` | 1938 | 3414 |
| getHospitalRequests | `getHospitalRequests(token, requestedOrgId)` | 1968 | 3414, 3460, 3833 |
| getInventoryIntegrityAudit | `getInventoryIntegrityAudit(token, requestedOrgId)` | 1146 | 4721 |
| getLineUsage | `getLineUsage(token)` | 3530 | 5314 |
| getNotifications | `getNotifications(token, limit)` | 3491 | 5226, 5236 |
| getRegistrationInfo | `getRegistrationInfo(regToken)` | 3347 | 5127 |
| getResetPreview | `getResetPreview(token)` | 2950 | 2205 |
| getStockRange | `getStockRange(token, requestedOrgId, fromDate, toDate)` | 1334 | 3303 |
| getSystemHealth | `getSystemHealth(token)` | 3057 | 4906, 5329 |
| getTransactionsRange | `getTransactionsRange(token, requestedOrgId, fromDate, toDate)` | 1265 | 4063, 4105, 4124, 4207 |
| getTrash | `getTrash(token, requestedOrgId)` | 2274 | 4655 |
| getUsageSummary | `getUsageSummary(token, requestedOrgId)` | 1094 | 950 |
| importMedicines | `importMedicines(token, payload)` | 1619 | 2606 |
| listOrganizations | `listOrganizations(token, includeDeleted)` | 820 | 1581, 4453, 4592, 5169 |
| listRegistrations | `listRegistrations(token, requestedOrgId)` | 3420 | 5172 |
| listUsers | `listUsers(token, requestedOrgId)` | 913 | 4456 |
| loginUser | `loginUser(username, pin)` | 651 | 1303 |
| logoutUser | `logoutUser(token)` | 701 | 1465 |
| markAllNotificationsRead | `markAllNotificationsRead(token)` | 3517 | 5250 |
| markSetupComplete | `markSetupComplete(token)` | 3078 | 5356 |
| ping | `ping()` | 3088 | 1629 |
| purgeRecord | `purgeRecord(token, sheetName, id)` | 2315 | 4686 |
| reassignUserOrg | `reassignUserOrg(token, userId, newOrgId)` | 1010 | 4523 |
| resetOrgData | `resetOrgData(token, opts)` | 2959 | 2216 |
| restoreRecord | `restoreRecord(token, sheetName, id)` | 2289 | 4677 |
| saveAdjust | `saveAdjust(token, payload)` | 2138 | 2366, 3329, 3393, 3925 |
| saveGeminiSettings | `saveGeminiSettings(token, obj)` | 2792 | 1431 |
| saveGlobalLineSettings | `saveGlobalLineSettings(token, obj)` | 3577 | 5302 |
| saveHospitalRequest | `saveHospitalRequest(token, payload)` | 1980 | 3459 |
| saveIssue | `saveIssue(token, payload)` | 2019 | 3139 |
| saveOrganization | `saveOrganization(token, rec)` | 831 | 4643 |
| savePlan | `savePlan(token, payload)` | 2385 | 4397 |
| saveReceive | `saveReceive(token, payload)` | 1778 | 2337, 2929 |
| saveScannerUrl | `saveScannerUrl(token, url)` | 2768 | 1402 |
| saveSettings | `saveSettings(token, obj)` | 2210 | 4807, 5273 |
| saveUser | `saveUser(token, rec)` | 925 | 4582 |
| submitRegistration | `submitRegistration(regToken, form)` | 3361 | 5157 |
| testLineNow | `testLineNow(token, explicitOrgId)` | 2585 | 4830 |
| testWeeklyDigestNow | `testWeeklyDigestNow(token, explicitOrgId)` | 2635 | 4821 |
| verifySession | `verifySession(token)` | 759 | 1631 |
| writeRecord | `writeRecord(token, payload)` | 1513 | 2415, 2461, 2530, 4434, 4797 |

## Findings requiring explicit API redesign

1. `writeRecord(token, payload)` is a generic table/mode/record mutation interface. Do not reproduce it as an unrestricted generic database write endpoint. Replace with bounded catalog/document/external-source operations after auditing all call sites and role checks.
2. `restoreRecord` and `purgeRecord` accept a sheet/table name. The new API must use a strict table allowlist and preferably distinct typed operations.
3. `getRegistrationInfo` and `submitRegistration` are token-based public registration flows and do not take a logged-in session token. They need narrowly scoped, expiring, one-time tokens and abuse protection.
4. `loginUser` accepts username/PIN and has no session token; its credential migration and throttling must be designed separately.
5. `ping` is unauthenticated and currently exposes a legacy database readiness boolean. Reassess what public health metadata is safe to expose.
6. `doBackup`, `doTrigger`, `resetOrgData`, and system configuration operations are high-impact administrative actions. Verify exact role gates and add explicit confirmation/audit requirements.
7. `markNotificationRead` exists in backend but was not found among the literal frontend call names; determine whether unused, dynamically invoked, or obsolete before deciding parity scope.
8. The table-name argument and generic write payloads mean function name mapping alone is insufficient to design safe REST routes.

## Scope caveat

This table covers all 57 unique literal frontend names matched to backend named declarations. It does not yet document payload field schemas, return object structures, per-operation authorization, or every dynamic queue call. Those are the next audit tasks.
