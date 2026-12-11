-- Star of Gideon Springs LLC: initial ecommerce backend schema.
-- Apply only to a dedicated Supabase project after owner approval.
create extension if not exists pgcrypto;
create schema if not exists private;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  role text not null default 'customer'
    check (role in ('owner','admin','staff','customer')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create or replace function private.has_store_role(allowed_roles text[])
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid())
      and p.role = any(allowed_roles)
  );
$$;

revoke all on function private.has_store_role(text[]) from public;
grant usage on schema private to authenticated;
grant execute on function private.has_store_role(text[]) to authenticated;

create or replace function public.handle_new_store_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'full_name', new.email))
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created_store on auth.users;
create trigger on_auth_user_created_store
after insert on auth.users
for each row execute function public.handle_new_store_user();

create table if not exists public.categories (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  description text,
  active boolean not null default true,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  category_id uuid references public.categories(id) on delete set null,
  name text not null,
  slug text not null unique,
  description text,
  sku text unique,
  price numeric(12,2) not null check (price >= 0),
  currency char(3) not null default 'USD',
  image_urls text[] not null default '{}',
  active boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.inventory (
  product_id uuid primary key references public.products(id) on delete cascade,
  quantity_available integer not null default 0 check (quantity_available >= 0),
  updated_at timestamptz not null default now()
);

create table if not exists public.carts (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references auth.users(id) on delete cascade,
  status text not null default 'active' check (status in ('active','converted','abandoned')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.cart_items (
  id uuid primary key default gen_random_uuid(),
  cart_id uuid not null references public.carts(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete restrict,
  quantity integer not null check (quantity between 1 and 100),
  created_at timestamptz not null default now(),
  unique(cart_id, product_id)
);

create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  order_number text not null unique,
  customer_id uuid not null references auth.users(id) on delete restrict,
  status text not null default 'pending'
    check (status in ('pending','confirmed','processing','shipped','delivered','cancelled','refunded')),
  currency char(3) not null default 'USD',
  subtotal numeric(12,2) not null check (subtotal >= 0),
  shipping_amount numeric(12,2) not null default 0 check (shipping_amount >= 0),
  tax_amount numeric(12,2) not null default 0 check (tax_amount >= 0),
  total_amount numeric(12,2) not null check (total_amount >= 0),
  shipping_address jsonb not null,
  customer_note text,
  placed_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  product_id uuid references public.products(id) on delete set null,
  product_name_snapshot text not null,
  sku_snapshot text,
  unit_price numeric(12,2) not null check (unit_price >= 0),
  quantity integer not null check (quantity between 1 and 100),
  line_total numeric(12,2) not null check (line_total >= 0)
);

-- Store payment-provider references and status only; never store card numbers or CVVs.
create table if not exists public.payment_records (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  provider text not null,
  provider_reference text,
  status text not null default 'pending'
    check (status in ('pending','authorised','paid','failed','refunded','cancelled')),
  amount numeric(12,2) not null check (amount >= 0),
  currency char(3) not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.customer_addresses (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references auth.users(id) on delete cascade,
  recipient_name text not null,
  phone text,
  address_line_1 text not null,
  address_line_2 text,
  city text not null,
  region text,
  postal_code text,
  country_code char(2) not null,
  is_default boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.social_connections (
  id uuid primary key default gen_random_uuid(),
  platform text not null check (platform in ('youtube','facebook','instagram','tiktok','linkedin','x','whatsapp')),
  account_label text not null,
  external_account_id text,
  token_secret_ref uuid,
  scopes text[] not null default '{}',
  connection_status text not null default 'pending'
    check (connection_status in ('pending','connected','expired','revoked','error')),
  connected_by uuid references public.profiles(id) on delete set null,
  token_expires_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(platform, external_account_id)
);

create table if not exists public.social_posts (
  id uuid primary key default gen_random_uuid(),
  connection_id uuid references public.social_connections(id) on delete set null,
  platform text not null check (platform in ('youtube','facebook','instagram','tiktok','linkedin','x','whatsapp')),
  content text not null,
  media_urls text[] not null default '{}',
  status text not null default 'draft'
    check (status in ('draft','pending_approval','approved','scheduled','published','failed','cancelled')),
  scheduled_at timestamptz,
  published_at timestamptz,
  external_post_id text,
  last_error text,
  created_by uuid references public.profiles(id) on delete set null,
  approved_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists products_active_category_idx on public.products(active, category_id);
create index if not exists carts_customer_status_idx on public.carts(customer_id, status);
create index if not exists orders_customer_placed_idx on public.orders(customer_id, placed_at desc);
create index if not exists order_items_order_idx on public.order_items(order_id);
create index if not exists social_posts_status_schedule_idx on public.social_posts(status, scheduled_at);

alter table public.profiles enable row level security;
alter table public.categories enable row level security;
alter table public.products enable row level security;
alter table public.inventory enable row level security;
alter table public.carts enable row level security;
alter table public.cart_items enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.payment_records enable row level security;
alter table public.customer_addresses enable row level security;
alter table public.social_connections enable row level security;
alter table public.social_posts enable row level security;

revoke all on public.profiles, public.categories, public.products, public.inventory,
  public.carts, public.cart_items, public.orders, public.order_items,
  public.payment_records, public.customer_addresses, public.social_connections,
  public.social_posts from anon, authenticated;

grant select on public.categories, public.products to anon, authenticated;
grant select on public.profiles, public.carts, public.cart_items, public.orders,
  public.order_items, public.customer_addresses to authenticated;
grant update(display_name) on public.profiles to authenticated;
grant insert, update, delete on public.carts, public.cart_items, public.customer_addresses to authenticated;
grant select, insert, update, delete on public.categories, public.products, public.inventory,
  public.orders, public.order_items, public.payment_records,
  public.social_connections, public.social_posts to authenticated;

create policy "profile owner reads own profile" on public.profiles
for select to authenticated using (id = (select auth.uid()));
create policy "admins read all profiles" on public.profiles
for select to authenticated using (private.has_store_role(array['owner','admin']));
create policy "profile owner updates display name" on public.profiles
for update to authenticated using (id = (select auth.uid()))
with check (id = (select auth.uid()));
create policy "admins manage profiles" on public.profiles
for all to authenticated using (private.has_store_role(array['owner','admin']))
with check (private.has_store_role(array['owner','admin']));

create policy "public reads active categories" on public.categories
for select to anon, authenticated using (active = true);
create policy "admins manage categories" on public.categories
for all to authenticated using (private.has_store_role(array['owner','admin','staff']))
with check (private.has_store_role(array['owner','admin','staff']));

create policy "public reads active products" on public.products
for select to anon, authenticated using (active = true);
create policy "staff manage products" on public.products
for all to authenticated using (private.has_store_role(array['owner','admin','staff']))
with check (private.has_store_role(array['owner','admin','staff']));
create policy "staff manage inventory" on public.inventory
for all to authenticated using (private.has_store_role(array['owner','admin','staff']))
with check (private.has_store_role(array['owner','admin','staff']));

create policy "customers manage own carts" on public.carts
for all to authenticated using (customer_id = (select auth.uid()))
with check (customer_id = (select auth.uid()));
create policy "customers manage own cart items" on public.cart_items
for all to authenticated using (exists (
  select 1 from public.carts c where c.id = cart_id and c.customer_id = (select auth.uid())
))
with check (exists (
  select 1 from public.carts c where c.id = cart_id and c.customer_id = (select auth.uid())
));
create policy "customers read own orders" on public.orders
for select to authenticated using (customer_id = (select auth.uid()));
create policy "staff manage orders" on public.orders
for all to authenticated using (private.has_store_role(array['owner','admin','staff']))
with check (private.has_store_role(array['owner','admin','staff']));
create policy "customers read own order items" on public.order_items
for select to authenticated using (exists (
  select 1 from public.orders o where o.id = order_id and o.customer_id = (select auth.uid())
));
create policy "staff manage order items" on public.order_items
for all to authenticated using (private.has_store_role(array['owner','admin','staff']))
with check (private.has_store_role(array['owner','admin','staff']));
create policy "customers manage own addresses" on public.customer_addresses
for all to authenticated using (customer_id = (select auth.uid()))
with check (customer_id = (select auth.uid()));
create policy "staff manage payment records" on public.payment_records
for all to authenticated using (private.has_store_role(array['owner','admin']))
with check (private.has_store_role(array['owner','admin']));
create policy "admins manage social connections" on public.social_connections
for all to authenticated using (private.has_store_role(array['owner','admin']))
with check (private.has_store_role(array['owner','admin']));
create policy "staff manage social posts" on public.social_posts
for all to authenticated using (private.has_store_role(array['owner','admin','staff']))
with check (private.has_store_role(array['owner','admin','staff']));

-- Checkout, inventory decrement, order creation and payment confirmation must be
-- implemented in trusted server-side functions; never trust browser-supplied totals.
-- Do not expose inventory quantities or payment_records to storefront visitors.
