# DIP Stock — Greenfield Product Development Brief

**Status:** Scope baseline; requirements extraction in progress.  
**Confirmed:** 2026-12-15

## 1. Product direction

Build a new DIP Stock application from the ground up. The existing GAS/Google Sheets application has not been used operationally. Its source files are supplied as reference material only.

This is not a one-to-one migration, code port, or UI reskin.

## 2. Reference sources

- `Code DIP Stock(1).txt` — legacy backend behavior, business rules, validation, authorization, integrations, reports, and scheduled tasks.
- `index DIP Stock.txt` — legacy feature surfaces, workflows, forms, navigation, and frontend/backend interactions.
- `ระบบ DIP Stock.xlsx` — test/reference data snapshot only. Not a production import package.

The supplied source files are available in the current working session and are considered the latest version provided by the user. Do not ask the user to re-upload them unless the runtime genuinely loses access.

## 3. New technical direction

- Frontend: new web UI, new information architecture and responsive UX.
- Hosting: Cloudflare Pages / Workers Static Assets, free-tier route only.
- Backend: Supabase Edge Functions.
- Database: Supabase PostgreSQL with RLS and transactional RPC/database operations where appropriate.
- File storage: private Supabase Storage with signed access.
- Source control: GitHub.
- Secrets: server-side secret storage only.

Existing Supabase project:
- Project: `dip-stock`
- Ref: `eqavgpzncnfdqvkgwywc`
- Region: `ap-southeast-1`
- Plan: Free
- Current state at last verification: healthy, empty public schema, no app functions/data/secrets deployed.

Cloudflare project/deployment has not been provisioned. No paid resources are approved.

## 4. Scope boundaries

### Rebuild from reference
Extract and decide which legacy capabilities are required:
- organization and user administration
- authentication and roles
- medicine and medical-supply catalog
- stock receiving, issuing, adjustment, expiry, lot traceability, and FEFO
- procurement and hospital requisitions
- registration and approval workflows
- audit trail and notifications
- LINE OA integration
- DIP Buddy / AI assistance
- reports, print/PDF, and spreadsheet export
- backup, restore, health monitoring, and scheduled jobs

This is a discovery list, not a promise to reproduce every legacy implementation unchanged. Each capability needs a requirement, new design, and acceptance test.

### New design is allowed and expected
- New relational data model; do not mirror Sheets tabs blindly.
- New UI and navigation; do not preserve old HTML/CSS layout as a constraint.
- New typed API contracts; do not expose arbitrary function/table dispatch.
- Better authorization, tenant isolation, auditability, rate limits, and secret handling.
- Simplify or remove features only after documenting their purpose and obtaining user approval when they affect meaningful capability.

### Data
- User confirmed that legacy `Inventory` and `Transactions` are truly empty.
- The old app has not been used in production; only limited exploratory testing occurred.
- No stock history migration is required.
- Do not bulk import the workbook's test data.
- Candidate seed data (organizations and medicine catalogue) must be cleaned and explicitly approved before loading.
- Do not carry over old PIN hashes, API credentials, or test tokens.
- Keep opening stock as a new-system controlled workflow with audit trail and approval.

## 5. Delivery phases

1. **Requirements discovery:** map every legacy feature and workflow; identify business rules, actors, permissions, integrations, reports, edge cases, and scheduled work.
2. **Product specification:** define target users, navigation, workflows, functional requirements, non-functional requirements, and acceptance criteria.
3. **Domain and architecture design:** ERD, tenancy, authorization, API contracts, storage, event/audit model, backup/restore, and free-tier operations.
4. **UX/UI design:** sitemap, design system, responsive page specifications, and screen prototypes.
5. **Foundation implementation:** repository app scaffold, environment configuration, migrations, RLS, authentication, and CI checks.
6. **Vertical feature delivery:** build and test feature slices, beginning with organization/auth/catalog, then stock transactions and dependent workflows.
7. **Operational readiness:** reports, integrations, monitoring, backups, restore drill, security and concurrency tests.
8. **Pilot and acceptance:** seed approved reference data, enter opening balances through controlled workflow, pilot, reconcile, and obtain user acceptance.

## 6. Non-negotiable constraints

- Free plans only. Stop and ask before creating resources or actions that may incur charges.
- Never commit secrets, PIN hashes, personal information, or real operational data to the public repository.
- Do not change or delete the legacy GAS app or spreadsheet.
- Do not claim implementation/deployment/testing that has not actually occurred.
- Maintain this brief and README as the cross-chat source of truth.
- At each milestone record exact files, commit SHA, tests/results, open risks, and next action.

## 7. Immediate next action

Complete the source-based requirements extraction from both supplied source files. Deliver:
1. feature catalogue and user journeys;
2. roles/permission matrix;
3. business-rule catalogue (especially receive/issue/adjust/FEFO/idempotency);
4. proposed new domain entities and relationships (not legacy sheet mapping);
5. integration/report/scheduled-task inventory;
6. open product decisions and recommended defaults.

Do not create production SQL tables until the new product specification and domain model are coherent.
