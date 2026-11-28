# Cumulative scope and acceptance

All original modules and later additions remain in scope. The following are planned unless explicitly marked implemented in README. Inclusion in the data model does not imply a working operational module.

| Workstream | Full requirement |
|---|---|
| Foundation | Implemented locally: app shell, Auth wiring, tenant RLS, masters, CI and tests. Pending: live Supabase setup, integrated acceptance and GitHub Pages deployment with Supabase security. |
| Dashboard/master data | Live master counts and create/list product, warehouse, supplier records implemented. Pending: editing/archive, search/pagination, bulk import/export, EAN/HSN/GST/UOM UI, zones/racks/bins UI, warehouse permissions and operational KPIs. |
| Inventory | Immutable ledger foundation and guarded posting RPC implemented. Pending: reservations, allocation, adjustments with approvals, reconciliation, concurrent stress testing and accounting/event outbox. |
| Inward | Purchase orders, suppliers, GRN, receiving, QC, putaway, optional serialization per SKU. Unit/carton/pallet identities and hierarchical relationships; lifecycle history, label generation and scan validation. |
| Batch/expiry | Batch, MRP, manufacture/expiry dates; deterministic FEFO allocation and expiry blocks. |
| Orders | All channels: manual, bulk, API, webhook, B2B, D2C, Shopify, marketplaces; credentials, validation, idempotent persistence, rate limits and audit. |
| Cycle counts | Bin/SKU/batch/serial/full/ABC/random/zero-stock/exception/near-expiry/post-pick/surprise counts. Blind first count, independent double-blind recount, verified bin barcode, duplicate-scan prevention, serial identity and unexpected SKU/batch/expiry checks. Immutable observations, configurable tolerances, supervisor variance approval, root causes, photo evidence, complete audit and risk-based scheduling. Count locking foundation implemented; submission, recount progression, serial comparisons and reconciliation pending. No automatic stock adjustment permitted. |
| Fulfilment | Warehouse allocation, single/bulk/batch/wave picking, packing scan/QC/packaging, dispatch, AWB, labels, invoices and manifests. |
| Mobile | Responsive installable foundation implemented. Online mobile workflows must ship alongside every operation: inward, putaway, counts, moves, pick/pack, dispatch, returns, transfers. Android/handheld scanner acceptance pending. |
| Returns/transfers | Customer returns, RTO, QC disposition/restock, bin and inter-warehouse transfers with in-transit reconciliation. |
| Integrations | Shopify, Amazon, Flipkart and other marketplaces, couriers, ERP, shipping serviceability/tracking, signed webhooks, outbound retries, dead letters, API management/logs. |
| Reports/automation | Inventory, operations, financial reporting, exports, alerts, analytics, configurable scheduling. |
| SaaS | Tenant isolation foundation implemented. Future company onboarding, subscription model, tenant branding, per-warehouse RBAC, support controls and audits. |

## Before operational acceptance

Verify real Auth session lifecycle and denied access, cross-tenant and warehouse isolation, migration reset on actual Supabase, Edge Function authentication, stock invariants under concurrent requests, FEFO determinism, serialization identity, independent count secrecy, all variance approvals and rollback behavior. Test responsive browser/handheld layouts, installability, network loss, backups/restore and authenticated data access. No claim of EasyEcom feature parity until a module-by-module gap assessment is complete.

## Current user direction

Build and verify the complete standalone WMS without phase-based delivery labels. Zoho Inventory and Shiprocket integrations are explicitly deferred until the standalone WMS has been reviewed. Manual shipping remains in scope. Deferral does not remove the integrations from the cumulative product scope.

## Standalone implementation update

Purchase orders; GRN-line receiving, QC and putaway; bin/zone/rack records; unit/carton/pallet identities and hierarchy; Code 128 label rendering; multi-line orders and Excel/CSV imports; single-warehouse FEFO reservation; allocation picking and unpicking; packing verification; manual dispatch; returns/RTO; inter-bin/warehouse transfer send/receive; independent stock adjustments; blind independent count/recount; unexpected-stock investigations; supervisor count approval; recurring count schedules; stock/ledger/audit exports; master editing/archival; existing-account team role management are implemented in source and covered by the relevant tests. Deployment acceptance is recorded separately.

The earlier workstream table is the cumulative baseline, not current completion evidence. README and DEPLOYMENT.md distinguish implementation, verification and outstanding work. No feature is removed merely because it is not yet finished.
