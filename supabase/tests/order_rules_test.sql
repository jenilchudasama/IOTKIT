-- Database checks. Run on STAGING only (SQL editor, or `supabase db query --linked -f`).
-- Everything runs in one transaction and is rolled back, so no data is kept.
-- A failed check raises an exception and stops the run.

begin;

do $$
declare
  v_user uuid := gen_random_uuid();
  v_other uuid := gen_random_uuid();
  v_product uuid;
  v_stock_before int;
  v_stock_after int;
  v_order uuid;
  v_price numeric;
  v_status text;
  v_failed boolean;
  v_address jsonb := '{"full_name":"Test","phone":"0000000000","line1":"x","city":"x","state":"x","pin":"000000"}';
  v_items jsonb;
begin
  -- Setup as the owner role: two test customers and a product.
  insert into auth.users (id, email, aud, role, created_at, updated_at) values
    (v_user, 'test-a@example.invalid', 'authenticated', 'authenticated', now(), now()),
    (v_other, 'test-b@example.invalid', 'authenticated', 'authenticated', now(), now());

  insert into products (name, slug, mrp, price, gst_percent, stock, is_active)
  values ('Test Kit', 'test-kit-' || substr(v_user::text, 1, 8), 1000, 800, 18, 5, true)
  returning id into v_product;

  v_items := jsonb_build_array(jsonb_build_object('product_id', v_product, 'qty', 2));

  -- Act as customer A, so RLS applies.
  perform set_config('request.jwt.claims', json_build_object('sub', v_user, 'role', 'authenticated')::text, true);
  set local role authenticated;

  -- 1. Quantity 0 is rejected.
  v_failed := false;
  begin
    perform place_order(jsonb_build_array(jsonb_build_object('product_id', v_product, 'qty', 0)), v_address, 'v1');
  exception when others then v_failed := true; end;
  if not v_failed then raise exception 'FAIL 1: quantity 0 accepted'; end if;

  -- 2. Asking for more than the stock is rejected, and stock is untouched.
  v_failed := false;
  begin
    perform place_order(jsonb_build_array(jsonb_build_object('product_id', v_product, 'qty', 6)), v_address, 'v1');
  exception when others then v_failed := true; end;
  if not v_failed then raise exception 'FAIL 2: out-of-stock accepted'; end if;
  select stock into v_stock_before from products where id = v_product;
  if v_stock_before <> 5 then raise exception 'FAIL 2: stock changed on failed order'; end if;

  -- 3. A customer cannot change a price (RLS ignores the update).
  update products set price = 1 where id = v_product;
  select price into v_price from products where id = v_product;
  if v_price <> 800 then raise exception 'FAIL 3: customer changed a price'; end if;

  -- 4. A customer cannot make themselves admin.
  v_failed := false;
  begin
    update profiles set role = 'admin' where id = v_user;
  exception when others then v_failed := true; end;
  if not v_failed and exists (select 1 from profiles where id = v_user and role = 'admin') then
    raise exception 'FAIL 4: customer became admin';
  end if;

  -- 5. Placing a COD order: total is server-side, stock goes down by 2.
  v_order := place_order(v_items, v_address, 'v1');
  select stock into v_stock_after from products where id = v_product;
  if v_stock_after <> 3 then raise exception 'FAIL 5: stock is %, expected 3', v_stock_after; end if;
  select status into v_status from orders where id = v_order;
  if v_status <> 'placed' then raise exception 'FAIL 5: new order status is %', v_status; end if;

  -- 6. Customer can cancel while placed; stock comes back.
  perform cancel_order(v_order);
  select stock into v_stock_after from products where id = v_product;
  if v_stock_after <> 5 then raise exception 'FAIL 6: stock not restored, is %', v_stock_after; end if;
  select status into v_status from orders where id = v_order;
  if v_status <> 'cancelled' then raise exception 'FAIL 6: status is %', v_status; end if;

  -- 7. Customer cannot change order status directly (RLS ignores the update).
  v_order := place_order(v_items, v_address, 'v1');
  update orders set status = 'confirmed' where id = v_order;
  select status into v_status from orders where id = v_order;
  if v_status <> 'placed' then raise exception 'FAIL 7: customer changed order status'; end if;

  -- 8. Another customer cannot cancel this order.
  perform set_config('request.jwt.claims', json_build_object('sub', v_other, 'role', 'authenticated')::text, true);
  v_failed := false;
  begin
    perform cancel_order(v_order);
  exception when others then v_failed := true; end;
  if not v_failed then raise exception 'FAIL 8: another customer cancelled the order'; end if;

  -- 9. Once confirmed by the store, the customer can no longer cancel.
  perform set_config('request.jwt.claims', json_build_object('sub', v_user, 'role', 'authenticated')::text, true);
  reset role;
  update orders set status = 'confirmed' where id = v_order; -- owner role stands in for the admin
  set local role authenticated;
  v_failed := false;
  begin
    perform cancel_order(v_order);
  exception when others then v_failed := true; end;
  if not v_failed then raise exception 'FAIL 9: confirmed order cancelled by customer'; end if;

  reset role;
  raise notice 'ALL COD ORDER RULE CHECKS PASSED';
end $$;


-- Policy acceptance is required to place an order (run separately on staging).
do $$
declare
  v_user uuid := gen_random_uuid();
  v_product uuid;
  v_failed boolean := false;
begin
  insert into auth.users (id, email, aud, role, created_at, updated_at)
  values (v_user, 'test-c@example.invalid', 'authenticated', 'authenticated', now(), now());
  insert into products (name, slug, mrp, price, gst_percent, stock, is_active)
  values ('Policy Kit', 'policy-kit-' || substr(v_user::text, 1, 8), 500, 400, 18, 3, true)
  returning id into v_product;
  perform set_config('request.jwt.claims', json_build_object('sub', v_user, 'role', 'authenticated')::text, true);
  set local role authenticated;
  begin
    perform place_order(jsonb_build_array(jsonb_build_object('product_id', v_product, 'qty', 1)),
      '{"full_name":"T","phone":"0000000000","line1":"x","city":"x","state":"x","pin":"000000"}', '');
  exception when others then v_failed := true; end;
  if not v_failed then raise exception 'FAIL 10: order placed without policy acceptance'; end if;
  reset role;
  raise notice 'POLICY ACCEPTANCE CHECK PASSED';
end $$;

rollback;
