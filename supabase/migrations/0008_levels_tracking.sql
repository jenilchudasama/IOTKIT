-- Category difficulty level, shipping requires a tracking number,
-- manual checkpoints, and an owner-only tracking lookup.

alter table categories add column if not exists level text not null default 'easy'
  check (level in ('easy', 'moderate', 'pro'));

-- An order cannot move to shipped without the courier tracking number.
create or replace function require_tracking_on_ship()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if new.status = 'shipped' and trim(new.tracking_no) = '' then
    raise exception 'tracking number is required before shipping';
  end if;
  return new;
end;
$$;

drop trigger if exists orders_require_tracking on orders;
create trigger orders_require_tracking
  before insert or update of status, tracking_no on orders
  for each row execute function require_tracking_on_ship();

-- Checkpoints typed by the admin from courier updates: place, time, note.
create table if not exists shipment_events (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references orders on delete cascade,
  event_at timestamptz not null default now(),
  location text not null default '',
  note text not null check (char_length(trim(note)) > 0),
  created_at timestamptz not null default now()
);

create index if not exists shipment_events_order_idx on shipment_events (order_id, event_at);

alter table shipment_events enable row level security;

create policy "events read own or admin" on shipment_events for select
  using (
    is_admin()
    or exists (select 1 from orders o where o.id = shipment_events.order_id and o.user_id = auth.uid())
  );

create policy "events admin write" on shipment_events for all
  using (is_admin()) with check (is_admin());

-- Customer enters a tracking number. Returns the order and checkpoints only
-- when the number belongs to the caller (or the caller is admin).
create or replace function track_order(p_tracking text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  o orders%rowtype;
begin
  select * into o from orders
  where tracking_no = trim(p_tracking)
    and (user_id = auth.uid() or is_admin())
  limit 1;

  if not found then
    return null;
  end if;

  return jsonb_build_object(
    'order_id', o.id,
    'status', o.status,
    'courier', o.courier,
    'tracking_no', o.tracking_no,
    'events', coalesce((
      select jsonb_agg(jsonb_build_object('event_at', e.event_at, 'location', e.location, 'note', e.note)
                       order by e.event_at desc)
      from shipment_events e where e.order_id = o.id
    ), '[]'::jsonb)
  );
end;
$$;

revoke all on function track_order(text) from public;
grant execute on function track_order(text) to authenticated;

grant select, insert, update, delete on shipment_events to authenticated;
