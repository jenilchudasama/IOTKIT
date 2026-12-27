-- The owner's Gmail is the only admin. Its profile gets role 'admin' on first
-- sign-in. Any other Gmail becomes a customer.

create or replace function handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into profiles (id, email, full_name, role)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data->>'full_name', ''),
    case when lower(new.email) = 'chudasamajenil0@gmail.com' then 'admin' else 'customer' end
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

-- If the profile already exists, promote it now.
update profiles set role = 'admin' where lower(email) = 'chudasamajenil0@gmail.com';
