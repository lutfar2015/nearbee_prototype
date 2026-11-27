# NearBee mobile app and API foundation

This repository contains the Flutter app and an early self-hosted API foundation. Email/password registration, email verification, login, refresh-token rotation, logout, profile onboarding, health checks, and privacy-limited discovery API endpoints have server implementations. The product is **not production-ready**.

## Run locally

1. Install Flutter stable (the project is authored with Flutter 3.50.1 / Dart 3.14).
2. From the repository root, run:

   ```sh
   flutter pub get
   dart run tool/generate_theme.dart
   flutter run
   ```

3. Without an API URL, debug builds use mock email verification (any six-digit code) and fixture onboarding. Choosing **Allow** on the location priming page demonstrates sample Discover; **Not now** demonstrates the permission state. The Discover overflow menu can switch between loading, empty, error, offline and permission examples.

To run checks:

```sh
dart format --set-exit-if-changed lib test tool
flutter analyze
flutter test
```

## API foundation (self-hosted)

The API uses Node.js 22, Fastify, PostgreSQL/PostGIS, and Redis. Start the local
infrastructure from `server/` with `docker compose up -d`, copy
`server/.env.example` to `server/.env`, replace the JWT/OTP secrets with
independent random values, and configure a real SMTP URL and sender address.
Then run:

```sh
cd server
npm ci
npm run db:migrate
npm run dev
```

The liveness endpoint is `GET /health/live`; readiness is `GET /health/ready`
and checks PostgreSQL and Redis. Authentication routes are `POST /v1/auth/register`,
`/login`, `/verify-email`, `/resend-verification`, `/refresh`, and `/logout`.
To connect the Flutter app, pass the API origin at build/run time:

```sh
flutter run --dart-define=NEARBEE_API_BASE_URL=https://api.example.com
```

In debug, an omitted URL explicitly selects the prototype auth gateway. A
non-debug build without the URL cannot create a mock account. API refresh tokens
are stored using iOS Keychain and Android Keystore-backed AES-GCM storage.
`GET`/`PUT /v1/me/profile` restores and saves onboarding profile data. Discovery
routes include `GET`/`PUT /v1/me/availability`, write-only `POST /v1/presence`
and `GET /v1/discovery/nearby` / `recent`, plus `DELETE /v1/discovery/recent`.
Presence accepts `lat`, `lng`, and `accuracy` only to produce a seven-character
geohash cell in ephemeral Redis; responses, database records and application
logs do not contain coordinates. The API enforces a 150 m accuracy ceiling,
six heartbeats per minute, a 90-second presence lifetime, a 15-second expiry
sweep, coarsened-position speed checks and randomized appearance/disappearance
delays. Recent history stores viewer-owned day-level references for at most 30
days. Local Redis is configured without disk persistence.
For local Android emulator testing, run `adb reverse tcp:8080 tcp:8080` and use
`http://127.0.0.1:8080`; local HTTP is permitted only in debug.

Production deployment must provide managed secrets, TLS termination, backups,
migrations, monitoring, and a reviewed network policy; the local Compose
credentials are for development only.

## Implementation boundaries

- OAuth, password reset, profile photo upload and notification permission are not integrated. Discovery requires a completed, verified profile with an uploaded avatar, so current accounts cannot be surfaced until media upload exists.
- The API-facing `NearbyProfile` and mobile `DiscoveryRepository` contain no coordinates, proximity measurements or bearing. The backend accepts precise coordinates only in the authenticated, write-only heartbeat and immediately coarsens them; it never returns anyone's position.
- With `NEARBEE_API_BASE_URL`, Flutter uses the API for availability, presence, nearby/recent results and history clearing, and requests foreground-only precise location on the onboarding consent screen. Unconfigured debug builds keep fixture behavior; non-debug builds without an API use an unavailable repository rather than fixtures.
- Discovery refreshes over authenticated HTTP every 15 seconds; Socket.IO `discovery:update` events and reconnection handling are not implemented yet.
- Feed and Profile render fixture-backed prototypes; their social actions are local or informational only. Search, Notifications, Messages, Settings, and other unfinished destinations remain placeholders.
- The API now has auth, profile and discovery foundations, but does not yet expose follow/friend/block/report actions, content/feed/comments, messaging, notifications, search, admin or account deletion. OAuth and password reset remain unimplemented. The mobile app's Feed, Profile social actions, and Discover still use fixtures.

## Design tokens and accessibility

`design_tokens.json` is the canonical token source. Regenerate `lib/core/theme/generated_tokens.dart` with `dart run tool/generate_theme.dart`. Sora and Manrope are bundled locally; the app does not fetch fonts at runtime. English is the initial ARB locale, with directional layout primitives and mirrored-safe controls.
