# Atlas WMS

Private warehouse management application. Phase 1 is an implementation foundation, not a production-ready WMS. Next.js 16 / React 19 / TypeScript, Supabase Auth and PostgreSQL, responsive installable PWA.

## Implemented

- Password sign-in and sign-out, cookie refresh proxy, server-verified identity.
- Membership-based workspace selection; database RLS is authoritative.
- Live dashboard counts and create/list products, warehouses and suppliers. Manager/admin/owner can create; other members read. Latest 100 records are displayed.
- SKU tracking and optional inward unit/carton/pallet configuration.
- Tenant-composite foreign keys, append-only ledger and audit records, no direct client stock writes.
- Transactional posting RPC: permission check, request idempotency/conflict detection, lot row locking, nonnegative available stock, audit event and cycle-count bin lock. Serialized stock deliberately requires the future serial-aware GRN transaction.
- Blind-count startup RPC: independent assigned counters, protected expected snapshot, one active session per bin. Count observations and approvals are not yet enabled.
- Authenticated order-intake Edge Function contract returns 501 until persistence is implemented. It never pretends an order was accepted.
- PWA manifest and generic offline fallback; stock writes require an online connection. No warehouse data or tokens cached by the service worker.
- CI for validation, PostgreSQL migration/behavior tests, production build and TypeScript checks.

## Run locally

Use Node.js 22, then `npm ci`. Copy `.env.example` to `.env.local` and set the dedicated project's URL and public publishable key. No service-role key belongs in the web application. Run `npm run dev`; verify with `npm test`, `npm run build`, `npm run typecheck`.

The PostgreSQL tests use PGlite with a minimal Auth schema. They execute the migration, exercise RLS with authenticated/anonymous roles, tenant foreign keys, duplicate request replay/conflict, overselling rejection, permission denial, counter independence, expected-quantity secrecy and bin locks. They do not prove real Supabase Auth integration, concurrent multi-connection behavior or production deployment.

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

Membership and tenant provisioning are administrator-only in Phase 1. No self-service role escalation exists. Application roles are tenant-wide; per-warehouse permissions are a subsequent milestone and must be added before operational rollout.

## Hosting and release

The GitHub repository must remain private. Private source does not by itself make a deployment private. No production or public hosting is configured. This project uses Node.js server features; GitHub Pages cannot host it. A Dockerfile is supplied for a private container host. Bind behind HTTPS and an access-controlled gateway; supply public Supabase configuration at build time and runtime, with Supabase Auth required for business data. No public signup. Decide managed private hosting versus user-controlled infrastructure before deploying. Supabase Cloud is managed infrastructure, not self-hosted Supabase.

Do not run migrations against EBO Inventory Reconciliation or Logistics control tower. No paid resources are authorized. See `docs/SCOPE.md` for the cumulative WMS scope and remaining acceptance work.
