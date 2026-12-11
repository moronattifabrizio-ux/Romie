-- =============================================================================
-- Romie · Datos semilla de DESARROLLO (supabase db reset los carga en local).
-- NO ejecutar en producción. Contraseña de todas las cuentas: Romie1234!
--
-- Cuentas para probar la app:
--   demo@romie.app   → plan free  (busca habitación y roomie)
--   plus@romie.app   → plan plus  (puede chatear)
--   anfitrion@romie.app → plan owner (ofrece habitaciones)
-- =============================================================================

-- Usuarios de Auth (columnas mínimas compatibles con GoTrue local) -----------
insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change
)
select '00000000-0000-0000-0000-000000000000', u.id::uuid, 'authenticated', 'authenticated', u.email,
       extensions.crypt('Romie1234!', extensions.gen_salt('bf')), now(),
       '{"provider":"email","providers":["email"]}', jsonb_build_object('display_name', u.name),
       now(), now(), '', '', '', ''
  from (values
    ('a0000000-0000-4000-8000-000000000001', 'demo@romie.app',       'Sofía Demo'),
    ('a0000000-0000-4000-8000-000000000002', 'plus@romie.app',       'Mateo Plus'),
    ('a0000000-0000-4000-8000-000000000003', 'anfitrion@romie.app',  'Laura Anfitriona'),
    ('a0000000-0000-4000-8000-000000000004', 'valeria@romie.app',    'Valeria'),
    ('a0000000-0000-4000-8000-000000000005', 'diego@romie.app',      'Diego'),
    ('a0000000-0000-4000-8000-000000000006', 'fernanda@romie.app',   'Fernanda'),
    ('a0000000-0000-4000-8000-000000000007', 'emiliano@romie.app',   'Emiliano'),
    ('a0000000-0000-4000-8000-000000000008', 'regina@romie.app',     'Regina'),
    ('a0000000-0000-4000-8000-000000000009', 'santiago@romie.app',   'Santiago'),
    ('a0000000-0000-4000-8000-000000000010', 'ximena@romie.app',     'Ximena'),
    ('a0000000-0000-4000-8000-000000000011', 'andres@romie.app',     'Andrés'),
    ('a0000000-0000-4000-8000-000000000012', 'camila@romie.app',     'Camila'),
    ('a0000000-0000-4000-8000-000000000013', 'rodrigo@romie.app',    'Rodrigo Casero'),
    ('a0000000-0000-4000-8000-000000000014', 'patricia@romie.app',   'Patricia Casera')
  ) as u(id, email, name);
-- (el trigger on_auth_user_created ya creó profiles + subscriptions free)

-- Perfiles: hábitos y presupuesto --------------------------------------------
update public.profiles p set
  bio = v.bio, occupation = v.occupation, university = v.university,
  budget_min = nullif(v.bmin, 0), budget_max = nullif(v.bmax, 0), schedule = v.sched::public.daily_schedule,
  cleanliness = v.clean, smoking = v.smoke::public.smoking_habit, has_pets = v.pets,
  accepts_pets = v.acc_pets, guests = v.guests::public.guests_frequency,
  move_in_date = current_date + v.move_in, onboarding_completed = false
from (values
  ('a0000000-0000-4000-8000-000000000001', 'Estudio Diseño en la Ibero, busco cuarto tranquilo cerca de Metrobús.', 'Estudiante', 'Universidad Iberoamericana', 5000, 8000,  'diurno',     4, 'no_fumo',     false, true,  'ocasional', 30),
  ('a0000000-0000-4000-8000-000000000002', 'Ingeniería en el ITAM. Me gusta cocinar y el orden.',                 'Estudiante', 'ITAM',                       6000, 10000, 'madrugador', 5, 'no_fumo',     false, true,  'nunca',     15),
  ('a0000000-0000-4000-8000-000000000003', 'Rento cuartos en mi depa, ambiente respetuoso y seguro.',             'Arquitecta', null,                         0,    0,     'diurno',     5, 'no_fumo',     true,  true,  'ocasional', 0),
  ('a0000000-0000-4000-8000-000000000004', 'Medicina en la UNAM, horarios de guardia. Súper limpia.',              'Estudiante', 'UNAM',                       3500, 6000,  'nocturno',   5, 'no_fumo',     false, false, 'nunca',     20),
  ('a0000000-0000-4000-8000-000000000005', 'Comunicación en la UAM. Tengo un gato muy tranquilo 🐱.',              'Estudiante', 'UAM Xochimilco',             4000, 7000,  'nocturno',   3, 'fumo_afuera', true,  true,  'frecuente', 45),
  ('a0000000-0000-4000-8000-000000000006', 'Derecho en la UNAM, busco roomie para rentar juntos en Coyoacán.',     'Estudiante', 'UNAM',                       3000, 5500,  'diurno',     4, 'no_fumo',     false, true,  'ocasional', 60),
  ('a0000000-0000-4000-8000-000000000007', 'Trabajo remoto en tech y estudio maestría. Me gusta el gym.',          'Desarrollador', 'Tec de Monterrey CCM',    7000, 12000, 'madrugador', 4, 'no_fumo',     false, true,  'ocasional', 10),
  ('a0000000-0000-4000-8000-000000000008', 'Actuación en el CUT. Vida social activa pero respetuosa.',             'Estudiante', 'UNAM',                       4500, 7500,  'nocturno',   2, 'fumo',        false, true,  'frecuente', 25),
  ('a0000000-0000-4000-8000-000000000009', 'Economía en el CIDE, busco depa compartido en Narvarte o Del Valle.',  'Estudiante', 'CIDE',                       5000, 8500,  'diurno',     4, 'no_fumo',     false, false, 'nunca',     35),
  ('a0000000-0000-4000-8000-000000000010', 'Mercadotecnia en La Salle. Tengo un perrito pequeño.',                 'Estudiante', 'La Salle',                   6000, 9000,  'flexible',   3, 'no_fumo',     true,  true,  'ocasional', 40),
  ('a0000000-0000-4000-8000-000000000011', 'Ingeniería en el IPN, busco algo económico y bien comunicado.',        'Estudiante', 'IPN',                        2500, 4500,  'madrugador', 3, 'no_fumo',     false, true,  'ocasional', 14),
  ('a0000000-0000-4000-8000-000000000012', 'Psicología en la Anáhuac. Amo las plantas y el café.',                 'Estudiante', 'Anáhuac',                    7000, 11000, 'diurno',     4, 'no_fumo',     false, true,  'ocasional', 50),
  ('a0000000-0000-4000-8000-000000000013', 'Casa en Coyoacán a 10 min de CU. Cuartos para estudiantes.',           'Arrendador', null,                         0,    0,     'diurno',     4, 'no_fumo',     false, true,  'ocasional', 0),
  ('a0000000-0000-4000-8000-000000000014', 'Departamentos en Narvarte y Del Valle, trato directo.',                'Arrendadora', null,                        0,    0,     'flexible',   4, 'no_fumo',     false, false, 'nunca',     0)
) as v(id, bio, occupation, university, bmin, bmax, sched, clean, smoke, pets, acc_pets, guests, move_in)
where p.id = v.id::uuid;

-- Datos privados (+18) -------------------------------------------------------
insert into public.profile_private (user_id, birth_date, adult_confirmed_at, terms_accepted_at)
select id, date '2002-01-01' + (abs(hashtext(id::text)) % 2500), now(), now()
  from public.profiles
 where id::text like 'a0000000-%';

-- Modalidades (una cuenta puede tener varias) --------------------------------
insert into public.user_modes (user_id, mode) values
  ('a0000000-0000-4000-8000-000000000001', 'busco_habitacion'),
  ('a0000000-0000-4000-8000-000000000001', 'busco_roomie'),
  ('a0000000-0000-4000-8000-000000000002', 'busco_roomie'),
  ('a0000000-0000-4000-8000-000000000003', 'ofrezco_habitacion'),
  ('a0000000-0000-4000-8000-000000000004', 'busco_habitacion'),
  ('a0000000-0000-4000-8000-000000000005', 'busco_habitacion'),
  ('a0000000-0000-4000-8000-000000000005', 'busco_roomie'),
  ('a0000000-0000-4000-8000-000000000006', 'busco_roomie'),
  ('a0000000-0000-4000-8000-000000000007', 'busco_habitacion'),
  ('a0000000-0000-4000-8000-000000000008', 'busco_roomie'),
  ('a0000000-0000-4000-8000-000000000009', 'busco_roomie'),
  ('a0000000-0000-4000-8000-000000000009', 'busco_habitacion'),
  ('a0000000-0000-4000-8000-000000000010', 'busco_habitacion'),
  ('a0000000-0000-4000-8000-000000000011', 'busco_habitacion'),
  ('a0000000-0000-4000-8000-000000000012', 'busco_roomie'),
  ('a0000000-0000-4000-8000-000000000012', 'ofrezco_habitacion'),
  ('a0000000-0000-4000-8000-000000000013', 'ofrezco_habitacion'),
  ('a0000000-0000-4000-8000-000000000014', 'ofrezco_habitacion');

-- Zonas de interés -----------------------------------------------------------
insert into public.profile_zones (profile_id, zone_id) values
  ('a0000000-0000-4000-8000-000000000001', 1), ('a0000000-0000-4000-8000-000000000001', 3), ('a0000000-0000-4000-8000-000000000001', 17),
  ('a0000000-0000-4000-8000-000000000002', 19), ('a0000000-0000-4000-8000-000000000002', 12), ('a0000000-0000-4000-8000-000000000002', 8),
  ('a0000000-0000-4000-8000-000000000003', 1),
  ('a0000000-0000-4000-8000-000000000004', 14), ('a0000000-0000-4000-8000-000000000004', 15), ('a0000000-0000-4000-8000-000000000004', 13),
  ('a0000000-0000-4000-8000-000000000005', 13), ('a0000000-0000-4000-8000-000000000005', 21),
  ('a0000000-0000-4000-8000-000000000006', 13), ('a0000000-0000-4000-8000-000000000006', 14),
  ('a0000000-0000-4000-8000-000000000007', 3), ('a0000000-0000-4000-8000-000000000007', 16), ('a0000000-0000-4000-8000-000000000007', 10),
  ('a0000000-0000-4000-8000-000000000008', 1), ('a0000000-0000-4000-8000-000000000008', 2), ('a0000000-0000-4000-8000-000000000008', 7),
  ('a0000000-0000-4000-8000-000000000009', 9), ('a0000000-0000-4000-8000-000000000009', 8),
  ('a0000000-0000-4000-8000-000000000010', 8), ('a0000000-0000-4000-8000-000000000010', 10), ('a0000000-0000-4000-8000-000000000010', 12),
  ('a0000000-0000-4000-8000-000000000011', 22), ('a0000000-0000-4000-8000-000000000011', 6),
  ('a0000000-0000-4000-8000-000000000012', 20), ('a0000000-0000-4000-8000-000000000012', 16),
  ('a0000000-0000-4000-8000-000000000013', 13),
  ('a0000000-0000-4000-8000-000000000014', 9);

-- Completar onboarding (pasa por el trigger guardián) ------------------------
update public.profiles set onboarding_completed = true where id::text like 'a0000000-%';

-- Planes de pago -------------------------------------------------------------
update public.subscriptions set tier = 'plus',  provider = 'manual', current_period_end = now() + interval '30 days'
 where user_id = 'a0000000-0000-4000-8000-000000000002';
update public.subscriptions set tier = 'owner', provider = 'manual', current_period_end = now() + interval '30 days'
 where user_id in ('a0000000-0000-4000-8000-000000000003', 'a0000000-0000-4000-8000-000000000013',
                   'a0000000-0000-4000-8000-000000000014');

-- Publicaciones (ubicación pública = colonia; domicilio exacto aparte) -------
insert into public.listings (id, owner_id, title, description, monthly_rent, utilities_included, room_type,
                             furnished, private_bathroom, amenities, smoking_allowed, pets_allowed,
                             guests_allowed, house_rules, zone_id, approx_radius_m, available_from,
                             min_stay_months, current_roommates, status) values
  ('b0000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000003',
   'Cuarto amueblado con balcón en Roma Norte', 'Depa de 3 recámaras a 5 min de Álvaro Obregón. Conviven 2 estudiantes.',
   8500, true, 'privada', true, false, array['wifi','agua','luz','gas','lavadora','cocina_equipada'],
   false, true, true, 'Silencio después de las 23:00. Limpieza por turnos.', 1, 600, current_date + 7, 6, 2, 'active'),
  ('b0000000-0000-4000-8000-000000000002', 'a0000000-0000-4000-8000-000000000003',
   'Habitación con baño privado en Condesa', 'Edificio con elevador frente al Parque España.',
   11000, true, 'privada', true, true, array['wifi','agua','luz','gas','elevador','seguridad_24h','limpieza'],
   false, false, true, 'No fiestas. Visitas hasta las 22:00.', 3, 700, current_date + 20, 12, 1, 'active'),
  ('b0000000-0000-4000-8000-000000000003', 'a0000000-0000-4000-8000-000000000013',
   'Cuarto para estudiante cerca de CU', 'Casa con jardín, a 10 min caminando del metro Copilco.',
   4800, true, 'privada', true, false, array['wifi','agua','luz','gas','lavadora'],
   false, true, true, 'Ideal para estudiantes de la UNAM.', 14, 800, current_date, 6, 3, 'active'),
  ('b0000000-0000-4000-8000-000000000004', 'a0000000-0000-4000-8000-000000000013',
   'Habitación compartida económica en Coyoacán Centro', 'A dos cuadras de los Viveros. Cuarto para 2 personas.',
   3200, true, 'compartida', true, false, array['wifi','agua','luz','gas'],
   false, false, true, 'Respeto a horarios de estudio.', 13, 900, current_date + 3, 4, 3, 'active'),
  ('b0000000-0000-4000-8000-000000000005', 'a0000000-0000-4000-8000-000000000014',
   'Recámara luminosa en Narvarte Poniente', 'Cerca del Metrobús Línea 2 y del Parque de los Venados.',
   6200, false, 'privada', false, false, array['wifi','lavadora','cocina_equipada','roof_garden'],
   false, false, false, 'No se aceptan mascotas.', 9, 700, current_date + 10, 6, 1, 'active'),
  ('b0000000-0000-4000-8000-000000000006', 'a0000000-0000-4000-8000-000000000014',
   'Estudio independiente en Del Valle', 'Mini estudio con cocineta y entrada independiente.',
   9800, true, 'estudio', true, true, array['wifi','agua','luz','gas','estacionamiento','seguridad_24h'],
   false, false, true, null, 8, 600, current_date + 30, 12, 0, 'active'),
  ('b0000000-0000-4000-8000-000000000007', 'a0000000-0000-4000-8000-000000000012',
   'Busco roomie para depa en Polanco', 'Rento una recámara de mi depa, ambiente tranquilo y con gym.',
   12500, true, 'privada', true, true, array['wifi','agua','luz','gas','gimnasio','elevador','seguridad_24h'],
   false, true, true, 'Plantas bienvenidas 🌿', 16, 800, current_date + 15, 6, 1, 'active');

insert into public.listing_private_locations (listing_id, street_address, postal_code) values
  ('b0000000-0000-4000-8000-000000000001', 'Dirección de prueba 1 (privada)', '06700'),
  ('b0000000-0000-4000-8000-000000000002', 'Dirección de prueba 2 (privada)', '06140'),
  ('b0000000-0000-4000-8000-000000000003', 'Dirección de prueba 3 (privada)', '04360'),
  ('b0000000-0000-4000-8000-000000000004', 'Dirección de prueba 4 (privada)', '04000'),
  ('b0000000-0000-4000-8000-000000000005', 'Dirección de prueba 5 (privada)', '03020'),
  ('b0000000-0000-4000-8000-000000000006', 'Dirección de prueba 6 (privada)', '03100'),
  ('b0000000-0000-4000-8000-000000000007', 'Dirección de prueba 7 (privada)', '11560');

-- Un match ya existente para probar Matches/Messages: Mateo (plus) ↔ Sofía (free)
insert into public.swipes_interests (actor_id, target_type, target_profile_id, action) values
  ('a0000000-0000-4000-8000-000000000002', 'profile', 'a0000000-0000-4000-8000-000000000001', 'like'),
  ('a0000000-0000-4000-8000-000000000001', 'profile', 'a0000000-0000-4000-8000-000000000002', 'like');

insert into public.messages (match_id, sender_id, body)
select m.id, 'a0000000-0000-4000-8000-000000000002', '¡Hola Sofía! Vi que también buscas por la Roma, ¿te late platicar?'
  from public.matches m
 where m.user_a = 'a0000000-0000-4000-8000-000000000001' and m.user_b = 'a0000000-0000-4000-8000-000000000002';
