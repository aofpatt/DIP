# Migration Risk Register and Acceptance Tests

| ID | Risk / legacy behavior | Required remediation | Acceptance evidence |
|---|---|---|---|
| R-01 | PIN hash is legacy unsalted SHA-256. | New credentials use a modern password KDF with per-user salt and version metadata; temporary legacy verification upgrades or forces reset. | Legacy upgrade, reset, wrong PIN, throttling, versioning tests. |
| R-02 | Login failure counter keyed by username risks targeted lockout. | Progressive rate limits using multiple signals; generic errors and recovery. | Attacker cannot trivially lock target account. |
| R-03 | Tenant isolation depends on backend org scope. | Derive tenant from server-side authenticated session; RLS plus server-side authorization. | Cross-org negative tests for all roles/resources. |
| R-04 | Generic writeRecord allows broad sheet/mode/record mutation. | Replace with explicit allowlisted resource operations. | Forbidden table/field/role route tests. |
| R-05 | Offline queue stores function name and payload. | Fixed allowlist for receive/issue/adjust; stale queue migration/expiry path. | Offline retry, duplicate replay, stale payload, logout/org-switch tests. |
| R-06 | Stock operations span multiple writes. | Atomic SQL transaction/RPC, row locking, idempotency, balance invariant, audit event. | Concurrent issue, insufficient stock, duplicate retry, rollback tests. |
| R-07 | LINE webhook legacy secret query flow. | Verify official X-Line-Signature HMAC against raw request body; dedupe webhook events. | Valid/invalid signature and replay tests. |
| R-08 | Browser drafts/local storage can persist. | Clear sensitive drafts and queued items on logout/account/org switch. | Browser storage and switching tests. |
| R-09 | Registration expiry parser may fail open on malformed timestamps. | Fail closed for new tokens; quarantine malformed historical rows. | Missing/malformed/expired/replay token tests. |
| R-10 | Backup has no verified restore drill. | Encrypted DB/file backup, off-platform copy, documented restore procedure. | Restore into isolated environment; reconcile counts/checksums. |
| R-11 | Audit logging may be best-effort. | Critical audit rows committed in same transaction as business mutations. | Fault injection proves atomic audit behavior. |
| R-12 | PDF/print/Excel parity not yet proven. | Golden fixtures and output comparison for layout, values, Thai fonts, totals, filters. | Approved report fixture comparisons. |
| R-13 | Public repository can expose secrets if source is committed. | Secret scan and inspect source/build artifacts; no credentials or real data in Git. | Clean secret scan and bundle review. |
| R-14 | JSON/text serialized fields and soft deletes. | Profile live data and preserve raw mapping; no destructive normalization. | Import reconciliation and reversible mapping. |
| R-15 | Scheduler, backup, LINE, Gemini may exceed free-tier quotas. | Verify current limits; ask before billable provisioning. | Written quota review; no unapproved billing. |
| R-16 | Setup/maintenance/trigger functions are not public endpoints. | Classify public, authenticated, admin, internal scheduled, migration-only, or retired. | Explicit route and authorization matrix. |

## Release gates
1. Every user-visible legacy workflow has a mapped and tested route.
2. No GAS runtime or google.script.run remains in production.
3. RLS, server-side role enforcement, and cross-tenant tests pass.
4. Receive/issue/adjust/FEFO/idempotency/concurrency tests pass.
5. PDF/print/Excel outputs match approved fixtures.
6. LINE signature, registration, notifications, and Gemini secret handling pass.
7. Backup and restore drill succeeds.
8. Data reconciliation and rollback are signed off; GAS remains untouched until explicit cutover approval.
