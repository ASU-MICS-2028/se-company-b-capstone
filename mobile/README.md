# Nkenten AutoCare — Mobile (Flutter)

Flutter mobile client (iOS & Android) for Nkenten AutoCare, talking to the FastAPI backend in `../backend`.

## Prerequisites

- Flutter 3.x (`flutter --version`)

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
