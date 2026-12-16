# Mobile app localization: English and French

Date: 2026-12-14 · Status: approved 2026-12-14

## Intent

Let drivers use Nkenten AutoCare in English or French. French-speaking users should see a fully French app, including reminders, which is the core screen, without waiting on backend changes.

## Goals

- Every user-facing string in `mobile/lib` comes from a translation file, with English (`en`) and French (`fr`) versions.
- The app follows the phone's language by default (French if the phone is in French, English otherwise).
- Users can override the language in the "Aa" comfort settings sheet: System / English / Français. The choice is saved locally like the other comfort settings.
- The app builds reminder labels, state labels and error messages from the codes the backend already sends, so they appear in French too.
- Dates and numbers (km, dates) are formatted for the chosen language.

## Non-goals

- Backend changes (no `Accept-Language`, no translated API text). This can be added later (approach B) without redoing the app work.
- Languages other than English and French.
- Translating the docs, the Figma file or the backend admin.

## Anti-goals

- A French screen that silently shows English for something the app could have translated.
- Breaking the existing widget tests: English stays the default locale in tests.

## Approaches considered

- **A. App translations + app builds reminder text from codes (chosen).** Flutter `gen-l10n` with ARB files. `service_key`, `state`, `trigger` and the API error `code` map to translated strings in the app. Nearly fully French, mobile only.
- **B. A + backend translates.** Fully French, but twice the work and it touches the backend rules engine. Deferred.
- **C. App screens only.** Reminders would stay English. Rejected.

## Design

- **Tooling:** `flutter_localizations` + `intl`, with `generate: true` and `l10n.yaml` pointing at `lib/l10n/app_en.arb` (template) and `lib/l10n/app_fr.arb`. Code uses `context.l10n.someKey` (a small extension).
- **Locale state:** add `locale` (null = system, `en`, `fr`) to `ComfortState`/`ComfortStorage`, plus `ComfortCubit.setLocale`. `MaterialApp.router` reads it; `supportedLocales: [en, fr]`.
- **Picker:** a "Language" row in the comfort settings sheet.
- **Backend-supplied text:**
  - Reminder `label` → mapped from `service_key` (enum in `service_key.dart`); fall back to the backend label for unknown keys.
  - `state_label` → mapped from `ReminderStateKind`.
  - API errors → mapped from `ApiException.code` / failure type; fall back to a generic translated "Something went wrong".
  - `explanation` and source titles → shown as sent (English). **Known gap.**
- **Domain validators** (`odometer_validator`, `service_log_validator`, add-vehicle validation) return error *codes/enums* instead of English strings; the UI translates them. This keeps the domain layer free of `BuildContext`.
- **Enum display names** (`vehicle_enums.dart`, etc.) get translated through the UI layer, not by putting strings on the enums.
- **Formatting:** dates via `DateFormat.yMMMd(locale)`, numbers via `NumberFormat` (French uses `12 500 km`).

## Constraints

- Flutter 3.50 locally; tests run locally. Format only changed files.
- About 190 strings in about 35 files, across every feature, so this touches nearly every screen. Do it one feature per commit so reviews stay readable.
- The French copy is drafted by Claude and **needs review by a fluent speaker** before release: Henry and Eugene review the French.

## Left to the builder

- ARB key naming (feature-prefixed, e.g. `garageTitle`, `remindersStateOverdue`).
- Where exactly the language row sits in the comfort sheet, matching its existing style.
- Tests: a locale-switch test for `ComfortCubit`, one widget test pumping a screen in `fr`, and a test that every key in `app_en.arb` exists in `app_fr.arb`.
