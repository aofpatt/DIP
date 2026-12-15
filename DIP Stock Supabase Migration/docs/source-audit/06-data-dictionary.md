# Legacy Data Dictionary — Exact SCHEMA Headers

Extracted from the `SCHEMA` constant in `Code DIP Stock(1).txt`.

**Important:** these are exact legacy sheet headers, not approved PostgreSQL data types, nullability, primary keys, foreign keys, uniqueness, or indexes. Those require live-data profiling and complete read/write-path review.

| Collection | Exact legacy columns | Count |
|---|---|---:|
| Organizations | `org_id`, `org_code`, `org_name`, `org_address`, `head_name`, `head_position`, `officer_name`, `officer_position`, `near_expiry_days`, `notify_low`, `notify_near`, `notify_exp`, `line_token`, `line_userid`, `line_group_id`, `status`, `created_at`, `deleted_at` | 18 |
| Users | `id`, `org_id`, `username`, `full_name`, `position`, `duty`, `role`, `pin_hash`, `status`, `created_at`, `last_login`, `deleted_at`, `line_user_id`, `email`, `phone` | 15 |
| Medicines | `id`, `org_id`, `type`, `medicine_name`, `category`, `medicine_type`, `package_size`, `unit`, `min_stock`, `max_stock`, `price_per_unit`, `barcode`, `medicine_code`, `note`, `transaction_date`, `status`, `deleted_at` | 17 |
| Inventory | `id`, `org_id`, `type`, `medicine_id`, `medicine_name`, `barcode`, `lot_number`, `expiry_date`, `receive_date`, `quantity`, `received_qty`, `price_per_unit`, `unit`, `source_org`, `receiver`, `delivery_note`, `receive_no`, `transaction_date`, `status`, `deleted_at` | 20 |
| Transactions | `id`, `org_id`, `type`, `action`, `medicine_id`, `medicine_name`, `quantity`, `unit`, `lot_number`, `expiry_date`, `staff_name`, `dept`, `price_per_unit`, `total_value`, `remark`, `doc_no`, `ref_id`, `transaction_date`, `status`, `deleted_at`, `request_id` | 21 |
| Documents | `id`, `org_id`, `type`, `doc_name`, `file_url`, `category`, `transaction_date`, `status`, `deleted_at` | 9 |
| Procurement | `id`, `org_id`, `type`, `fiscal_year`, `medicine_id`, `plan_data_json`, `transaction_date`, `status`, `deleted_at` | 9 |
| AuditLogs | `id`, `ts`, `org_id`, `user_id`, `user_name`, `role`, `action`, `module`, `record_id`, `before_json`, `after_json`, `source` | 12 |
| Settings | `org_id`, `key`, `value` | 3 |
| RegistrationStates | `token`, `line_user_id`, `line_display_name`, `created_at`, `used`, `used_at` | 6 |
| RegistrationRequests | `id`, `line_user_id`, `line_display_name`, `full_name`, `position`, `org_id`, `duty`, `username`, `pin_hash`, `status`, `requested_at`, `decided_at`, `decided_by`, `note` | 14 |
| LineGroupCodes | `code`, `group_id`, `created_at`, `claimed`, `claimed_org_id`, `claimed_at` | 6 |
| NotificationLogs | `id`, `ts`, `org_id`, `level`, `title`, `message`, `module`, `link_page`, `read` | 9 |
| ExternalSources | `id`, `org_id`, `name`, `status`, `created_at`, `deleted_at` | 6 |
| HospitalRequests | `id`, `org_id`, `doc_no`, `request_date`, `fiscal_year`, `source_org`, `category`, `requester`, `approver`, `notes`, `medicine_id`, `medicine_name`, `package_size`, `unit`, `stock_qty`, `avg_monthly`, `suggested_qty`, `request_qty`, `received_qty`, `catalog_price`, `hospital_price`, `receive_doc_nos`, `status`, `created_at`, `updated_at`, `deleted_at` | 26 |

## Source-supported data semantics
- `Settings.org_id` uses the literal `GLOBAL` for system-wide settings; it is not a tenant organization identifier.
- Organization records contain LINE-related fields and notification settings; secrets must not be exposed by normal read APIs.
- User and registration records contain `pin_hash`; legacy hash compatibility and credential reset require an explicit migration path.
- Inventory is lot-level stock; Transactions records stock events. HospitalRequests is separate from stock transactions until actual receipt through `saveReceive()`.
- `Procurement.plan_data_json`, `AuditLogs.before_json/after_json`, and `HospitalRequests.receive_doc_nos` are serialized legacy fields; inspect all consumers and actual values before normalization.
- Preserve organization codes, barcodes, document numbers, and external identifiers as text where leading zeroes may be significant.
- Preserve status and soft-delete fields until the migration has reconciled historical records.

## Unresolved before SQL
1. Determine real-world uniqueness rules for every ID/code/username/barcode.
2. Profile null, blank, malformed, duplicate, and soft-deleted records.
3. Establish tenant ownership and exceptions for global/system rows.
4. Confirm relationships and delete/restore behavior from every write path.
5. Decide whether JSON fields remain JSONB, text, or normalized child tables based on observed payloads.
