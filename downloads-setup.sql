-- JIKZO Creative downloads. Run once in the Supabase SQL Editor.
create table if not exists public.digital_products (
 id uuid primary key default gen_random_uuid(),
 title text not null check(char_length(title) between 1 and 100),
 description text not null default '' check(char_length(description)<=1000),
 category text not null check(category in ('Android','Windows','Games','Digital products','Other')),
 version text not null default '1.0.0',
 compatibility text not null default '',
 object_path text not null unique,
 file_size bigint not null default 0 check(file_size>=0),
 file_size_label text not null default 'Download',
 active boolean not null default true,
 created_by uuid references auth.users(id) on delete set null,
 created_at timestamptz not null default now()
);
alter table public.digital_products add column if not exists screenshot_urls text[] not null default '{}';
alter table public.digital_products enable row level security;
revoke all on public.digital_products from anon,authenticated;
grant select on public.digital_products to anon,authenticated;
grant insert,update,delete on public.digital_products to authenticated;
drop policy if exists "Public view active downloads" on public.digital_products;
create policy "Public view active downloads" on public.digital_products for select to anon,authenticated using(active=true or exists(select 1 from public.user_roles r where r.user_id=(select auth.uid()) and r.role='admin'));
drop policy if exists "Admins manage downloads" on public.digital_products;
create policy "Admins manage downloads" on public.digital_products for all to authenticated using(exists(select 1 from public.user_roles r where r.user_id=(select auth.uid()) and r.role='admin')) with check(exists(select 1 from public.user_roles r where r.user_id=(select auth.uid()) and r.role='admin'));
insert into storage.buckets(id,name,public,file_size_limit) values('jikzo-downloads','jikzo-downloads',true,524288000) on conflict(id) do update set public=true,file_size_limit=524288000;
drop policy if exists "Public read JIKZO downloads" on storage.objects;
create policy "Public read JIKZO downloads" on storage.objects for select to public using(bucket_id='jikzo-downloads');
drop policy if exists "Admins upload JIKZO downloads" on storage.objects;
create policy "Admins upload JIKZO downloads" on storage.objects for insert to authenticated with check(bucket_id='jikzo-downloads' and exists(select 1 from public.user_roles r where r.user_id=(select auth.uid()) and r.role='admin'));
drop policy if exists "Admins update JIKZO downloads" on storage.objects;
create policy "Admins update JIKZO downloads" on storage.objects for update to authenticated using(bucket_id='jikzo-downloads' and exists(select 1 from public.user_roles r where r.user_id=(select auth.uid()) and r.role='admin')) with check(bucket_id='jikzo-downloads' and exists(select 1 from public.user_roles r where r.user_id=(select auth.uid()) and r.role='admin'));
drop policy if exists "Admins delete JIKZO downloads" on storage.objects;
create policy "Admins delete JIKZO downloads" on storage.objects for delete to authenticated using(bucket_id='jikzo-downloads' and exists(select 1 from public.user_roles r where r.user_id=(select auth.uid()) and r.role='admin'));
