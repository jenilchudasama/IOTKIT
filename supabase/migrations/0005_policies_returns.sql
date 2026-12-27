-- Policy acceptance, delivery timestamp, dispatch-based cancellation and
-- the 48-hour incorrect-product report with unboxing video evidence.

alter table orders add column if not exists policy_version text;
alter table orders add column if not exists policy_accepted_at timestamptz;
alter table orders add column if not exists delivered_at timestamptz;

-- Status rules. delivered_at is set the moment the admin marks the order delivered.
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
  if new.status = 'delivered' and old.status <> 'delivered' then
    new.delivered_at = now();
  end if;
  return new;
end;
$$;

-- Order placement now requires acceptance of the policy version.
drop function if exists place_order(jsonb, jsonb);

create or replace function place_order(p_items jsonb, p_address jsonb, p_policy_version text)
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
  if p_policy_version is null or length(p_policy_version) = 0 then
    raise exception 'please read and accept the policies to place the order';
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
    address, items, payment_method, payment_status, status,
    policy_version, policy_accepted_at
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
    'placed',
    p_policy_version,
    now()
  )
  returning id into v_order;

  delete from cart_items where user_id = v_uid;

  return v_order;
end;
$$;

-- Cancellation rules from the policy:
-- Customer: only while 'placed' (before the store confirms).
-- Admin (approval, for example an ordering or product error, or stock or price issue):
-- any order before dispatch. Shipped, delivered or cancelled orders are refused.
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
    if o.status in ('shipped', 'delivered', 'cancelled') then
      raise exception 'order already dispatched or closed; cancellation is not accepted';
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

revoke all on function place_order(jsonb, jsonb, text) from public, anon;
revoke all on function cancel_order(uuid) from public, anon;
grant execute on function place_order(jsonb, jsonb, text) to authenticated;
grant execute on function cancel_order(uuid) to authenticated;

-- Incorrect-product reports
create table if not exists return_requests (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null unique references orders on delete cascade,
  user_id uuid references auth.users on delete set null,
  reason text not null check (length(reason) >= 10),
  photo_paths text[] not null default '{}',
  video_path text not null,
  status text not null default 'submitted'
    check (status in ('submitted', 'approved', 'rejected', 'resolved')),
  admin_note text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table return_requests enable row level security;

create policy "return read own or admin" on return_requests for select
  using (user_id = auth.uid() or is_admin());
create policy "return admin update" on return_requests for update
  using (is_admin()) with check (is_admin());

drop trigger if exists return_requests_touch on return_requests;
create trigger return_requests_touch before update on return_requests
  for each row execute function touch_updated_at();

alter publication supabase_realtime add table return_requests;

-- Only the customer can file, within 48 hours of delivery, with photos and the video.
create or replace function create_return_request(
  p_order_id uuid,
  p_reason text,
  p_photos text[],
  p_video text
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  o orders%rowtype;
  v_id uuid;
  v_prefix text := auth.uid()::text || '/';
  f text;
begin
  if auth.uid() is null then
    raise exception 'not signed in';
  end if;

  select * into o from orders where id = p_order_id;
  if not found or o.user_id is distinct from auth.uid() then
    raise exception 'order not found';
  end if;
  if o.status <> 'delivered' or o.delivered_at is null then
    raise exception 'reports are possible only after delivery';
  end if;
  if now() > o.delivered_at + interval '48 hours' then
    raise exception 'the 48-hour reporting window has closed';
  end if;
  if length(btrim(coalesce(p_reason, ''))) < 10 then
    raise exception 'describe the problem in at least 10 characters';
  end if;
  if p_photos is null or array_length(p_photos, 1) is null then
    raise exception 'at least one photo is required';
  end if;
  if p_video is null or length(p_video) = 0 then
    raise exception 'the unboxing video is required';
  end if;
  foreach f in array p_photos || array[p_video] loop
    if left(f, length(v_prefix)) <> v_prefix then
      raise exception 'invalid evidence path';
    end if;
  end loop;

  insert into return_requests (order_id, user_id, reason, photo_paths, video_path)
  values (p_order_id, auth.uid(), btrim(p_reason), p_photos, p_video)
  returning id into v_id;

  return v_id;
end;
$$;

revoke all on function create_return_request(uuid, text, text[], text) from public, anon;
grant execute on function create_return_request(uuid, text, text[], text) to authenticated;

-- Private evidence bucket: customer uploads to own folder, reads own; admin reads all.
insert into storage.buckets (id, name, public)
values ('return-evidence', 'return-evidence', false)
on conflict (id) do nothing;

create policy "customer upload own evidence" on storage.objects for insert
  to authenticated
  with check (bucket_id = 'return-evidence' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "read own or admin evidence" on storage.objects for select
  to authenticated
  using (
    bucket_id = 'return-evidence'
    and ((storage.foldername(name))[1] = auth.uid()::text or is_admin())
  );
