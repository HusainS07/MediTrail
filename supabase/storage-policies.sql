drop policy if exists "MediTrail owner can read vault files" on storage.objects;
create policy "MediTrail owner can read vault files"
on storage.objects
for select
to anon, authenticated
using (
  bucket_id = 'medical-vault'
  and (storage.foldername(name))[1] = (select auth.jwt()->>'sub')
  and (select auth.jwt()->>'iss') = 'https://securetoken.google.com/meditrail-70a6c'
  and (select auth.jwt()->>'aud') = 'meditrail-70a6c'
);

drop policy if exists "MediTrail owner can upload vault files" on storage.objects;
create policy "MediTrail owner can upload vault files"
on storage.objects
for insert
to anon, authenticated
with check (
  bucket_id = 'medical-vault'
  and (storage.foldername(name))[1] = (select auth.jwt()->>'sub')
  and (select auth.jwt()->>'iss') = 'https://securetoken.google.com/meditrail-70a6c'
  and (select auth.jwt()->>'aud') = 'meditrail-70a6c'
);

drop policy if exists "MediTrail owner can delete vault files" on storage.objects;
create policy "MediTrail owner can delete vault files"
on storage.objects
for delete
to anon, authenticated
using (
  bucket_id = 'medical-vault'
  and (storage.foldername(name))[1] = (select auth.jwt()->>'sub')
  and (select auth.jwt()->>'iss') = 'https://securetoken.google.com/meditrail-70a6c'
  and (select auth.jwt()->>'aud') = 'meditrail-70a6c'
);
