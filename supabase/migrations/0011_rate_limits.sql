-- Rate limits for authenticated write and lookup paths.
-- Buckets live in a table that no client role can read or write.
-- Limits are set here, in SQL: the database cannot read Edge Function env vars.

create table if not exists rate_limits (
  bucket text primary key,
  window_start timestamptz not null default now(),
  hits integer not null default 0
);

alter table rate_limits enable row level security;
revoke all on rate_limits from public, anon, authenticated;

-- Counts one hit in the bucket. Raises SQLSTATE 53400 when over the limit.
create or replace function consume_rate_limit(p_bucket text, p_limit integer, p_window interval)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_hits integer;
begin
  insert into rate_limits as r (bucket, window_start, hits)
  values (p_bucket, now(), 1)
  on conflict (bucket) do update
    set window_start = case when r.window_start < now() - p_window then now() else r.window_start end,
        hits = case when r.window_start < now() - p_window then 1 else r.hits + 1 end
  returning hits into v_hits;

  if v_hits > p_limit then
    raise exception 'too many requests, try again later' using errcode = '53400';
  end if;
end;
$$;

revoke all on function consume_rate_limit(text, integer, interval) from public, anon, authenticated;

-- track_order: 30 lookups per minute per user (tracking numbers are guessable).
create or replace function track_order(p_tracking text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  o orders%rowtype;
begin
  perform consume_rate_limit('track:' || coalesce(auth.uid()::text, 'anon'), 30, interval '1 minute');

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

-- Orders: 10 per hour per customer. Covers place_order, which is the only insert path.
create or replace function limit_order_inserts()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.user_id is not null then
    perform consume_rate_limit('order:' || new.user_id::text, 10, interval '1 hour');
  end if;
  return new;
end;
$$;

drop trigger if exists orders_rate_limit on orders;
create trigger orders_rate_limit
  before insert on orders
  for each row execute function limit_order_inserts();

-- Incorrect-product reports: 5 per day per customer.
create or replace function limit_return_inserts()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.user_id is not null then
    perform consume_rate_limit('return:' || new.user_id::text, 5, interval '1 day');
  end if;
  return new;
end;
$$;

drop trigger if exists return_requests_rate_limit on return_requests;
create trigger return_requests_rate_limit
  before insert on return_requests
  for each row execute function limit_return_inserts();
