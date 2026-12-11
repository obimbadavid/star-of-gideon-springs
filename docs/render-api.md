# Render API service — Star of Gideon Springs LLC

## Runtime
- Node.js 20+
- Build command: `npm install`
- Start command: `npm start`
- Health check path: `/healthz`
- Readiness path: `/readyz`

## Environment
Set `SUPABASE_URL`, `SUPABASE_ANON_KEY`, and `FRONTEND_ORIGINS` in the Render service environment. Use the project's publishable/anon key only. Do not use a service-role key in this API.

## Routes
- `GET /healthz` — process liveness.
- `GET /readyz` — confirms required Supabase settings exist.
- `GET /api/v1/auth/me` — validates a Supabase bearer access token and returns minimal user identity.
- `GET /api/v1/storefront/categories` — active categories only.
- `GET /api/v1/storefront/products` — active products only; optional `category` filter.
- `GET /api/v1/storefront/products/:slug` — one active product.

Pagination uses `limit` (1–50) and `offset` (0–10000).

## Important limits
This is a catalogue API foundation, not a complete ecommerce backend. It does not implement carts, checkout, stock reservation, tax/shipping calculation, orders, refunds, payment webhooks, customer accounts, or social publishing. Those must be implemented as trusted server-side workflows with transaction-safe stock handling and payment-provider verification. Never accept browser-submitted totals as authoritative and never store card numbers or CVVs. Product catalogue data is still placeholder content until the business owner approves the real catalogue, currency, shipping and returns policy.

The Supabase migration in this repository is a proposal and must be reviewed and applied only to a dedicated approved project.

## Deploy manually when authorised
Create one Node web service from this repository and branch `feature/render-api-services`. Use the commands above and set the environment variables in Render. Select a no-cost plan only if currently offered and suitable; review the final price before applying. Do not attach a database here: the planned data store is a separately approved Supabase project.
