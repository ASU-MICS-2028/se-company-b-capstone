# Nkenten AutoCare — Mobile (Flutter)

Flutter mobile client (iOS & Android) for Nkenten AutoCare, built with **Clean Architecture** and **BLoC** (`flutter_bloc`), talking to the FastAPI backend in `../backend`.

## Architecture

Feature-first Clean Architecture mirroring the backend's modules (`auth`, `vehicles`, `service_logs`, `reminders`, `mechanics`):

```text
lib/
  app/
    app.dart                  # MaterialApp entry
    di/injection.dart         # Dependency injection (get_it)
    router/app_router.dart    # Route definitions and BlocProviders
    theme/app_theme.dart      # Material 3 theme
  core/
    config/env.dart           # API_BASE_URL from --dart-define
    error/                    # ApiException, NetworkException, sealed Failure types
    network/api_client.dart   # Shared HTTP client + backend error envelope parser
    result/result.dart        # Dart 3 sealed Result<T> (Success / Err)
    usecase/usecase.dart      # UseCase<T, Params> & NoParams
  features/
    health/                   # Working reference vertical slice
      data/                   # datasources, models (fromJson), repository impl
      domain/                 # entities, repository interface, usecases
      presentation/           # bloc (event/state/bloc), pages, widgets
    auth/                     # US-01: register, login, token storage
    vehicles/                 # US-02: catalogue + garage vehicles
    service_logs/             # US-04: service history + odometer readings
    reminders/                # US-05..07: reminder cards + snooze
    mechanics/                # US-08..11: mechanic search + profile
  main.dart
```

### Dependency direction

`presentation (BLoC / UI)` → `domain (usecases / entities / repository interfaces)` ← `data (datasources / models / repository impl)`

- **Domain** has zero Flutter or HTTP imports.
- **Data** catches transport/API exceptions and returns `Result<Entity>` (`Success` or `Err(Failure)`).
- **Presentation** dispatches immutable `Event`s to a `Bloc`, which calls use cases and emits immutable `State`s (`equatable`).

## Prerequisites

- Flutter `3.44.6` (pinned in `.github/workflows/ci-mobile.yml`)

## Run locally

Start the backend (`make dev-backend`), then run the mobile app:

```bash
cd mobile
flutter pub get
flutter run
```

By default the app calls `http://localhost:8000` (works on the iOS simulator). Override the API base URL with `--dart-define`:

```bash
# Android emulator (host machine loopback)
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000

# Staging API
flutter run --dart-define=API_BASE_URL=https://autocare.mesorablocks.online
```

## Checks

```bash
flutter analyze
flutter test
```
