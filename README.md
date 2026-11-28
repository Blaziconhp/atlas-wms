# Atlas WMS

Warehouse management application with public source and Supabase-protected business data. Standalone warehouse operations are under active acceptance testing. Next.js 16 / React 19 / TypeScript, Supabase Auth and PostgreSQL, responsive installable PWA.

## Standalone warehouse operations

The application includes authenticated dashboard/master data, warehouse bins, purchase orders, GRN receiving, QC, putaway, quantity/batch/expiry/unit/carton/pallet tracking, hierarchical handling units and barcode labels. Multi-line manual/B2B/offline/custom orders and Excel/CSV imports feed transactional warehouse selection and FEFO reservation. Allocation scans, picking/unpicking, packing QC, manual AWB dispatch, customer returns/RTO, stock transfers and independent stock adjustments are connected to the inventory ledger.

Blind cycle counts use dedicated counter roles, independent immutable first/recount observations, bin locks, protected expected identities, unexpected-stock investigations and independent approval. Recurring schedules have configurable intervals, due dates and risk priorities; a supervisor starts due sessions from the app. Stock, movement and audit reports can be searched and exported as CSV. Product/warehouse/supplier masters can be edited or archived with stock safeguards. Owners/admins assign existing Auth accounts to WMS roles; new Auth account invitations are still performed in Supabase.

All stock operations execute through PostgreSQL transactions with tenant foreign keys, Auth-derived identity, role checks, row/bin locking and request idempotency. Quantity-only changes cannot silently rewrite serialized identities. Container contents must be allocated whole or unpacked first.

## Scope and acceptance limits

This is an expanded standalone implementation, not a claim that every original enterprise feature is complete. Warehouse-specific permissions, advanced wave/batch picking, automatic risk scoring/background scheduling, photo evidence, automatic serial-variance correction with approvals, financial/invoice reporting, full multi-company subscription administration, offline transaction synchronization and production concurrency/security acceptance remain outstanding. Picking currently verifies allocations individually. Inward records are GRN lines with unique references; a multi-line GRN document/grouping UI is not present.

Zoho Inventory and Shiprocket integrations are explicitly deferred by the user. The existing order-intake Edge Function remains disabled; external API/webhook/marketplace intake, outbound webhook delivery and provider sync are not being presented as working integrations. Manual dispatch and spreadsheet order intake work independently.

Browser print layouts and Code 128 label generation are supplied; physical printer/scanner acceptance is pending. Excel import reads values from the first worksheet and rejects formula cells. Stock transactions require connectivity. Current transaction locking serializes operations within a tenant for correctness; throughput tuning must follow measured concurrency testing.

## Run locally

Use Node.js 22, then `npm ci`. Copy `.env.example` to `.env.local` and set the dedicated project's URL and public publishable key. No service-role key belongs in the web application. The public URL and publishable key are expected browser configuration; RLS protects the data. Run `npm run dev`; verify with `npm test`, `npm run build`, `npm run typecheck`.

The PostgreSQL tests use PGlite with a minimal Auth schema. They execute the migration, exercise RLS with authenticated/anonymous roles, tenant foreign keys, duplicate request replay/conflict, overselling rejection, permission denial, counter independence, expected-quantity secrecy and bin locks. They do not prove real Supabase Auth integration, concurrent multi-connection behavior or production deployment.

## Connected development project

The dedicated Supabase project is connected and the application is live at https://blaziconhp.github.io/atlas-wms/. An approved owner account is linked to BOHECO WMS. See [deployment evidence](docs/DEPLOYMENT.md) for completed live checks and acceptance limits. No operational stock has been seeded.

## Supabase development setup

Create a dedicated project in organization `dowynmntfjgqbqjrxvsj`; do not reuse unrelated projects. Inspect price/quota before creation. User must securely set the database password. Never commit credentials.

With the official Supabase CLI and Docker installed, run `supabase start` and `supabase db reset` for a full local Supabase test. To deploy, authenticate the CLI, link only the new development project, inspect `supabase db push --dry-run`, then `supabase db push`. Deploy `order-intake` only after the project is verified. Use the Dashboard to disable public signups and invite initial users (local config disables signup; remote Auth settings must be checked separately).

Bootstrap the first tenant and membership using an administrator SQL session, substituting the invited Auth user's actual UUID:

```sql
begin;
with workspace as (
  insert into public.tenants(name) values ('Development workspace') returning id
)
insert into public.memberships(tenant_id,user_id,role)
select id, '<auth-user-uuid>'::uuid, 'owner' from workspace;
commit;
```

Membership and tenant provisioning are administrator-only. No self-service role escalation exists. Application roles are tenant-wide; per-warehouse permissions are a subsequent milestone and must be added before operational rollout.

## Hosting and release

The user selected public source and GitHub Pages hosting. The application is a Next.js static export with Supabase as the authentication, database and security boundary. There is no Next.js server, server action or private runtime on Pages. Warehouse data is fetched only after Auth verification and database authorization; the public UI shell and JavaScript are visible to everyone.

The Pages workflow tests and builds `out/` with `/atlas-wms` as the base path. Configure repository variables `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` with the dedicated project's public configuration. Never use a service-role key or database password. Set Pages source to GitHub Actions. Until configured, the deployed shell displays setup pending and cannot read warehouse data.

Supabase is managed cloud infrastructure. Disable public signups in remote Auth settings, configure the exact Pages URL and allowed Auth redirects, and invite approved users. Browser sessions use Supabase-managed local storage. Protect against XSS; no HTML injection or third-party scripts are used. Transactional inventory RPCs enforce roles and integrity in Postgres; Edge Functions handle integrations and secrets. The current Edge Function is a disabled order-intake contract, not a complete integration API. Live Auth, RLS and operational acceptance remain mandatory before use. GitHub Pages does not provide custom response headers; consider a custom domain and gateway if required by the security review.

Do not run migrations against EBO Inventory Reconciliation or Logistics control tower. No paid resources are authorized. See `docs/SCOPE.md` for the cumulative WMS scope and remaining acceptance work.
