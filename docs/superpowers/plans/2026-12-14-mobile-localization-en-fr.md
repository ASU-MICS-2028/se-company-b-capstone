# Mobile Localization (English + French) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every user-facing string in the Flutter app is available in English and French; the language follows the phone or a manual choice in the comfort sheet.

**Architecture:** Flutter `gen-l10n` ARB files under `mobile/lib/l10n/`, accessed through `context.l10n`. Domain code and blocs stop producing English: they emit enums/codes, and the presentation layer turns them into text. Backend-supplied reminder labels and error messages are replaced by app-side translations keyed on the codes the API already sends (`service_key`, `state`, `error.code`), falling back to the backend text when a code is unknown.

**Tech Stack:** Flutter 3.50, `flutter_localizations` (SDK), `intl`, flutter_bloc, shared_preferences, flutter_test/bloc_test/mocktail.

**Spec:** `docs/superpowers/specs/2026-12-14-localization-design.md`

## Global Constraints

- Supported locales exactly `[Locale('en'), Locale('fr')]`; `app_en.arb` is the template.
- Any unsupported device locale resolves to English.
- No backend changes.
- `explanation` and reminder source titles are shown as sent (known gap, per spec).
- Tests keep running in English by default; existing English `find.text(...)` assertions must still pass unchanged unless the string itself moved.
- Format only changed files (`dart format <files>`); run `flutter analyze` and `flutter test` from `mobile/`.
- One feature per commit. Branch `feat/mobile-l10n-en-fr` off `dev`.
- French copy is a draft; Henry and Eugene review it in the PR.
- ARB keys are feature-prefixed camelCase (`garageTitle`, `remindersStateOverdue`, `errorNetwork`). Leave `use-escaping` off, so apostrophes in French (`l'huile`) are literal.
- Km keeps the existing space grouping (`53 000`), which is already correct in French. This is a deliberate deviation from the spec's `NumberFormat` line, so km output doesn't change. Dates use `intl` `DateFormat` with the active locale.

## Review Focus

1. **Longer French copy overflowing** buttons, chips and app bars, especially with "Larger text" on. Expect no `RenderFlex overflowed` errors. Test in Tasks 6–9: pump the main screen in `fr` with `largerText: true` and assert `tester.takeException()` is null.
2. **Plurals and counts** ("1 jour" / "2 jours"; in French 0 takes the singular). Expect correct grammar for 0, 1 and 2. Test in Task 3 using an ICU plural key.
3. **Unknown backend codes** (a new `service_key` or `error.code`). Expect the backend's own text, or a translated generic error, never an empty string. Test in Task 3.
4. **Phone set to an unsupported language** (Twi, Spanish). Expect English. Test in Task 2.
5. **Switching language while deep in the app.** Expect the visible text to update immediately and navigation to be kept. Test in Task 2.

---

### Task 1: gen-l10n scaffolding and ARB parity

**Files:**
- Modify: `mobile/pubspec.yaml` (deps `flutter_localizations: {sdk: flutter}`, `intl: any` pinned to the version Flutter's SDK resolves; `flutter: generate: true`)
- Create: `mobile/l10n.yaml` (`arb-dir: lib/l10n`, `template-arb-file: app_en.arb`, `output-dir: lib/l10n/gen`, `output-localization-file: app_localizations.dart`, `nullable-getter: false`)
- Create: `mobile/lib/l10n/app_en.arb`, `mobile/lib/l10n/app_fr.arb` (start with `appTitle`: "Nkenten AutoCare" in both, and `errorGeneric`: "Something went wrong. Please try again." / "Une erreur s'est produite. Veuillez réessayer.")
- Create: `mobile/lib/l10n/l10n.dart`
- Modify: `mobile/lib/app/app.dart` (`localizationsDelegates`, `supportedLocales`, `onGenerateTitle`)
- Create: `mobile/test/helpers/localized_material_app.dart`
- Modify: the tests that build a bare `MaterialApp`: `test/core/widgets/shared_widgets_test.dart`, `test/features/splash/splash_intro_test.dart`, `test/features/health/presentation/pages/home_page_test.dart`, `test/features/reminders/presentation/pages/reminders_screens_test.dart:402`
- Test: `mobile/test/l10n/arb_parity_test.dart`

**Interfaces:**
- Produces: `extension L10nX on BuildContext { AppLocalizations get l10n; }` in `lib/l10n/l10n.dart`, which also re-exports `gen/app_localizations.dart`. `const kSupportedLocales = [Locale('en'), Locale('fr')]`. Test helper `Widget localizedMaterialApp({required Widget home, Locale locale = const Locale('en')})`.

- [ ] **Step 1: Create the branch:** `git switch dev && git pull && git switch -c feat/mobile-l10n-en-fr`
- [ ] **Step 2: Write the failing parity test** `arb_parity_test.dart`. It reads both ARB files from disk with `dart:convert` and checks that (a) every non-`@` key in `app_en.arb` exists in `app_fr.arb` and vice versa; (b) no `fr` value is empty; (c) for each key, the set of `{placeholders}` matches between the files.
- [ ] **Step 3: Run it:** `flutter test test/l10n/arb_parity_test.dart`. Expected: FAIL (files missing).
- [ ] **Step 4: Add the deps, `l10n.yaml`, both ARBs, `l10n.dart`, and wire `MaterialApp.router`.** Replace `title: 'AutoCare'` with `onGenerateTitle: (c) => c.l10n.appTitle`. Run `flutter pub get` (this generates `lib/l10n/gen/`). Commit the generated files.
- [ ] **Step 5: Add `localizedMaterialApp` and use it in the four bare-`MaterialApp` tests**, keeping their existing `theme`/`home` arguments.
- [ ] **Step 6: Run** `flutter analyze && flutter test`. Expected: all pass.
- [ ] **Step 7: Commit:** `feat(mobile): set up English and French localization (gen-l10n)`. Include the spec and this plan.

### Task 2: Language setting in the comfort sheet

**Files:**
- Create: `mobile/lib/core/comfort/app_language.dart`
- Modify: `mobile/lib/core/comfort/comfort_state.dart`, `comfort_storage.dart`, `comfort_cubit.dart`, `comfort_settings_sheet.dart`, `mobile/lib/app/app.dart`
- Modify: ARBs (`comfortLanguage` "Language"/"Langue", `comfortLanguageSystem` "Phone setting"/"Réglage du téléphone", `comfortLanguageEnglish` "English"/"English", `comfortLanguageFrench` "Français"/"Français", plus every existing comfort sheet string: title, toggle labels and subtitles, "Done", "Comfort settings" semantics)
- Test: `mobile/test/core/comfort/comfort_cubit_test.dart`, `mobile/test/core/comfort/comfort_storage_test.dart` (new), `mobile/test/app/language_switch_test.dart` (new)

**Interfaces:**
- Consumes: `context.l10n`, `kSupportedLocales` (Task 1).
- Produces: `enum AppLanguage { system, english, french }` with `String get storageValue` (`'system'|'en'|'fr'`), `static AppLanguage fromStorage(String?)` (unknown or null → `system`), `Locale? get locale` (null for system). `ComfortState.language` (default `AppLanguage.system`) in `copyWith` and `props`. `ComfortCubit.setLanguage(AppLanguage)`. Prefs key `comfort_language`. `AutoCareApp` passes `locale: comfort.language.locale` and a `localeResolutionCallback` that returns the device locale if its `languageCode` is `en`/`fr`, otherwise `Locale('en')`.

- [ ] **Step 1: Write the failing tests.**
  - `comfort_cubit_test`: `setLanguage(AppLanguage.french)` emits a state with `language == AppLanguage.french`, and the storage reads back `french`.
  - `comfort_storage_test` (mock prefs with `SharedPreferences.setMockInitialValues`): write `french` then read gives `french`; with no stored value, read gives `system`; stored `'xx'` gives `system`.
  - `language_switch_test`:
    - (a) `AutoCareApp` with `comfortCubit` seeded `language: french`: the comfort sheet shows "Langue".
    - (b) Seeded `system`, with `tester.platformDispatcher.localesTestValue = [Locale('ak')]`: the sheet shows "Language" (*Review Focus 4*).
    - (c) Start in English on a pushed route (garage), open the comfort sheet, pick Français: sheet text becomes "Langue" without a rebuild of the route stack, and after closing the sheet the garage title is French and `router.routerDelegate.currentConfiguration.uri.path` is unchanged (*Review Focus 5*; the garage title key lands in Task 7, so assert only path + sheet text here, and Task 7 extends this test).
- [ ] **Step 2: Run them.** Expected: FAIL.
- [ ] **Step 3: Implement** `AppLanguage`, the state/storage/cubit changes, and the app wiring. The language row in the sheet is a three-option selector styled like the existing `_ComfortToggleRow` (the builder picks a segmented control or radio list that fits the sheet). Move all of the sheet's strings to ARB.
- [ ] **Step 4: Run** `flutter test test/core/comfort test/app`. Expected: PASS.
- [ ] **Step 5: Commit:** `feat(mobile): let users choose English or French in comfort settings`

### Task 3: Shared translation helpers (labels, errors, dates, plurals)

**Files:**
- Create: `mobile/lib/l10n/enum_labels.dart`, `mobile/lib/l10n/failure_messages.dart`, `mobile/lib/l10n/formatters.dart`
- Modify: ARBs. Add a key for each label below, plus `errorNetwork`, one key per backend code, and the plural `commonDays` (`{count, plural, =1{1 day} other{{count} days}}` / `{count, plural, one{{count} jour} other{{count} jours}}`). Use `one` in French so 0 and 1 are singular.
- Modify: `mobile/lib/features/service_logs/domain/entities/service_key.dart` and `mobile/lib/features/vehicles/domain/entities/vehicle_enums.dart` (remove `tileLabel`/`historyLabel` and the display-label fields; keep `wire`/`apiValue` and `isPrimaryTile`). Update their call sites to the helpers.
- Test: `mobile/test/l10n/enum_labels_test.dart`, `failure_messages_test.dart`, `formatters_test.dart`

**Interfaces:**
- Produces (all take an `AppLocalizations l10n`; obtain one in unit tests with `lookupAppLocalizations(const Locale('fr'))`):
  - `String serviceTileLabel(AppLocalizations l10n, ServiceKey k)`, `String serviceHistoryLabel(AppLocalizations l10n, ServiceKey k)`
  - `String reminderLabel(AppLocalizations l10n, ReminderEntity r)`: if `ServiceKey.values` has a value whose `wire == r.serviceKey` exactly, return its history label; otherwise return `r.label`
  - `String reminderStateLabel(AppLocalizations l10n, ReminderStateKind s)` ("Up to date"/"À jour", "Approaching"/"Bientôt dû", "Overdue"/"En retard", "Unknown"/"Inconnu")
  - `String powertrainLabel(...)`, `bodyStyleLabel(...)`, `sourceMarketLabel(...)`, `drivingConditionLabel(...)`, with the same English values the enums carry today
  - `String failureMessage(AppLocalizations l10n, Failure f)`: `NetworkFailure` → `errorNetwork`; otherwise switch on `f.code` over `account_exists, cannot_snooze_overdue, forbidden, future_date, future_reading, invalid_credentials, not_a_minder_vehicle, not_found, snooze_too_long, unauthorized, unknown_catalogue_id, unsupported_service, validation_error`; anything else → `errorGeneric`. Take the English text for each code from the current backend/app message so English behaviour is unchanged.
  - `String formatDisplayDate(Locale locale, DateTime d)` (`DateFormat('d MMM y', locale.toLanguageTag())`), `String formatShortDate(Locale locale, DateTime d)` (`'d MMM'`). Remove the hand-rolled month arrays from `ServiceLogValidator` and update its callers.

- [ ] **Step 1: Write the failing tests.**
  - `reminderLabel` with `serviceKey: 'engine_oil_and_filter'` in fr → "Huile moteur et filtre"; with `serviceKey: 'spark_plugs', label: 'Spark plugs'` → "Spark plugs" (*Review Focus 3*).
  - `failureMessage(fr, ServerFailure('x', code: 'brand_new_code'))` == `errorGeneric` in fr and is not empty; `NetworkFailure()` in fr == fr `errorNetwork`; every listed code returns a value different from `errorGeneric`.
  - `formatDisplayDate(Locale('en'), DateTime(2026,11,27))` == `'27 Nov 2026'`; in `fr` == `'27 nov. 2026'`.
  - `commonDays` in fr: 0 → `'0 jour'`, 1 → `'1 jour'`, 2 → `'2 jours'`; in en: 1 → `'1 day'`, 2 → `'2 days'` (*Review Focus 2*).
  - Every enum value in `ServiceKey`, `ReminderStateKind`, `Powertrain`, `BodyStyle`, `SourceMarket` and `DrivingCondition` has a non-empty label in both locales (loop over `.values`).
- [ ] **Step 2: Run them.** Expected: FAIL.
- [ ] **Step 3: Implement the helpers, remove the enum label fields, and update call sites** (`flutter analyze` lists them). If any date in the app currently uses `ServiceLogValidator.formatDisplayDate`, call `formatDisplayDate(Localizations.localeOf(context), …)` instead.
- [ ] **Step 4: Run** `flutter analyze && flutter test`. Expected: PASS. Existing English assertions are unchanged.
- [ ] **Step 5: Commit:** `feat(mobile): translate enum labels, API errors and dates`

### Task 4: Validators and blocs emit codes, not English

**Files:**
- Create: `mobile/lib/core/validation/odometer_input_error.dart`
- Modify: `mobile/lib/features/vehicles/domain/utils/odometer_validator.dart`, `mobile/lib/features/service_logs/domain/validators/service_log_validator.dart`, `mobile/lib/features/vehicles/presentation/bloc/add_vehicle_bloc.dart` (+ state), `mobile/lib/features/service_logs/presentation/bloc/log_service_bloc.dart` (+ state), `mobile/lib/features/reminders/presentation/cubit/reminders_cubit.dart`, and the widgets that show these errors
- Modify: ARBs (one key per error below)
- Test: update `test/features/vehicles/domain/utils/odometer_validator_test.dart`, `test/features/service_logs/domain/service_log_validator_test.dart`, `test/features/vehicles/presentation/bloc/add_vehicle_bloc_test.dart`, `test/features/service_logs/presentation/bloc/log_service_bloc_test.dart`, `test/features/reminders/presentation/cubit/reminders_cubit_test.dart`

**Interfaces:**
- Consumes: `failureMessage` (Task 3).
- Produces:
  - `enum OdometerInputError { empty, negative, notWholeNumber, outOfRange }`
  - `static OdometerInputError? OdometerValidator.validate(String? raw)`
  - `static bool ServiceLogValidator.isFutureDate(DateTime date, {DateTime? now})` (replaces `validateServiceDate`)
  - `parseOptionalOdometer` returns `({int? value, OdometerInputError? error})`
  - `enum AddVehicleStepError { missingMakeModel, yearOutOfRange }` on the add-vehicle state as `stepError` (the year message takes `latestAllowed` as an ARB placeholder: `addVehicleErrorYearRange(latest)`)
  - Log-service state: `errorMessage` becomes `LogServiceError? error` with `enum LogServiceError { noServiceSelected }`; `dateError` becomes `bool dateInFuture`
  - `RemindersCubit` keeps returning `ValidationFailure`s with their existing codes (`cannot_snooze_overdue`, `snooze_too_long`, `validation_error`); the UI shows them through `failureMessage`. Add codes `snooze_date_in_past` and `missing_dashboard_code` for the two cases that use the generic `validation_error` today, and list them in `failureMessage`.
  - `String odometerErrorText(AppLocalizations, OdometerInputError)` in `lib/l10n/enum_labels.dart`. Keep both odometer wordings: vehicles show "Enter whole kilometres from 0 to 1,000,000"; service logs show "Enter a number between 0 and 1 000 000 km.". Use two keys for `outOfRange` and pick by call site through a `{bool serviceLog = false}` parameter.

- [ ] **Step 1: Update the existing tests to expect enums/codes** (e.g. `expect(OdometerValidator.validate('-5'), OdometerInputError.negative)`; the bloc test expects `stepError: AddVehicleStepError.missingMakeModel`; the reminders cubit test expects `failure.code == 'snooze_date_in_past'`).
- [ ] **Step 2: Run them.** Expected: FAIL (type mismatch / compile error).
- [ ] **Step 3: Implement the enum changes and update the widgets to translate them.**
- [ ] **Step 4: Run** `flutter analyze && flutter test`. Expected: PASS. The widget tests that look for the English error text still pass.
- [ ] **Step 5: Commit:** `refactor(mobile): validators and blocs report error codes for translation`

### Tasks 5–9: Move each feature's strings to ARB

Each task follows the same steps; only the files differ.

**Steps (per task):**
- [ ] **Step 1: Add a French smoke test** to the feature's existing page test file. Pump the feature's main screen via `AutoCareApp` with a `ComfortCubit(InMemoryComfortStorage(const ComfortState(language: AppLanguage.french, largerText: true)))`. Assert the French title shown below is present and that `tester.takeException()` is null (*Review Focus 1*).
- [ ] **Step 2: Run it.** Expected: FAIL (English shown).
- [ ] **Step 3: Replace every user-visible literal in the listed files with `context.l10n.<key>`**, adding en + fr entries. Strings with values use placeholders (`"garageCarCount": "{count, plural, =1{1 car} other{{count} cars}}"`). Error snackbars use `failureMessage`. Enum labels use the Task 3 helpers. Semantics labels and tooltips count as visible.
- [ ] **Step 4: Run the leak check** for the task's folder: `grep -nE "(Text|label|hintText|title|message|labelText|tooltip|semanticsLabel)[:(]\s*['\"][A-Za-z]" <files>`. Expected: no output except intentional non-copy (e.g. `'AutoCare'` font names, debug strings), each marked with `// l10n-ignore`.
- [ ] **Step 5: Run** `flutter analyze && flutter test`. Expected: PASS.
- [ ] **Step 6: Commit:** `feat(mobile): translate <feature> screens`

| Task | Files | French smoke assertion |
|------|-------|------------------------|
| 5 Core & shell | `lib/core/widgets/**`, `lib/core/network/api_client.dart` (user-facing strings only), `lib/core/error/exceptions.dart` (default message unused once `failureMessage` is used; leave it as a debug string with `// l10n-ignore`), `lib/app/router/app_router.dart`, `lib/features/splash/**`, `lib/features/health/**`, `service_logs/presentation/widgets/sync_status_banner.dart` | Home: "Nkenten AutoCare" plus the sync banner in its offline state in French |
| 6 Auth | `lib/features/auth/presentation/**` (welcome, login, signup, account) | Welcome: the French "Get started" ("Commencer") |
| 7 Vehicles | `lib/features/vehicles/presentation/**` (garage, add-car wizard, car details incl. "Remove car"/confirm dialog) | Garage title in French; also extend `language_switch_test` (c) to assert the French garage title |
| 8 Reminders | `lib/features/reminders/presentation/**` (list, detail, snooze, odometer and minder-code sheets). Use `reminderLabel`/`reminderStateLabel` instead of `label`/`stateLabel`; `explanation` stays as sent | Reminders list shows "En retard" for an overdue reminder whose backend `label` is English |
| 9 Service logs | `lib/features/service_logs/presentation/**` | Log-service tiles show "Rotation des pneus" |

### Task 10: Whole-app leak check and PR

- [ ] **Step 1: Run the leak grep over all of `mobile/lib`** (excluding `lib/l10n/gen`). Expected: only `// l10n-ignore` lines.
- [ ] **Step 2: Run** `flutter analyze && flutter test`. Expected: PASS, with no new analyzer warnings.
- [ ] **Step 3: Manual check on the simulator.** Switch to Français in the comfort sheet and walk Welcome → Login → Garage → Add car → Reminders → Log service, with Larger text on. Note any clipped text and fix it in the owning task's commit style.
- [ ] **Step 4: Ask the user before pushing.** Then open a PR to `dev` that requests Henry and Eugene as reviewers for the French, lists the known gap (`explanation` and source titles stay English), and has a reviewer checklist pointing at `app_fr.arb`.
