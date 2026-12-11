-- =============================================================================
-- Romie · Migración 004 · Privilegios y Row Level Security
-- =============================================================================
-- Doble defensa:
--   1) GRANTs mínimos por rol y por COLUMNA (p. ej. el cliente no puede
--      escribir listings.is_featured ni nada de subscriptions).
--   2) RLS en todas las tablas: cada fila se filtra según auth.uid().
-- `anon` (sin sesión) solo puede leer catálogos públicos.
-- `service_role` (backend/Edge Functions) ignora RLS por diseño de Supabase.
-- =============================================================================

revoke all on all tables in schema public from anon, authenticated;
revoke all on all sequences in schema public from anon, authenticated;
grant usage on all sequences in schema public to authenticated;
grant all on all tables in schema public to service_role;
grant all on all sequences in schema public to service_role;

-- Catálogos públicos ---------------------------------------------------------
grant select on public.zones, public.plan_limits to anon, authenticated;

alter table public.zones enable row level security;
alter table public.plan_limits enable row level security;

create policy zones_read on public.zones for select to anon, authenticated using (true);
create policy plan_limits_read on public.plan_limits for select to anon, authenticated using (true);

-- profiles -------------------------------------------------------------------
grant select on public.profiles to authenticated;
grant update (display_name, bio, avatar_path, occupation, university, budget_min, budget_max,
              schedule, cleanliness, smoking, has_pets, accepts_pets, guests, move_in_date,
              is_visible, onboarding_completed)
  on public.profiles to authenticated;

alter table public.profiles enable row level security;

create policy profiles_select on public.profiles for select to authenticated
  using (private.can_view_profile(id));

create policy profiles_update_own on public.profiles for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

-- profile_private (solo dueño) ----------------------------------------------
grant select, insert on public.profile_private to authenticated;
grant update (birth_date, adult_confirmed_at, terms_accepted_at) on public.profile_private to authenticated;

alter table public.profile_private enable row level security;

create policy profile_private_select_own on public.profile_private for select to authenticated
  using (user_id = (select auth.uid()));
create policy profile_private_insert_own on public.profile_private for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy profile_private_update_own on public.profile_private for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

-- profile_zones --------------------------------------------------------------
grant select, insert, delete on public.profile_zones to authenticated;

alter table public.profile_zones enable row level security;

create policy profile_zones_select on public.profile_zones for select to authenticated
  using (private.can_view_profile(profile_id));
create policy profile_zones_insert_own on public.profile_zones for insert to authenticated
  with check (profile_id = (select auth.uid()));
create policy profile_zones_delete_own on public.profile_zones for delete to authenticated
  using (profile_id = (select auth.uid()));

-- user_modes -----------------------------------------------------------------
grant select, insert, delete on public.user_modes to authenticated;
grant update (is_active) on public.user_modes to authenticated;

alter table public.user_modes enable row level security;

create policy user_modes_select on public.user_modes for select to authenticated
  using (private.can_view_profile(user_id));
create policy user_modes_insert_own on public.user_modes for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy user_modes_update_own on public.user_modes for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
create policy user_modes_delete_own on public.user_modes for delete to authenticated
  using (user_id = (select auth.uid()));

-- listings -------------------------------------------------------------------
grant select, delete on public.listings to authenticated;
grant insert (owner_id, title, description, monthly_rent, utilities_included, room_type, furnished,
              private_bathroom, amenities, smoking_allowed, pets_allowed, guests_allowed,
              house_rules, zone_id, approx_radius_m, available_from, min_stay_months,
              current_roommates, status)
  on public.listings to authenticated;
grant update (title, description, monthly_rent, utilities_included, room_type, furnished,
              private_bathroom, amenities, smoking_allowed, pets_allowed, guests_allowed,
              house_rules, zone_id, approx_radius_m, available_from, min_stay_months,
              current_roommates, status)
  on public.listings to authenticated;

alter table public.listings enable row level security;

create policy listings_select on public.listings for select to authenticated
  using (private.can_view_listing(id));

-- Publicar exige tener activa la modalidad "ofrezco_habitacion".
create policy listings_insert_own on public.listings for insert to authenticated
  with check (
    owner_id = (select auth.uid())
    and exists (select 1 from public.user_modes um
                 where um.user_id = (select auth.uid())
                   and um.mode = 'ofrezco_habitacion'
                   and um.is_active)
  );
create policy listings_update_own on public.listings for update to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));
create policy listings_delete_own on public.listings for delete to authenticated
  using (owner_id = (select auth.uid()));

-- listing_private_locations (domicilio exacto · SOLO dueño) ------------------
grant select, insert, update, delete on public.listing_private_locations to authenticated;

alter table public.listing_private_locations enable row level security;

create policy listing_private_owner_all on public.listing_private_locations for all to authenticated
  using (exists (select 1 from public.listings l
                  where l.id = listing_id and l.owner_id = (select auth.uid())))
  with check (exists (select 1 from public.listings l
                       where l.id = listing_id and l.owner_id = (select auth.uid())));

-- listing_photos -------------------------------------------------------------
grant select, insert, delete on public.listing_photos to authenticated;
grant update (position) on public.listing_photos to authenticated;

alter table public.listing_photos enable row level security;

create policy listing_photos_select on public.listing_photos for select to authenticated
  using (private.can_view_listing(listing_id));
create policy listing_photos_write_own on public.listing_photos for insert to authenticated
  with check (exists (select 1 from public.listings l
                       where l.id = listing_id and l.owner_id = (select auth.uid())));
create policy listing_photos_update_own on public.listing_photos for update to authenticated
  using (exists (select 1 from public.listings l
                  where l.id = listing_id and l.owner_id = (select auth.uid())));
create policy listing_photos_delete_own on public.listing_photos for delete to authenticated
  using (exists (select 1 from public.listings l
                  where l.id = listing_id and l.owner_id = (select auth.uid())));

-- swipes_interests -----------------------------------------------------------
-- Ves tus propias acciones; el dueño de una publicación ve quién le dio
-- "Me interesa" (para poder corresponder). Los likes recibidos sobre tu
-- perfil NO se exponen (posible beneficio Premium futuro).
grant select on public.swipes_interests to authenticated;
grant insert (actor_id, target_type, target_profile_id, target_listing_id, action)
  on public.swipes_interests to authenticated;

alter table public.swipes_interests enable row level security;

create policy swipes_select on public.swipes_interests for select to authenticated
  using (
    actor_id = (select auth.uid())
    or (target_type = 'listing' and action = 'like'
        and not private.is_blocked_between((select auth.uid()), actor_id)
        and exists (select 1 from public.listings l
                     where l.id = target_listing_id and l.owner_id = (select auth.uid())))
  );

create policy swipes_insert_own on public.swipes_interests for insert to authenticated
  with check (
    actor_id = (select auth.uid())
    and (
      (target_type = 'profile' and private.can_view_profile(target_profile_id))
      or (target_type = 'listing' and private.can_view_listing(target_listing_id))
    )
  );

-- matches (solo lectura; los crea un trigger) --------------------------------
grant select on public.matches to authenticated;

alter table public.matches enable row level security;

create policy matches_select_participant on public.matches for select to authenticated
  using (private.is_match_participant(id));

-- messages (gate Premium) ----------------------------------------------------
-- Leer y enviar exige: ser participante del match, no estar bloqueado y tener
-- un plan con mensajería. Un usuario free ve su match (tabla matches) pero no
-- el contenido de los mensajes: la app muestra el Paywall.
grant select on public.messages to authenticated;
grant insert (match_id, sender_id, body) on public.messages to authenticated;
grant update (read_at) on public.messages to authenticated;

alter table public.messages enable row level security;

create policy messages_select on public.messages for select to authenticated
  using (
    private.is_match_participant(match_id)
    and private.has_messaging((select auth.uid()))
  );

create policy messages_insert on public.messages for insert to authenticated
  with check (
    sender_id = (select auth.uid())
    and private.is_match_participant(match_id)
    and private.has_messaging((select auth.uid()))
  );

-- Solo el destinatario marca como leído.
create policy messages_mark_read on public.messages for update to authenticated
  using (
    sender_id <> (select auth.uid())
    and private.is_match_participant(match_id)
    and private.has_messaging((select auth.uid()))
  )
  with check (sender_id <> (select auth.uid()));

-- subscriptions (solo lectura del propio estado) -----------------------------
grant select on public.subscriptions to authenticated;

alter table public.subscriptions enable row level security;

create policy subscriptions_select_own on public.subscriptions for select to authenticated
  using (user_id = (select auth.uid()));

-- reports (crear y ver los propios; moderación vía service_role) ------------
grant select on public.reports to authenticated;
grant insert (reporter_id, target_type, target_profile_id, target_listing_id, target_message_id, reason, details)
  on public.reports to authenticated;

alter table public.reports enable row level security;

create policy reports_insert_own on public.reports for insert to authenticated
  with check (reporter_id = (select auth.uid()));
create policy reports_select_own on public.reports for select to authenticated
  using (reporter_id = (select auth.uid()));

-- blocks (privados: la persona bloqueada nunca lo ve) ------------------------
grant select, insert, delete on public.blocks to authenticated;

alter table public.blocks enable row level security;

create policy blocks_select_own on public.blocks for select to authenticated
  using (blocker_id = (select auth.uid()));
create policy blocks_insert_own on public.blocks for insert to authenticated
  with check (blocker_id = (select auth.uid()));
create policy blocks_delete_own on public.blocks for delete to authenticated
  using (blocker_id = (select auth.uid()));
