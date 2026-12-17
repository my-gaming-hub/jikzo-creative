-- JIKZO Creative owner lock + download analytics
-- Run once in Supabase SQL Editor after the existing downloads setup.
-- Owner identity is tied to the owner email already configured in supabase-full-setup.sql.

create or replace function public.is_jikzo_owner()
returns boolean
language sql
stable
security definer
set search_path = public, auth
as $$
  select exists (
    select 1
    from auth.users u
    join public.user_roles r on r.user_id = u.id
    where u.id = (select auth.uid())
      and lower(u.email) = lower('jikzoboyrsa0@gmail.com')
      and r.role = 'admin'
  );
$$;

grant execute on function public.is_jikzo_owner() to anon, authenticated;

-- Only the configured owner may manage the download catalogue.
drop policy if exists "Admins manage downloads" on public.digital_products;
drop policy if exists "Owner manages downloads" on public.digital_products;
create policy "Owner manages downloads"
on public.digital_products for all to authenticated
using (public.is_jikzo_owner())
with check (public.is_jikzo_owner());

-- Keep public access limited to active product listings.
drop policy if exists "Public view active downloads" on public.digital_products;
create policy "Public view active downloads"
on public.digital_products for select to anon, authenticated
using (active = true or public.is_jikzo_owner());

-- Storage: public can fetch published files, only the owner can upload/replace/delete.
drop policy if exists "Admins upload JIKZO downloads" on storage.objects;
drop policy if exists "Admins update JIKZO downloads" on storage.objects;
drop policy if exists "Admins delete JIKZO downloads" on storage.objects;
drop policy if exists "Owner upload JIKZO downloads" on storage.objects;
drop policy if exists "Owner update JIKZO downloads" on storage.objects;
drop policy if exists "Owner delete JIKZO downloads" on storage.objects;

create policy "Owner upload JIKZO downloads"
on storage.objects for insert to authenticated
with check (bucket_id = 'jikzo-downloads' and public.is_jikzo_owner());

create policy "Owner update JIKZO downloads"
on storage.objects for update to authenticated
using (bucket_id = 'jikzo-downloads' and public.is_jikzo_owner())
with check (bucket_id = 'jikzo-downloads' and public.is_jikzo_owner());

create policy "Owner delete JIKZO downloads"
on storage.objects for delete to authenticated
using (bucket_id = 'jikzo-downloads' and public.is_jikzo_owner());

-- Anonymous download events contain no personal visitor information.
create table if not exists public.download_events (
  id bigint generated always as identity primary key,
  product_id uuid not null references public.digital_products(id) on delete cascade,
  created_at timestamptz not null default now()
);
alter table public.download_events enable row level security;
revoke all on public.download_events from anon, authenticated;
grant insert on public.download_events to anon, authenticated;
grant select on public.download_events to authenticated;

drop policy if exists "Public log downloads for active products" on public.download_events;
create policy "Public log downloads for active products"
on public.download_events for insert to anon, authenticated
with check (
  exists (
    select 1 from public.digital_products p
    where p.id = product_id and p.active = true
  )
);

drop policy if exists "Owner reads download analytics" on public.download_events;
create policy "Owner reads download analytics"
on public.download_events for select to authenticated
using (public.is_jikzo_owner());

create index if not exists download_events_product_created_idx
on public.download_events(product_id, created_at desc);

