-- =============================================================================
-- Romie · Migración 006 · RPCs de onboarding y perfil (Fase 2)
-- =============================================================================
-- Son SECURITY INVOKER: corren con los permisos del usuario, así que RLS y los
-- GRANTs por columna siguen aplicando. Su valor es la ATOMICIDAD: el onboarding
-- se guarda completo o no se guarda (nunca queda un perfil a medias).
--
-- Nuevos detalles de RM004: TERMS_NOT_ACCEPTED.
-- Validación de argumentos: SQLSTATE 22023 con message TOO_MANY_ZONES.
-- =============================================================================

-- Máximo de zonas de interés por perfil (también lo valida la app).
create or replace function private.max_profile_zones()
returns integer
language sql
immutable
set search_path = ''
as $$ select 5 $$;

-- -----------------------------------------------------------------------------
-- Reemplaza las zonas de interés del usuario.
-- -----------------------------------------------------------------------------
create or replace function public.set_my_zones(p_zone_ids integer[])
returns void
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_ids integer[] := coalesce((select array_agg(distinct z) from unnest(p_zone_ids) z), '{}');
begin
  if v_uid is null then
    raise exception using errcode = '42501', message = 'NOT_AUTHENTICATED';
  end if;
  if cardinality(v_ids) > private.max_profile_zones() then
    raise exception using errcode = '22023', message = 'TOO_MANY_ZONES',
      detail = format('max=%s', private.max_profile_zones());
  end if;

  delete from public.profile_zones where profile_id = v_uid;
  insert into public.profile_zones (profile_id, zone_id)
  select v_uid, z::smallint from unnest(v_ids) z;
end;
$$;

-- -----------------------------------------------------------------------------
-- Cambia las modalidades activas (Roomie / Arrendador / ambas).
-- Reglas: al menos una; si activa una modalidad de búsqueda debe tener
-- presupuesto; si deja de ofrecer habitación, sus publicaciones activas se pausan.
-- -----------------------------------------------------------------------------
create or replace function public.set_my_modes(p_modes public.user_mode[])
returns void
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception using errcode = '42501', message = 'NOT_AUTHENTICATED';
  end if;
  if coalesce(cardinality(p_modes), 0) = 0 then
    raise exception using errcode = 'RM004', message = 'ONBOARDING_INCOMPLETE', detail = 'NO_ACTIVE_MODE';
  end if;

  if (p_modes && array['busco_habitacion', 'busco_roomie']::public.user_mode[])
     and exists (select 1 from public.profiles p
                  where p.id = v_uid and p.onboarding_completed and p.budget_max is null) then
    raise exception using errcode = 'RM004', message = 'ONBOARDING_INCOMPLETE', detail = 'BUDGET_REQUIRED';
  end if;

  insert into public.user_modes (user_id, mode, is_active)
  select v_uid, m, true from unnest(p_modes) m
  on conflict (user_id, mode) do update set is_active = true;

  update public.user_modes
     set is_active = false
   where user_id = v_uid and not (mode = any (p_modes)) and is_active;

  if not ('ofrezco_habitacion' = any (p_modes)) then
    update public.listings set status = 'paused'
     where owner_id = v_uid and status = 'active';
  end if;
end;
$$;

-- -----------------------------------------------------------------------------
-- Onboarding completo en una sola transacción.
-- El trigger guard_onboarding hace la validación final (correo verificado,
-- +18, modalidad activa, presupuesto si busca).
-- -----------------------------------------------------------------------------
create or replace function public.complete_onboarding(
  p_display_name    text,
  p_birth_date      date,
  p_adult_confirmed boolean,
  p_terms_accepted  boolean,
  p_modes           public.user_mode[],
  p_occupation      text default null,
  p_university      text default null,
  p_bio             text default null,
  p_budget_min      integer default null,
  p_budget_max      integer default null,
  p_zone_ids        integer[] default '{}',
  p_schedule        public.daily_schedule default 'flexible',
  p_cleanliness     smallint default 3,
  p_smoking         public.smoking_habit default 'no_fumo',
  p_has_pets        boolean default false,
  p_accepts_pets    boolean default true,
  p_guests          public.guests_frequency default 'ocasional',
  p_move_in_date    date default null
)
returns public.profiles
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_uid     uuid := auth.uid();
  v_profile public.profiles;
begin
  if v_uid is null then
    raise exception using errcode = '42501', message = 'NOT_AUTHENTICATED';
  end if;
  if not coalesce(p_adult_confirmed, false) then
    raise exception using errcode = 'RM004', message = 'ONBOARDING_INCOMPLETE', detail = 'ADULT_NOT_CONFIRMED';
  end if;
  if not coalesce(p_terms_accepted, false) then
    raise exception using errcode = 'RM004', message = 'ONBOARDING_INCOMPLETE', detail = 'TERMS_NOT_ACCEPTED';
  end if;

  -- Datos privados (+18). El trigger validate_profile_private rechaza menores (RM003).
  insert into public.profile_private (user_id, birth_date, adult_confirmed_at, terms_accepted_at)
  values (v_uid, p_birth_date, now(), now())
  on conflict (user_id) do update
    set birth_date = excluded.birth_date,
        adult_confirmed_at = excluded.adult_confirmed_at,
        terms_accepted_at = excluded.terms_accepted_at;

  -- Datos del perfil (sin marcar completo todavía: set_my_modes revisa presupuesto).
  update public.profiles set
    display_name = btrim(p_display_name),
    occupation   = nullif(btrim(p_occupation), ''),
    university   = nullif(btrim(p_university), ''),
    bio          = nullif(btrim(p_bio), ''),
    budget_min   = p_budget_min,
    budget_max   = p_budget_max,
    schedule     = p_schedule,
    cleanliness  = p_cleanliness,
    smoking      = p_smoking,
    has_pets     = p_has_pets,
    accepts_pets = p_accepts_pets,
    guests       = p_guests,
    move_in_date = p_move_in_date
  where id = v_uid;

  perform public.set_my_modes(p_modes);
  perform public.set_my_zones(p_zone_ids);

  update public.profiles set onboarding_completed = true
   where id = v_uid
  returning * into v_profile;

  return v_profile;
end;
$$;

revoke execute on function public.set_my_zones(integer[]) from public, anon;
revoke execute on function public.set_my_modes(public.user_mode[]) from public, anon;
revoke execute on function public.complete_onboarding(
  text, date, boolean, boolean, public.user_mode[], text, text, text, integer, integer,
  integer[], public.daily_schedule, smallint, public.smoking_habit, boolean, boolean,
  public.guests_frequency, date) from public, anon;

grant execute on function public.set_my_zones(integer[]) to authenticated;
grant execute on function public.set_my_modes(public.user_mode[]) to authenticated;
grant execute on function public.complete_onboarding(
  text, date, boolean, boolean, public.user_mode[], text, text, text, integer, integer,
  integer[], public.daily_schedule, smallint, public.smoking_habit, boolean, boolean,
  public.guests_frequency, date) to authenticated;

grant execute on function private.max_profile_zones() to authenticated;
