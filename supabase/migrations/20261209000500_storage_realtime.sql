-- =============================================================================
-- Romie · Migración 005 · Supabase Storage (fotos) y Realtime (chat)
-- =============================================================================
-- Convención de rutas (la primera carpeta SIEMPRE es el uid del dueño):
--   avatars/{uid}/{archivo}
--   listing-photos/{uid}/{listing_id}/{archivo}
-- IMPORTANTE (privacidad): la app debe eliminar los metadatos EXIF (incluido
-- GPS) antes de subir cualquier foto. Se implementa en la Fase 5.
-- =============================================================================

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('avatars',        'avatars',        true, 5242880,  array['image/jpeg', 'image/png', 'image/webp']),
  ('listing-photos', 'listing-photos', true, 8388608,  array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

create policy avatars_insert_own on storage.objects for insert to authenticated
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy avatars_update_own on storage.objects for update to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy avatars_delete_own on storage.objects for delete to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy listing_photos_insert_own on storage.objects for insert to authenticated
  with check (
    bucket_id = 'listing-photos'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and exists (select 1 from public.listings l
                 where l.id::text = (storage.foldername(name))[2]
                   and l.owner_id = (select auth.uid()))
  );
create policy listing_photos_delete_own on storage.objects for delete to authenticated
  using (bucket_id = 'listing-photos' and (storage.foldername(name))[1] = (select auth.uid())::text);

-- Realtime: postgres_changes respeta RLS, así que un usuario free no recibe
-- el contenido de mensajes aunque se suscriba al canal.
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    alter publication supabase_realtime add table public.messages, public.matches;
  end if;
end;
$$;
