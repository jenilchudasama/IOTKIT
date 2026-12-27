-- Owner admin account. Also enforced automatically by migration 0007 on first sign-in.
-- Run in the Supabase SQL editor if the account already exists.

update profiles
set role = 'admin'
where lower(email) = 'chudasamajenil0@gmail.com';

-- Check: one row with role = 'admin'
-- select id, email, role from profiles where role = 'admin';
