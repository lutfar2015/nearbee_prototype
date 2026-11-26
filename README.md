# NearBee mobile MVP prototype

This repository contains the M0/M1 foundation and a usable M2 Discover prototype for iOS 16+ and Android API 26+. The app runs entirely with local sample profiles; it is **not connected to a production backend**.

## Run locally

1. Install Flutter stable (the project is authored with Flutter 3.50.1 / Dart 3.14).
2. From the repository root, run:

   ```sh
   flutter pub get
   dart run tool/generate_theme.dart
   flutter run
   ```

3. Use **Create account** to walk through mock email verification and onboarding. The mock verification accepts any six-digit code. Choosing **Allow** on the location priming page demonstrates sample Discover; **Not now** demonstrates the permission state. The Discover overflow menu can switch between loading, empty, error, offline and permission examples.

To run checks:

```sh
dart format --set-exit-if-changed lib test tool
flutter analyze
flutter test
```

## Implementation boundaries

- Authentication, email verification, OAuth, profile photo selection, notification permission and location permission are UI-only mocks.
- Discovery profiles are fixtures. The API-facing `NearbyProfile` and `DiscoveryRepository` contain no coordinates, proximity measurements or bearing. `sendPresenceHeartbeat()` is intentionally a command without location arguments; a future trusted platform/backend integration must be designed separately and must never return another person's location.
- Availability, nearby/recent results, history clearing and discovery updates use an in-memory mock repository. There is no network client or analytics SDK.
- Social tabs outside Discover are navigation placeholders. There is no real account creation, email delivery, location access, presence service, messaging, or production-ready backend implementation.

## Design tokens and accessibility

`design_tokens.json` is the canonical token source. Regenerate `lib/core/theme/generated_tokens.dart` with `dart run tool/generate_theme.dart`. Sora and Manrope are bundled locally; the app does not fetch fonts at runtime. English is the initial ARB locale, with directional layout primitives and mirrored-safe controls.
