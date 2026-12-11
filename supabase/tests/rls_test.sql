-- =============================================================================
-- Pruebas de reglas de negocio y RLS de Romie (SQL plano, sin pgTAP).
-- Cada bloque lanza EXCEPTION si una regla no se cumple; psql se detiene con
-- ON_ERROR_STOP. Ejecuta con:  ./supabase/tests/run_local.sh
-- =============================================================================
\set ON_ERROR_STOP on
\set QUIET on

-- ---------------------------------------------------------------------------
-- Datos de prueba (como superusuario: triggers sí aplican, RLS no)
-- ---------------------------------------------------------------------------
\set A '''00000000-0000-0000-0000-00000000000a'''
\set B '''00000000-0000-0000-0000-00000000000b'''
\set C '''00000000-0000-0000-0000-00000000000c'''
\set D '''00000000-0000-0000-0000-00000000000d'''
\set E '''00000000-0000-0000-0000-00000000000e'''

insert into auth.users (id, email, email_confirmed_at, raw_user_meta_data) values
  (:A, 'a@test.mx', now(), '{"display_name":"Ana"}'),
  (:B, 'b@test.mx', now(), '{"display_name":"Beto"}'),
  (:C, 'c@test.mx', now(), '{"display_name":"Caro Plus"}'),
  (:D, 'd@test.mx', now(), '{"display_name":"Diego Anfitrión"}'),
  (:E, 'e@test.mx', null,  '{"display_name":"E"}');            -- correo SIN verificar

insert into auth.users (id, email, email_confirmed_at)
select ('00000000-0000-0000-0000-0000000001' || lpad(g::text, 2, '0'))::uuid, 'f' || g || '@test.mx', now()
  from generate_series(1, 11) g;

do $$ begin
  assert (select count(*) from public.profiles) = 16, 'handle_new_user debe crear un perfil por usuario';
  assert (select count(*) from public.subscriptions where tier = 'free') = 16, 'todos inician en plan free';
  assert (select display_name from public.profiles where id = '00000000-0000-0000-0000-00000000000e') = 'Nuevo Romie',
    'nombre demasiado corto debe usar valor por defecto';
end $$;

-- Menor de edad: rechazado
do $$ begin
  begin
    insert into public.profile_private (user_id, birth_date, adult_confirmed_at)
    values ('00000000-0000-0000-0000-00000000000e', current_date - interval '17 years', now());
    raise exception 'FALLO: se aceptó a un menor de edad';
  exception when sqlstate 'RM003' then null;
  end;
end $$;

-- Onboarding completo para A, B, C, D y relleno
insert into public.profile_private (user_id, birth_date, adult_confirmed_at, terms_accepted_at)
select id, date '2003-05-10', now(), now() from public.profiles
 where id <> '00000000-0000-0000-0000-00000000000e';
insert into public.profile_private (user_id, birth_date, adult_confirmed_at, terms_accepted_at)
values (:E, date '2001-01-01', now(), now());

insert into public.user_modes (user_id, mode)
select id, 'busco_roomie' from public.profiles;
insert into public.user_modes (user_id, mode) values (:D, 'ofrezco_habitacion');

update public.profiles set budget_min = 4000, budget_max = 8000, onboarding_completed = true
 where id <> '00000000-0000-0000-0000-00000000000e';

-- Correo sin verificar: no puede completar onboarding
do $$ begin
  begin
    update public.profiles set budget_max = 6000, onboarding_completed = true
     where id = '00000000-0000-0000-0000-00000000000e';
    raise exception 'FALLO: onboarding completado sin correo verificado';
  exception when sqlstate 'RM004' then null;
  end;
end $$;

-- Quien busca (busco_*) debe indicar presupuesto para completar onboarding
insert into auth.users (id, email, email_confirmed_at) values ('00000000-0000-0000-0000-000000000099', 'g@test.mx', now());
insert into public.profile_private (user_id, birth_date, adult_confirmed_at) values ('00000000-0000-0000-0000-000000000099', '2000-01-01', now());
insert into public.user_modes (user_id, mode) values ('00000000-0000-0000-0000-000000000099', 'busco_habitacion');
do $$ begin
  begin
    update public.profiles set onboarding_completed = true where id = '00000000-0000-0000-0000-000000000099';
    raise exception 'FALLO: se aceptó un buscador sin presupuesto';
  exception when sqlstate 'RM004' then null;
  end;
end $$;

-- C tiene plan Plus
update public.subscriptions set tier = 'plus', provider = 'manual' where user_id = :C;

-- D publica una habitación con domicilio privado
insert into public.listings (id, owner_id, title, monthly_rent, zone_id, status)
values ('11111111-1111-1111-1111-111111111111', :D, 'Cuarto luminoso en Roma Norte', 7500, 1, 'active');
insert into public.listing_private_locations (listing_id, street_address, postal_code)
values ('11111111-1111-1111-1111-111111111111', 'Calle Falsa 123, int. 4', '06700');

-- ---------------------------------------------------------------------------
-- Desde aquí: como usuario autenticado (RLS activo)
-- ---------------------------------------------------------------------------
set role authenticated;

-- ===== Privacidad: datos privados y domicilio exacto =====
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';
do $$ begin
  assert (select count(*) from public.profile_private) = 1, 'A solo ve su propio profile_private';
  assert (select count(*) from public.listing_private_locations) = 0, 'A NO ve domicilios exactos ajenos';
  assert (select count(*) from public.listings) = 1, 'A ve la publicación activa';
  assert not exists (select 1 from public.profiles where id = '00000000-0000-0000-0000-00000000000e'),
    'perfiles sin onboarding no son visibles';
end $$;

set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000d';
do $$ begin
  assert (select count(*) from public.listing_private_locations) = 1, 'el dueño sí ve su domicilio';
end $$;

-- ===== Columnas protegidas =====
do $$ begin
  begin
    update public.listings set is_featured = true;
    raise exception 'FALLO: el cliente pudo destacar su publicación';
  exception when insufficient_privilege then null;
  end;
  begin
    update public.subscriptions set tier = 'business';
    raise exception 'FALLO: el cliente pudo cambiar su plan';
  exception when insufficient_privilege then null;
  end;
end $$;

-- ===== Publicar exige modalidad ofrezco_habitacion =====
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';
do $$ begin
  begin
    insert into public.listings (owner_id, title, monthly_rent, zone_id)
    values ('00000000-0000-0000-0000-00000000000a', 'Cuarto que no debería existir', 5000, 2);
    raise exception 'FALLO: publicó sin modalidad ofrezco_habitacion';
  exception when insufficient_privilege then null;
  end;
end $$;

-- ===== Límite diario de "Me interesa" (free = 10) =====
do $$
declare i int;
begin
  for i in 1..10 loop
    insert into public.swipes_interests (actor_id, target_type, target_profile_id, action)
    values ('00000000-0000-0000-0000-00000000000a', 'profile',
            ('00000000-0000-0000-0000-0000000001' || lpad(i::text, 2, '0'))::uuid, 'like');
  end loop;
  -- "Pasar" no consume límite
  insert into public.swipes_interests (actor_id, target_type, target_profile_id, action)
  values ('00000000-0000-0000-0000-00000000000a', 'profile', '00000000-0000-0000-0000-000000000111', 'pass');
  begin
    insert into public.swipes_interests (actor_id, target_type, target_profile_id, action)
    values ('00000000-0000-0000-0000-00000000000a', 'profile', '00000000-0000-0000-0000-00000000000b', 'like');
    raise exception 'FALLO: superó el límite diario de likes';
  exception when sqlstate 'RM001' then null;
  end;
end $$;

-- C (Plus) no tiene límite
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000c';
do $$
declare i int;
begin
  for i in 1..11 loop
    insert into public.swipes_interests (actor_id, target_type, target_profile_id, action)
    values ('00000000-0000-0000-0000-00000000000c', 'profile',
            ('00000000-0000-0000-0000-0000000001' || lpad(i::text, 2, '0'))::uuid, 'like');
  end loop;
end $$;

-- ===== Match mutuo perfil ↔ perfil (B free ↔ C plus) =====
insert into public.swipes_interests (actor_id, target_type, target_profile_id, action)
values ('00000000-0000-0000-0000-00000000000c', 'profile', '00000000-0000-0000-0000-00000000000b', 'like');
do $$ begin
  assert (select count(*) from public.matches) = 0, 'sin reciprocidad no hay match';
end $$;

set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000b';
do $$ begin
  assert (select count(*) from public.swipes_interests) = 0, 'B no ve likes recibidos en su perfil';
end $$;
insert into public.swipes_interests (actor_id, target_type, target_profile_id, action)
values ('00000000-0000-0000-0000-00000000000b', 'profile', '00000000-0000-0000-0000-00000000000c', 'like');
do $$ begin
  assert (select count(*) from public.matches) = 1, 'like recíproco crea match (y el free lo ve)';
end $$;

-- ===== Gate Premium de mensajes =====
-- B (free) no puede escribir
do $$ begin
  begin
    insert into public.messages (match_id, sender_id, body)
    select id, '00000000-0000-0000-0000-00000000000b', 'Hola!' from public.matches;
    raise exception 'FALLO: usuario free envió un mensaje';
  exception when insufficient_privilege then null;
  end;
end $$;

-- C (plus) sí puede
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000c';
insert into public.messages (match_id, sender_id, body)
select id, '00000000-0000-0000-0000-00000000000c', '¡Hola Beto! ¿Sigues buscando en la Roma?' from public.matches;
do $$ begin
  assert (select count(*) from public.messages) = 1, 'premium lee sus mensajes';
  assert (select last_message_at from public.matches) is not null, 'trigger actualiza last_message_at';
end $$;

-- B (free) ve el match pero NO el contenido
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000b';
do $$ begin
  assert (select count(*) from public.matches) = 1, 'free sigue viendo su match';
  assert (select count(*) from public.messages) = 0, 'free no lee mensajes (Paywall)';
end $$;

-- Un tercero no ve ni el match ni los mensajes
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';
do $$ begin
  assert (select count(*) from public.matches) = 0, 'tercero no ve matches ajenos';
  assert (select count(*) from public.messages) = 0, 'tercero no ve mensajes ajenos';
end $$;

-- ===== Match por publicación: C ♥ listing de D, D ♥ perfil de C =====
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000c';
insert into public.swipes_interests (actor_id, target_type, target_listing_id, action)
values ('00000000-0000-0000-0000-00000000000c', 'listing', '11111111-1111-1111-1111-111111111111', 'like');

set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000d';
do $$ begin
  assert (select count(*) from public.swipes_interests) = 1, 'el anfitrión ve quién se interesó en su publicación';
  begin
    insert into public.swipes_interests (actor_id, target_type, target_listing_id, action)
    values ('00000000-0000-0000-0000-00000000000d', 'listing', '11111111-1111-1111-1111-111111111111', 'like');
    raise exception 'FALLO: like a la propia publicación';
  exception when sqlstate 'RM006' then null;
  end;
end $$;
insert into public.swipes_interests (actor_id, target_type, target_profile_id, action)
values ('00000000-0000-0000-0000-00000000000d', 'profile', '00000000-0000-0000-0000-00000000000c', 'like');
do $$ begin
  assert (select listing_id from public.matches) = '11111111-1111-1111-1111-111111111111',
    'match con contexto de publicación';
end $$;

-- ===== Bloqueo: oculta perfil, publicaciones, match y mensajes =====
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000b';
insert into public.blocks (blocker_id, blocked_id)
values ('00000000-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-00000000000c');
do $$ begin
  assert not exists (select 1 from public.profiles where id = '00000000-0000-0000-0000-00000000000c'),
    'quien bloquea deja de ver al bloqueado';
  assert (select count(*) from public.matches) = 0, 'match oculto tras bloqueo';
end $$;

set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000c';
do $$ begin
  assert not exists (select 1 from public.profiles where id = '00000000-0000-0000-0000-00000000000b'),
    'el bloqueado tampoco ve a quien lo bloqueó';
  assert (select count(*) from public.blocks) = 0, 'el bloqueado no sabe que lo bloquearon';
  assert (select count(*) from public.messages) = 0, 'mensajes ocultos tras bloqueo';
  begin
    insert into public.messages (match_id, sender_id, body)
    select m.id, '00000000-0000-0000-0000-00000000000c', 'insisto'
      from public.matches m where '00000000-0000-0000-0000-00000000000b' in (m.user_a, m.user_b);
    if found then raise exception 'FALLO: mensaje enviado a quien me bloqueó'; end if;
  exception when insufficient_privilege then null;
  end;
end $$;

-- ===== Reportes =====
insert into public.reports (reporter_id, target_type, target_listing_id, reason, details)
values ('00000000-0000-0000-0000-00000000000c', 'listing', '11111111-1111-1111-1111-111111111111',
        'direccion_expuesta', 'La descripción incluye el número exterior');
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000d';
do $$ begin
  assert (select count(*) from public.reports) = 0, 'el reportado no ve reportes ajenos';
end $$;

-- ===== Funciones privadas no accesibles por anon =====
reset role;
set role anon;
do $$ begin
  assert (select count(*) from public.zones) >= 20, 'anon lee el catálogo de zonas';
  begin
    perform 1 from public.profiles limit 1;
    raise exception 'FALLO: anon pudo leer perfiles';
  exception when insufficient_privilege then null;
  end;
end $$;
reset role;

\echo '✅ Todas las pruebas de RLS y reglas de negocio pasaron.'
