-- JIKZO Creative sponsored promotion enquiry inbox
-- Run once in Supabase SQL Editor. This collects enquiries only; it does not charge customers.
create table if not exists public.sponsor_requests (
 id uuid primary key default gen_random_uuid(),
 contact_name text not null check (char_length(contact_name) between 1 and 80),
 contact_email text not null check (char_length(contact_email) between 3 and 160),
 product_name text not null check (char_length(product_name) between 1 and 100),
 product_url text not null check (char_length(product_url) between 8 and 500),
 promotion_type text not null default 'Not sure — advise me' check (char_length(promotion_type) <= 60),
 message text not null default '' check (char_length(message) <= 1000),
 status text not null default 'new' check (status in ('new','contacted','closed')),
 created_at timestamptz not null default now()
);
alter table public.sponsor_requests enable row level security;
revoke all on public.sponsor_requests from anon, authenticated;
grant insert on public.sponsor_requests to anon, authenticated;
grant select, update on public.sponsor_requests to authenticated;
drop policy if exists "Public submit sponsor requests" on public.sponsor_requests;
create policy "Public submit sponsor requests" on public.sponsor_requests
 for insert to anon, authenticated with check (
  char_length(contact_name) between 1 and 80 and
  char_length(contact_email) between 3 and 160 and
  char_length(product_name) between 1 and 100 and
  char_length(product_url) between 8 and 500 and status = 'new'
 );
drop policy if exists "Owner reads sponsor requests" on public.sponsor_requests;
create policy "Owner reads sponsor requests" on public.sponsor_requests
 for select to authenticated using (public.is_jikzo_owner());
drop policy if exists "Owner updates sponsor requests" on public.sponsor_requests;
create policy "Owner updates sponsor requests" on public.sponsor_requests
 for update to authenticated using (public.is_jikzo_owner()) with check (public.is_jikzo_owner());
create index if not exists sponsor_requests_created_idx on public.sponsor_requests(created_at desc);
