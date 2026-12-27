-- Cash on delivery order logic. The app sends product ids and quantities only.
-- Prices, GST, shipping, stock and totals are decided in the database.

-- Shared pricing. p_lock = true locks product rows until the transaction ends.
create or replace function compute_order(p_items jsonb, p_lock boolean)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  req record;
  p products%rowtype;
  v_set settings%rowtype;
  v_items jsonb := '[]'::jsonb;
  v_sub numeric(10,2) := 0;
  v_tax numeric(10,2) := 0;
  v_ship numeric(10,2) := 0;
begin
  if p_items is null or jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then
    raise exception 'cart is empty';
  end if;

  select * into v_set from settings where id = 1;

  -- The same product twice in one request is merged into one line.
  for req in
    select (e.value->>'product_id')::uuid as product_id,
           sum((e.value->>'qty')::int) as qty
    from jsonb_array_elements(p_items) e
    group by 1
  loop
    if req.qty < 1 or req.qty > 20 then
      raise exception 'quantity must be between 1 and 20';
    end if;

    if p_lock then
      select * into p from products where id = req.product_id and is_active for update;
    else
      select * into p from products where id = req.product_id and is_active;
    end if;

    if not found then
      raise exception 'a product in the cart is no longer available';
    end if;
    if p.stock < req.qty then
      raise exception 'out of stock: %', p.name;
    end if;

    v_sub := v_sub + p.price * req.qty;
    v_tax := v_tax + round(p.price * req.qty * p.gst_percent / (100 + p.gst_percent), 2);
    v_items := v_items || jsonb_build_object(
      'product_id', p.id,
      'name', p.name,
      'sku', coalesce(p.sku, ''),
      'qty', req.qty,
      'unit_price', p.price,
      'image', coalesce(p.images[1], '')
    );
  end loop;

  v_ship := case when v_sub >= v_set.free_shipping_above then 0 else v_set.shipping_fee end;

  return jsonb_build_object(
    'items', v_items,
    'subtotal', v_sub,
    'shipping', v_ship,
    'tax', v_tax,
    'total', v_sub + v_ship
  );
end;
$$;

-- Places a cash on delivery order. Stock is reduced here, in one transaction.
create or replace function place_order(p_items jsonb, p_address jsonb)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_order uuid;
  v jsonb;
  it jsonb;
begin
  if v_uid is null then
    raise exception 'not signed in';
  end if;
  if p_address is null or jsonb_typeof(p_address) <> 'object' then
    raise exception 'delivery address is required';
  end if;

  v := compute_order(p_items, true);

  for it in select * from jsonb_array_elements(v->'items') loop
    update products
      set stock = stock - (it->>'qty')::int
      where id = (it->>'product_id')::uuid;
  end loop;

  insert into orders (
    user_id, subtotal, shipping, discount, tax, total,
    address, items, payment_method, payment_status, status
  ) values (
    v_uid,
    (v->>'subtotal')::numeric,
    (v->>'shipping')::numeric,
    0,
    (v->>'tax')::numeric,
    (v->>'total')::numeric,
    p_address,
    v->'items',
    'cod',
    'cod_pending',
    'placed'
  )
  returning id into v_order;

  delete from cart_items where user_id = v_uid;

  return v_order;
end;
$$;

-- Cancels an order and gives the stock back.
-- Customer: only while status is 'placed' (before the store confirms).
-- Admin: any order that is not delivered or already cancelled.
create or replace function cancel_order(p_order_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  o orders%rowtype;
  it jsonb;
begin
  select * into o from orders where id = p_order_id for update;
  if not found then
    raise exception 'order not found';
  end if;

  if is_admin() then
    if o.status in ('delivered', 'cancelled') then
      raise exception 'this order can no longer be cancelled';
    end if;
  elsif o.user_id = auth.uid() and o.status = 'placed' then
    null;
  else
    raise exception 'this order can no longer be cancelled';
  end if;

  for it in select * from jsonb_array_elements(o.items) loop
    update products
      set stock = stock + (it->>'qty')::int
      where id = (it->>'product_id')::uuid;
  end loop;

  update orders set status = 'cancelled' where id = p_order_id;
end;
$$;

revoke all on function compute_order(jsonb, boolean) from public, anon, authenticated;
revoke all on function place_order(jsonb, jsonb) from public, anon;
revoke all on function cancel_order(uuid) from public, anon;
grant execute on function place_order(jsonb, jsonb) to authenticated;
grant execute on function cancel_order(uuid) to authenticated;
