-- Admin cancel with a required remark, invoice on confirm, and in-app
-- notifications on every status change.

-- 1. Cancel remark (shown to the customer)
alter table orders add column if not exists cancel_reason text not null default '';

create or replace function admin_cancel_order(p_order_id uuid, p_reason text)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not is_admin() then
    raise exception 'admin only';
  end if;
  if char_length(trim(coalesce(p_reason, ''))) < 5 then
    raise exception 'cancel remark is required (at least 5 characters)';
  end if;
  update orders set cancel_reason = trim(p_reason) where id = p_order_id;
  perform cancel_order(p_order_id);
end;
$$;

revoke all on function admin_cancel_order(uuid, text) from public, anon;
grant execute on function admin_cancel_order(uuid, text) to authenticated;

-- 2. Invoices: created automatically when the order is confirmed.
create sequence if not exists invoice_seq;

create table if not exists invoices (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null unique references orders on delete cascade,
  invoice_no text not null unique,
  bill_to_name text not null default '',
  bill_to_phone text not null default '',
  bill_to_address text not null default '',
  seller_name text not null default 'IOT KIT',
  seller_gstin text not null default '',
  seller_address text not null default '',
  notes text not null default '',
  items jsonb not null default '[]',
  subtotal numeric(10,2) not null default 0,
  shipping numeric(10,2) not null default 0,
  tax numeric(10,2) not null default 0,
  total numeric(10,2) not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table invoices enable row level security;

create policy "invoice admin all" on invoices for all
  using (is_admin()) with check (is_admin());

grant select, insert, update, delete on invoices to authenticated;

create or replace function create_invoice_on_confirm()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  a jsonb := new.address;
begin
  if new.status = 'confirmed' and old.status <> 'confirmed' then
    insert into invoices (
      order_id, invoice_no, bill_to_name, bill_to_phone, bill_to_address,
      items, subtotal, shipping, tax, total
    ) values (
      new.id,
      'IK-' || to_char(now(), 'YYYY') || '-' || lpad(nextval('invoice_seq')::text, 5, '0'),
      coalesce(a->>'full_name', ''),
      coalesce(a->>'phone', ''),
      concat_ws(', ',
        nullif(a->>'line1', ''), nullif(a->>'line2', ''),
        nullif(a->>'city', ''), nullif(a->>'state', ''), nullif(a->>'pin', '')),
      new.items, new.subtotal, new.shipping, new.tax, new.total
    )
    on conflict (order_id) do nothing;
  end if;
  return new;
end;
$$;

drop trigger if exists orders_create_invoice on orders;
create trigger orders_create_invoice
  after update of status on orders
  for each row execute function create_invoice_on_confirm();

-- 3. Notifications: one row per status change, shown to the customer.
create table if not exists notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users on delete cascade,
  order_id uuid references orders on delete cascade,
  title text not null,
  body text not null,
  created_at timestamptz not null default now(),
  read_at timestamptz
);

create index if not exists notifications_user_idx on notifications (user_id, created_at desc);

alter table notifications enable row level security;

create policy "notifications read own" on notifications for select
  using (user_id = auth.uid());
create policy "notifications mark read own" on notifications for update
  using (user_id = auth.uid()) with check (user_id = auth.uid());

grant select, update on notifications to authenticated;

create or replace function notify_order_status()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  ref text := upper(left(new.id::text, 8));
  t text;
  b text;
begin
  if new.user_id is null or new.status = old.status then
    return new;
  end if;
  case new.status
    when 'confirmed' then t := 'Order confirmed'; b := 'Order ' || ref || ' is confirmed and being packed.';
    when 'packed' then t := 'Order packed'; b := 'Order ' || ref || ' is packed and ready to ship.';
    when 'shipped' then t := 'Order shipped'; b := 'Order ' || ref || ' is on the way. Tracking: ' || new.tracking_no;
    when 'delivered' then t := 'Order delivered'; b := 'Order ' || ref || ' is delivered. Thank you for shopping with IOT KIT.';
    when 'cancelled' then t := 'Order cancelled'; b := 'Order ' || ref || ' is cancelled. ' || new.cancel_reason;
    else return new;
  end case;
  insert into notifications (user_id, order_id, title, body) values (new.user_id, new.id, t, b);
  return new;
end;
$$;

drop trigger if exists orders_notify_status on orders;
create trigger orders_notify_status
  after update of status on orders
  for each row execute function notify_order_status();

-- Live delivery to the app
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and tablename = 'notifications'
  ) then
    alter publication supabase_realtime add table notifications;
  end if;
end;
$$;
