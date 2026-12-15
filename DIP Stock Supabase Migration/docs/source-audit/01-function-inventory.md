# DIP Stock source audit — function inventory

Source: uploaded `Code DIP Stock(1).txt` (3,606 physical lines; 265,225 bytes).
Method: lexical scan of named `function name(...)` declarations across all scopes.
Verified count: **190 named declarations**. A line-anchored scan finds 68; that is not the total because nested declarations are embedded/indented. These are not 190 public API endpoints.

## Named declarations by source order

```text
assertOwner_
withLock_
stripOrg_
doGet
setupOnce
onOpen
openSidebar
seedDefaultOrgAndAdmin_
dedupeOrganizations
dedupeUsers
getSS_
ensureSheets_
settingsCols_
upsertSettings_
isKnownSettingKey_
repairSettingsRows_
seedSettings_
headers_
orgFixMap_
fixOrgId_
cachedHeaders_
applyTextFormatsSheet_
applyTextFormats_
appendRowsText_
appendRowsTextInner_
appendRow_
realignPositionalHeaders_
repairTextData
repairTextData_
cacheGetBig_
cachePutBig_
cacheRemoveBig_
readSheet_
invalidateCache_
readActive_
publicSettings_
readSettingsFor_
nowStr_
uid_
ok_
err_
fiscalYear_
nextDocNo_
hashPin_
findOrgByCode_
loginUser
logoutUser
requireAuth_
requireRole_
resolveOrgScope_
assertActiveOrg_
resolveWriteOrg_
verifySession
changeOwnPin
logAudit_
getAuditLogs
setCell_
listOrganizations
saveOrganization
saveOrganizationLocked_
deleteOrganization
restoreOrganization
listUsers
saveUser
saveUserLocked_
deleteUser
reassignUserOrg
bootstrap
getUsageSummary
getInventoryIntegrityAudit
getTransactionsRange
getStockAsOf
lotQtyUpTo_
getStockRange
fyRange_
getFiscalSummary
isBusinessError_
systemErrorAlert_
gs1IsNumGtin_
gs1Norm_
gs1Valid_
splitBarcodes_
normBarcodeList_
normText_
canonMedType_
drugCodeNorm_
checkMedCode_
checkMedBarcodes_
writeRecord
renameMedicineEverywhere_
importMedicines
getDashboardStats
isValidISODate_
withIdempotency_
findCommittedRequest_
recordTransactionRecoveryIncident_
saveReceive
ensureHospitalRequestsSheet_
getHospitalRequestCatalog
getHospitalRequests
saveHospitalRequest
saveIssue
saveAdjust
saveSettings
deleteInventoryLot
getTrash
restoreRecord
purgeRecord
getCentralOverview
savePlan
lineCall_
lineCardMsg_
lineBodyMsg_
pushLine_
alertFingerprint_
setAlertFingerprint_
dailyCheckOrg_
triggerOnly_
dailyCheck
testLineNow
weeklyDigestOrg_
weeklyDigest
testWeeklyDigestNow
installTrigger
installTrigger_
doTrigger
geminiKey_
geminiModels_
geminiCall_
buddyContext_
buddyRateOk_
askDipBot_
askDipBuddy
saveScannerUrl
getGeminiStatus
saveGeminiSettings
lineWebhookStatus_
webhookKey_
webhookUrl_
syncLineWebhook_
autoSyncWebhookIfUrlChanged_
syncLineWebhook
getReadinessCheck
add
repairStructure
deleteRowsWhere_
getResetPreview
resetOrgData
checkUserHealth
createBackupManual
createBackupManual_
pruneBackups_
weeklyBackup
doBackup
getSystemHealth
markSetupComplete
ping
doPost
regSessGet_
regSessPut_
regSessDel_
regOrgs_
lineMsg_
qrMsg_
regOrgPrompt_
regIssueLink_
regStart_
regHandleText_
handleLineEvent_
lineReply_
lineGetProfileName_
pushLineToUser_
genCode_
getOrCreateGroupCode_
connectLineGroup
isRegTokenExpired_
getRegistrationInfo
submitRegistration
submitRegistrationLocked_
listRegistrations
decideRegistration
recordNotification_
getNotifications
markNotificationRead
markAllNotificationsRead
getLineUsage
maskSecret_
lineBotInfo_
getGlobalLineStatus
saveGlobalLineSettings
```

## Preliminary application-operation groups

This is name-based classification, not yet a verified route contract. Authorization, input/output shape, side effects and data access must be traced in each implementation.

- Authentication/session: `loginUser`, `logoutUser`, `verifySession`, `changeOwnPin`.
- Organization/user administration: `listOrganizations`, `saveOrganization`, `deleteOrganization`, `restoreOrganization`, `listUsers`, `saveUser`, `deleteUser`, `reassignUserOrg`, `listRegistrations`, `decideRegistration`.
- Bootstrap/dashboard/reporting: `bootstrap`, `getUsageSummary`, `getInventoryIntegrityAudit`, `getTransactionsRange`, `getStockRange`, `getFiscalSummary`, `getDashboardStats`, `getCentralOverview`, `getAuditLogs`, `getTrash`, `getSystemHealth`, `getResetPreview`.
- Catalog/stock: `writeRecord`, `importMedicines`, `saveReceive`, `saveIssue`, `saveAdjust`, `deleteInventoryLot`, `restoreRecord`, `purgeRecord`.
- Procurement/hospital request/settings: `savePlan`, `getHospitalRequestCatalog`, `getHospitalRequests`, `saveHospitalRequest`, `saveSettings`, `saveScannerUrl`, `markSetupComplete`.
- LINE/notifications: `connectLineGroup`, `getNotifications`, `markNotificationRead`, `markAllNotificationsRead`, `getLineUsage`, `getGlobalLineStatus`, `saveGlobalLineSettings`, `testLineNow`, `testWeeklyDigestNow`, `doPost`.
- Gemini: `askDipBuddy`, `getGeminiStatus`, `saveGeminiSettings`.
- Operations: `doBackup`, `doTrigger`, `ping`, `resetOrgData`, `repairStructure`, `checkUserHealth`.

## Required follow-up

1. Separate top-level callable operations from nested helpers and callbacks.
2. Trace each operation's arguments, response shape, authorization/role checks, organization scope, reads/writes, external side effects, and errors.
3. Inspect dynamic dispatch and scheduled entry points independently.
4. Reconcile earlier count 189; this scan of current source finds 190 named declarations.
5. Do not design SQL or expose routes from function names alone.
