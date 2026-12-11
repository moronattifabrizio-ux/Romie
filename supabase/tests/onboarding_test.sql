-- =============================================================================
-- Pruebas de la Fase 2: complete_onboarding, set_my_modes, set_my_zones.
-- =============================================================================
\set ON_ERROR_STOP on
\set QUIET on

insert into auth.users (id, email, email_confirmed_at, raw_user_meta_data) values
  ('20000000-0000-0000-0000-000000000001', 'ok@test.mx',     now(), '{"display_name":"Lucía"}'),
  ('20000000-0000-0000-0000-000000000002', 'host@test.mx',   now(), '{}'),
  ('20000000-0000-0000-0000-000000000003', 'nomail@test.mx', null,  '{}');

set role authenticated;

-- ===== Usuario sin sesión no puede llamar la RPC =====
reset role; set role anon;
do $$ begin
  begin
    perform public.complete_onboarding('X', '2000-01-01', true, true, array['busco_roomie']::public.user_mode[]);
    raise exception 'FALLO: anon llamó complete_onboarding';
  exception when insufficient_privilege then null;
  end;
end $$;
reset role; set role authenticated;

set request.jwt.claim.sub = '20000000-0000-0000-0000-000000000001';

-- ===== Atomicidad: menor de edad no deja NADA guardado =====
do $$ begin
  begin
    perform public.complete_onboarding(
      p_display_name => 'Lucía', p_birth_date => (current_date - interval '17 years')::date,
      p_adult_confirmed => true, p_terms_accepted => true,
      p_modes => array['busco_habitacion']::public.user_mode[],
      p_budget_max => 7000, p_zone_ids => array[1, 3]);
    raise exception 'FALLO: aceptó a un menor';
  exception when sqlstate 'RM003' then null;
  end;
  assert not exists (select 1 from public.profile_private), 'no debe quedar profile_private';
  assert not exists (select 1 from public.user_modes), 'no deben quedar modalidades';
  assert not exists (select 1 from public.profile_zones where profile_id = auth.uid()), 'no deben quedar zonas';
end $$;

-- ===== Buscador sin presupuesto → BUDGET_REQUIRED, sin efectos =====
do $$ begin
  begin
    perform public.complete_onboarding(
      p_display_name => 'Lucía', p_birth_date => '2002-03-04', p_adult_confirmed => true,
      p_terms_accepted => true, p_modes => array['busco_roomie']::public.user_mode[]);
    raise exception 'FALLO: buscador sin presupuesto';
  exception when sqlstate 'RM004' then
    declare d text; begin
      get stacked diagnostics d = pg_exception_detail;
      assert d = 'BUDGET_REQUIRED', 'detail esperado BUDGET_REQUIRED, llegó ' || d;
    end;
  end;
  assert not exists (select 1 from public.user_modes), 'rollback de modalidades';
end $$;

-- ===== Términos, +18 y demasiadas zonas =====
do $$ begin
  begin
    perform public.complete_onboarding('Lucía', '2002-03-04', true, false, array['busco_roomie']::public.user_mode[], p_budget_max => 5000);
    raise exception 'FALLO: sin aceptar términos';
  exception when sqlstate 'RM004' then null;
  end;
  begin
    perform public.complete_onboarding('Lucía', '2002-03-04', false, true, array['busco_roomie']::public.user_mode[], p_budget_max => 5000);
    raise exception 'FALLO: sin confirmar +18';
  exception when sqlstate 'RM004' then null;
  end;
  begin
    perform public.complete_onboarding('Lucía', '2002-03-04', true, true, array['busco_roomie']::public.user_mode[],
      p_budget_max => 5000, p_zone_ids => array[1, 2, 3, 4, 5, 6]);
    raise exception 'FALLO: más de 5 zonas';
  exception when sqlstate '22023' then null;
  end;
end $$;

-- ===== Onboarding exitoso (multi-modalidad) =====
do $$
declare p public.profiles;
begin
  p := public.complete_onboarding(
    p_display_name => '  Lucía  ', p_birth_date => '2002-03-04', p_adult_confirmed => true,
    p_terms_accepted => true,
    p_modes => array['busco_habitacion', 'busco_roomie']::public.user_mode[],
    p_occupation => 'Estudiante', p_university => 'UNAM', p_bio => '',
    p_budget_min => 4000, p_budget_max => 7000, p_zone_ids => array[13, 14, 14],
    p_schedule => 'nocturno', p_cleanliness => 5::smallint, p_smoking => 'no_fumo',
    p_has_pets => false, p_accepts_pets => true, p_guests => 'nunca');
  assert p.onboarding_completed, 'perfil completo';
  assert p.display_name = 'Lucía', 'nombre recortado';
  assert p.bio is null, 'bio vacía se guarda como null';
  assert p.schedule = 'nocturno' and p.cleanliness = 5, 'hábitos guardados';
  assert (select count(*) from public.user_modes where is_active) = 2, 'dos modalidades';
  assert (select count(*) from public.profile_zones where profile_id = auth.uid()) = 2, 'zonas sin duplicados';
  assert (select adult_confirmed_at is not null and terms_accepted_at is not null from public.profile_private),
    'confirmaciones con fecha';
end $$;

-- ===== set_my_modes =====
do $$ begin
  begin
    perform public.set_my_modes(array[]::public.user_mode[]);
    raise exception 'FALLO: sin modalidades';
  exception when sqlstate 'RM004' then null;
  end;
  perform public.set_my_modes(array['busco_roomie']::public.user_mode[]);
  assert (select array_agg(mode) from public.user_modes where user_id = auth.uid() and is_active)
         = array['busco_roomie']::public.user_mode[], 'solo busco_roomie activa';
  assert (select count(*) from public.user_modes where user_id = auth.uid()) = 2,
    'la modalidad desactivada se conserva inactiva';
end $$;

-- ===== Anfitrión: sin presupuesto, publica y luego deja de ofrecer =====
set request.jwt.claim.sub = '20000000-0000-0000-0000-000000000002';
select (public.complete_onboarding(
  p_display_name => 'Don Memo', p_birth_date => '1980-06-01', p_adult_confirmed => true,
  p_terms_accepted => true, p_modes => array['ofrezco_habitacion']::public.user_mode[])).onboarding_completed \gset
insert into public.listings (owner_id, title, monthly_rent, zone_id, status)
values ('20000000-0000-0000-0000-000000000002', 'Cuarto amplio en Narvarte', 6000, 9, 'active');
do $$ begin
  begin
    perform public.set_my_modes(array['busco_roomie']::public.user_mode[]);
    raise exception 'FALLO: activó búsqueda sin presupuesto';
  exception when sqlstate 'RM004' then null;
  end;
  update public.profiles set budget_max = 6000 where id = auth.uid();
  perform public.set_my_modes(array['busco_roomie']::public.user_mode[]);
  assert (select status from public.listings) = 'paused', 'sus publicaciones se pausan al dejar de ofrecer';
end $$;

-- ===== Correo sin verificar: nada se guarda =====
set request.jwt.claim.sub = '20000000-0000-0000-0000-000000000003';
do $$ begin
  begin
    perform public.complete_onboarding('Sin Correo', '2000-01-01', true, true, array['busco_roomie']::public.user_mode[], p_budget_max => 5000);
    raise exception 'FALLO: onboarding sin correo verificado';
  exception when sqlstate 'RM004' then null;
  end;
  assert not exists (select 1 from public.profile_private), 'rollback total sin correo verificado';
end $$;

reset role;
\echo '✅ Pruebas de onboarding (Fase 2) pasaron.'
