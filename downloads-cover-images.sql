-- JIKZO Creative: optional cover images for downloadable products
alter table public.digital_products
add column if not exists cover_image_url text;

comment on column public.digital_products.cover_image_url is
'Optional HTTPS URL for the product cover image displayed in the JIKZO downloads catalogue.';
