# Romie · Arquitectura

> *Find your people. Find your place.* — MVP para estudiantes en CDMX.

## 1. Estructura del monorepo

```
romie/
├── app/                          # Flutter (Dart 3.14, Riverpod 3, go_router, supabase_flutter)
│   ├── .env.example              # SUPABASE_URL / SUPABASE_PUBLISHABLE_KEY (vacío ⇒ modo mock)
│   ├── lib/
│   │   ├── main.dart             # Bootstrap: lee env, inicializa Supabase o mock
│   │   ├── app/                  # App, router (5 tabs), shell, tema
│   │   ├── core/
│   │   │   ├── config/           # AppEnv (modo de backend)
│   │   │   ├── backend/          # Providers de Supabase
│   │   │   └── errors/           # RomieFailure ⇐ códigos SQL RMxxx
│   │   ├── shared/
│   │   │   ├── domain/           # enums.dart (contrato con SQL) + models/
│   │   │   └── widgets/
│   │   └── features/<feature>/   # Arquitectura limpia por feature:
│   │       ├── domain/           #   entidades, reglas puras, interfaces de repositorio
│   │       ├── data/             #   repositorios Supabase + Mock (intercambiables)
│   │       └── presentation/     #   pantallas, widgets y controllers Riverpod
│   └── test/
├── supabase/
│   ├── config.jsonc              # Supabase CLI (confirmación de correo activada)
│   ├── migrations/               # Esquema, triggers, RLS, storage, realtime
│   ├── seed.sql                  # Datos demo CDMX (solo desarrollo)
│   └── tests/                    # Pruebas RLS sin Docker (run_local.sh)
└── docs/
```

### Features previstas (se crean en su fase)

| Feature        | Fase | Responsabilidad |
|----------------|------|-----------------|
| `auth`         | 2 | Registro/login, verificación de correo, deep link |
| `onboarding`   | 2 | +18, multi-modalidad, hábitos, presupuesto, zonas |
| `profile`      | 2 | Perfil, modalidades, suscripción, mis publicaciones |
| `compatibility`| 3 | **Motor de score explicable (Dart puro, sin Flutter)** |
| `discover`     | 3 | Stack de tarjetas mixtas + filtro rápido |
| `explore`      | 3 | Búsqueda por alcaldía/colonia/precio, filtros avanzados (Premium) |
| `subscription` | 4 | **FreemiumPolicy (Dart puro)** + Paywall |
| `matches`      | 4 | Coincidencias mutuas |
| `messages`     | 4 | Inbox + chat Realtime con gate Premium |
| `listings`     | 5 | Publicar habitación (fotos sin EXIF, servicios, reglas, zona) |
| `safety`       | 5 | Reportar y bloquear |

**Regla:** la lógica de negocio (compatibilidad, límites freemium) vive en `domain/`
como Dart puro, sin imports de Flutter ni Supabase, con tests unitarios.

## 2. Modelo de datos

```
auth.users ─1:1─ profiles ─1:1─ profile_private        (fecha de nacimiento · solo dueño)
                    │  ├─1:N─ user_modes               (multi-modalidad)
                    │  ├─N:M─ zones (profile_zones)    (zonas de interés)
                    │  ├─1:1─ subscriptions            (solo lectura en cliente)
                    │  └─1:N─ listings ─1:1─ listing_private_locations (domicilio · solo dueño)
                    │                   └─1:N─ listing_photos
                    ├─ swipes_interests (perfil|publicación, pass|like)
                    ├─ matches (user_a < user_b, listing_id opcional) ─1:N─ messages
                    ├─ reports
                    └─ blocks
zones, plan_limits  → catálogos públicos
```

### Decisiones clave

- **RLS filtra filas, no columnas.** Por eso los datos sensibles están en tablas
  aparte (`profile_private`, `listing_private_locations`) con acceso exclusivo del dueño.
- **Ubicación pública = centroide de la colonia + radio** (`zones` + `approx_radius_m`).
  Ninguna tabla pública tiene coordenadas o calles.
- **El servidor es la fuente de verdad del Freemium** (`plan_limits` + triggers + RLS).
  La app replica las reglas solo para UX (mostrar Paywall antes de fallar).
- **Matches por trigger** (`create_match_on_like`, SECURITY DEFINER): el cliente nunca
  inserta matches ni lee likes ajenos.
- **Funciones auxiliares en el esquema `private`**, no expuesto por la API: no se
  pueden invocar como RPC (no filtran quién bloqueó a quién ni el plan de otros).
- **Bloqueos invisibles:** la persona bloqueada no ve la fila en `blocks`; ambos
  dejan de verse (perfil, publicaciones, match, mensajes).
- **GRANTs por columna:** el cliente no puede escribir `listings.is_featured`,
  `subscriptions`, `matches` ni el `body` de un mensaje ya enviado.

### Reglas de match

| Acción 1 | Acción 2 | Resultado |
|---|---|---|
| A ♥ perfil B | B ♥ perfil A | match(A,B) |
| A ♥ publicación L (de O) | O ♥ perfil A | match(A,O, listing=L) |

El anfitrión ve quién dio "Me interesa" a sus publicaciones (para corresponder);
los likes recibidos en un perfil no se exponen.

### Freemium (`plan_limits`)

| Plan | Likes/día | Mensajes | Filtros avanzados | Destacar | Publicaciones activas |
|---|---|---|---|---|---|
| free | 10 | ✗ | ✗ | ✗ | 1 |
| plus | ∞ | ✓ | ✓ | ✗ | 1 |
| express | ∞ | ✓ | ✓ | ✓ | 1 |
| owner | ∞ | ✓ | ✓ | ✓ | 5 |
| business | ∞ | ✓ | ✓ | ✓ | 50 |

El día de los likes es el día natural en `America/Mexico_City`.
Un usuario free **ve** sus matches y que tiene conversación, pero no puede leer ni
enviar mensajes (RLS). La app muestra el Paywall sin ocultar el match.

### Códigos de error de la base de datos

| SQLSTATE | Significado | `RomieFailureKind` |
|---|---|---|
| RM001 | Límite diario de likes | `dailyLikeLimitReached` |
| RM002 | Requiere Premium | `premiumRequired` |
| RM003 | Menor de edad | `underage` |
| RM004 | Onboarding incompleto (detail: `EMAIL_NOT_VERIFIED`, `ADULT_NOT_CONFIRMED`, `TERMS_NOT_ACCEPTED`, `NO_ACTIVE_MODE`, `BUDGET_REQUIRED`, `PROFILE`) | `onboardingIncomplete` |
| 22023 | Argumento inválido (`TOO_MANY_ZONES`: máx. 5 zonas) | `unknown` |
| RM005 | Límite de publicaciones activas | `listingLimitReached` |
| RM006 | Objetivo inválido (p. ej. tu propia publicación) | `invalidTarget` |
| 42501 | Bloqueado por RLS/privilegios | `forbidden` |

## 3. Sesión y onboarding (Fase 2)

```
sin sesión ──registro──▶ revisa tu correo ──enlace/deep link──▶ onboarding ──▶ tabs
     ▲                        │ (login sin confirmar vuelve aquí)        │
     └────────────── cerrar sesión ◀──────────────────────────────────────┘
```

- `sessionProvider` (Riverpod) combina auth + perfil en un estado: `Loading`, `SignedOut`,
  `AwaitingEmailConfirmation`, `NeedsOnboarding`, `Ready`, `Error`.
- `sessionRedirect()` (función pura, con tests) decide la ruta; go_router la reevalúa
  en cada cambio de sesión.
- **Onboarding atómico:** la RPC `complete_onboarding` guarda datos privados, perfil,
  modalidades y zonas en una sola transacción; el trigger `guard_onboarding` hace la
  validación final. Si algo falla, no queda nada a medias.
- Pasos: edad (+18 y términos) → modalidades → sobre ti → presupuesto y zonas (solo si
  busca) → hábitos. Las reglas viven en `OnboardingRules` (Dart puro) y replican las
  del servidor para dar feedback inmediato.
- RPCs de perfil: `set_my_modes` (≥1 modalidad; dejar de ofrecer pausa publicaciones;
  buscar exige presupuesto) y `set_my_zones` (máx. 5).
- **Modo mock:** `MockBackend` en memoria con las mismas reglas; se activa sin `.env`.

## 4. Fuera del MVP

Cobro de rentas o depósitos, contratos, mudanzas, IA externa.
