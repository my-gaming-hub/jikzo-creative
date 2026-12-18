-- JIKZO Creative download ratings and reviews.
-- Run once in Supabase SQL Editor after downloads-setup.sql.
create table if not exists public.product_ratings (
 id uuid primary key default gen_random_uuid(),
 product_id uuid not null references public.digital_products(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 rating smallint not null check (rating between 1 and 5),
 review text not null default '' check (char_length(review) <= 500),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 constraint product_ratings_one_per_user unique (product_id, user_id)
);
alter table public.product_ratings enable row level security;
revoke all on public.product_ratings from anon, authenticated;
grant select (product_id, rating, review, created_at, updated_at) on public.product_ratings to anon, authenticated;
grant insert (product_id, user_id, rating, review) on public.product_ratings to authenticated;
grant update (rating, review, updated_at) on public.product_ratings to authenticated;
drop policy if exists "Anyone can read download ratings" on public.product_ratings;
create policy "Anyone can read download ratings" on public.product_ratings for select to anon, authenticated using (true);
drop policy if exists "Users can add their own download rating" on public.product_ratings;
create policy "Users can add their own download rating" on public.product_ratings for insert to authenticated with check (user_id = (select auth.uid()));
drop policy if exists "Users can update their own download rating" on public.product_ratings;
create policy "Users can update their own download rating" on public.product_ratings for update to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create index if not exists product_ratings_product_id_idx on public.product_ratings(product_id);
