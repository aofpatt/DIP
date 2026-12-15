# DIP Stock source audit — frontend API bridge

Source: `index DIP Stock.txt` (5,372 physical lines; 527,002 bytes).

## Legacy bridge

- `srvRaw(fn, ...args)`: invokes `google.script.run[fn]`, unwraps `{ok,data,error}`, and converts Apps Script failures to rejected promises.
- `srv(fn, ...args)`: prepends the current `TOKEN` before calling `srvRaw`; used for authenticated calls.
- `srvT(fn, ms, ...args)`: wraps `srv` with a timeout race; it does not cancel the underlying operation.

The frontend contains exactly two textual `google.script.run` occurrences, both in `srvRaw()`. Replace this bridge with a typed HTTP client; preserve UI/DOM/CSS.

## Literal operation names discovered

Static scan: 57 unique names (57 names; call occurrence count varies).

```text
askDipBuddy
bootstrap
changeOwnPin
connectLineGroup
decideRegistration
deleteInventoryLot
deleteOrganization
deleteUser
doBackup
doTrigger
getAuditLogs
getCentralOverview
getDashboardStats
getFiscalSummary
getGeminiStatus
getGlobalLineStatus
getHospitalRequestCatalog
getHospitalRequests
getInventoryIntegrityAudit
getLineUsage
getNotifications
getRegistrationInfo
getResetPreview
getStockRange
getSystemHealth
getTransactionsRange
getTrash
getUsageSummary
importMedicines
listOrganizations
listRegistrations
listUsers
loginUser
logoutUser
markAllNotificationsRead
markSetupComplete
ping
purgeRecord
reassignUserOrg
resetOrgData
restoreRecord
saveAdjust
saveGeminiSettings
saveGlobalLineSettings
saveHospitalRequest
saveIssue
saveOrganization
savePlan
saveReceive
saveScannerUrl
saveSettings
saveUser
submitRegistration
testLineNow
testWeeklyDigestNow
verifySession
writeRecord
```

These are not yet a final API contract. Inspect each call site and backend signature. Variable-based calls are additional dynamic paths.

## Dynamic dispatch — migration blocker

- Generic wrapper parameter: `srvRaw(fn, ...)` and `srv(fn, ...)`.
- Offline queue stores a function name in each queued item and replays it via `srvT(it.fn, 90000, it.payload)`.
- Replace this with a strict allowlist and explicit schemas for supported queued operations (receive/issue/adjust as confirmed from queue producers).
- Never create an HTTP endpoint that accepts an arbitrary function name and dispatches arbitrary backend code.
- Define compatibility for existing local queue items: version, validate, migrate recognized operations, expire/reject unknown or malformed entries safely, preserve idempotency keys.

## API contract required for each operation

Operation ID and HTTP method/path; request/response schema; session requirement; role and tenant scope; tables touched and transaction boundary; idempotency/retry; timeout/offline behavior; parity tests. No SQL or Edge Function route should be generated from names alone.
