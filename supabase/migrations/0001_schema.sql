-- IOT KIT schema. Money is numeric(10,2). Stock can never go below zero.

create extension if not exists pgcrypto;

create table if not exists profiles (
  id uuid primary key references auth.users on delete cascade,
  full_name text,
  email text,
  phone text,
  role text not null default 'customer' check (role in ('customer', 'admin')),
  created_at timestamptz not null default now()
);

create table if not exists categories (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  sort_order int not null default 0,
  is_active boolean not null default true
);

create table if not exists products (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  category_id uuid references categories on delete set null,
  brand text not null default '',
  short_desc text not null default '',
  long_desc text not null default '',
  specs jsonb not null default '[]'::jsonb,
  includes text[] not null default '{}',
  mrp numeric(10,2) not null check (mrp >= 0),
  price numeric(10,2) not null check (price >= 0),
  gst_percent numeric(5,2) not null default 18 check (gst_percent >= 0),
  stock int not null default 0 check (stock >= 0),
  sku text unique,
  tags text[] not null default '{}',
  images text[] not null default '{}',
  video_url text not null default '',
  datasheet_url text not null default '',
  is_featured boolean not null default false,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists banners (
  id uuid primary key default gen_random_uuid(),
  image_path text not null,
  title text not null default '',
  sort_order int not null default 0,
  is_active boolean not null default true
);

create table if not exists addresses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users on delete cascade,
  full_name text not null,
  phone text not null,
  line1 text not null,
  line2 text not null default '',
  city text not null,
  state text not null,
  pin text not null,
  is_default boolean not null default false
);

create table if not exists cart_items (
  user_id uuid not null references auth.users on delete cascade,
  product_id uuid not null references products on delete cascade,
  qty int not null check (qty between 1 and 20),
  primary key (user_id, product_id)
);

create table if not exists wishlist_items (
  user_id uuid not null references auth.users on delete cascade,
  product_id uuid not null references products on delete cascade,
  primary key (user_id, product_id)
);

-- user_id is kept as null after account deletion, so order records survive.
create table if not exists orders (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users on delete set null,
  status text not null default 'placed'
    check (status in ('placed', 'confirmed', 'packed', 'shipped', 'delivered', 'cancelled')),
  subtotal numeric(10,2) not null,
  shipping numeric(10,2) not null default 0,
  discount numeric(10,2) not null default 0,
  tax numeric(10,2) not null default 0,
  total numeric(10,2) not null,
  address jsonb not null,
  items jsonb not null,
  payment_method text not null default 'cod' check (payment_method in ('cod')),
  payment_status text not null default 'cod_pending',
  confirmed_at timestamptz,
  courier text not null default '',
  tracking_no text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists settings (
  id int primary key default 1 check (id = 1),
  store_name text not null default 'IOT KIT',
  support_email text not null default '',
  support_phone text not null default '',
  shipping_fee numeric(10,2) not null default 50,
  free_shipping_above numeric(10,2) not null default 999,
  cod_enabled boolean not null default false,
  announcement text not null default ''
);

insert into settings (id) values (1) on conflict (id) do nothing;

create index if not exists orders_user_idx on orders (user_id, created_at desc);
create index if not exists products_category_idx on products (category_id);

-- Admin check used by every write policy. Runs as owner, so RLS does not loop.
create or replace function is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from profiles where id = auth.uid() and role = 'admin'
  );
$$;

-- Every new auth user gets a profile row.
create or replace function handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into profiles (id, email, full_name)
  values (new.id, new.email, coalesce(new.raw_user_meta_data->>'full_name', ''))
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function handle_new_user();

create or replace function touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists products_touch on products;
create trigger products_touch before update on products
  for each row execute function touch_updated_at();

drop trigger if exists orders_touch on orders;
create trigger orders_touch before update on orders
  for each row execute function touch_updated_at();

-- Status rules: a cancelled order cannot be reopened, a delivered order is final.
-- Customers cannot change status at all (RLS); only the admin and cancel_order() can.
create or replace function guard_order_status()
returns trigger
language plpgsql
as $$
begin
  if old.status = 'cancelled' and new.status <> 'cancelled' then
    raise exception 'a cancelled order cannot be reopened';
  end if;
  if old.status = 'delivered' and new.status <> 'delivered' then
    raise exception 'a delivered order cannot change';
  end if;
  if new.status = 'confirmed' and old.status <> 'confirmed' then
    new.confirmed_at = now();
  end if;
  return new;
end;
$$;

drop trigger if exists orders_status_guard on orders;
create trigger orders_status_guard before update on orders
  for each row execute function guard_order_status();
