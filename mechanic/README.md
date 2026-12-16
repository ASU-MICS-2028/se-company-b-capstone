# AutoCare Mechanic

The mechanic's own app (#194, Figma sheet M): **Requests** (M4–M7) and **My listing** (M1–M3). Drivers use the AutoCare app in [`mobile/`](../mobile).

## How it's built

- It's a separate Flutter project with its own Android app ID, `com.nkenten.autocare_mechanic`, so both apps can sit on one phone.
- It imports the driver app (`autocare_mobile`, by path) for the theme, shared widgets, English and French strings, API client and sign-in. Nothing is copied except the fonts and images the shared widgets load by path (`assets/`).
- The mechanic screens live here, in `lib/features/mechanic_app/`. Their strings (`mr*`, `ml*`) are still in `mobile/lib/l10n/`.
- Sign-in uses the shared log-in page without sign-up. A driver who signs in here, or a mechanic who signs in to the driver app, sees a page pointing them to the other app. The server checks the role on every request anyway.

## Run and test

```bash
cd mechanic
flutter pub get
flutter run --dart-define=API_BASE_URL=https://autocare.mesorablocks.online
flutter test
```

Or `make dev-mechanic` and `make test-mechanic` from the repository root. A change in `mobile/` can affect this app, so CI checks both (`.github/workflows/ci-mechanic.yml`).

## Release APK

The same as the driver app (see [`mobile/README.md`](../mobile/README.md)): put `android/key.properties` here, or set the `ANDROID_KEYSTORE_*` variables, then:

```bash
REQUIRE_RELEASE_SIGNING=true flutter build apk --release \
  --dart-define=API_BASE_URL=https://autocare.mesorablocks.online
```

Output: `mechanic/build/app/outputs/flutter-apk/app-release.apk`.
