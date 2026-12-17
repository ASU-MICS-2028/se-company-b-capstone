# Automated test results: `dev` before the code freeze

**Recorded:** Thu 17 Dec 2026, 01:40 UTC, from GitHub Actions. **Branch:** `dev`. This is the code going into `v0.3.0` after the code freeze (Thu 17 Dec, 12:00 UTC).

This page records what the automated tests showed on the latest code, so the report and anyone reading the repo can cite it. Update it if a later commit to `dev` changes the apps or the backend before the release.

## Summary

| Suite | Commit tested | Run | Static checks | Tests | Result |
|---|---|---|---|---|---|
| Driver app (`mobile/`), Flutter 3.44.6 | `b263737` (#246) | [Mobile CI](https://github.com/ASU-MICS-2028/se-company-b-capstone/actions/runs/49926643416) | `flutter analyze`: no issues | **226 passed**, 0 failed | Pass |
| Mechanic app (`mechanic/`), Flutter 3.44.6 | `b263737` (#246) | [Mechanic app CI](https://github.com/ASU-MICS-2028/se-company-b-capstone/actions/runs/49926643171) | `flutter analyze`: no issues | **61 passed**, 0 failed | Pass |
| Backend (`backend/`), Python 3.12 | `8b8526d` (#208) | [Backend CI](https://github.com/ASU-MICS-2028/se-company-b-capstone/actions/runs/49925050700) | `ruff check`: all checks passed | **358 passed**, 0 failed, 1 warning | Pass |

**Why these commits:** each CI workflow runs only when its folder changes. `b263737` is the last commit on `dev` that changed `mobile/` or `mechanic/`, and `8b8526d` is the last that changed `backend/`. The later commit `2e145d1` (#243) is docs only, so no app or backend tests needed to run for it.

Every pull request merged into `dev` on 15 and 16 Dec also passed these workflows before merging.

## What the tests cover

- **Flutter:** unit, bloc/cubit and widget tests, run headless in CI. Each MVP screen's widget tests also run `expectAccessible` (`mobile/test/helpers/a11y.dart`): tap targets of at least 44 × 44, labels for screen readers, and text contrast of at least 4.5:1 (NFR-04, #167, #231).
- **Backend:** API tests against a test database, and unit tests for the reminder and matching engines, the toolkit client and security. See the [test plan](03-test-plan-outline.md) for how they map to the NFRs.

## What they don't cover yet

- **The release SDK.** CI pins **Flutter 3.44.6**, but the release APKs are built with **Flutter 3.50.2** (#190). The tests haven't been run on 3.50.2. Before the presentation, run `flutter test` in `mobile/` and `mechanic/` once on 3.50.2, and add the results here.
- **Real devices.** These are headless tests. The in-app acceptance run on a phone (#85) and the TalkBack pass (NFR-04, #167) still need the two release APKs (AutoCare and AutoCare Mechanic, #145), which are built from `v0.3.0` after the freeze.
- **Production.** Production runs `v0.2.0`, deployed on 16 Dec (run [49857015460](https://github.com/ASU-MICS-2028/se-company-b-capstone/actions/runs/49857015460)), and the production smoke test passed. This `dev` code reaches production with `v0.3.0`.

## Tests per file

These counts come from counting `test`, `testWidgets` and `blocTest` calls in the source. The driver app's CI total (226) is one higher than the source count (225), because one test is generated in a loop.

### Driver app (`mobile/test/`)

| Test file | Tests |
|---|---|
| `app/language_switch_test.dart` | 4 |
| `app/router/app_router_test.dart` | 5 |
| `core/comfort/comfort_cubit_test.dart` | 3 |
| `core/comfort/comfort_storage_test.dart` | 3 |
| `core/network/api_client_test.dart` | 6 |
| `core/session/session_cubit_test.dart` | 3 |
| `core/session/session_refresher_test.dart` | 5 |
| `core/session/token_claims_test.dart` | 3 |
| `core/sync/sync_queue_service_test.dart` | 4 |
| `core/widgets/app_illustration_test.dart` | 1 |
| `core/widgets/floating_tabs_test.dart` | 2 |
| `core/widgets/shared_widgets_test.dart` | 9 |
| `features/auth/data/repositories/auth_repository_impl_test.dart` | 6 |
| `features/auth/presentation/bloc/auth_bloc_test.dart` | 6 |
| `features/auth/presentation/pages/auth_screens_test.dart` | 9 |
| `features/health/data/repositories/health_repository_impl_test.dart` | 3 |
| `features/health/presentation/bloc/health_bloc_test.dart` | 2 |
| `features/health/presentation/pages/home_page_test.dart` | 2 |
| `features/mechanics/data/mechanics_repository_impl_test.dart` | 9 |
| `features/mechanics/domain/mechanic_display_test.dart` | 2 |
| `features/mechanics/domain/neighbourhood_match_test.dart` | 3 |
| `features/mechanics/presentation/cubits_test.dart` | 12 |
| `features/mechanics/presentation/mechanic_text_test.dart` | 12 |
| `features/mechanics/presentation/pages_test.dart` | 16 |
| `features/mechanics/presentation/profile_test.dart` | 8 |
| `features/reminders/presentation/cubit/reminders_cubit_test.dart` | 8 |
| `features/reminders/presentation/pages/reminders_screens_test.dart` | 4 |
| `features/reminders/presentation/widgets/update_odometer_sheet_french_test.dart` | 1 |
| `features/service_logs/data/service_logs_repository_impl_test.dart` | 5 |
| `features/service_logs/domain/service_log_validator_test.dart` | 8 |
| `features/service_logs/presentation/bloc/log_service_bloc_test.dart` | 4 |
| `features/service_logs/presentation/pages/log_service_and_history_test.dart` | 4 |
| `features/splash/splash_intro_test.dart` | 6 |
| `features/vehicles/data/repositories/vehicles_repository_impl_test.dart` | 6 |
| `features/vehicles/domain/utils/odometer_validator_test.dart` | 5 |
| `features/vehicles/presentation/bloc/add_vehicle_bloc_test.dart` | 6 |
| `features/vehicles/presentation/pages/garage_and_add_car_test.dart` | 6 |
| `l10n/arb_parity_test.dart` | 3 |
| `l10n/copy_grammar_test.dart` | 2 |
| `l10n/enum_labels_test.dart` | 7 |
| `l10n/failure_messages_test.dart` | 8 |
| `l10n/formatters_test.dart` | 4 |
| **Total in the source** | **225** |

### Mechanic app (`mechanic/test/`)

| Test file | Tests |
|---|---|
| `app/mechanic_router_test.dart` | 6 |
| `app/mechanic_shell_test.dart` | 6 |
| `features/mechanic_app/data/job_requests_remote_datasource_test.dart` | 8 |
| `features/mechanic_app/data/my_listing_remote_datasource_test.dart` | 3 |
| `features/mechanic_app/presentation/my_listing_cubit_test.dart` | 5 |
| `features/mechanic_app/presentation/my_listing_page_test.dart` | 8 |
| `features/mechanic_app/presentation/requests_cubit_test.dart` | 16 |
| `features/mechanic_app/presentation/requests_page_test.dart` | 9 |
| **Total in the source** | **61** |

## How to refresh this page

1. Open the latest **Mobile CI**, **Mechanic app CI** and **Backend CI** runs on `dev` in GitHub Actions.
2. Copy the totals from the end of each log: `flutter test` ends with "N tests passed", and pytest ends with "N passed".
3. Update the summary table: the commit, the run links and the totals.
