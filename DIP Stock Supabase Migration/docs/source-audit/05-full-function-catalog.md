# Complete Backend Function Catalog

- Source: `Code DIP Stock(1).txt`, 3606 lines.
- Frontend source: `index DIP Stock.txt`, 5372 lines.
- Static parser found **190 unique top-level function declarations**.
- Frontend literal `srv/srvRaw/srvT` call names: **57**.
- Dynamic maintenance dispatch names found: `repairStructure`, `getReadinessCheck`, `syncLineWebhook`, `checkUserHealth`.
- Static inventory only; classification is preliminary. Every body still requires semantic review and test coverage.

## Function inventory

| Line | Function and parameters | Preliminary class | GAS services referenced in body | Nearby source comment |
|---:|---|---|---|---|
| 68 | `assertOwner_()` | internal helper | Session | — |
| 74 | `withLock_(ms, fn)` | internal helper | LockService | — |
| 81 | `stripOrg_(o)` | internal helper | — | — |
| 84 | `doGet(e)` | API/entry | HtmlService | DIP Stock (Digital Inventory & Pharmaceutical Stock Management) v7 (Multi-Organization)  BACKEND — Code.gs  ⭐ วิธีติดตั้ง: วางไฟล์นี้ทั้งหมดเป็น Code.gs แล้วรัน setupOnce() 1 ครั้ง |
| 97 | `setupOnce()` | setup/trigger/other | SpreadsheetApp | DIP Stock (Digital Inventory & Pharmaceutical Stock Management) v7 (Multi-Organization)  BACKEND — Code.gs  ⭐ วิธีติดตั้ง: วางไฟล์นี้ทั้งหมดเป็น Code.gs แล้วรัน setupOnce() 1 ครั้ง |
| 119 | `onOpen()` | setup/trigger/other | SpreadsheetApp | — |
| 134 | `openSidebar()` | setup/trigger/other | SpreadsheetApp, HtmlService | — |
| 155 | `seedDefaultOrgAndAdmin_()` | internal helper | LockService | — |
| 192 | `dedupeOrganizations()` | setup/trigger/other | SpreadsheetApp | // ---- เครื่องมือดูแลรักษาข้อมูล (รันเองครั้งเดียวจาก Apps Script Editor ถ้าจำเป็น) ---- // ใช้แก้ไขกรณีมีแถวองค์กร/ผู้ใช้ซ้ำเกิดขึ้น (เช่น จากบั๊กเดิมที่แก้ไปแล้ว) // วิธีใช้: เป |
| 218 | `dedupeUsers()` | setup/trigger/other | SpreadsheetApp | // เช่นเดียวกันสำหรับ Users (เผื่อมีแอดมิน "admin" ซ้ำจากบั๊กเดิม) — คงไว้เฉพาะแถวแรกสุดของแต่ละ username+org_id |
| 246 | `getSS_()` | internal helper | SpreadsheetApp | DIP Stock (Digital Inventory & Pharmaceutical Stock Management) v7 (Multi-Organization)  BACKEND — Code.gs  ⭐ วิธีติดตั้ง: วางไฟล์นี้ทั้งหมดเป็น Code.gs แล้วรัน setupOnce() 1 ครั้ง |
| 255 | `ensureSheets_()` | internal helper | — | — |
| 283 | `settingsCols_()` | internal helper | — | DIP Stock (Digital Inventory & Pharmaceutical Stock Management) v7 (Multi-Organization)  BACKEND — Code.gs  ⭐ วิธีติดตั้ง: วางไฟล์นี้ทั้งหมดเป็น Code.gs แล้วรัน setupOnce() 1 ครั้ง |
| 287 | `upsertSettings_(orgId, obj)` | internal helper | SpreadsheetApp | — |
| 303 | `isKnownSettingKey_(k)` | internal helper | — | — |
| 309 | `repairSettingsRows_()` | internal helper | — | // ซ่อมแถวที่เคยถูกเขียนผิดคอลัมน์ (เช่น [key,value,org_id] ได้ค่า 'GLOBAL',ชื่อคีย์,ค่า) ให้กลับมาอยู่ถูกช่อง |
| 324 | `seedSettings_()` | internal helper | — | — |
| 342 | `headers_(sh)` | internal helper | — | — |
| 389 | `orgFixMap_()` | internal helper | — | // แผนที่ "เลขที่ถูกตัด 0 นำหน้า" -> รหัสจริง (ใช้ซ่อมข้อมูลเก่าที่เสียหายแล้วตอนอ่าน) |
| 410 | `fixOrgId_(v)` | internal helper | — | — |
| 417 | `cachedHeaders_(sh)` | internal helper | — | — |
| 422 | `applyTextFormatsSheet_(sh)` | internal helper | — | — |
| 430 | `applyTextFormats_()` | internal helper | — | — |
| 436 | `appendRowsText_(sh, rows)` | internal helper | — | — |
| 440 | `appendRowsTextInner_(sh, rows)` | internal helper | — | — |
| 460 | `appendRow_(sh, row)` | internal helper | — | — |
| 465 | `realignPositionalHeaders_()` | internal helper | — | — |
| 480 | `repairTextData()` | setup/trigger/other | — | — |
| 481 | `repairTextData_()` | internal helper | SpreadsheetApp | — |
| 514 | `cacheGetBig_(ck)` | internal helper | — | // ตัวอักษร (ไทย 3 ไบต์/ตัว → ≈90KB ต่อก้อน) |
| 523 | `cachePutBig_(ck, str, ttl)` | internal helper | — | — |
| 529 | `cacheRemoveBig_(ck)` | internal helper | — | — |
| 540 | `readSheet_(name)` | internal helper | Utilities | — |
| 567 | `invalidateCache_(name)` | internal helper | — | — |
| 568 | `readActive_(name, orgId)` | internal helper | — | — |
| 579 | `publicSettings_(orgId)` | internal helper | — | — |
| 584 | `readSettingsFor_(orgId)` | internal helper | — | — |
| 596 | `nowStr_()` | internal helper | Utilities | — |
| 600 | `uid_(p)` | internal helper | — | // id ต้องไม่ซ้ำแม้สร้างหลายแถวใน ms เดียวกัน (เดิมสุ่ม 4 หลัก ใบรับหลายรายการมีโอกาสชนกัน ทำให้เบิกผิด Lot) |
| 601 | `ok_(d)` | internal helper | — | — |
| 602 | `err_(m)` | internal helper | — | — |
| 603 | `fiscalYear_(d)` | internal helper | — | — |
| 613 | `nextDocNo_(prefix, orgId, dateStr)` | internal helper | — | // หมายเหตุ: ฟังก์ชันนี้ไม่ได้ขอ Lock เองอีกต่อไป เพราะทุกจุดที่เรียกใช้ (saveReceive/saveIssue/saveAdjust) // ถือ LockService.getScriptLock() ของตัวเองอยู่แล้วก่อนเรียก — ถ้าขอ Lo |
| 634 | `hashPin_(orgId, username, pin)` | internal helper | Utilities | // PIN-based multi-org authentication. ไม่มีการเชื่อถือ org_id/role จาก Frontend // ทุกฟังก์ชัน Backend ที่แตะข้อมูลต้องเรียก requireAuth_(token) เพื่อดึง session จริงจากเซิร์ฟเวอร |
| 640 | `findOrgByCode_(code)` | internal helper | — | — |
| 651 | `loginUser(username, pin)` | API/entry | Utilities | // loginUser: orgCode = 'CENTRAL' สำหรับผู้ดูแลระบบกลาง, หรือรหัสองค์กรสำหรับ Staff/Org Admin |
| 700 | `logoutUser(token)` | API/entry | — | — |
| 704 | `requireAuth_(token)` | internal helper | — | — |
| 728 | `requireRole_(session, roles)` | internal helper | — | — |
| 732 | `resolveOrgScope_(session, requestedOrgId)` | internal helper | — | // คืน org_id ที่อนุญาตให้เข้าถึง: central_admin ระบุ org ที่ต้องการดูได้ (ผ่าน requestedOrgId), คนอื่นบังคับเป็น org ตัวเอง |
| 737 | `assertActiveOrg_(orgId)` | internal helper | — | // ตรวจว่าหน่วยบริการมีอยู่และยังเปิดใช้งานก่อนเขียนข้อมูลทุกครั้ง |
| 748 | `resolveWriteOrg_(session, explicitOrgId)` | internal helper | — | // สำหรับ operation ที่เขียน/แก้ไขข้อมูลหน่วยบริการ: central_admin ต้องระบุหน่วยที่เลือกชัดเจน // และทุกบทบาทต้องเขียนได้เฉพาะหน่วยที่มีอยู่และเปิดใช้งาน เพื่อกันการสร้างข้อมูลกำพร |
| 758 | `verifySession(token)` | API/entry | — | — |
| 762 | `changeOwnPin(token, oldPin, newPin)` | API/entry | Session | — |
| 784 | `logAudit_(session, action, module, recordId, before, after, source)` | internal helper | — | DIP Stock (Digital Inventory & Pharmaceutical Stock Management) v7 (Multi-Organization)  BACKEND — Code.gs  ⭐ วิธีติดตั้ง: วางไฟล์นี้ทั้งหมดเป็น Code.gs แล้วรัน setupOnce() 1 ครั้ง |
| 795 | `getAuditLogs(token, requestedOrgId, limit)` | API/entry | — | — |
| 807 | `setCell_(sh, head, row, field, value)` | internal helper | — | — |
| 820 | `listOrganizations(token, includeDeleted)` | API/entry | — | // เฉพาะ Central Admin เท่านั้นที่จัดการหน่วยบริการได้ |
| 831 | `saveOrganization(token, rec)` | API/entry | — | // ล็อกการสร้าง/แก้ไขหน่วยบริการ เพื่อกันรหัสหน่วยบริการซ้ำเมื่อมีผู้ดูแลกดพร้อมกัน |
| 835 | `saveOrganizationLocked_(token, rec)` | internal helper | — | — |
| 881 | `deleteOrganization(token, orgId)` | API/entry | — | — |
| 896 | `restoreOrganization(token, orgId)` | mutation/workflow | — | — |
| 913 | `listUsers(token, requestedOrgId)` | API/entry | — | DIP Stock (Digital Inventory & Pharmaceutical Stock Management) v7 (Multi-Organization)  BACKEND — Code.gs  ⭐ วิธีติดตั้ง: วางไฟล์นี้ทั้งหมดเป็น Code.gs แล้วรัน setupOnce() 1 ครั้ง |
| 925 | `saveUser(token, rec)` | API/entry | — | // ล็อกการจัดการบัญชี เพื่อกัน Username ซ้ำจากคำขอพร้อมกัน |
| 929 | `saveUserLocked_(token, rec)` | internal helper | — | — |
| 991 | `deleteUser(token, id)` | API/entry | — | — |
| 1010 | `reassignUserOrg(token, userId, newOrgId)` | API/entry | — | // ย้ายหน่วยบริการของผู้ใช้ — Central Admin เท่านั้น (ใช้ซ่อมบัญชีที่ org_id ว่างจากบั๊กฟอร์มเดิม และรองรับการย้ายจริง) |
| 1039 | `bootstrap(token, requestedOrgId)` | API/entry | Utilities | // โหลดเฉพาะข้อมูลที่จำเป็นของ "หน่วยบริการเดียว" ต่อครั้ง (ไม่โหลดทุก รพ.สต.) // Transactions จำกัดจำนวนล่าสุดเพื่อประสิทธิภาพของ Dashboard |
| 1094 | `getUsageSummary(token, requestedOrgId)` | API/entry | Utilities | // สรุปการจ่ายยาแบบคำนวณจากธุรกรรมทั้งหมดฝั่งเซิร์ฟเวอร์ ไม่ใช้ Transactions ที่ bootstrap จำกัดไว้ 1,500 รายการ // คืนยอดรายเดือน 12 เดือนปฏิทินล่าสุด และยอดใช้ย้อนหลัง 6 เดือนสำห |
| 1146 | `getInventoryIntegrityAudit(token, requestedOrgId)` | API/entry | — | // ตรวจสุขภาพข้อมูลคลังแบบอ่านอย่างเดียว — ไม่แก้ไขยอดหรือประวัติใด ๆ // เปรียบเทียบยอดคงเหลือกับ Ledger เฉพาะ Lot ที่มีประวัติ RECEIVE ครบพอให้คำนวณได้ |
| 1265 | `getTransactionsRange(token, requestedOrgId, fromDate, toDate)` | API/entry | — | // สำหรับรายงานที่ต้องการช่วงข้อมูลยาวกว่า bootstrap ปกติ (เช่น ทะเบียนรับ-จ่ายตามช่วงวันที่) |
| 1284 | `getStockAsOf(token, requestedOrgId, asOfDate)` | read/diagnostic | — | // คำนวณยอดคงคลัง "ณ วันที่ย้อนหลัง" โดยไล่ประวัติ Transaction ของแต่ละ Lot ตามลำดับเวลาจนถึงวันที่ระบุ // ข้อจำกัด: การปรับยอด (ADJUST/EXPIRE) อ้างอิงค่าที่บันทึกไว้ในหมายเหตุ ณ ต |
| 1321 | `lotQtyUpTo_(events, pred)` | internal helper | — | // รายงานคงคลังแบบ "ช่วงวันที่ ตั้งแต่-ถึง": ยอดยกมา / รับเข้า / จ่ายออก / ปรับยอด / คงเหลือปลายงวด ต่อ Lot // คำนวณจากประวัติ Transaction ของแต่ละ Lot (ADJUST/EXPIRE อ่านยอดใหม่จา |
| 1334 | `getStockRange(token, requestedOrgId, fromDate, toDate)` | API/entry | — | — |
| 1380 | `fyRange_(fy)` | internal helper | — | // สรุปตามปีงบประมาณ (1 ต.ค. – 30 ก.ย., พ.ศ.): ยกมา/รับ/จ่าย/ปรับ/คงเหลือ รายตัวยา + แยกไตรมาส |
| 1381 | `getFiscalSummary(token, requestedOrgId, fy)` | API/entry | — | — |
| 1432 | `isBusinessError_(msg)` | internal helper | — | — |
| 1438 | `systemErrorAlert_(orgId, context, message)` | internal helper | — | // สำหรับข้อผิดพลาดที่ "ไม่ใช่" การตรวจสอบข้อมูลปกติ (เช่น Sheet เข้าถึงไม่ได้ Quota เกิน ฯลฯ) // ให้บันทึกลง Notification Center ระดับ Critical และส่ง LINE แจ้ง Org Admin/ผู้รับผิ |
| 1459 | `gs1IsNumGtin_(c)` | internal helper | — | DIP Stock (Digital Inventory & Pharmaceutical Stock Management) v7 (Multi-Organization)  BACKEND — Code.gs  ⭐ วิธีติดตั้ง: วางไฟล์นี้ทั้งหมดเป็น Code.gs แล้วรัน setupOnce() 1 ครั้ง |
| 1460 | `gs1Norm_(c)` | internal helper | — | — |
| 1465 | `gs1Valid_(c)` | internal helper | — | — |
| 1470 | `splitBarcodes_(s)` | internal helper | — | — |
| 1471 | `normBarcodeList_(s)` | internal helper | — | — |
| 1479 | `normText_(v)` | internal helper | — | — |
| 1480 | `canonMedType_(v)` | internal helper | — | — |
| 1487 | `drugCodeNorm_(v)` | internal helper | — | DIP Stock (Digital Inventory & Pharmaceutical Stock Management) v7 (Multi-Organization)  BACKEND — Code.gs  ⭐ วิธีติดตั้ง: วางไฟล์นี้ทั้งหมดเป็น Code.gs แล้วรัน setupOnce() 1 ครั้ง |
| 1488 | `checkMedCode_(orgId, rec)` | internal helper | — | — |
| 1497 | `checkMedBarcodes_(orgId, rec)` | internal helper | — | — |
| 1512 | `writeRecord(token, payload)` | API/entry | LockService | — |
| 1594 | `renameMedicineEverywhere_(orgId, medId, oldName, newName)` | internal helper | — | — |
| 1619 | `importMedicines(token, payload)` | API/entry | LockService | // นำเข้าทะเบียนเวชภัณฑ์จากไฟล์ (Excel/CSV) — ข้ามรายการชื่อซ้ำ เฉพาะผู้ดูแลเท่านั้น |
| 1659 | `getDashboardStats(token, requestedOrgId)` | API/entry | Utilities | // สถิติสำหรับกราฟหน้าภาพรวม (คำนวณจากรายการทั้งหมด ไม่จำกัด 1,500 แถวล่าสุด) |
| 1703 | `isValidISODate_(value)` | internal helper | — | // ตรวจวันที่ ISO yyyy-MM-dd แบบปฏิทินจริง เพื่อไม่ให้วันที่ผิดรูปแบบทำให้รายงานเรียง/กรองผิด |
| 1713 | `withIdempotency_(requestId, fn, scopeKey)` | internal helper | Utilities | // ป้องกัน Double-Click / Network Retry: ถ้า requestId เดิมเคยถูกประมวลผลแล้ว คืนผลลัพธ์เดิมทันที |
| 1734 | `findCommittedRequest_(orgId, requestId, expectedAction)` | internal helper | — | // Durable idempotency guard: Cache may expire or be evicted, so inspect the persisted // Transactions ledger while the caller holds ScriptLock before creating a new movement. // R |
| 1758 | `recordTransactionRecoveryIncident_(session, action, orgId, requestId, docNo, originalError, rollbackErrors, details)` | internal helper | — | // บันทึกเหตุการณ์เมื่อ rollback ไม่สมบูรณ์ เพื่อให้ผู้ดูแลรู้ว่าต้องตรวจยอด Lot และ Ledger ด้วยมือ |
| 1778 | `saveReceive(token, payload)` | API/entry | LockService, Utilities | DIP Stock (Digital Inventory & Pharmaceutical Stock Management) v7 (Multi-Organization)  BACKEND — Code.gs  ⭐ วิธีติดตั้ง: วางไฟล์นี้ทั้งหมดเป็น Code.gs แล้วรัน setupOnce() 1 ครั้ง |
| 1930 | `ensureHospitalRequestsSheet_()` | internal helper | — | DIP Stock (Digital Inventory & Pharmaceutical Stock Management) v7 (Multi-Organization)  BACKEND — Code.gs  ⭐ วิธีติดตั้ง: วางไฟล์นี้ทั้งหมดเป็น Code.gs แล้วรัน setupOnce() 1 ครั้ง |
| 1938 | `getHospitalRequestCatalog(token, requestedOrgId)` | API/entry | Utilities | // คำนวณทะเบียนรายการและอัตราใช้จากธุรกรรม ISSUE จริงย้อนหลัง 3 เดือนเต็ม |
| 1967 | `getHospitalRequests(token, requestedOrgId)` | API/entry | — | — |
| 1979 | `saveHospitalRequest(token, payload)` | API/entry | LockService | — |
| 2017 | `saveIssue(token, payload)` | API/entry | LockService | — |
| 2138 | `saveAdjust(token, payload)` | API/entry | LockService | DIP Stock (Digital Inventory & Pharmaceutical Stock Management) v7 (Multi-Organization)  BACKEND — Code.gs  ⭐ วิธีติดตั้ง: วางไฟล์นี้ทั้งหมดเป็น Code.gs แล้วรัน setupOnce() 1 ครั้ง |
| 2210 | `saveSettings(token, obj)` | API/entry | — | DIP Stock (Digital Inventory & Pharmaceutical Stock Management) v7 (Multi-Organization)  BACKEND — Code.gs  ⭐ วิธีติดตั้ง: วางไฟล์นี้ทั้งหมดเป็น Code.gs แล้วรัน setupOnce() 1 ครั้ง |
| 2254 | `deleteInventoryLot(token, id, explicitOrgId)` | API/entry | LockService | // ลบ Lot คงคลัง (ย้ายถังขยะ) — writeRecord ไม่เปิดตาราง Inventory จึงต้องมี API เฉพาะ |
| 2274 | `getTrash(token, requestedOrgId)` | API/entry | — | — |
| 2289 | `restoreRecord(token, sheetName, id)` | API/entry | — | — |
| 2315 | `purgeRecord(token, sheetName, id)` | API/entry | LockService | — |
| 2344 | `getCentralOverview(token)` | API/entry | — | // สรุปภาพรวมทุกหน่วยบริการสำหรับ Central Admin โดยไม่ส่งข้อมูลรายละเอียดทั้งหมดกลับไป |
| 2385 | `savePlan(token, payload)` | API/entry | — | DIP Stock (Digital Inventory & Pharmaceutical Stock Management) v7 (Multi-Organization)  BACKEND — Code.gs  ⭐ วิธีติดตั้ง: วางไฟล์นี้ทั้งหมดเป็น Code.gs แล้วรัน setupOnce() 1 ครั้ง |
| 2404 | `lineCall_(method, url, token, payload)` | internal helper | UrlFetchApp | — |
| 2421 | `lineCardMsg_(text, card)` | internal helper | ScriptApp | // ข้อความแจ้งเตือนที่มีลิงก์ → ส่งเป็นการ์ด (Flex) พร้อมปุ่มกด แทนการแปะ URL ยาวๆ ในข้อความ |
| 2433 | `lineBodyMsg_(text, card)` | internal helper | — | — |
| 2434 | `pushLine_(orgId, text, card)` | internal helper | — | — |
| 2448 | `alertFingerprint_(value)` | internal helper | Utilities | — |
| 2454 | `setAlertFingerprint_(key, value)` | internal helper | — | — |
| 2457 | `dailyCheckOrg_(org)` | internal helper | Utilities | — |
| 2572 | `triggerOnly_(e)` | internal helper | — | DIP Stock (Digital Inventory & Pharmaceutical Stock Management) v7 (Multi-Organization)  BACKEND — Code.gs  ⭐ วิธีติดตั้ง: วางไฟล์นี้ทั้งหมดเป็น Code.gs แล้วรัน setupOnce() 1 ครั้ง |
| 2576 | `dailyCheck(e)` | setup/trigger/other | — | — |
| 2585 | `testLineNow(token, explicitOrgId)` | API/entry | — | — |
| 2596 | `weeklyDigestOrg_(org)` | internal helper | Utilities | DIP Stock (Digital Inventory & Pharmaceutical Stock Management) v7 (Multi-Organization)  BACKEND — Code.gs  ⭐ วิธีติดตั้ง: วางไฟล์นี้ทั้งหมดเป็น Code.gs แล้วรัน setupOnce() 1 ครั้ง |
| 2627 | `weeklyDigest(e)` | setup/trigger/other | — | — |
| 2635 | `testWeeklyDigestNow(token, explicitOrgId)` | API/entry | — | — |
| 2645 | `installTrigger()` | mutation/workflow | — | — |
| 2646 | `installTrigger_()` | internal helper | ScriptApp | — |
| 2658 | `doTrigger(token)` | API/entry | — | — |
| 2674 | `geminiKey_()` | internal helper | — | — |
| 2676 | `geminiModels_()` | internal helper | — | — |
| 2681 | `geminiCall_(system, contents, key)` | internal helper | UrlFetchApp | // เรียก Gemini (REST) ไล่รุ่นสำรองตามลำดับ — ส่ง API Key ทาง header (ไม่ใส่ใน URL) |
| 2704 | `buddyContext_(orgId)` | internal helper | Utilities | // ข้อมูลสรุปเฉพาะตัวเลข/ชื่อเวชภัณฑ์ของหน่วยบริการนั้น (ไม่มีข้อมูลบุคคล) |
| 2732 | `buddyRateOk_(who)` | internal helper | Utilities | — |
| 2738 | `askDipBot_(message, history, orgId, who)` | internal helper | — | — |
| 2758 | `askDipBuddy(token, message, history, requestedOrgId)` | API/entry | — | — |
| 2768 | `saveScannerUrl(token, url)` | API/entry | — | // ลิงก์หน้าสแกนภายนอก (Cloudflare Pages) — ใช้เปิดกล้องสดได้ เพราะไม่อยู่ใน iframe ของ Apps Script |
| 2784 | `getGeminiStatus(token)` | API/entry | — | — |
| 2792 | `saveGeminiSettings(token, obj)` | API/entry | — | — |
| 2811 | `lineWebhookStatus_()` | internal helper | — | DIP Stock (Digital Inventory & Pharmaceutical Stock Management) v7 (Multi-Organization)  BACKEND — Code.gs  ⭐ วิธีติดตั้ง: วางไฟล์นี้ทั้งหมดเป็น Code.gs แล้วรัน setupOnce() 1 ครั้ง |
| 2820 | `webhookKey_()` | internal helper | Utilities | // คีย์ลับต่อท้ายลิงก์ Webhook (?k=...) — Apps Script อ่านลายเซ็น LINE จาก header ไม่ได้ จึงใช้คีย์ใน URL กันคนนอกยิงข้อมูลปลอมเข้า doPost |
| 2825 | `webhookUrl_()` | internal helper | ScriptApp | — |
| 2829 | `syncLineWebhook_()` | internal helper | ScriptApp | — |
| 2844 | `autoSyncWebhookIfUrlChanged_()` | internal helper | ScriptApp | // เรียกตอนผู้ดูแลกลางเข้าระบบ: ถ้า URL ของ Deployment เปลี่ยนจากที่เคยตั้งไว้ ซิงก์ Webhook ให้เองครั้งเดียว (ล้มเหลวก็ไม่กระทบการใช้งาน) |
| 2852 | `syncLineWebhook(token)` | API/entry | — | — |
| 2858 | `getReadinessCheck(token)` | API/entry | ScriptApp | — |
| 2863 | `add(group, label, status, detail, fix)` | setup/trigger/other | — | — |
| 2908 | `repairStructure(token)` | API/entry | — | // ซ่อมแซมโครงสร้าง: สร้างชีตที่ขาด/เติมคอลัมน์ใหม่ และซ่อมรูปแบบรหัส (ไม่ลบชีตหรือข้อมูลใดๆ) |
| 2937 | `deleteRowsWhere_(name, pred)` | internal helper | — | — |
| 2950 | `getResetPreview(token)` | API/entry | — | — |
| 2959 | `resetOrgData(token, opts)` | API/entry | — | — |
| 2984 | `checkUserHealth(token)` | API/entry | — | // ตรวจสุขภาพบัญชีผู้ใช้: บัญชีที่เข้าสู่ระบบไม่ได้ / username ซ้ำ / คำขอลงทะเบียนค้าง |
| 3020 | `createBackupManual()` | setup/trigger/other | — | DIP Stock (Digital Inventory & Pharmaceutical Stock Management) v7 (Multi-Organization)  BACKEND — Code.gs  ⭐ วิธีติดตั้ง: วางไฟล์นี้ทั้งหมดเป็น Code.gs แล้วรัน setupOnce() 1 ครั้ง |
| 3021 | `createBackupManual_()` | internal helper | Utilities, DriveApp | — |
| 3031 | `pruneBackups_(keep)` | internal helper | DriveApp | // สำรองข้อมูลอัตโนมัติรายสัปดาห์ และลบสำเนาเก่าเกิน 8 ชุด (เฉพาะไฟล์ที่ระบบสร้างเองชื่อ BACKUP_DIP Stock_yyyyMMdd_HHmm) |
| 3040 | `weeklyBackup(e)` | setup/trigger/other | — | — |
| 3048 | `doBackup(token)` | API/entry | — | — |
| 3057 | `getSystemHealth(token)` | API/entry | ScriptApp | — |
| 3078 | `markSetupComplete(token)` | API/entry | — | — |
| 3087 | `ping()` | API/entry | — | — |
| 3107 | `doPost(e)` | API/entry | ContentService | DIP Stock (Digital Inventory & Pharmaceutical Stock Management) v7 (Multi-Organization)  BACKEND — Code.gs  ⭐ วิธีติดตั้ง: วางไฟล์นี้ทั้งหมดเป็น Code.gs แล้วรัน setupOnce() 1 ครั้ง |
| 3125 | `regSessGet_(uid)` | internal helper | — | — |
| 3126 | `regSessPut_(uid, o)` | internal helper | — | — |
| 3127 | `regSessDel_(uid)` | internal helper | — | — |
| 3128 | `regOrgs_()` | internal helper | — | — |
| 3132 | `lineMsg_(text, quick)` | internal helper | — | — |
| 3137 | `qrMsg_(label, data, text)` | internal helper | — | — |
| 3138 | `regOrgPrompt_(replyToken, page)` | internal helper | — | — |
| 3165 | `regIssueLink_(replyToken, lineUserId, sess)` | internal helper | Utilities, ScriptApp | — |
| 3187 | `regStart_(ev)` | internal helper | — | // เริ่มลงทะเบียน: ตรวจสถานะก่อน (มีบัญชีแล้ว / รออนุมัติ) แล้วจึงถามชื่อ |
| 3196 | `regHandleText_(ev, text, sess)` | internal helper | — | — |
| 3215 | `handleLineEvent_(ev)` | internal helper | ScriptApp | — |
| 3283 | `lineReply_(replyToken, messages)` | internal helper | — | — |
| 3289 | `lineGetProfileName_(lineUserId)` | internal helper | — | — |
| 3296 | `pushLineToUser_(lineUserId, text, card)` | internal helper | — | — |
| 3301 | `genCode_()` | internal helper | — | — |
| 3308 | `getOrCreateGroupCode_(groupId)` | internal helper | — | — |
| 3318 | `connectLineGroup(token, code, explicitOrgId)` | API/entry | — | — |
| 3342 | `isRegTokenExpired_(row)` | internal helper | — | // ลิงก์ลงทะเบียนหมดอายุใน 48 ชั่วโมง |
| 3347 | `getRegistrationInfo(regToken)` | API/entry | — | — |
| 3361 | `submitRegistration(regToken, form)` | API/entry | — | // ล็อกการใช้ Registration Token เพื่อป้องกันการส่งฟอร์มซ้ำพร้อมกันแล้วสร้างคำขอซ้ำ |
| 3365 | `submitRegistrationLocked_(regToken, form)` | internal helper | — | — |
| 3420 | `listRegistrations(token, requestedOrgId)` | API/entry | — | — |
| 3432 | `decideRegistration(token, id, approve, role, note)` | API/entry | ScriptApp | — |
| 3484 | `recordNotification_(orgId, level, title, message, module, linkPage)` | internal helper | — | DIP Stock (Digital Inventory & Pharmaceutical Stock Management) v7 (Multi-Organization)  BACKEND — Code.gs  ⭐ วิธีติดตั้ง: วางไฟล์นี้ทั้งหมดเป็น Code.gs แล้วรัน setupOnce() 1 ครั้ง |
| 3491 | `getNotifications(token, limit)` | API/entry | — | — |
| 3501 | `markNotificationRead(token, id)` | mutation/workflow | — | — |
| 3517 | `markAllNotificationsRead(token)` | API/entry | — | — |
| 3530 | `getLineUsage(token)` | API/entry | — | DIP Stock (Digital Inventory & Pharmaceutical Stock Management) v7 (Multi-Organization)  BACKEND — Code.gs  ⭐ วิธีติดตั้ง: วางไฟล์นี้ทั้งหมดเป็น Code.gs แล้วรัน setupOnce() 1 ครั้ง |
| 3548 | `maskSecret_(v)` | internal helper | — | — |
| 3554 | `lineBotInfo_(tok)` | internal helper | — | — |
| 3561 | `getGlobalLineStatus(token, verify)` | API/entry | ScriptApp | // สถานะ LINE OA กลาง (ไม่ส่งค่าจริงกลับไปหน้าเว็บ — ส่งเฉพาะแบบปกปิด) ให้เปิดฟอร์มซ้ำแล้วเห็นว่า "บันทึกแล้ว" |
| 3577 | `saveGlobalLineSettings(token, obj)` | API/entry | — | — |

## Internal call graph
- `setupOnce` → `assertOwner_`, `ensureSheets_`, `seedDefaultOrgAndAdmin_`, `seedSettings_`
- `seedDefaultOrgAndAdmin_` → `invalidateCache_`, `readSheet_`, `getSS_`, `nowStr_`, `headers_`, `uid_`, `hashPin_`, `appendRow_`
- `dedupeOrganizations` → `assertOwner_`, `getSS_`, `applyTextFormatsSheet_`, `invalidateCache_`
- `dedupeUsers` → `assertOwner_`, `getSS_`, `applyTextFormatsSheet_`, `invalidateCache_`
- `getSS_` → `setupOnce`
- `ensureSheets_` → `getSS_`, `applyTextFormats_`, `seedSettings_`
- `settingsCols_` → `getSS_`, `headers_`
- `upsertSettings_` → `settingsCols_`, `invalidateCache_`, `readSheet_`, `appendRowsText_`
- `repairSettingsRows_` → `settingsCols_`, `isKnownSettingKey_`, `fixOrgId_`, `applyTextFormatsSheet_`, `invalidateCache_`
- `seedSettings_` → `readSheet_`, `upsertSettings_`
- `orgFixMap_` → `add`, `getSS_`, `headers_`
- `fixOrgId_` → `orgFixMap_`
- `cachedHeaders_` → `headers_`
- `applyTextFormatsSheet_` → `headers_`
- `applyTextFormats_` → `getSS_`, `applyTextFormatsSheet_`
- `appendRowsText_` → `appendRowsTextInner_`, `withLock_`
- `appendRowsTextInner_` → `cachedHeaders_`
- `appendRow_` → `appendRowsText_`
- `realignPositionalHeaders_` → `getSS_`, `invalidateCache_`
- `repairTextData` → `assertOwner_`, `repairTextData_`
- `repairTextData_` → `realignPositionalHeaders_`, `applyTextFormats_`, `repairSettingsRows_`, `getSS_`, `headers_`, `fixOrgId_`, `invalidateCache_`
- `readSheet_` → `cacheGetBig_`, `getSS_`, `headers_`, `fixOrgId_`, `cachePutBig_`
- `invalidateCache_` → `cacheRemoveBig_`
- `readActive_` → `readSheet_`
- `publicSettings_` → `readSettingsFor_`
- `readSettingsFor_` → `readSheet_`
- `nextDocNo_` → `fiscalYear_`, `readSheet_`, `upsertSettings_`
- `findOrgByCode_` → `readActive_`
- `loginUser` → `err_`, `readActive_`, `hashPin_`, `getSS_`, `setCell_`, `headers_`, `nowStr_`, `invalidateCache_`, `logAudit_`, `ok_`
- `logoutUser` → `ok_`, `err_`
- `requireAuth_` → `readActive_`
- `assertActiveOrg_` → `readActive_`
- `resolveWriteOrg_` → `assertActiveOrg_`
- `verifySession` → `ok_`, `requireAuth_`, `err_`
- `changeOwnPin` → `requireAuth_`, `err_`, `readSheet_`, `hashPin_`, `getSS_`, `setCell_`, `headers_`, `invalidateCache_`, `logAudit_`, `ok_`
- `logAudit_` → `getSS_`, `appendRow_`, `uid_`, `nowStr_`, `invalidateCache_`
- `getAuditLogs` → `requireAuth_`, `requireRole_`, `resolveOrgScope_`, `readSheet_`, `ok_`, `err_`
- `listOrganizations` → `requireAuth_`, `requireRole_`, `readActive_`, `seedDefaultOrgAndAdmin_`, `seedSettings_`, `readSheet_`, `ok_`, `err_`
- `saveOrganization` → `withLock_`, `saveOrganizationLocked_`, `err_`
- `saveOrganizationLocked_` → `requireAuth_`, `requireRole_`, `getSS_`, `headers_`, `readSheet_`, `nowStr_`, `appendRow_`, `invalidateCache_`, `seedSettings_`, `logAudit_`, `ok_`, `setCell_`, `err_`
- `deleteOrganization` → `requireAuth_`, `requireRole_`, `readSheet_`, `getSS_`, `headers_`, `setCell_`, `nowStr_`, `invalidateCache_`, `logAudit_`, `ok_`, `err_`
- `restoreOrganization` → `requireAuth_`, `requireRole_`, `readSheet_`, `getSS_`, `headers_`, `setCell_`, `invalidateCache_`, `logAudit_`, `ok_`, `err_`
- `listUsers` → `requireAuth_`, `requireRole_`, `resolveOrgScope_`, `readActive_`, `ok_`, `err_`
- `saveUser` → `withLock_`, `saveUserLocked_`, `err_`
- `saveUserLocked_` → `requireAuth_`, `requireRole_`, `assertActiveOrg_`, `getSS_`, `headers_`, `readActive_`, `uid_`, `hashPin_`, `nowStr_`, `appendRow_`, `invalidateCache_`, `logAudit_`, `ok_`, `readSheet_`, `setCell_`, `err_`
- `deleteUser` → `requireAuth_`, `requireRole_`, `getSS_`, `headers_`, `readSheet_`, `setCell_`, `nowStr_`, `invalidateCache_`, `logAudit_`, `ok_`, `err_`
- `reassignUserOrg` → `requireAuth_`, `requireRole_`, `readActive_`, `getSS_`, `headers_`, `readSheet_`, `setCell_`, `hashPin_`, `invalidateCache_`, `logAudit_`, `ok_`, `err_`
- `bootstrap` → `requireAuth_`, `ensureSheets_`, `repairTextData_`, `autoSyncWebhookIfUrlChanged_`, `readActive_`, `seedDefaultOrgAndAdmin_`, `seedSettings_`, `ok_`, `resolveOrgScope_`, `stripOrg_`, `publicSettings_`, `fiscalYear_`, `nowStr_`, `err_`
- `getUsageSummary` → `requireAuth_`, `resolveOrgScope_`, `readActive_`, `isValidISODate_`, `ok_`, `err_`
- `getInventoryIntegrityAudit` → `requireAuth_`, `requireRole_`, `resolveOrgScope_`, `readActive_`, `isValidISODate_`, `nowStr_`, `ok_`, `err_`
- `getTransactionsRange` → `requireAuth_`, `resolveOrgScope_`, `isValidISODate_`, `readActive_`, `ok_`, `err_`
- `getStockAsOf` → `requireAuth_`, `resolveOrgScope_`, `isValidISODate_`, `readActive_`, `ok_`, `err_`
- `getStockRange` → `requireAuth_`, `resolveOrgScope_`, `isValidISODate_`, `readSheet_`, `lotQtyUpTo_`, `ok_`, `err_`
- `getFiscalSummary` → `requireAuth_`, `resolveOrgScope_`, `fiscalYear_`, `fyRange_`, `readActive_`, `lotQtyUpTo_`, `ok_`, `err_`
- `systemErrorAlert_` → `alertFingerprint_`, `recordNotification_`, `pushLine_`
- `gs1Norm_` → `gs1IsNumGtin_`
- `gs1Valid_` → `gs1Norm_`
- `normBarcodeList_` → `splitBarcodes_`, `gs1Norm_`
- `canonMedType_` → `normText_`
- `checkMedCode_` → `drugCodeNorm_`, `readActive_`
- `checkMedBarcodes_` → `splitBarcodes_`, `gs1IsNumGtin_`, `gs1Valid_`, `gs1Norm_`, `readActive_`, `normBarcodeList_`
- `writeRecord` → `requireAuth_`, `requireRole_`, `resolveWriteOrg_`, `getSS_`, `headers_`, `canonMedType_`, `normText_`, `checkMedCode_`, `checkMedBarcodes_`, `readActive_`, `uid_`, `nowStr_`, `appendRow_`, `invalidateCache_`, `logAudit_`, `ok_`, `readSheet_`, `setCell_`, `renameMedicineEverywhere_`, `isBusinessError_`, `systemErrorAlert_`, `err_`
- `renameMedicineEverywhere_` → `getSS_`, `headers_`, `fixOrgId_`, `invalidateCache_`
- `importMedicines` → `requireAuth_`, `requireRole_`, `getSS_`, `headers_`, `readActive_`, `nowStr_`, `normText_`, `canonMedType_`, `normBarcodeList_`, `drugCodeNorm_`, `appendRowsText_`, `invalidateCache_`, `logAudit_`, `ok_`, `err_`
- `getDashboardStats` → `requireAuth_`, `resolveOrgScope_`, `readActive_`, `ok_`, `err_`
- `findCommittedRequest_` → `readSheet_`, `ok_`
- `recordTransactionRecoveryIncident_` → `logAudit_`, `recordNotification_`, `pushLine_`
- `saveReceive` → `requireAuth_`, `withIdempotency_`, `resolveWriteOrg_`, `findCommittedRequest_`, `getSS_`, `headers_`, `nowStr_`, `isValidISODate_`, `nextDocNo_`, `readActive_`, `splitBarcodes_`, `gs1Norm_`, `gs1IsNumGtin_`, `gs1Valid_`, `uid_`, `normBarcodeList_`, `setCell_`, `logAudit_`, `invalidateCache_`, `appendRowsText_`, `recordTransactionRecoveryIncident_`, `ok_`, `isBusinessError_`, `systemErrorAlert_`, `err_`
- `ensureHospitalRequestsSheet_` → `getSS_`, `headers_`, `invalidateCache_`
- `getHospitalRequestCatalog` → `requireAuth_`, `resolveOrgScope_`, `readActive_`, `ok_`, `err_`
- `getHospitalRequests` → `requireAuth_`, `ensureHospitalRequestsSheet_`, `resolveOrgScope_`, `readActive_`, `ok_`, `err_`
- `saveHospitalRequest` → `requireAuth_`, `ensureHospitalRequestsSheet_`, `resolveWriteOrg_`, `nowStr_`, `isValidISODate_`, `readActive_`, `nextDocNo_`, `getSS_`, `headers_`, `uid_`, `fiscalYear_`, `appendRowsText_`, `invalidateCache_`, `logAudit_`, `ok_`, `err_`
- `saveIssue` → `requireAuth_`, `withIdempotency_`, `resolveWriteOrg_`, `findCommittedRequest_`, `getSS_`, `headers_`, `readActive_`, `nowStr_`, `isValidISODate_`, `nextDocNo_`, `uid_`, `appendRowsText_`, `invalidateCache_`, `recordTransactionRecoveryIncident_`, `logAudit_`, `ok_`, `isBusinessError_`, `systemErrorAlert_`, `err_`
- `saveAdjust` → `requireAuth_`, `requireRole_`, `resolveWriteOrg_`, `withIdempotency_`, `findCommittedRequest_`, `getSS_`, `headers_`, `readActive_`, `nowStr_`, `isValidISODate_`, `uid_`, `nextDocNo_`, `appendRow_`, `invalidateCache_`, `recordTransactionRecoveryIncident_`, `logAudit_`, `ok_`, `isBusinessError_`, `systemErrorAlert_`, `err_`
- `saveSettings` → `requireAuth_`, `requireRole_`, `resolveWriteOrg_`, `upsertSettings_`, `logAudit_`, `getSS_`, `headers_`, `readSheet_`, `setCell_`, `invalidateCache_`, `ok_`, `publicSettings_`, `err_`
- `deleteInventoryLot` → `requireAuth_`, `requireRole_`, `resolveWriteOrg_`, `getSS_`, `headers_`, `readSheet_`, `setCell_`, `nowStr_`, `invalidateCache_`, `logAudit_`, `ok_`, `err_`
- `getTrash` → `requireAuth_`, `requireRole_`, `resolveOrgScope_`, `readSheet_`, `ok_`, `err_`
- `restoreRecord` → `requireAuth_`, `requireRole_`, `getSS_`, `headers_`, `readSheet_`, `readActive_`, `setCell_`, `invalidateCache_`, `logAudit_`, `ok_`, `err_`
- `purgeRecord` → `requireAuth_`, `requireRole_`, `getSS_`, `readSheet_`, `invalidateCache_`, `logAudit_`, `ok_`, `err_`
- `getCentralOverview` → `requireAuth_`, `requireRole_`, `readActive_`, `readSheet_`, `ok_`, `err_`
- `savePlan` → `requireAuth_`, `resolveWriteOrg_`, `readActive_`, `writeRecord`, `err_`
- `lineBodyMsg_` → `lineCardMsg_`
- `pushLine_` → `readSettingsFor_`, `lineCall_`, `lineBodyMsg_`
- `dailyCheckOrg_` → `readSettingsFor_`, `readActive_`, `alertFingerprint_`, `recordNotification_`, `setAlertFingerprint_`, `pushLine_`
- `triggerOnly_` → `assertOwner_`
- `dailyCheck` → `triggerOnly_`, `readActive_`, `dailyCheckOrg_`
- `testLineNow` → `requireAuth_`, `requireRole_`, `resolveWriteOrg_`, `readActive_`, `ok_`, `dailyCheckOrg_`, `err_`
- `weeklyDigestOrg_` → `readSettingsFor_`, `readActive_`, `pushLine_`
- `weeklyDigest` → `triggerOnly_`, `readActive_`, `weeklyDigestOrg_`
- `testWeeklyDigestNow` → `requireAuth_`, `requireRole_`, `resolveWriteOrg_`, `readActive_`, `ok_`, `weeklyDigestOrg_`, `err_`
- `installTrigger` → `assertOwner_`, `installTrigger_`
- `installTrigger_` → `ok_`, `err_`
- `doTrigger` → `requireAuth_`, `requireRole_`, `installTrigger`, `err_`
- `geminiKey_` → `readSettingsFor_`
- `geminiModels_` → `readSettingsFor_`
- `geminiCall_` → `geminiModels_`
- `buddyContext_` → `readActive_`, `readSheet_`, `readSettingsFor_`
- `askDipBot_` → `geminiKey_`, `buddyRateOk_`, `geminiCall_`, `buddyContext_`
- `askDipBuddy` → `requireAuth_`, `resolveOrgScope_`, `askDipBot_`, `ok_`, `err_`
- `saveScannerUrl` → `requireAuth_`, `requireRole_`, `repairSettingsRows_`, `upsertSettings_`, `invalidateCache_`, `readSettingsFor_`, `logAudit_`, `ok_`, `err_`
- `getGeminiStatus` → `requireAuth_`, `requireRole_`, `invalidateCache_`, `geminiKey_`, `ok_`, `maskSecret_`, `geminiModels_`, `err_`
- `saveGeminiSettings` → `requireAuth_`, `requireRole_`, `repairSettingsRows_`, `upsertSettings_`, `invalidateCache_`, `geminiKey_`, `geminiCall_`, `logAudit_`, `ok_`, `maskSecret_`, `err_`
- `lineWebhookStatus_` → `readSettingsFor_`, `lineCall_`
- `webhookUrl_` → `webhookKey_`
- `syncLineWebhook_` → `readSettingsFor_`, `webhookUrl_`, `lineCall_`
- `autoSyncWebhookIfUrlChanged_` → `readSettingsFor_`, `syncLineWebhook_`
- `syncLineWebhook` → `requireAuth_`, `requireRole_`, `syncLineWebhook_`, `logAudit_`, `ok_`, `err_`
- `getReadinessCheck` → `requireAuth_`, `requireRole_`, `invalidateCache_`, `add`, `readActive_`, `hashPin_`, `readSettingsFor_`, `lineBotInfo_`, `lineWebhookStatus_`, `webhookUrl_`, `geminiKey_`, `getSS_`, `ok_`, `err_`
- `repairStructure` → `requireAuth_`, `requireRole_`, `getSS_`, `headers_`, `ensureSheets_`, `repairTextData_`, `logAudit_`, `ok_`, `err_`
- `deleteRowsWhere_` → `getSS_`, `headers_`, `invalidateCache_`
- `getResetPreview` → `requireAuth_`, `requireRole_`, `readSheet_`, `readActive_`, `ok_`, `err_`
- `resetOrgData` → `requireAuth_`, `requireRole_`, `withLock_`, `createBackupManual_`, `logAudit_`, `deleteRowsWhere_`, `ok_`, `err_`
- `checkUserHealth` → `requireAuth_`, `requireRole_`, `readActive_`, `readSheet_`, `ok_`, `err_`
- `createBackupManual` → `assertOwner_`, `createBackupManual_`
- `createBackupManual_` → `getSS_`, `nowStr_`, `ok_`, `err_`
- `weeklyBackup` → `triggerOnly_`, `createBackupManual_`, `pruneBackups_`
- `doBackup` → `requireAuth_`, `requireRole_`, `createBackupManual_`, `logAudit_`, `err_`
- `getSystemHealth` → `requireAuth_`, `requireRole_`, `getSS_`, `readSettingsFor_`, `ok_`, `nowStr_`, `readActive_`, `err_`
- `markSetupComplete` → `requireAuth_`, `requireRole_`, `upsertSettings_`, `logAudit_`, `ok_`, `err_`
- `ping` → `ok_`, `nowStr_`
- `doPost` → `ensureSheets_`, `webhookKey_`, `handleLineEvent_`
- `regOrgs_` → `readActive_`
- `regOrgPrompt_` → `regOrgs_`, `lineReply_`, `lineMsg_`
- `regIssueLink_` → `readSheet_`, `isRegTokenExpired_`, `appendRow_`, `getSS_`, `lineGetProfileName_`, `nowStr_`, `invalidateCache_`, `lineReply_`, `lineMsg_`
- `regStart_` → `readActive_`, `lineReply_`, `lineMsg_`, `readSheet_`, `regSessPut_`
- `regHandleText_` → `lineReply_`, `lineMsg_`, `regSessPut_`, `regOrgPrompt_`, `readActive_`, `readSheet_`, `regSessDel_`, `regIssueLink_`
- `handleLineEvent_` → `regIssueLink_`, `regSessGet_`, `regOrgPrompt_`, `regOrgs_`, `regSessPut_`, `lineReply_`, `lineMsg_`, `regStart_`, `getOrCreateGroupCode_`, `readActive_`, `askDipBot_`, `regSessDel_`, `regHandleText_`
- `lineReply_` → `readSettingsFor_`, `lineCall_`
- `lineGetProfileName_` → `readSettingsFor_`, `lineCall_`
- `pushLineToUser_` → `readSettingsFor_`, `lineCall_`, `lineBodyMsg_`
- `getOrCreateGroupCode_` → `readSheet_`, `getSS_`, `genCode_`, `appendRow_`, `nowStr_`, `invalidateCache_`
- `connectLineGroup` → `requireAuth_`, `requireRole_`, `resolveWriteOrg_`, `readSheet_`, `getSS_`, `headers_`, `setCell_`, `nowStr_`, `invalidateCache_`, `saveSettings`, `logAudit_`, `err_`
- `getRegistrationInfo` → `readSheet_`, `isRegTokenExpired_`, `ok_`, `readActive_`, `err_`
- `submitRegistration` → `withLock_`, `submitRegistrationLocked_`, `err_`
- `submitRegistrationLocked_` → `readSheet_`, `isRegTokenExpired_`, `findOrgByCode_`, `readActive_`, `getSS_`, `uid_`, `appendRow_`, `hashPin_`, `nowStr_`, `invalidateCache_`, `headers_`, `setCell_`, `recordNotification_`, `pushLineToUser_`, `ok_`, `err_`
- `listRegistrations` → `requireAuth_`, `requireRole_`, `resolveOrgScope_`, `readSheet_`, `ok_`, `err_`
- `decideRegistration` → `requireAuth_`, `requireRole_`, `getSS_`, `headers_`, `readSheet_`, `readActive_`, `setCell_`, `nowStr_`, `invalidateCache_`, `uid_`, `appendRow_`, `findOrgByCode_`, `pushLineToUser_`, `logAudit_`, `ok_`, `err_`
- `recordNotification_` → `getSS_`, `appendRow_`, `uid_`, `nowStr_`, `invalidateCache_`
- `getNotifications` → `requireAuth_`, `ok_`, `readSheet_`, `err_`
- `markNotificationRead` → `requireAuth_`, `getSS_`, `headers_`, `readSheet_`, `setCell_`, `invalidateCache_`, `ok_`, `err_`
- `markAllNotificationsRead` → `requireAuth_`, `ok_`, `getSS_`, `headers_`, `readSheet_`, `setCell_`, `invalidateCache_`, `err_`
- `getLineUsage` → `requireAuth_`, `requireRole_`, `readSettingsFor_`, `err_`, `lineCall_`, `readActive_`, `ok_`
- `lineBotInfo_` → `lineCall_`
- `getGlobalLineStatus` → `requireAuth_`, `requireRole_`, `invalidateCache_`, `readSettingsFor_`, `maskSecret_`, `lineBotInfo_`, `ok_`, `err_`
- `saveGlobalLineSettings` → `requireAuth_`, `requireRole_`, `repairSettingsRows_`, `upsertSettings_`, `readSettingsFor_`, `settingsCols_`, `headers_`, `logAudit_`, `maskSecret_`, `lineBotInfo_`, `ok_`, `err_`

## Interpretation limits
- Function declarations are counted exactly once by name; nested/helper declarations are included if they use a declaration form at line start.
- This catalog does not imply every function should become an HTTP endpoint. Internal helpers, owner-only maintenance, trigger handlers, and webhook handlers must remain private or become scheduled/internal operations.
- The generic legacy `writeRecord(token,payload)` must not become a generic SQL/table dispatcher.
