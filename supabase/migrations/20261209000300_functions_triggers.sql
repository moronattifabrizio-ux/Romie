-- =============================================================================
-- Romie · Migración 003 · Funciones auxiliares y triggers de integridad
-- =============================================================================
-- Códigos de error propios (SQLSTATE) que la app traduce a mensajes de UX
-- (lib/core/errors/romie_failure.dart):
--   RM001 DAILY_LIKE_LIMIT_REACHED  · plan free superó su límite diario
--   RM002 PREMIUM_REQUIRED          · acción reservada a planes de pago
--   RM003 UNDERAGE                  · menor de 18 años
--   RM004 ONBOARDING_INCOMPLETE     · detail: EMAIL_NOT_VERIFIED | ADULT_NOT_CONFIRMED |
--                                     NO_ACTIVE_MODE | BUDGET_REQUIRED | PROFILE
--   RM005 LISTING_LIMIT_REACHED     · máximo de publicaciones activas del plan
--   RM006 INVALID_TARGET            · p. ej. dar "Me interesa" a tu propia publicación
--
-- Todas las funciones viven en el esquema `private`. Las SECURITY DEFINER fijan search_path = '' y califican
-- cada objeto con su esquema (recomendación de Supabase contra secuestro de
-- search_path).
-- =============================================================================

-- Esquema privado: NO expuesto por la API de Supabase (PostgREST solo expone
-- `public`), así que estas funciones no pueden invocarse como RPC y no filtran
-- información (p. ej. quién bloqueó a quién o el plan de otra persona).
create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to authenticated, service_role;

-- updated_at genérico --------------------------------------------------------
create or replace function private.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

create trigger profiles_updated_at before update on public.profiles
  for each row execute function private.set_updated_at();
create trigger profile_private_updated_at before update on public.profile_private
  for each row execute function private.set_updated_at();
create trigger listings_updated_at before update on public.listings
  for each row execute function private.set_updated_at();
create trigger listing_private_locations_updated_at before update on public.listing_private_locations
  for each row execute function private.set_updated_at();
create trigger subscriptions_updated_at before update on public.subscriptions
  for each row execute function private.set_updated_at();

-- =============================================================================
-- Helpers de autorización (usados por las políticas RLS)
-- =============================================================================

-- Plan vigente de un usuario (cae a 'free' si no hay suscripción activa).
create or replace function private.current_tier(p_user uuid)
returns public.subscription_tier
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select s.tier
       from public.subscriptions s
      where s.user_id = p_user
        and s.status in ('active', 'trialing')
        and (s.current_period_end is null or s.current_period_end > now())),
    'free'::public.subscription_tier
  );
$$;

-- ¿El plan del usuario permite mensajería? (gate Premium del chat)
create or replace function private.has_messaging(p_user uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select pl.can_message
    from public.plan_limits pl
   where pl.tier = private.current_tier(p_user);
$$;

-- ¿Existe un bloqueo en cualquier dirección entre dos usuarios?
create or replace function private.is_blocked_between(p_a uuid, p_b uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.blocks b
     where (b.blocker_id = p_a and b.blocked_id = p_b)
        or (b.blocker_id = p_b and b.blocked_id = p_a)
  );
$$;

-- ¿Puede el usuario autenticado ver este perfil?
create or replace function private.can_view_profile(p_target uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select p_target = auth.uid()
      or exists (
           select 1 from public.profiles p
            where p.id = p_target
              and p.is_visible
              and p.onboarding_completed
              and not private.is_blocked_between(auth.uid(), p_target)
         );
$$;

-- ¿Puede el usuario autenticado ver esta publicación?
create or replace function private.can_view_listing(p_listing uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
      from public.listings l
      join public.profiles o on o.id = l.owner_id
     where l.id = p_listing
       and (
             l.owner_id = auth.uid()
          or (l.status = 'active'
              and o.onboarding_completed
              and not private.is_blocked_between(auth.uid(), l.owner_id))
       )
  );
$$;

-- ¿Es el usuario autenticado participante (no bloqueado) de este match?
create or replace function private.is_match_participant(p_match uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.matches m
     where m.id = p_match
       and auth.uid() in (m.user_a, m.user_b)
       and not private.is_blocked_between(m.user_a, m.user_b)
  );
$$;

-- =============================================================================
-- Alta de usuario: crea perfil mínimo + suscripción free
-- =============================================================================
create or replace function private.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_name text := left(btrim(coalesce(new.raw_user_meta_data ->> 'display_name', '')), 40);
begin
  if char_length(v_name) < 2 then
    v_name := 'Nuevo Romie';
  end if;

  insert into public.profiles (id, display_name) values (new.id, v_name);
  insert into public.subscriptions (user_id, tier, status) values (new.id, 'free', 'active');
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function private.handle_new_user();

-- =============================================================================
-- Mayoría de edad (+18) obligatoria
-- =============================================================================
create or replace function private.validate_profile_private()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.birth_date > (current_date - interval '18 years')::date then
    raise exception using errcode = 'RM003', message = 'UNDERAGE',
      hint = 'Romie es solo para personas mayores de 18 años.';
  end if;
  if new.birth_date < date '1900-01-01' then
    raise exception using errcode = '22007', message = 'INVALID_BIRTH_DATE';
  end if;
  return new;
end;
$$;

create trigger profile_private_validate
  before insert or update on public.profile_private
  for each row execute function private.validate_profile_private();

-- =============================================================================
-- Guardián del onboarding: no se puede marcar completo sin correo verificado,
-- +18 confirmado, al menos una modalidad activa y presupuesto si busca.
-- =============================================================================
create or replace function private.guard_onboarding()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.onboarding_completed and (tg_op = 'INSERT' or not old.onboarding_completed) then
    if not exists (select 1 from auth.users u
                    where u.id = new.id and u.email_confirmed_at is not null) then
      raise exception using errcode = 'RM004', message = 'ONBOARDING_INCOMPLETE', detail = 'EMAIL_NOT_VERIFIED';
    end if;

    if not exists (select 1 from public.profile_private pp
                    where pp.user_id = new.id
                      and pp.adult_confirmed_at is not null
                      and pp.birth_date <= (current_date - interval '18 years')::date) then
      raise exception using errcode = 'RM004', message = 'ONBOARDING_INCOMPLETE', detail = 'ADULT_NOT_CONFIRMED';
    end if;

    if not exists (select 1 from public.user_modes um
                    where um.user_id = new.id and um.is_active) then
      raise exception using errcode = 'RM004', message = 'ONBOARDING_INCOMPLETE', detail = 'NO_ACTIVE_MODE';
    end if;

    if new.budget_max is null and exists (
         select 1 from public.user_modes um
          where um.user_id = new.id and um.is_active
            and um.mode in ('busco_habitacion', 'busco_roomie')) then
      raise exception using errcode = 'RM004', message = 'ONBOARDING_INCOMPLETE', detail = 'BUDGET_REQUIRED';
    end if;
  end if;
  return new;
end;
$$;

create trigger profiles_guard_onboarding
  before insert or update of onboarding_completed on public.profiles
  for each row execute function private.guard_onboarding();

-- =============================================================================
-- Reglas de "Me interesa": onboarding completo, objetivo válido y límite
-- diario según plan (día natural en horario de Ciudad de México).
-- =============================================================================
create or replace function private.enforce_interest_rules()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_limit      integer;
  v_used       integer;
  v_day_start  timestamptz := date_trunc('day', now() at time zone 'America/Mexico_City')
                              at time zone 'America/Mexico_City';
begin
  if not exists (select 1 from public.profiles p
                  where p.id = new.actor_id and p.onboarding_completed) then
    raise exception using errcode = 'RM004', message = 'ONBOARDING_INCOMPLETE', detail = 'PROFILE';
  end if;

  if new.target_type = 'listing' and exists (
       select 1 from public.listings l
        where l.id = new.target_listing_id and l.owner_id = new.actor_id) then
    raise exception using errcode = 'RM006', message = 'INVALID_TARGET', detail = 'OWN_LISTING';
  end if;

  if new.action = 'like' then
    select pl.daily_like_limit into v_limit
      from public.plan_limits pl
     where pl.tier = private.current_tier(new.actor_id);

    if v_limit is not null then
      -- Serializa los likes de un mismo usuario para que el conteo sea exacto.
      perform pg_advisory_xact_lock(hashtextextended('romie_like:' || new.actor_id::text, 0));

      select count(*) into v_used
        from public.swipes_interests s
       where s.actor_id = new.actor_id
         and s.action = 'like'
         and s.created_at >= v_day_start;

      if v_used >= v_limit then
        raise exception using errcode = 'RM001', message = 'DAILY_LIKE_LIMIT_REACHED',
          detail = format('limit=%s', v_limit);
      end if;
    end if;
  end if;

  return new;
end;
$$;

create trigger swipes_enforce_rules
  before insert on public.swipes_interests
  for each row execute function private.enforce_interest_rules();

-- =============================================================================
-- Match mutuo. Casos:
--   A ♥ perfil B  y  B ♥ perfil A                     → match(A,B)
--   A ♥ publicación L (de O) y O ♥ perfil A           → match(A,O, listing=L)
-- Se ejecuta como definer porque necesita leer likes de la otra persona,
-- que RLS le oculta al usuario.
-- =============================================================================
create or replace function private.create_match_on_like()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_other   uuid;
  v_listing uuid;
  v_hit     boolean := false;
begin
  if new.action <> 'like' then
    return new;
  end if;

  if new.target_type = 'profile' then
    v_other := new.target_profile_id;

    -- ¿La otra persona ya dio "Me interesa" a alguna publicación mía?
    select s.target_listing_id into v_listing
      from public.swipes_interests s
      join public.listings l on l.id = s.target_listing_id
     where s.actor_id = v_other
       and s.target_type = 'listing'
       and s.action = 'like'
       and l.owner_id = new.actor_id
     order by s.created_at desc
     limit 1;
    v_hit := found;

    if not v_hit then
      v_hit := exists (
        select 1 from public.swipes_interests s
         where s.actor_id = v_other
           and s.target_type = 'profile'
           and s.target_profile_id = new.actor_id
           and s.action = 'like');
    end if;
  else
    select l.owner_id into v_other from public.listings l where l.id = new.target_listing_id;
    v_listing := new.target_listing_id;
    v_hit := exists (
      select 1 from public.swipes_interests s
       where s.actor_id = v_other
         and s.target_type = 'profile'
         and s.target_profile_id = new.actor_id
         and s.action = 'like');
  end if;

  if v_hit and not private.is_blocked_between(new.actor_id, v_other) then
    insert into public.matches (user_a, user_b, listing_id)
    values (least(new.actor_id, v_other), greatest(new.actor_id, v_other), v_listing)
    on conflict (user_a, user_b) do nothing;
  end if;

  return new;
end;
$$;

create trigger swipes_create_match
  after insert on public.swipes_interests
  for each row execute function private.create_match_on_like();

-- =============================================================================
-- Publicaciones: activar exige onboarding completo y respeta el límite del plan.
-- =============================================================================
create or replace function private.enforce_listing_rules()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_max    smallint;
  v_active integer;
begin
  if new.status = 'active' and (tg_op = 'INSERT' or old.status <> 'active') then
    if not exists (select 1 from public.profiles p
                    where p.id = new.owner_id and p.onboarding_completed) then
      raise exception using errcode = 'RM004', message = 'ONBOARDING_INCOMPLETE', detail = 'PROFILE';
    end if;

    select pl.max_active_listings into v_max
      from public.plan_limits pl
     where pl.tier = private.current_tier(new.owner_id);

    select count(*) into v_active
      from public.listings l
     where l.owner_id = new.owner_id
       and l.status = 'active'
       and l.id <> new.id;

    if v_active >= v_max then
      raise exception using errcode = 'RM005', message = 'LISTING_LIMIT_REACHED',
        detail = format('max=%s', v_max);
    end if;
  end if;
  return new;
end;
$$;

create trigger listings_enforce_rules
  before insert or update of status on public.listings
  for each row execute function private.enforce_listing_rules();

-- =============================================================================
-- Mensajes: actualiza last_message_at del match (orden del inbox).
-- =============================================================================
create or replace function private.touch_match_on_message()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.matches set last_message_at = new.created_at where id = new.match_id;
  return new;
end;
$$;

create trigger messages_touch_match
  after insert on public.messages
  for each row execute function private.touch_match_on_message();

-- Las políticas RLS se evalúan con el rol del usuario: necesita EXECUTE.
revoke execute on all functions in schema private from public;
grant execute on all functions in schema private to authenticated, service_role;
