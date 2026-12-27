-- Table privileges. Some projects do not grant these by default, and RLS
-- policies only apply after the role has the base privilege.
-- RLS still decides which rows each role can see or change.

grant usage on schema public to anon, authenticated;

-- Public catalog: readable by signed-out visitors too (RLS keeps inactive rows hidden).
grant select on categories, products, banners, settings to anon;

-- Signed-in customers and admin.
grant select, insert, update, delete on categories, products, banners to authenticated;
grant select, update on settings to authenticated;
grant select, update on profiles to authenticated;
grant select, insert, update, delete on addresses, cart_items, wishlist_items to authenticated;
grant select, update on orders to authenticated;
grant select, update on return_requests to authenticated;

grant execute on function is_admin() to anon, authenticated;
