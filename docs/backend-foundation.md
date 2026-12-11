# Star of Gideon Springs LLC — ecommerce backend foundation

This branch contains an initial Supabase/Postgres schema proposal only. It is not deployed and has not been applied to a database.

## Included
- Auth-linked customer/staff profiles and role helper.
- Product categories, catalogue, and private inventory quantities.
- Customer carts and cart items.
- Orders, immutable product-name/price snapshots, and order items.
- Customer shipping addresses.
- Payment-provider reference/status records (no card data).
- Social connection metadata and publishing workflow for YouTube, Facebook, Instagram, TikTok, LinkedIn, X, and WhatsApp.

## Security decisions
- Row Level Security is enabled on every application table.
- Public visitors can read only active product/category rows.
- Inventory and payment records are not public.
- Customers can access only their own carts, addresses, and orders.
- Checkout, pricing, stock reservation, order creation, refunds, and payment confirmation must run in trusted server-side functions. Never trust totals submitted by the browser.
- Never store card numbers/CVVs. Use a supported payment provider and retain only provider references/status.
- Social OAuth tokens must live in a server-side secret store (for example Supabase Vault), not in browser code or this database table.

## Before deployment
1. Confirm the legal business owner, verified business email, selling countries, currency, products, stock, shipping, tax, returns, and privacy requirements.
2. Create a dedicated Supabase project only after explicit approval.
3. Review the SQL and test RLS with customer, staff, and owner accounts.
4. Implement server-side cart validation, price calculation, inventory reservation, checkout, payment webhooks, cancellation/refund workflows, and order notifications.
5. Select and approve a payment provider only after business verification and fee review.
6. Configure official social provider OAuth apps and permissions only after account-owner approval. Publishing and analytics depend on each platform's API approval and account type.
7. Deploy only after a reviewed pull request and separate deployment approval.

No cloud resources, accounts, credentials, or live website files are changed by this branch.
