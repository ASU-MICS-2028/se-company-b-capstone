# Nkenten AutoCare — Mobile (Flutter)

Flutter mobile client (iOS & Android) for Nkenten AutoCare, built with **Clean Architecture** and **BLoC** (`flutter_bloc`), aligned with ADR-006 and ADR-007 and talking to the FastAPI backend in `../backend`.

## Architecture

Feature-first Clean Architecture mirroring the backend's modules (`auth`, `vehicles`, `service_logs`, `reminders`, `mechanics`):

```text
lib/
  app/
    app.dart                  # MaterialApp.router + global SessionCubit
    di/injection.dart         # Root get_it setup calling per-feature di.dart hooks
    router/
      app_router.dart         # go_router routes + auth redirect guard
      app_shell.dart          # Floating pill bottom tabs (Garage / Mechanics / Account)
      router_refresh.dart     # Stream-to-Listenable adapter for GoRouter
    theme/app_theme.dart      # Material 3 light & dark themes (Marcellus + DM Sans)
  core/
    config/env.dart           # API_BASE_URL from --dart-define
    error/                    # ApiException, NetworkException, sealed Failure types
    network/
      api_client.dart         # Shared HTTP client, Bearer token hook, 401 expiry callback
      network_info.dart       # Connectivity listener (connectivity_plus) for ADR-007
    result/result.dart        # Dart 3 sealed Result<T> (Success / Err)
    session/                  # SessionCubit + SessionState (unknown/authenticated/unauthenticated)
    storage/token_storage.dart # SecureTokenStorage (flutter_secure_storage)
    sync/sync_status.dart     # SyncStatus enum (pending / synced / needsAttention)
    theme/
      app_tokens.dart         # Figma v2 colors (light/dark AutoCareColors), spacing, radii, shadows
      app_typography.dart     # Marcellus headings + DM Sans UI text scale
    usecase/usecase.dart      # UseCase<T, Params> & NoParams
    widgets/
      design_system.dart      # Single barrel import for all shared v2 Figma components
      app_button.dart         # Primary / Secondary / Ghost (52px, 16px radius)
      app_text_field.dart     # Labeled field + helper/error text
      app_status_chip.dart    # Accessible symbol + label chips (NFR-04)
      app_tag.dart            # Solid Assessed vs dashed Self-reported/Pending, Demo, etc.
      app_banner.dart         # Info / Warning / Error / Success / Offline banners
      app_option_tile.dart    # Single-choice radio option card
      app_checkbox.dart       # 24px checkbox row
      app_reminder_row.dart   # Compact reminder card with status colour bar
      app_feedback.dart       # Loading, empty state, skeleton block, woven band, snackbar
  features/
    health/                   # Working reference vertical slice (includes di.dart)
      di.dart                 # registerHealthFeature(sl)
      data/                   # datasources, models (fromJson), repository impl
      domain/                 # entities, repository interface, usecases
      presentation/           # bloc (event/state/bloc), pages, widgets
    auth/                     # US-01: register, login, session
    vehicles/                 # US-02/03: catalogue + garage vehicles
    service_logs/             # US-04: service history + odometer readings (offline-first)
    reminders/                # US-05..07: reminder cards + snooze
    mechanics/                # US-08..11: mechanic search + profile
  main.dart
```

### Dependency & collaboration conventions

- **Dependency direction:** `presentation (Bloc/Cubit/UI)` → `domain (entities / repository interfaces / optional usecases)` ← `data (datasources / models / repository impl)`. Domain imports neither Flutter nor HTTP/storage packages.
- **Cubits vs Blocs (ADR-006):** Use a `Cubit` for simple screens (lists, forms, toggles) and a `Bloc` for multi-step flows or multi-source state (e.g., logging a service with confirm dialogs, sync status).
- **Per-feature DI:** Put `register<Feature>Feature(GetIt sl)` in `features/<name>/di.dart` and add a single call in `app/di/injection.dart` to avoid merge conflicts.
- **Designs:** Screens and components live in the [Nkenten AutoCare Figma file](https://www.figma.com/design/JnVicS805fFgcOiNPTDPW6/Nkenten-AutoCare?node-id=48-60). Issues refer to frames by code (for example `E1`, `F7`, `G9`).
- **Design tokens:** Update `core/theme/app_tokens.dart` once from Figma so all screens inherit consistent colors, radii, and spacing.

## Prerequisites

- Flutter `3.44.6` (pinned in `.github/workflows/ci-mobile.yml`)

## Run locally

Start the backend (`make dev-backend`), or point directly at staging:

```bash
cd mobile
flutter pub get

# Staging API (no local backend needed)
flutter run --dart-define=API_BASE_URL=https://autocare.mesorablocks.online

# Local backend on iOS simulator
flutter run

# Local backend on Android emulator
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000

# Physical Android device over USB
adb reverse tcp:8000 tcp:8000
flutter run --dart-define=API_BASE_URL=http://localhost:8000
```

## Checks

```bash
flutter analyze
flutter test
```

## Signed release APK (Android demo & distribution)

Android release builds enforce HTTPS (cleartext HTTP is blocked) and are signed with a release keystore kept **outside** the repository (gitignored in `mobile/.gitignore`).

### 1. Create or obtain the release keystore (one-time)

Store the keystore outside this repository (for example `~/.autocare-release/autocare-release.jks`) and back it up in the team password manager or GitHub Actions secret:

```bash
mkdir -p ~/.autocare-release
keytool -genkey -v \
  -keystore ~/.autocare-release/autocare-release.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias autocare-release
```

Copy `mobile/android/key.properties.example` to `mobile/android/key.properties` (gitignored) and populate `storeFile`, `storePassword`, `keyAlias`, and `keyPassword`. Alternatively, supply `ANDROID_KEYSTORE_PATH`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, and `ANDROID_KEY_PASSWORD` via environment variables.

### 2. Build the signed release APK targeting staging

```bash
cd mobile
flutter pub get
REQUIRE_RELEASE_SIGNING=true flutter build apk --release \
  --dart-define=API_BASE_URL=https://autocare.mesorablocks.online
```

Output: `mobile/build/app/outputs/flutter-apk/app-release.apk`.

Record the build metadata before installing on demo devices:

```bash
git rev-parse --short HEAD
grep '^version:' pubspec.yaml
shasum -a 256 build/app/outputs/flutter-apk/app-release.apk
```

### 3. Verify signature and install on a demo Android device

```bash
# Verify the APK is signed by the release key (APK Signature Scheme v2)
"$ANDROID_HOME"/build-tools/*/apksigner verify --print-certs \
  build/app/outputs/flutter-apk/app-release.apk

# Install onto a connected USB Android phone
adb install -r build/app/outputs/flutter-apk/app-release.apk
```
