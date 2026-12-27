-- Row Level Security. Customers read the catalog and manage only their own data.
-- Only the admin (profiles.role = 'admin') writes the catalog and changes order status.

alter table profiles enable row level security;
alter table categories enable row level security;
alter table products enable row level security;
alter table banners enable row level security;
alter table settings enable row level security;
alter table addresses enable row level security;
alter table cart_items enable row level security;
alter table wishlist_items enable row level security;
alter table orders enable row level security;

-- Catalog: public reads show only live items; admin sees everything.
create policy "catalog read categories" on categories for select
  using (is_active or is_admin());
create policy "catalog read products" on products for select
  using (is_active or is_admin());
create policy "catalog read banners" on banners for select
  using (is_active or is_admin());
create policy "settings read" on settings for select
  using (true);

-- Admin-only writes on the catalog.
create policy "admin write categories" on categories for all
  using (is_admin()) with check (is_admin());
create policy "admin write products" on products for all
  using (is_admin()) with check (is_admin());
create policy "admin write banners" on banners for all
  using (is_admin()) with check (is_admin());
create policy "admin write settings" on settings for update
  using (is_admin()) with check (is_admin());

-- Profiles: read your own (admin reads all). A user may edit their name and
-- phone, but the role column is locked to its current value.
create policy "profile read own" on profiles for select
  using (id = auth.uid() or is_admin());
create policy "profile update own" on profiles for update
  using (id = auth.uid())
  with check (
    id = auth.uid()
    and role = (select p.role from profiles p where p.id = auth.uid())
  );

create policy "addresses own" on addresses for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "cart own" on cart_items for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "wishlist own" on wishlist_items for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Orders: no direct insert. Orders are created only by place_order().
create policy "orders read own or admin" on orders for select
  using (user_id = auth.uid() or is_admin());
create policy "orders admin update" on orders for update
  using (is_admin()) with check (is_admin());

-- Realtime: the app listens to these tables. RLS still filters every event.
alter publication supabase_realtime add table products;
alter publication supabase_realtime add table categories;
alter publication supabase_realtime add table banners;
alter publication supabase_realtime add table settings;
alter publication supabase_realtime add table orders;
alter publication supabase_realtime add table cart_items;
alter publication supabase_realtime add table wishlist_items;
