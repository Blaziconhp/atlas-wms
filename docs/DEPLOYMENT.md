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

## Live acceptance completed

- The approved administrator account has confirmed email, a configured password and an owner membership in the BOHECO WMS workspace. No password was read or copied by the agent.
- The deployed application loaded the signed-in dashboard and all three master screens against this live project. Initial master counts were zero.
- Browser refresh retained the authenticated session. A mobile-width product-form inspection showed no horizontal overflow.
- A live transaction using the authenticated database role verified tenant read isolation, rejected cross-tenant writes, permitted an authorized supplier insert, replayed an inventory request without double-posting, rejected negative available stock, enforced the blind-count bin lock, and hid expected quantities, ledger and audit data from a counter.
- The entire live smoke-test transaction was rolled back. A separate verification query returned zero remaining test users, products, tenants and ledger postings.
- Password onboarding and recovery pages are deployed. The administrator reports password setup completed, and the signed-in session was observed directly.

## Remaining acceptance

Sign-out/re-login, physical scanner and PWA-install checks, concurrent transaction stress tests, full security review and the unfinished operational modules remain. Master creation was verified at the database authorization layer inside a rolled-back transaction; browser form submission with permanent business data was not performed. The authenticated Edge Function contract still needs a signing-key compatibility check before integrations are enabled. These checks do not constitute production acceptance of the full WMS.

## Standalone operations migration acceptance

Migration `202611280002_operations.sql` from commit `021a503` was applied to the dedicated development project after the user confirmed Supabase's schema-change warning. The migration was recorded as version `202611280002`. Catalog verification returned 27 public tables, all with RLS enabled and anonymous SELECT privileges blocked.

A live rolled-back transaction verified receiving, QC, putaway, multi-batch FEFO reservation, picking, packing, manual dispatch, return restocking and transfer receipt. A second transaction verified dedicated-counter secrecy, independent recount isolation, exception-gated approval and ledger-backed quantity reconciliation. Both passed. A separate query returned zero remaining test products, warehouses, orders or test Auth users.

The deployed signed-in inventory and order screens loaded successfully, including the multi-line editor and import controls. Mobile order entry had no horizontal overflow. These are live database and screen checks; permanent browser-submitted business transactions, physical scanner/printer use and production concurrency acceptance remain unverified. The broader outstanding scope remains listed in README; this evidence does not claim complete enterprise WMS acceptance.

Zoho Inventory and Shiprocket remain explicitly deferred and were not connected or modified.
