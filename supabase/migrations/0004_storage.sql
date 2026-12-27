-- Public image buckets. Anyone can read; only the admin can upload or delete.

insert into storage.buckets (id, name, public)
values ('product-images', 'product-images', true)
on conflict (id) do nothing;

insert into storage.buckets (id, name, public)
values ('banners', 'banners', true)
on conflict (id) do nothing;

create policy "public read catalog images" on storage.objects for select
  using (bucket_id in ('product-images', 'banners'));

create policy "admin upload catalog images" on storage.objects for insert
  to authenticated
  with check (bucket_id in ('product-images', 'banners') and is_admin());

create policy "admin update catalog images" on storage.objects for update
  to authenticated
  using (bucket_id in ('product-images', 'banners') and is_admin())
  with check (bucket_id in ('product-images', 'banners') and is_admin());

create policy "admin delete catalog images" on storage.objects for delete
  to authenticated
  using (bucket_id in ('product-images', 'banners') and is_admin());
