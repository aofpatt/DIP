# GAS Service Replacement Matrix

| Legacy service | Observed purpose | Target replacement | Required controls |
|---|---|---|---|
| SpreadsheetApp | ชีตและข้อมูลทั้งหมด | Supabase PostgreSQL + Edge Functions | ย้าย 15 collections; รักษา transaction และรหัสข้อความ |
| PropertiesService | ค่าระบบและ secrets | Edge Function secrets + DB config | แยก secret ออกจาก settings; ห้ามส่ง secrets ไป browser/GitHub |
| CacheService | cache อ่านข้อมูล | เริ่มจาก query PostgreSQL; cache เฉพาะข้อมูลปลอดภัย | tenant keying/invalidation ต้องชัดเจน |
| LockService | ล็อกการเขียนระดับ Script | PostgreSQL transactions + row locks + unique/idempotency constraints | ทดสอบ concurrent receive/issue/adjust |
| DriveApp | สำรองข้อมูลและไฟล์เอกสาร | Supabase Storage private buckets | signed URLs; backup/restore drill |
| UrlFetchApp | LINE/Gemini HTTP calls | Supabase Edge Functions fetch | server-side secrets, retry, timeout, webhook signature |
| ScriptApp | time triggers, webhook URL | scheduled Edge Function invocation / scheduler | ตรวจ free-tier limits ก่อนเปิดใช้งาน |
| HtmlService | หน้าเว็บ GAS / sidebar | Cloudflare Workers Static Assets | รักษา UI และ query parameters |
| ContentService | doPost webhook response | Supabase Edge Function HTTP response | ตรวจ X-Line-Signature จาก raw body และ dedupe events |
| Utilities | UUID/hash/date/encoding | Web Crypto, Deno APIs, PostgreSQL functions | KDF ใหม่; timezone Asia/Bangkok; doc numbering |
| Session | owner identity checks | explicit deployment/operator authorization | แยกงาน maintenance ภายในจาก public API |

## Additional implementation constraints
- No GAS, Sheets, or `google.script.run` in the final production runtime.
- Keep Supabase service-role keys and all LINE/Gemini credentials server-side.
- Do not provision paid schedulers, storage, or services without checking current free limits and obtaining approval.
- Keep the existing GAS deployment and its data unchanged until the new system passes acceptance, restore, and rollback tests.
