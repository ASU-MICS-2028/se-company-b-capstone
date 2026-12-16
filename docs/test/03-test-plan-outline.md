# Test plan outline
**Nkenten AutoCare · Sprint 1 · Germain and Isaac · 21 November 2026**

## Scope, environment and ownership

Cover registration and manual entry, service logging, explainable reminders, mechanic search and profiles, contact interactions, admin assessment and availability updates, and data access. Germain leads reminder cases and Isaac leads matching and quality checks. Proposed integration coordination with Eugene and front-end usability coordination with Alice and Elise are subject to team agreement. Use pytest for domain logic and FastAPI/SQLite integration with isolated databases. Use React Testing Library for accessible rendering and Playwright for the workflows. Pin fixture time and zone. Run unit and integration cases in CI once the app exists. Collect baseline performance and quality evidence separately.

## Reminder cases

| ID | Test | Expected |
|---|---|---|
| RT-01 | R01, 12,874 then 12,875 km elapsed, date well below 80% | OK then Approaching, calculated before display rounding |
| RT-02 | R01, 16,093 then 16,094 km elapsed, date under 80% | Approaching then Overdue by distance |
| RT-03 | R01, normal 12-month anniversary, low mileage | Overdue by time with due-today label |
| RT-04 | R02, primary dusty use, 8,046 then 8,047 km | Approaching then Overdue, R02 overrides R01 |
| RT-05 | R02 with 31 Aug 2026 history and low mileage | 28 Feb 2027 due date, exact day triggers |
| RT-06 | R02 with 31 Aug 2027 history | 29 Feb 2028 due date |
| RT-07 | R03 or R04 in known severe operation | Base schedule applies |
| RT-08 | R05/R08 under source-listed dust or heavy traffic | Unknown for the shortened interval with explanatory advice |
| RT-09 | R09 time fallback at 12 months, absent distance | Overdue by time if reset and oil service are confirmed |
| RT-10 | R10 at 24,000 km, no date threshold and both filters have confirmed history | Distance due for whichever filter reaches its own threshold |
| RT-11 | 2025 Camry hybrid vs 2025 Camry petrol. US Corolla sedan vs hatchback; Canada CR-V vs US CR-V | Only exact supported configuration and market activates |
| RT-12 | Manual-entry Almera, unknown market, or catalogue-only Corolla or CR-V | **Schedule unknown** for the vehicle, with a link to the owner's manual or mechanic guidance |
| RT-13 | Verified rule with missing service history and a purchase date | **Unknown** on the service card, with a prompt to log the last service. Purchase does not create a service. |
| RT-14 | Lower odometer, negative value, future date, stale current odometer or a current reading taken before service | Ask before saving a lower reading. Once confirmed, use it to recalculate distance. A qualifying decrease below the service mileage sets the new distance baseline and keeps the calendar due date. Reject invalid edits and prompt to correct inconsistent legacy values. A reading older than 30 days or taken before service leaves distance unknown. |
| RT-15 | R11 active Minder item 7 before 36 months, then no prompt at month 36 | Dashboard triggers due first. Time fallback triggers with confirmed history |
| RT-16 | Missing distance and 50%, 85%, then 100% time elapsed | Unknown, Approaching with missing field, Overdue |
| RT-17 | Toyota mile-input/metric equivalent and minute around midnight Africa/Accra | Same result across units, correct local date |
| RT-18 | Parse every seed, check source mappings, active intervals, unique matching and catalogue references | All references resolve. Missing/disjoint applicability is rejected |
| RT-19 | Unknown or nonrecommended Toyota oil grade, or special use without an exact rule | Unknown for normal oil. Exact supported special rule can still apply |
| RT-20 | R10 previous combined record, then only engine filter replaced | Cabin filter age and mileage baseline preserved |

## Matching and access cases

- **MT-01 through MT-10** reproduce the [matching fixture table](../rules/02-mechanic-matching-spec.md) at the fixed reference time.
- **MT-11** confirms Osu to East Legon is about 9.2 km. Check exact radius equality and just outside each of the two radius filters, including points that round to the same display distance.
- **MT-12** uses equal rounded distances. Newer valid update wins, then ascending ID. A null report sorts last.
- **MT-13** covers exactly 24 h, 24 h plus one second, a future timestamp, a missing report and stale unavailable. Availability is evaluated before filtering.
- **MT-14** checks a driver receives 404 for M08 and can never list it. An authenticated admin can access its admin record and see change history.
- **MT-15** exercises denied location permission, partial or conflicting origins, unknown neighbourhood, unsupported radius, and coordinates near bounds. Confirm search coordinates are absent from storage and from **every** log on the request path: the API access log (redacted to `lat=***&lng=***`, checked by `tests/api/test_mechanics.py`) and the `web` container's nginx access log, which logs the path without its query string or Referer (#125). On staging, run one search with `lat` and `lng`, then search the `web` and `api` container logs in Coolify for the coordinate values; if Traefik access logging is on, check it too. Known limit: nginx's error log still prints the full request line when a request fails (for example, the API is down), so keep that log's retention short.
- **MT-16** checks fixture profiles are limited to demo mode, have visible labels, and use a local contact simulation. Check that M01's assessment and diagnostics claim remain distinct on its profile.
- **AC-01–06** check authentication, cross-account vehicle isolation for reads and writes, admin-only status updates, hashed passwords, input validation, and account deletion/retention behavior per the agreed policy.
- **AT-US01-1 to AT-US04-4** cover US-01, US-02 and US-04 in the Android app. The [acceptance cases](07-acceptance-cases.md) also record API-level runs separately.

## Non-functional requirements (#37)

Each NFR from the [requirements document](../requirements/ux-and-requirements.md) is either covered by a case below or marked out of scope. The table records the target, how to test it and what evidence to keep.

| NFR | Target measured here | How it's tested | Evidence | Status |
|---|---|---|---|---|
| **NFR-01** Performance | p95 under 500 ms for the reminder and search endpoints with the demo data | 100 sequential calls, then 10 concurrent clients for 60 s (below). Report p50/p95, error rate and environment | Results table in the test report | Planned, 11–14 Dec |
| **NFR-02** Light on data | Under 100 KB (100,000 bytes) of API response bodies on the first load of each of the five MVP driver screens. Track APK size separately. | On staging with the demo fixtures, start each screen with an empty response cache. Add the transferred body bytes of every API response from screen entry until the screen is ready, including repeated calls. To replay the requests, use `curl -w '%{size_download}'` with the same response encoding as the app. Record the signed release APK's size separately, with its build and whether it is universal or ABI-specific. | Screen and fixture, app version and commit, request sizes and total bytes per screen, and APK size | Planned. Record a baseline on the first run. |
| **NFR-03** Usability | At least 80% of participants complete both tasks unaided: register a car and read a reminder. Pass counts are 4 of 5, 5 of 6, 6 of 7 or 7 of 8. | Run formative sessions with 5–8 drivers (#147). Agree before the sessions what counts as a hint. | Anonymised participant counts for each task and for both tasks together, sample size and limits | Planned, 12–14 Dec |
| **NFR-04** Accessibility | Tap targets at least 44 × 44 (the requirement and the Figma designs; Android's guideline asks for 48 dp), text contrast at least 4.5:1, no state shown by colour alone | `expectAccessible` in `mobile/test/helpers/a11y.dart` runs a 44 × 44 tap-target check, `labeledTapTargetGuideline` and `textContrastGuideline` on each MVP screen's widget tests; manual TalkBack pass on the demo workflows; reminder chips (`shared_widgets_test.dart`) and availability text (`pages_test.dart`, `profile_test.dart`) checked for a text label | Test output; TalkBack notes | **Automated checks covered** (#167); TalkBack pass open (#145). The automated checks pass on every MVP screen after fixes to tap targets, switch labels and disabled-button semantics. Also open: the 48 dp Android size for the 44 dp round buttons |
| **NFR-05** Android and desktop | Driver app on Android 10 and later at 360 dp. For desktop acceptance, use current Chrome at a viewport width of 1280 CSS px. | Run the driver workflows on the signed demo APK (#145) on the demo phone and an Android 10 emulator at 360 dp. At 1280 CSS px in desktop Chrome, check staff sign-in, the listings table, and an assessment or availability change. | Screenshots, APK version and commit, Android version and viewport, and Chrome version and viewport | Planned for the 15 Dec demo build (#145) |
| **NFR-06** Privacy | Location only on user action and never stored or logged; a driver can request account deletion and gets a confirmation | MT-15 (location, logs); AC-06 (deletion and retention) | `tests/api/test_mechanics.py`; staging log check (#125) | Location **covered**. Deletion: **gap**, no account-deletion endpoint yet (only `DELETE /vehicles/{id}`) (#168). Photos: owner-only access, and deleting the car deletes its photo (`tests/api/test_vehicle_photos.py`). Account deletion must also delete photos (#168). USSD callers' numbers: blanked 30 days after the request is closed, and USSD session picks deleted after a day (`tests/api/test_ussd_retention.py`). The assessment against Ghana's Data Protection Act is a team review, **out of scope** for this plan |
| **NFR-07** Security | Store passwords only as salted, memory-hard scrypt hashes. Require the admin role on every admin endpoint and HTTPS on every deployed service. | AC-04 (hashing). AC-03 (all six `/admin` routes: 401 without a token, 403 for drivers and mechanics). Deploy smoke test over HTTPS. | `tests/unit/test_security.py`; `tests/api/test_admin_mechanics.py`; `deploy-staging.yml` smoke test | **Covered** |
| **NFR-08** Explainability | 100% of active rules carry a source; 100% of assessed services carry assessor and date | RT-18 (seed import check); admin API rejects `assessed` without assessor and date (US-12) | `tests/unit/test_seed.py`; `tests/api/test_admin_mechanics.py` | **Covered** |
| **NFR-09** Availability | Health, reminders and search each at least 99.0% observed availability over the 72 h window, with at least 95% probe coverage (agreed on #39, 14 Dec) | 72 h probe run (#39) with the [metrics procedure](05-availability-reliability.md) | `tools/probe` CSV and report | **Met** on `sha-dcab130`, 10–13 Dec: health 99.93%, reminder 99.72%, search 99.54%, at 100% coverage ([results](09-availability-results.md)) |
| **NFR-10** Maintainability | README build and test steps work on a fresh clone; CI green; the matching and reminder engines at least 90% line coverage | A team member who didn't write the code follows the README on a fresh machine; CI coverage summary | CI coverage report (7 Dec: matching 98%, reminder engine 97%, backend 95%) | Coverage **covered**. Fresh-machine check planned |

Gaps, tracked as issues: the NFR-06 account-deletion endpoint (#168).

## System, usability, and performance

Run the demo workflows end to end with Ama’s demo car, decided in P1-10 (#32): a 2025 Toyota Corolla, petrol sedan, US-market (catalogue `V03`), registered in normal use with her last oil meeting the spec, at 48,000 km. Record her earlier oil and filter service (1 Jun 2026, 40,000 km) and verify the sourced reminder: R01 shows "Up to date" (`state: ok`), due 1 Jun 2027 or 56,093 km, with its source, and R03–R05 show Unknown until their last services are logged ([AT-US02-1b](07-acceptance-cases.md)). Then find brake mechanics in Osu, open a profile and run the demo contact action. Exercise a manual-entry vehicle and an assessment/availability change via admin. Verify readable states with keyboard and screen-reader semantics on a small mobile viewport.

With consent, run a formative exercise with 5–8 drivers using registration, service logging and search (#147). Agree before the sessions what counts as a hint. For NFR-03, count a participant as successful if they register a car and read a reminder unaided. Record both the per-task counts and how many participants met both criteria. Record the median time to a suitable mechanic, error count and comments. Report sample size, recruitment and limits. For performance, run 100 sequential calls for reminder and matching endpoints, then 10 concurrent clients for 60 seconds. Report p50/p95, error rate and environment, and compare to the provisional local p95 target of 500 ms.

Entry requires a versioned app build, loaded fixtures, endpoints and health check. Before the 15 December demo (#145), require passing critical assertions for reminders, matching, access and all five workflows, with no unresolved critical defects. Use the 72-hour staging probe results for demo sign-off. For each endpoint with sufficient coverage, compare observed availability with the 99.0% target and report the missing minutes and availability bounds alongside it. Review an inconclusive run after collecting a new 72-hour window. Run extended testing and measurement during 11–14 December. Record expected and actual results, build ID, evidence and defect ID. Track open issues and retests in GitHub. The latency target remains provisional. See [verification notes](06-steps-and-verification.md) for checks run on the sprint package.
