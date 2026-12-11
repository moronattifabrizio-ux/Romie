-- =============================================================================
-- Romie · Migración 002 · Tablas principales
-- =============================================================================
-- Principio de privacidad: RLS filtra FILAS, no columnas. Por eso todo dato
-- sensible (fecha de nacimiento, domicilio exacto) vive en tablas separadas
-- cuyo acceso es exclusivo del dueño: profile_private y listing_private_locations.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- profiles · datos públicos del perfil. Se crea automáticamente al registrarse
-- (trigger handle_new_user). Los campos de onboarding son nulos hasta
-- completarlo; el trigger guard_onboarding valida requisitos (presupuesto
-- obligatorio solo si la cuenta busca habitación o roomie).
-- -----------------------------------------------------------------------------
create table public.profiles (
  id                   uuid primary key references auth.users (id) on delete cascade,
  display_name         text not null check (char_length(btrim(display_name)) between 2 and 40),
  bio                  text check (char_length(bio) <= 500),
  avatar_path          text,
  occupation           text check (char_length(occupation) <= 60),
  university           text check (char_length(university) <= 80),
  budget_min           integer check (budget_min >= 0),
  budget_max           integer check (budget_max <= 200000),
  schedule             public.daily_schedule not null default 'flexible',
  cleanliness          smallint not null default 3 check (cleanliness between 1 and 5),
  smoking              public.smoking_habit not null default 'no_fumo',
  has_pets             boolean not null default false,
  accepts_pets         boolean not null default true,
  guests               public.guests_frequency not null default 'ocasional',
  move_in_date         date,
  is_visible           boolean not null default true,
  onboarding_completed boolean not null default false,
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now(),
  constraint budget_range_valid check (budget_min is null or budget_max is null or budget_min <= budget_max)
);

-- -----------------------------------------------------------------------------
-- profile_private · solo visible para su dueño. Mayoría de edad obligatoria.
-- -----------------------------------------------------------------------------
create table public.profile_private (
  user_id            uuid primary key references public.profiles (id) on delete cascade,
  birth_date         date not null,
  adult_confirmed_at timestamptz,
  terms_accepted_at  timestamptz,
  updated_at         timestamptz not null default now()
);

-- Zonas de interés del perfil (para score de zona y búsqueda).
create table public.profile_zones (
  profile_id uuid not null references public.profiles (id) on delete cascade,
  zone_id    smallint not null references public.zones (id),
  primary key (profile_id, zone_id)
);
create index profile_zones_zone_idx on public.profile_zones (zone_id);

-- Modalidades activas de la cuenta (multi-modalidad).
create table public.user_modes (
  user_id    uuid not null references public.profiles (id) on delete cascade,
  mode       public.user_mode not null,
  is_active  boolean not null default true,
  created_at timestamptz not null default now(),
  primary key (user_id, mode)
);

-- -----------------------------------------------------------------------------
-- listings · publicación pública de una habitación. Ubicación pública =
-- centroide de la colonia (zones) + radio referencial. Sin coordenadas exactas.
-- -----------------------------------------------------------------------------
create table public.listings (
  id                 uuid primary key default gen_random_uuid(),
  owner_id           uuid not null references public.profiles (id) on delete cascade,
  title              text not null check (char_length(btrim(title)) between 8 and 80),
  description        text check (char_length(description) <= 2000),
  monthly_rent       integer not null check (monthly_rent between 500 and 200000),
  utilities_included boolean not null default false,
  room_type          public.room_type not null default 'privada',
  furnished          boolean not null default false,
  private_bathroom   boolean not null default false,
  amenities          text[] not null default '{}' check (amenities <@ array[
                       'wifi', 'agua', 'luz', 'gas', 'lavadora', 'cocina_equipada',
                       'estacionamiento', 'seguridad_24h', 'gimnasio', 'roof_garden',
                       'elevador', 'limpieza'
                     ]::text[]),
  smoking_allowed    boolean not null default false,
  pets_allowed       boolean not null default false,
  guests_allowed     boolean not null default true,
  house_rules        text check (char_length(house_rules) <= 1000),
  zone_id            smallint not null references public.zones (id),
  approx_radius_m    integer not null default 800 check (approx_radius_m between 300 and 3000),
  available_from     date,
  min_stay_months    smallint not null default 6 check (min_stay_months between 1 and 24),
  current_roommates  smallint not null default 0 check (current_roommates between 0 and 10),
  status             public.listing_status not null default 'draft',
  is_featured        boolean not null default false, -- solo lo cambia el servidor
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);
create index listings_feed_idx on public.listings (status, zone_id, monthly_rent);
create index listings_owner_idx on public.listings (owner_id);

-- Domicilio exacto: SOLO el dueño. Nunca se expone en feeds ni en detalle.
create table public.listing_private_locations (
  listing_id     uuid primary key references public.listings (id) on delete cascade,
  street_address text not null check (char_length(street_address) <= 200),
  postal_code    text check (postal_code ~ '^[0-9]{5}$'),
  exact_lat      numeric(9, 6),
  exact_lng      numeric(9, 6),
  updated_at     timestamptz not null default now()
);

create table public.listing_photos (
  id           uuid primary key default gen_random_uuid(),
  listing_id   uuid not null references public.listings (id) on delete cascade,
  storage_path text not null,
  position     smallint not null check (position between 0 and 9), -- máx. 10 fotos
  created_at   timestamptz not null default now(),
  unique (listing_id, position)
);

-- -----------------------------------------------------------------------------
-- swipes_interests · "Pasar" / "Me interesa" sobre un perfil o una publicación.
-- -----------------------------------------------------------------------------
create table public.swipes_interests (
  id                bigint generated always as identity primary key,
  actor_id          uuid not null references public.profiles (id) on delete cascade,
  target_type       public.interest_target not null,
  target_profile_id uuid references public.profiles (id) on delete cascade,
  target_listing_id uuid references public.listings (id) on delete cascade,
  action            public.interest_action not null,
  created_at        timestamptz not null default now(),
  constraint swipe_target_shape check (
    (target_type = 'profile' and target_profile_id is not null and target_listing_id is null) or
    (target_type = 'listing' and target_listing_id is not null and target_profile_id is null)
  ),
  constraint swipe_not_self check (target_profile_id is distinct from actor_id)
);
create unique index swipes_unique_profile on public.swipes_interests (actor_id, target_profile_id) where target_type = 'profile';
create unique index swipes_unique_listing on public.swipes_interests (actor_id, target_listing_id) where target_type = 'listing';
create index swipes_actor_day_idx on public.swipes_interests (actor_id, created_at) where action = 'like';
create index swipes_target_profile_idx on public.swipes_interests (target_profile_id) where action = 'like';
create index swipes_target_listing_idx on public.swipes_interests (target_listing_id) where action = 'like';

-- -----------------------------------------------------------------------------
-- matches · coincidencia mutua. Una por pareja de usuarios (user_a < user_b).
-- Solo los crea el trigger create_match_on_like (nunca el cliente).
-- -----------------------------------------------------------------------------
create table public.matches (
  id              uuid primary key default gen_random_uuid(),
  user_a          uuid not null references public.profiles (id) on delete cascade,
  user_b          uuid not null references public.profiles (id) on delete cascade,
  listing_id      uuid references public.listings (id) on delete set null,
  created_at      timestamptz not null default now(),
  last_message_at timestamptz,
  constraint match_ordered_pair check (user_a < user_b),
  unique (user_a, user_b)
);
create index matches_user_b_idx on public.matches (user_b);

create table public.messages (
  id         uuid primary key default gen_random_uuid(),
  match_id   uuid not null references public.matches (id) on delete cascade,
  sender_id  uuid not null references public.profiles (id) on delete cascade,
  body       text not null check (char_length(btrim(body)) between 1 and 2000),
  created_at timestamptz not null default now(),
  read_at    timestamptz
);
create index messages_match_created_idx on public.messages (match_id, created_at desc);

-- -----------------------------------------------------------------------------
-- subscriptions · estado actual del plan. Una fila por usuario.
-- Solo la escribe el backend (service_role: webhooks de tiendas / Edge Function).
-- -----------------------------------------------------------------------------
create table public.subscriptions (
  user_id            uuid primary key references public.profiles (id) on delete cascade,
  tier               public.subscription_tier not null default 'free',
  status             public.subscription_status not null default 'active',
  current_period_end timestamptz,
  provider           text check (provider in ('app_store', 'play_store', 'stripe', 'manual')),
  provider_ref       text,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);

-- -----------------------------------------------------------------------------
-- Seguridad: reportes y bloqueos.
-- -----------------------------------------------------------------------------
create table public.reports (
  id                uuid primary key default gen_random_uuid(),
  reporter_id       uuid not null references public.profiles (id) on delete cascade,
  target_type       public.report_target not null,
  target_profile_id uuid references public.profiles (id) on delete set null,
  target_listing_id uuid references public.listings (id) on delete set null,
  target_message_id uuid references public.messages (id) on delete set null,
  reason            public.report_reason not null,
  details           text check (char_length(details) <= 1000),
  status            public.report_status not null default 'pending',
  created_at        timestamptz not null default now(),
  resolved_at       timestamptz,
  constraint report_target_shape check (
    (target_type = 'profile' and target_profile_id is not null) or
    (target_type = 'listing' and target_listing_id is not null) or
    (target_type = 'message' and target_message_id is not null)
  )
);
create index reports_status_idx on public.reports (status, created_at);

create table public.blocks (
  blocker_id uuid not null references public.profiles (id) on delete cascade,
  blocked_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  constraint block_not_self check (blocker_id <> blocked_id)
);
create index blocks_blocked_idx on public.blocks (blocked_id);
