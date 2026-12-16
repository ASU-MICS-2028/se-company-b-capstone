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
| RT-12 | Manual-entry Almera, unknown market, or catalogue-only Corolla or CR-V | Unknown with manual or mechanic link |
| RT-13 | Missing service history, purchase date exists | Unknown. Purchase does not create a service |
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
- **AT-US01-1 to AT-US04-4** are the browser acceptance cases for US-01, US-02 and US-04. See [acceptance cases](07-acceptance-cases.md).

## Non-functional requirements (#37)

Each NFR from the [requirements document](../requirements/ux-and-requirements.md) (#137) is either covered by a case below or marked out of scope for this plan. Targets are the ones this plan measures. Where a target differs from the requirements document, the change is proposed in #143 and needs the team's agreement; until then the requirements document's wording applies.

| NFR | Target measured here | How it's tested | Evidence | Status |
|---|---|---|---|---|
| **NFR-01** Performance | p95 under 500 ms for the reminder and search endpoints with the demo data | 100 sequential calls, then 10 concurrent clients for 60 s (below). Report p50/p95, error rate and environment | Results table in the test report | Planned, 11–14 Dec |
| **NFR-02** Light on data | **Proposed (#143):** each MVP screen's API responses together under 100 KB with the demo data, and the release APK under 25 MB per ABI | `curl -w '%{size_download}'` per screen's calls on staging; APK size from the release build | Sizes recorded per screen | Planned. The 500 KB page target doesn't fit a native app (D-009) |
| **NFR-03** Usability | At least 80% of participants register a car and read a reminder unaided: 4 of 5, 5 of 6, 6 of 7, 7 of 8 | Formative sessions with 5–8 drivers (#147), below | Anonymised completion per task, sample size and limits | Planned, 12–14 Dec. Replaces the fixed "4 of 5" so the 5–8 sample in this plan can be judged |
| **NFR-04** Accessibility | Tap targets at least 48 dp (Android), text contrast at least 4.5:1, no state shown by colour alone | Flutter widget tests with `meetsGuideline(androidTapTargetGuideline)`, `textContrastGuideline` and `labeledTapTargetGuideline` on each MVP screen; manual TalkBack pass on the demo workflows; reminder and availability states checked for a text label | Test output; TalkBack notes | **Gap:** no accessibility checks in `mobile/test` yet (#167) |
| **NFR-05** Mobile | Driver app on Android 10+ at 360 dp width; admin console in current desktop Chrome at 1280 px | Demo workflows on the signed demo APK (#145, version and commit recorded there) on the demo phone and a 360 dp Android 10 emulator; admin console at 1280 px | Screenshots per screen, with the APK version | Planned on the demo build before the 10 Dec demo |
| **NFR-06** Privacy | Location only on user action and never stored or logged. Drivers can confirm immediate deletion from Account and receive a confirmation. The API also supports a 30-day restoration window. | MT-15 (location, logs), AC-06 (deletion, restoration and retention) | `tests/api/test_mechanics.py`, `tests/api/test_account_deletion.py`, Flutter account deletion tests, staging log check (#125) | Automated checks cover ownership, password confirmation, session revocation, cascades, anonymised audit history, restoration before expiry and re-registration after deletion (#168, D-014). The assessment against Ghana's Data Protection Act is a team review, **out of scope** for this plan. |
| **NFR-07** Security | Passwords stored only as a memory-hard hash (scrypt, proposed in #143); every admin route needs an admin; HTTPS on every deployed service | AC-04 (hashing); AC-03 (all six `/admin` routes: 401 without a token, 403 for drivers and mechanics); deploy smoke test over HTTPS | `tests/unit/test_security.py`; `tests/api/test_admin_mechanics.py`; `deploy-staging.yml` smoke test | **Covered** |
| **NFR-08** Explainability | 100% of active rules carry a source; 100% of assessed services carry assessor and date | RT-18 (seed import check); admin API rejects `assessed` without assessor and date (US-12) | `tests/unit/test_seed.py`; `tests/api/test_admin_mechanics.py` | **Covered** |
| **NFR-09** Availability | Health, reminders and search each at least 99.0% observed availability over the 72 h window, with at least 95% probe coverage (agreed on #39, 14 Dec) | 72 h probe run (#39) with the [metrics procedure](05-availability-reliability.md) | `tools/probe` CSV and report | **Met** on `sha-dcab130`, 10–13 Dec: health 99.93%, reminder 99.72%, search 99.54%, at 100% coverage ([results](09-availability-results.md)) |
| **NFR-10** Maintainability | README build and test steps work on a fresh clone; CI green; the matching and reminder engines at least 90% line coverage | A team member who didn't write the code follows the README on a fresh machine; CI coverage summary | CI coverage report (7 Dec: matching 98%, reminder engine 97%, backend 95%) | Coverage **covered**. Fresh-machine check planned |

**AC-06 manual check (G4, G4d, G4x).** With a test driver that owns a vehicle and maintenance records, cancel once and verify the account stays active. Confirm the dialog explains permanent deletion and requires the current password. Submit with the wrong password and verify the driver can retry. Confirm with the correct password, check the success message, tap OK and verify the app returns to Log in. Verify sign-in fails and re-registration produces an empty garage. The 30-day restoration path is covered by API tests.

Gaps, tracked as issues: the NFR-04 accessibility checks in the Flutter tests (#167). The two proposed targets (NFR-02, NFR-03) go to the team at stand-up; the status column is updated once they're agreed.

## System, usability, and performance

Run the demo workflows end to end with Ama’s demo car, decided in P1-10 (#32): a 2025 Toyota Corolla, petrol sedan, US-market (catalogue `V03`), registered in normal use with her last oil meeting the spec, at 48,000 km. Record her earlier oil and filter service (1 Jun 2026, 40,000 km) and verify the sourced reminder: R01 shows "Up to date" (`state: ok`), due 1 Jun 2027 or 56,093 km, with its source, and R03–R05 show Unknown until their last services are logged ([AT-US02-1b](07-acceptance-cases.md)). Then find brake mechanics in Osu, open a profile and run the demo contact action. Exercise a manual-entry vehicle and an assessment/availability change via admin. Verify readable states with keyboard and screen-reader semantics on a small mobile viewport.

With consent, plan a formative exercise with 5–8 drivers using registration, service logging and search (#147). NFR-03 passes if at least 80% complete registration and reading a reminder unaided. Record anonymised completion, median time to a suitable mechanic, error count and comments. Report sample size, recruitment, and limits. For performance, run 100 sequential calls for reminder and matching endpoints, then 10 concurrent clients for 60 seconds. Report p50/p95, error rate and environment, and compare to the provisional local p95 target of 500 ms. Run the separate 72 h quality measurement using the [metrics procedure](05-availability-reliability.md).

Entry requires a versioned app build, loaded fixtures, endpoints and health check. Before the planned 10 December demo, require passing critical assertions for reminders, matching, access, and all five workflows, with no unresolved critical defects. Run extended testing and measurement during 11–14 December. Record expected/actual result, build ID, evidence and defect ID. Track open issues and retests in GitHub. Any coverage target and latency target remain provisional until the team agrees on them. This outline records planned application tests. See [verification notes](06-steps-and-verification.md) for checks run on the sprint package.
