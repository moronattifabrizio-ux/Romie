# Romie

**Find your people. Find your place.** App de compatibilidad para vivienda compartida
(estudiantes universitarios en CDMX). Flutter + Supabase.

Arquitectura y modelo de datos: [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md).

## Estado

- [x] **Fase 1 · Fundación y datos**: estructura Flutter, esquema SQL, RLS, Storage, Realtime, seed CDMX
- [x] **Fase 2 · Onboarding y perfiles**: registro, verificación de correo, +18, multi-modalidad, hábitos, presupuesto, zonas y tab Perfil
- [ ] Fase 3 · Motor de compatibilidad y Discover
- [ ] Fase 4 · Matching, chat y Paywall
- [ ] Fase 5 · Publicaciones y seguridad

## Requisitos

- Flutter ≥ 3.50 (Dart ≥ 3.14)
- Supabase CLI + Docker (para el backend local), **o** solo PostgreSQL para las pruebas SQL

## Backend (Supabase local)

```bash
supabase start          # levanta Postgres, Auth, Storage, Realtime y Mailpit
supabase db reset       # aplica migrations/ y carga seed.sql
```

- Al registrarte, el correo de confirmación llega a Mailpit. En un teléfono, el enlace abre
  la app con el deep link `app.romie://login-callback`; en web regresa a `site_url`.
- Studio: http://127.0.0.1:54323 · Correos de confirmación (Mailpit): http://127.0.0.1:54324
- Cuentas demo (contraseña `Romie1234!`): `demo@romie.app` (free), `plus@romie.app` (plus),
  `anfitrion@romie.app` (owner).

### Pruebas de RLS sin Docker

```bash
PGUSER=postgres ./supabase/tests/run_local.sh          # migraciones + pruebas RLS
PGUSER=postgres ./supabase/tests/run_local.sh --seed   # migraciones + seed
```

Usa un stub mínimo de Supabase (`tests/_local_supabase_stub.sql`) sobre PostgreSQL 16/17.

## App Flutter

### Probar sin backend (modo demo)

```bash
cd app && flutter pub get && flutter run
```

Sin `.env` la app usa datos en memoria: crea una cuenta nueva (en "Revisa tu correo" toca
**Simular confirmación**) o entra con `demo@romie.app` / `Romie1234!`.

### Con Supabase local

```bash
cd app
cp .env.example .env    # rellena SUPABASE_URL y SUPABASE_PUBLISHABLE_KEY (o déjalas vacías ⇒ mock)
flutter pub get
flutter run --dart-define-from-file=.env
flutter analyze && flutter test
```
