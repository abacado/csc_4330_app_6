-- Photos for gear listings, stored in a public Supabase Storage bucket.
-- Run once in the Supabase SQL Editor, after 202612040004_gear_listings.sql.
-- Photos are viewable by anyone with the link; only members can upload, and
-- only into a folder named after their own user id.
begin;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'gear-photos', 'gear-photos', true, 2097152,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do nothing;

create policy "Members upload their own gear photos" on storage.objects
  for insert to authenticated with check (
    bucket_id = 'gear-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
create policy "Members remove their own gear photos" on storage.objects
  for delete to authenticated using (
    bucket_id = 'gear-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

commit;
