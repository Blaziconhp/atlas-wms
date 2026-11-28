# Development deployment evidence — 28 November 2026

- Application: https://blaziconhp.github.io/atlas-wms/
- Supabase project: `atlas-wms-dev`, reference `lcvpjrqjuqllyzcqlawv`, organization `dowynmntfjgqbqjrxvsj`, Mumbai (`ap-south-1`), Nano. The dashboard reported Healthy.
- The public schema was empty before migration. Foundation migration from commit `9366bbb` was executed through the Supabase SQL Editor successfully and recorded as version `202611280001` in `supabase_migrations.schema_migrations`.
- Post-migration catalog inspection returned 14 public tables, RLS enabled on all, and anonymous SELECT privileges blocked on all.
- Public signups and anonymous sign-ins are disabled. Confirm-email remains enabled. Site URL is the exact Pages root; allowed callbacks are `/atlas-wms/login/` and `/atlas-wms/account/`.
- Email authentication requires at least 12 password characters; secure password change enabled. Paid leaked-password checking was not enabled.
- GitHub Actions variables contain only the public project URL and publishable browser key. No privileged key or database password is in source or build configuration.
- `order-intake` Edge Function deployed successfully. Gateway JWT verification is enabled; the function additionally validates the user with Supabase Auth. It is a disabled Phase 1 contract returning 501 for authenticated requests, not implemented order persistence. Compatibility with the project's current signing-key mode still needs authenticated acceptance before enabling integrations.
- Public API checks confirmed Auth settings were readable, signups disabled, anonymous sign-in disabled, warehouse reads denied and unauthenticated function invocation denied.

## Remaining acceptance

Administrator invitation acceptance and password setup require the user's action. Verify signed-in dashboard/master creation, sign-out/session refresh, cross-tenant access and transactional RPCs against this live project before operational acceptance. Local PostgreSQL tests do not replace those checks. Operational modules remain as tracked in SCOPE.md. No unrelated projects were changed and no paid resources were provisioned by the agent.
