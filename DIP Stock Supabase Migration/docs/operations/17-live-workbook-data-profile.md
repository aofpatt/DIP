# DIP Stock — Live Workbook Data Profile (Redacted)

**Profile date:** 2026-12-15  
**Source:** User-uploaded `ระบบ DIP Stock.xlsx`  
**Status:** Read-only workbook inspection completed; this is a data-quality profile, not an import or migration.  
**Privacy:** This report contains aggregate counts and structural findings only. No raw cell values, PIN hashes, API credentials, personal names, phone numbers, LINE IDs, or organization identifiers are included.

## Workbook inventory

The workbook contains 18 visible sheets. Fifteen correspond to the legacy SCHEMA collections; three additional sheets are present.

| Sheet | Data rows |
|---|---:|
| Organizations | 14 |
| HospitalRequests | 0 |
| HospitalRequestItems (additional) | 1 |
| ExternalSources | 1 |
| Users | 27 |
| AuditLogs | 280 |
| RegistrationStates | 4 |
| RegistrationRequests | 4 |
| LineGroupCodes | 1 |
| NotificationLogs | 4 |
| Medicines | 213 |
| Inventory | 0 |
| Transactions | 0 |
| Staff (additional) | 0 |
| Org (additional) | 0 |
| Documents | 0 |
| Procurement | 0 |
| Settings | 1,504 |

## Schema/header differences

- `Medicines` has the legacy columns plus `initial_stock`; the added column is blank in all 213 rows.
- `Inventory` has the legacy columns plus `image_base64`; no data rows are present.
- `HospitalRequests` has the legacy columns plus `request_type`, `destination`, and `remark`; no data rows are present.
- `HospitalRequestItems`, `Staff`, and `Org` are additional sheets not present in the 15-collection source SCHEMA. Their structure and intended lifecycle need source-code tracing before deciding whether they are active entities, legacy remnants, or export artifacts.
- `RegistrationStates` and `RegistrationRequests` each have trailing unnamed blank header columns.
- `Settings` has the same three logical fields as the legacy schema, but the column order differs.

## Identity and tenant integrity

- Organization IDs and organization codes are populated and unique across the 14 organization rows.
- User IDs are populated and unique across 27 user rows. All 27 user rows contain a legacy `pin_hash`.
- Four user rows have no `org_id`; 23 have one. Among the populated user org references, one does not match an organization row.
- There are two case-insensitive duplicate username groups (10 user rows total). Each group spans two organizations and contains org-admin accounts. This confirms that usernames are not globally unique in this workbook and is a material conflict with a login lookup that selects by username alone.
- All 213 medicine rows belong to one organization. Medicine IDs are unique. No duplicate normalized medicine names were found.
- No medicine barcode or medicine code is populated in the 213 medicine rows.
- The one `HospitalRequestItems` row has a numeric `org_id` rather than text, and its `request_id` has no matching parent row in the empty `HospitalRequests` sheet.
- No duplicate values were found in the populated primary-ID fields checked (organization IDs/codes, user IDs, medicine IDs, audit IDs, registration IDs/tokens, notification IDs, and external-source IDs).

## Settings and credential exposure

- `Settings` contains 1,504 rows and 20 distinct key names.
- 29 settings rows have a blank `org_id`.
- There are 88 duplicate `(org_id, key)` pairs: 84 tenant-scoped, 3 GLOBAL-scoped, and 1 blank-scope pair. Four duplicate pairs contain conflicting values; the others contain identical values. Do not add a unique constraint until the duplicate semantics are resolved.
- The workbook contains non-empty values in credential fields for LINE channel secrets, LINE access tokens, and a Gemini API key. The report deliberately does not disclose any values.
- User and registration-request sheets contain populated PIN hashes. Registration-state tokens and LINE group codes are also present.
- Do not commit this workbook or any unredacted copy to the public GitHub repository. If the non-empty credentials are active, rotate them as a precaution and keep replacements only in server-side secret storage.

## Value types and serialization

- Most populated business timestamps are native Excel date/time values.
- The four `RegistrationStates.created_at` values and four `RegistrationRequests.requested_at` values are strings; all parsed using common date/time formats, but the import must retain the raw value and normalize explicitly.
- All populated `AuditLogs.before_json` (39 values) and `after_json` (110 values) parsed as valid JSON.
- `Medicines.price_per_unit` has 213 numeric values with one- or two-decimal precision.
- The single `HospitalRequestItems.avg_monthly_use` value has 16 decimal places. Do not silently round it; define business precision and record the raw source value.
- The two user profile fields `full_name` and `position` each contain one non-string value.
- No negative values were found in the numeric fields inspected.

## Migration blockers and decisions

1. **No stock ledger data in this workbook:** `Inventory` and `Transactions` are empty, and `Medicines.initial_stock` is blank for all rows. This workbook cannot establish current on-hand quantities, lot balances, or transaction history. Do not finalize stock import or cutover from it.
2. **Confirm export completeness:** establish whether Inventory and Transactions were genuinely empty in the live GAS spreadsheet at export time, or whether the export omitted data/tabs.
3. **Resolve username identity:** because two usernames are reused across organizations, the new login identity must include an unambiguous organization context or another verified disambiguation strategy. Do not assume global username uniqueness.
4. **Resolve Settings duplicates:** determine why repeated org/key pairs exist and which value is authoritative before designing a unique key or import upsert behavior.
5. **Resolve orphan references:** inspect the one unmatched user organization reference and the orphan hospital-request item. Preserve rejected/raw rows for review; do not silently discard them.
6. **Trace additional sheets and columns:** determine whether HospitalRequestItems is the active normalized hospital-request model and whether Staff/Org are obsolete or used by any feature.
7. **Credential migration:** do not import legacy PIN hashes or API credentials through ordinary table imports. Use a separate secure credential process and server-side secrets.
8. **Precision and nullability:** choose SQL numeric precision, date normalization, defaults, and constraints only after source semantics and all code paths are reviewed.

## Infrastructure and safety state

- This workbook was inspected read-only in the current working environment.
- No workbook data or credentials were uploaded to GitHub.
- No Supabase schema, user credentials, application data, or secrets were deployed.
- No Cloudflare project was provisioned.
- The existing GAS deployment and Google Sheets were not modified.
- The Supabase project remains the previously provisioned Free project; schema design remains draft-only.

## User confirmation — 2026-12-15

The user confirmed that `Inventory` and `Transactions` are genuinely empty in the live system. DIP Stock has only recently been completed, has not entered real operational use, and has only undergone limited exploratory testing. The empty sheets are expected and are not an export omission.

Consequences:
- No inventory lots, on-hand quantities, or transaction ledger rows need to be migrated from this workbook.
- Do not create synthetic stock or transaction rows.
- Plan a clean operational start: migrate validated master/configuration data, then establish opening stock through an approved opening-balance workflow when the unit is ready to use the new system.
- Preserve test data separately for review; do not import orphan/test records as production data by default.

The remaining schema/data blockers are the username identity conflict, duplicate Settings keys, orphan references/test scopes, and the additional sheets/columns that need source-code tracing.
