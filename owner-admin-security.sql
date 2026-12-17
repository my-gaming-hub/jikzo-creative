-- JIKZO Creative: enforce owner-only access for all site administration.
-- Run in Supabase SQL Editor after owner-dashboard-setup.sql.
-- Public/customer access remains unchanged; administrative actions are owner-only.

-- Enquiries: visitors can submit; only the verified owner can read them.
drop policy if exists "Admins can read enquiries" on public.enquiries;
drop policy if exists "Owner reads enquiries" on public.enquiries;
create policy "Owner reads enquiries"
on public.enquiries for select to authenticated
using (public.is_jikzo_owner());

-- Orders: customers can read their own and create their own requests.
-- Only the verified owner can read all orders or update their status/notes.
drop policy if exists "Customers view own orders and admins view all" on public.orders;
drop policy if exists "Customers view own orders and owner views all" on public.orders;
create policy "Customers view own orders and owner views all"
on public.orders for select to authenticated
using (user_id = (select auth.uid()) or public.is_jikzo_owner());

drop policy if exists "Admins update orders" on public.orders;
drop policy if exists "Owner updates orders" on public.orders;
create policy "Owner updates orders"
on public.orders for update to authenticated
using (public.is_jikzo_owner())
with check (public.is_jikzo_owner());

-- Services: public sees active listings; only the owner manages the catalogue.
drop policy if exists "Public view active services" on public.services;
create policy "Public view active services"
on public.services for select to anon, authenticated
using (active = true or public.is_jikzo_owner());

drop policy if exists "Admins manage services" on public.services;
drop policy if exists "Owner manages services" on public.services;
create policy "Owner manages services"
on public.services for all to authenticated
using (public.is_jikzo_owner())
with check (public.is_jikzo_owner());

-- Reviews: public sees approved reviews and can submit unapproved reviews.
-- Only the owner can view pending reviews, approve/unpublish, or delete.
drop policy if exists "Public read approved reviews" on public.reviews;
create policy "Public read approved reviews"
on public.reviews for select to anon, authenticated
using (approved = true or public.is_jikzo_owner());

drop policy if exists "Admins moderate reviews" on public.reviews;
drop policy if exists "Owner moderates reviews" on public.reviews;
create policy "Owner moderates reviews"
on public.reviews for update to authenticated
using (public.is_jikzo_owner())
with check (public.is_jikzo_owner());

drop policy if exists "Admins delete reviews" on public.reviews;
drop policy if exists "Owner deletes reviews" on public.reviews;
create policy "Owner deletes reviews"
on public.reviews for delete to authenticated
using (public.is_jikzo_owner());

-- Ensure the existing public submission workflows retain their required grants.
grant insert on public.enquiries to anon, authenticated;
grant select on public.enquiries to authenticated;
grant select, insert, update on public.orders to authenticated;
grant select, insert, update, delete on public.services to authenticated;
grant select, insert, update, delete on public.reviews to anon, authenticated;
