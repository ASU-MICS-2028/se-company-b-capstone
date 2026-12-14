# Acceptance test cases: US-01, US-02, US-04
**Nkenten AutoCare · Sprint 3 · Isaac · 24 November 2026**

One case per acceptance criterion, taken word for word from the story issues (#53, #54, #55). These cases are run in the browser for P3-20 (#85). Record each run in the results table at the end.

## Test data

| Item | Value |
|---|---|
| New driver | `ama.test+<run>@example.com`, phone `+233 20 000 0001`, password `Demo-pass-2026` |
| Existing driver | `existing.driver@example.com`, already registered before the run |
| Main car (demo car) | 2025 Toyota Corolla, petrol, sedan, US-market, normal use (catalogue `V03`), as decided in P1-10 (#32). Rules R01, R03, R04 and R05 apply; R02 is the dusty-roads oil rule and doesn't. |
| Car without rules | 2014 Toyota Corolla, petrol, sedan (catalogue `V01`, `rules_supported: false`). Used only for the "Schedule unknown" case (AT-US02-1, also covers US-07). |
| Manual car | 2016 Nissan Almera, petrol (not in the catalogue) |
| Odometer | 48,000 km at registration; earlier oil and filter service 1 Jun 2026 at 40,000 km (the 2014 Corolla is registered at 142,000 km) |
| Time zone | Africa/Accra (UTC+0); "today" means the local date |

## US-01 · Sign up (#53)

| ID | Given | When | Then (pass if all hold) |
|---|---|---|---|
| AT-US01-1 | I'm a new driver on the Sign up screen with valid details | I submit the form | I'm logged in without a separate login step · I land on the garage screen · it shows the empty state with no vehicles · reloading the page keeps me logged in |
| AT-US01-2 | An account with `existing.driver@example.com` already exists | I sign up again with that email | The message reads exactly "An account with this email exists," · I'm not logged in · no second account exists (logging in as the existing driver shows their original garage; the API returned `409 account_exists`) |
| AT-US01-3 | An account already exists with phone `+233 20 000 0001` | I sign up with a new email and the same phone typed the local way, `020 000 0001`, with Ghana (+233) chosen in the country picker | Sign-up is blocked · the message reads exactly "An account with this phone number exists" · I'm not logged in · no second account exists (both numbers normalise to `+233200000001`; the API returned `409 account_exists` with `field: phone`; D-003, D-004) |

## US-02 · Register vehicle (#54)

| ID | Given | When | Then (pass if all hold) |
|---|---|---|---|
| AT-US02-1 | I'm logged in, and the 2014 Corolla petrol sedan is in the catalogue (`V01`) | I enter its make, model, year, powertrain and an odometer of 142,000 km, then save | The car appears in my garage · it's linked to catalogue `V01` (the API response has `catalogue_id: "V01"`) · because `V01` has no supported rules, no rule activates and each reminder shows "Schedule unknown" with a manual or mechanic link (rule spec, RT-12), never a guessed schedule |
| AT-US02-2 | I'm logged in, and a 2016 Nissan Almera isn't in the catalogue | I enter it and save | The car is saved and appears in my garage · it's marked as manual (`catalogue_id` is null) · I'm told reminders may be limited |
| AT-US02-1b | I'm logged in, and the 2025 Corolla petrol sedan, US-market, is in the catalogue (`V03`, rules R01–R05) | I register it with market US, body style sedan, in normal use, last oil meeting the spec, the handbook confirmed, at 48,000 km, then log its earlier oil and filter service: 1 Jun 2026, 40,000 km, specified oil | The car is linked to `V03` and its reminders are supported (`reminder_support: "supported"`) (without the handbook confirmation no rule applies and the car shows as limited: rule spec, applicability) · the earlier service saves without a lower-mileage prompt (D-006) · the oil reminder (R01) shows **Up to date** (`state: ok`), due 1 Jun 2027 or 56,093 km, whichever comes first, with its threshold and source (rule spec worked example) · R03, R04 and R05 show **Unknown** with a prompt to log their last service, because no service anchors them yet (rule spec, evaluation steps 3–4) · no card shows "Schedule unknown" · R02 doesn't appear (normal use). Until the reminder screen ships (US-05, #56), check `GET /api/v1/vehicles/{id}/reminders` |
| AT-US02-3a | I'm on the Register vehicle form | I enter an odometer of `-5` and press save | Save is blocked · a message explains the odometer can't be negative · no vehicle is created |
| AT-US02-3b | I'm on the Register vehicle form | I leave the odometer blank and press save | Save is blocked · a message asks for the odometer reading · no vehicle is created |
| AT-US02-3c | I'm on the Register vehicle form | I enter an odometer of `1000001`, then (separately) `1.5`, and press save | Save is blocked each time · a message explains the odometer must be whole kilometres from 0 to 1,000,000 · no vehicle is created (D-002) |

## US-04 · Log service (#55)

Before these cases, register the main car (2025 Corolla, `V03`) at 48,000 km and log one earlier service: oil and filter, 1 Jun 2026, 40,000 km. This back-dated service must save without a lower-mileage prompt, because it is only compared with readings on or before 1 Jun 2026 (D-006). The car's current mileage remains 48,000 km.

| ID | Given | When | Then (pass if all hold) |
|---|---|---|---|
| AT-US04-1 | I have a saved car with one logged service | I log an oil and filter service dated today at 48,000 km, with a note | Both services appear in the history, **newest first** · the new entry shows date, mileage, type and note as entered |
| AT-US04-2 | The car's latest logged mileage is 48,000 km | I log a service dated today at 46,000 km | Before saving, I'm asked to confirm the lower mileage, not blocked (D-001) · **cancel:** nothing is saved · **confirm:** the service is saved (the API returned `409 odometer_lower_than_latest`, then accepted with `confirm_lower: true`) |
| AT-US04-3 | I have a saved car | I log a service dated tomorrow | Save is blocked with a message · nothing is saved (the API returned `400 future_date`) · *boundary:* a service dated today is accepted |
| AT-US04-4 | The car's latest reading is 48,000 km, dated yesterday | I log a service dated today at 98,000 km (+50,000 km in one day, above 1,000 km per day) | Before saving, I'm asked to confirm the large jump, the same way as for lower mileage · **cancel:** nothing is saved · **confirm:** the service is saved (D-002) |

## Decisions applied

The three open questions from the first draft were answered on #88 and logged in the [requirements decision log](../requirements/decisions.md) (#98):

1. **Duplicate phone** is blocked with `409 account_exists`, "An account with this phone number exists". Local and E.164 forms are the same number (D-003, D-004). Covered by AT-US01-3.
2. **Positive reminder path** is covered by AT-US02-1b with the 2025 Corolla (`V03`), which #32 has since chosen as the demo car and is now the main test car throughout.
3. **Lower mileage** is confirmed, not rejected (D-001). AT-US04-2 already followed this. Odometer input checks (D-002) are covered by AT-US02-3c and AT-US04-4, and back-dated services (D-006) by the US-04 setup and AT-US02-1b.

## Results

The rows below are the **API-level run** of 10 Dec 2026 (local server, freshly seeded). The in-app run on the Flutter screens (#118–#120) is still to do for #85; record it as new rows with the device and build.

| ID | Date | Build | Result | Evidence | Defect |
|---|---|---|---|---|---|
| AT-US01-1 | 2026-12-10 | API, `dev` `955fe4b` | Pass | `201`, token returned, `/me` 200, garage empty | – |
| AT-US01-2 | 2026-12-10 | API, `dev` `955fe4b` | Pass | `409 account_exists` "An account with this email exists"; original login 200 | – |
| AT-US01-3 | 2026-12-10 | API, `dev` `955fe4b` | Pass | local `0…` form of an existing `+233…` number → `409 account_exists`, "An account with this phone number exists", `field: phone` | – |
| AT-US02-1 | 2026-12-10 | API, `dev` `955fe4b` | Pass | `catalogue_id: V01`, `limited`; reminders `schedule: unknown`, card links to the manual | – |
| AT-US02-1b | 2026-12-10 | API, `dev` `955fe4b` | Pass | with the handbook confirmed: `V03`, `supported`; back-dated service `201`; R01 `ok`, due 2027-06-01 / 56,093.44 km; R03–R05 `unknown`; no R02 | – |
| AT-US02-2 | 2026-12-10 | API, `dev` `955fe4b` | Pass | `catalogue_id: null`, `limited` | – |
| AT-US02-3a | 2026-12-10 | API, `dev` `955fe4b` | Pass | `-5` → `422`, field `odometer_km`; no vehicle created | – |
| AT-US02-3b | 2026-12-10 | API, `dev` `955fe4b` | Pass | missing → `422`, field `odometer_km`; no vehicle created | – |
| AT-US02-3c | 2026-12-10 | API, `dev` `955fe4b` | Pass | `1000001` and `1.5` → `422`, field `odometer_km`; no vehicle created | – |
| AT-US04-1 | 2026-12-10 | API, `dev` `955fe4b` | Pass | `201`; history has 2 entries, newest first, with the note | – |
| AT-US04-2 | 2026-12-10 | API, `dev` `955fe4b` | Pass | `409 odometer_lower_than_latest`, nothing saved; `confirm_lower: true` → `201` | – |
| AT-US04-3 | 2026-12-10 | API, `dev` `955fe4b` | Pass | tomorrow → `400 future_date`, nothing saved; today → `201` | – |
| AT-US04-4 | 2026-12-10 | API, `dev` `955fe4b` | Pass | +50,000 km → `409 odometer_jump_unusual`, nothing saved; `confirm_jump: true` → `201`. Registration reading was today, not yesterday; the API counts it as one day | – |
