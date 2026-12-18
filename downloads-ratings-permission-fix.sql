-- JIKZO rating permission fix. Run this once in Supabase SQL Editor.
-- Uses a SECURITY DEFINER function so users can safely upsert only their own rating
-- without exposing user_id through public rating reads.
create or replace function public.submit_product_rating(
  p_product_id uuid,
  p_rating smallint,
  p_review text default ''
)
returns void
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_user_id uuid := auth.uid();
begin
  if v_user_id is null then
    raise exception 'You must be signed in to rate a download.';
  end if;

  if p_rating is null or p_rating < 1 or p_rating > 5 then
    raise exception 'Rating must be between 1 and 5.';
  end if;

  if char_length(coalesce(p_review, '')) > 500 then
    raise exception 'Review must be 500 characters or fewer.';
  end if;

  insert into public.product_ratings (product_id, user_id, rating, review)
  values (p_product_id, v_user_id, p_rating, coalesce(p_review, ''))
  on conflict (product_id, user_id)
  do update set
    rating = excluded.rating,
    review = excluded.review,
    updated_at = now()
  where public.product_ratings.user_id = v_user_id;
end;
$$;

revoke all on function public.submit_product_rating(uuid, smallint, text) from public, anon;
grant execute on function public.submit_product_rating(uuid, smallint, text) to authenticated;
