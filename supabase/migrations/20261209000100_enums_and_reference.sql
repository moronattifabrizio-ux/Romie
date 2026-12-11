-- =============================================================================
-- Romie · Migración 001 · Tipos enumerados y tablas de referencia
-- =============================================================================
-- Los valores de cada enum son el "contrato de cable" con la app Flutter
-- (lib/shared/domain/enums.dart). Un test de Dart compara ambos lados.
-- =============================================================================

-- Modalidades que puede activar una cuenta (pueden coexistir).
create type public.user_mode as enum (
  'busco_habitacion',   -- busco cuarto disponible
  'busco_roomie',       -- busco compañero(a) para rentar juntos
  'ofrezco_habitacion'  -- arrendador / anfitrión
);

create type public.subscription_tier as enum ('free', 'plus', 'express', 'owner', 'business');
create type public.subscription_status as enum ('active', 'trialing', 'past_due', 'canceled', 'expired');

-- Hábitos de convivencia (insumos del score de compatibilidad).
create type public.daily_schedule as enum ('madrugador', 'diurno', 'nocturno', 'flexible');
create type public.smoking_habit as enum ('no_fumo', 'fumo_afuera', 'fumo');
create type public.guests_frequency as enum ('nunca', 'ocasional', 'frecuente');

create type public.interest_target as enum ('profile', 'listing');
create type public.interest_action as enum ('pass', 'like');

create type public.listing_status as enum ('draft', 'active', 'paused', 'rented', 'archived');
create type public.room_type as enum ('privada', 'compartida', 'estudio');

create type public.report_target as enum ('profile', 'listing', 'message');
create type public.report_reason as enum (
  'spam', 'fraude', 'acoso', 'contenido_inapropiado',
  'suplantacion', 'direccion_expuesta', 'otro'
);
create type public.report_status as enum ('pending', 'reviewing', 'resolved', 'dismissed');

-- -----------------------------------------------------------------------------
-- Catálogo de zonas de CDMX (alcaldía + colonia). Solo centroides públicos:
-- nunca se guarda aquí información de un inmueble concreto.
-- -----------------------------------------------------------------------------
create table public.zones (
  id           smallint primary key,
  alcaldia     text not null,
  colonia      text not null,
  slug         text not null unique,
  centroid_lat numeric(9, 6) not null check (centroid_lat between 19.0 and 19.7),
  centroid_lng numeric(9, 6) not null check (centroid_lng between -99.4 and -98.9),
  unique (alcaldia, colonia)
);

comment on table public.zones is
  'Catálogo público de colonias de CDMX con centroide aproximado. Base de la ubicación pública de las publicaciones.';

insert into public.zones (id, alcaldia, colonia, slug, centroid_lat, centroid_lng) values
  ( 1, 'Cuauhtémoc',     'Roma Norte',            'roma-norte',          19.419400, -99.161700),
  ( 2, 'Cuauhtémoc',     'Roma Sur',              'roma-sur',            19.406900, -99.161000),
  ( 3, 'Cuauhtémoc',     'Condesa',               'condesa',             19.411500, -99.174000),
  ( 4, 'Cuauhtémoc',     'Hipódromo',             'hipodromo',           19.408800, -99.170200),
  ( 5, 'Cuauhtémoc',     'Juárez',                'juarez',              19.427000, -99.160000),
  ( 6, 'Cuauhtémoc',     'Santa María la Ribera', 'santa-maria-ribera',  19.450000, -99.160000),
  ( 7, 'Cuauhtémoc',     'Doctores',              'doctores',            19.418000, -99.147000),
  ( 8, 'Benito Juárez',  'Del Valle Centro',      'del-valle-centro',    19.387000, -99.168000),
  ( 9, 'Benito Juárez',  'Narvarte Poniente',     'narvarte-poniente',   19.395000, -99.156000),
  (10, 'Benito Juárez',  'Nápoles',               'napoles',             19.394000, -99.176000),
  (11, 'Benito Juárez',  'Portales',              'portales',            19.369000, -99.146000),
  (12, 'Benito Juárez',  'Mixcoac',               'mixcoac',             19.375000, -99.187000),
  (13, 'Coyoacán',       'Coyoacán Centro',       'coyoacan-centro',     19.350000, -99.162000),
  (14, 'Coyoacán',       'Copilco',               'copilco',             19.337000, -99.180000),
  (15, 'Coyoacán',       'Ciudad Universitaria',  'ciudad-universitaria',19.324000, -99.184000),
  (16, 'Miguel Hidalgo', 'Polanco',               'polanco',             19.433000, -99.195000),
  (17, 'Miguel Hidalgo', 'Escandón',              'escandon',            19.404000, -99.181000),
  (18, 'Miguel Hidalgo', 'Tacubaya',              'tacubaya',            19.402000, -99.188000),
  (19, 'Álvaro Obregón', 'San Ángel',             'san-angel',           19.346000, -99.190000),
  (20, 'Álvaro Obregón', 'Santa Fe',              'santa-fe',            19.359000, -99.259000),
  (21, 'Tlalpan',        'Tlalpan Centro',        'tlalpan-centro',      19.289000, -99.167000),
  (22, 'Gustavo A. Madero', 'Lindavista',         'lindavista',          19.490000, -99.130000);

-- -----------------------------------------------------------------------------
-- Límites por plan. Fuente de verdad del modelo Freemium en el servidor.
-- La app tiene un espejo (FreemiumPolicy) solo para UX; el servidor decide.
-- daily_like_limit NULL = ilimitado.
-- -----------------------------------------------------------------------------
create table public.plan_limits (
  tier                subscription_tier primary key,
  daily_like_limit    integer check (daily_like_limit is null or daily_like_limit >= 0),
  can_message         boolean not null,
  advanced_filters    boolean not null,
  profile_boost       boolean not null,
  max_active_listings smallint not null check (max_active_listings >= 0)
);

insert into public.plan_limits values
  ('free',     10,   false, false, false, 1),
  ('plus',     null, true,  true,  false, 1),
  ('express',  null, true,  true,  true,  1),
  ('owner',    null, true,  true,  true,  5),
  ('business', null, true,  true,  true,  50);
