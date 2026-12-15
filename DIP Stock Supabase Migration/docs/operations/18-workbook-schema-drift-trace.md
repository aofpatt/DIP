# DIP Stock — Workbook Schema Drift Trace

**Date:** 2026-12-15  
**Sources compared:** user-supplied `ระบบ DIP Stock.xlsx`, uploaded `Code DIP Stock(1).txt`, and uploaded `index DIP Stock.txt`.  
**Method:** static exact-name search and comparison of workbook headers with the Code.gs `SCHEMA` constant. No source files or live spreadsheet were modified.

## Findings

### Additional workbook sheets

The workbook includes three sheets not declared in the uploaded Code.gs `SCHEMA`:
- `HospitalRequestItems` — 1 data row.
- `Staff` — 0 data rows.
- `Org` — 0 data rows.

Static search of the uploaded Code.gs and index.html found no references to the exact sheet name `HospitalRequestItems`, `Staff`, or `Org`. The supplied application source therefore does not establish these as active application entities. The one HospitalRequestItems row is also orphaned from the empty HospitalRequests sheet. Do not include these sheets in the production schema/import by default; quarantine the one test row pending explicit disposition.

### Additional workbook columns

| Sheet | Workbook-only columns compared with Code.gs SCHEMA | Data/use finding |
|---|---|---|
| Medicines | `initial_stock` | Blank in all 213 rows; no exact-name reference in supplied Code.gs or index.html. |
| Inventory | `image_base64` | Sheet has no data rows; no exact-name reference in supplied Code.gs or index.html. |
| HospitalRequests | `request_type`, `destination`, `remark` | Sheet has no data rows; these are not in the supplied Code.gs SCHEMA and have no exact-name references in the supplied frontend/backend source. |

The source code's declared HospitalRequests model is a flat collection with medicine/request quantities on each row. The workbook's extra HospitalRequestItems sheet suggests an alternate or experimental normalized representation, but the supplied code does not implement that representation. Do not build the new schema around this extra sheet without a newer authoritative source version or explicit product decision.

### Important interpretation

This is a comparison against the exact source files uploaded in this conversation. It cannot prove that no other unpublished or newer deployed code ever used these sheets/columns. Before implementation, confirm that these uploaded files are the authoritative final version of the current GAS deployment. The current source snapshot itself does not reference the workbook-only structures found above.

## Migration recommendation

1. Treat the uploaded Code.gs `SCHEMA` and source-traced business logic as the baseline application contract, subject to confirmation that this is the deployed version.
2. Exclude empty `Staff` and `Org` sheets and their empty data from the production import.
3. Quarantine `HospitalRequestItems` and its one orphan test row; do not import as a valid hospital request.
4. Do not add `initial_stock`, `image_base64`, or the extra HospitalRequests columns to PostgreSQL merely because they appear in the workbook. No use is demonstrated in the supplied code.
5. Keep all 15 declared SCHEMA collections as the starting source model, then normalize/extend only where source-traced requirements justify it.
6. Record any later discovery of a newer deployed code version as a new source baseline and re-run the schema/API audit.

## Verification boundary

- Static search covered the full supplied Code.gs and index.html files by exact names.
- This was not a runtime test of the deployed GAS app.
- No SQL migration, import, Cloudflare deployment, or Supabase write was performed.
- Legacy GAS and Google Sheets remain untouched.
