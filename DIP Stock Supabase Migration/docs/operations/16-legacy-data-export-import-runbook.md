# Legacy Data Export and Import Preparation Runbook

## Why this is a hard prerequisite
The application source defines 15 legacy collections, but the actual spreadsheet rows are not available through the connected Supabase/GitHub tools. Database types, uniqueness, nullability, foreign keys, orphan references, serialized JSON, and import reconciliation cannot be truthfully finalized without a read-only export/profile of the actual source data.

## Export method
1. Open the existing DIP Stock Google Spreadsheet using the current owner account.
2. Do not edit, sort, delete, rename, or repair any source sheet during export.
3. Use **File → Download → Microsoft Excel (.xlsx)** to export all tabs in one workbook.
4. Keep the original export as an untouched evidence copy.
5. Do not upload the workbook, or any copy containing PIN hashes, personal contact details, LINE credentials, or other secrets, to the public GitHub repository.
6. For migration profiling, create a separate minimized copy:
   - retain all 15 tabs and row structure;
   - remove/blank secret values such as `line_token`, global `line_channel_secret`, `gemini_api_key`, and any other API credentials;
   - preserve IDs, org codes, usernames, status/deleted fields, medicine catalog, inventory lots, transaction ledger, document metadata, and hospital request rows;
   - do not include patient data (DIP Stock is not intended to store patient records);
   - keep `pin_hash` out of any profiling copy; credential migration will be handled separately through a dedicated secure process.
7. Attach the minimized workbook only in the private project conversation if the user approves handling that staff/facility data here. Otherwise, keep it local and use the import tooling when it is ready.

## Validation expected from the workbook
- Sheet names and column headers against the source `SCHEMA`.
- Row counts per sheet, duplicate primary identifiers, duplicate usernames, duplicate org codes, duplicate medicine names/barcodes.
- Missing or orphan org_id, medicine_id, inventory lot references, transaction ref_id, hospital request item references.
- Negative, fractional, blank, or malformed quantities/prices.
- Invalid dates, mixed date formats, Buddhist/Gregorian fiscal-year values.
- Status and soft-delete distribution.
- JSON parse validity for serialized columns.
- Legacy Drive document links and file counts/sizes.
- Leading-zero preservation for org_code, barcode, and document identifiers.

## Import safety
- The export is read-only input. Never write transformed data back to the original GAS spreadsheet.
- Preserve raw source values and produce a row-level rejection report; do not silently discard or coerce malformed rows.
- Import into an isolated staging schema or non-production environment before final application tables.
- Reconcile source count, imported count, rejected count, per-org stock totals, per-lot balances, transaction counts, and document references.
- No production cutover until the user approves the reconciliation report and a tested rollback path exists.
