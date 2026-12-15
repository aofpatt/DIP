# Free-Tier and Operational Constraints — Verified 2026-12-15

This document records the free-only guardrails for the migration. Pricing/limits can change; recheck before each deployment or feature enablement.

## Supabase current project
- Project: `dip-stock` / `eqavgpzncnfdqvkgwywc`.
- Organization currently reports Free plan.
- Project status: ACTIVE_HEALTHY.
- Public schema: empty at last connector check.
- No migrations, Edge Functions, or application data deployed.

## Supabase Free limits relevant to this application
Official current pricing page indicates:
- $0/month.
- 500 MB database size per project.
- 1 GB file storage.
- 5 GB uncached egress and 5 GB cached egress.
- 50,000 monthly active users.
- 500,000 Edge Function invocations.
- Free projects pause after one week of inactivity.
- Automatic backups, point-in-time recovery, and branching are not included on Free.

Implications:
1. A free project can pause after inactivity; operational monitoring/recovery is needed.
2. The application must implement its own encrypted backup/export and restore drill. Do not assume platform automatic backups exist.
3. Storage and database growth must be measured; do not upload large legacy Drive files without sizing.
4. Static frontend caching and paginated queries are important to stay within egress.
5. Production availability expectations must account for free-plan pause and resource limits.

## Cloudflare Workers / Static Assets
Official Cloudflare documentation indicates:
- Static asset requests are free and unlimited when served as static assets.
- Worker-script requests on Workers Free have a 100,000 requests/day limit and 10 ms CPU time per request.
- Keep the frontend as static assets; do not add Worker API proxy logic unless it is necessary and quota-checked.
- The target API remains Supabase Edge Functions; Cloudflare is not required to proxy every API request.

## Supabase development branch cost check
A live cost quote for creating a Supabase development branch returned **US$0.01344/hour**. This is not compatible with the user's free-only requirement. No branch was created. Do not create it unless the user explicitly changes the free-only rule and approves the cost.

## Cost safety policy
- No plan upgrade, add-on, paid scheduler, paid storage, custom domain, compute increase, branch, or external service may be provisioned without a current cost quote and explicit user approval.
- A free-tier feature may still have operational limits; document quotas and alert thresholds before deployment.
- No Cloudflare project has been provisioned and no Cloudflare charges have been incurred.
