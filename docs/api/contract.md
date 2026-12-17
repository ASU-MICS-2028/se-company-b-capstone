# API contract v1

**Status:** draft for team review (#11). Implemented: auth (#49), catalogue and vehicles (#50). · **Base path:** `/api/v1` · **Live spec:** Swagger at http://localhost:8000/docs (OpenAPI at `/openapi.json`)

Apart from auth and vehicles, every route below exists in the backend as a **stub** with real request/response schemas that returns example data. Real logic lands in the issue named per endpoint. Frontend work (#51) can build against the stubs now. The Pydantic schemas in `backend/app/modules/*/schemas.py` are the source of truth; if this page and Swagger disagree, Swagger wins and this page gets fixed.

## Conventions

- **JSON**, `snake_case` keys, UTF-8.
- **Dates** ISO 8601: `date` = `YYYY-MM-DD`; `datetime` = UTC with offset (`2026-11-23T06:00:00Z`). Datetimes sent without an offset are rejected. The reminder engine evaluates calendar dates in `Africa/Accra`.
- **Distance** in kilometres. Decimals are JSON numbers; exact thresholds keep their fraction (`16093.44`). **Odometer inputs are whole km, 0–1,000,000** (Elise, #68).
- **Auth:** `Authorization: Bearer <token>` from `/auth/login` or `/auth/register`. Roles: `driver`, `mechanic`, `admin`. Auth and vehicle endpoints are real (#49, #50). The other routes are still stubs that accept the header without checking it, and each gets `CurrentUser` / `require_role(...)` when its logic lands.
- **Ownership:** a driver only ever sees their own vehicles. Another user's vehicle returns **404**, not 403, so IDs don't leak.
- **Pagination** on growing lists: `?page=1&page_size=20` (max 100). Response:

  ```json
  {"items": [], "page": 1, "page_size": 20, "total": 0}
  ```

- **Errors** always use one shape:

  ```json
  {"error": {"code": "unknown_neighbourhood", "message": "Neighbourhood not supported", "details": {"suggestions": ["Osu", "Labone"]}}}
  ```

  | Status | `code` | When |
  |---|---|---|
  | 400 | domain code, e.g. `unsupported_service`, `unknown_neighbourhood`, `future_date`, `unknown_catalogue_id`, `no_owner_phone`, `invalid_code` | well-formed request the domain rejects |
  | 401 | `unauthorized`, `invalid_credentials` | missing/invalid token, bad login |
  | 403 | `forbidden`, `verification_required` | wrong role, or the sign-up code hasn't been entered |
  | 404 | `not_found` | missing, not yours, suspended or hidden |
  | 409 | `account_exists`, `odometer_lower_than_latest`, `odometer_jump_unusual`, `odometer_higher_than_later`, `request_closed`, `request_cancelled`, `request_pending`, `listing_paused`, `last_owner`, `cannot_remove_self`, `account_active`, `staff_removed` | duplicate account, mileage requires confirmation, or the job request or listing no longer allows the action, or a staff change that isn't allowed |
  | 410 | `invite_expired` | mechanic or staff invite code already used, replaced or past its expiry |
  | 410 | `code_expired` | sign-up or reset code expired, used up or replaced |
  | 429 | `too_many_codes`, `too_many_attempts` (`details.retry_after` seconds), `daily_limit` | codes requested too often, 5 wrong passwords in a row, or a driver's 4th real job request in 24 hours |
  | 422 | `validation_error` (`details` = list of `{loc, msg}`) | malformed input |

- **Enums** (from G&I's seed): powertrain `petrol|diesel|hybrid|plug_in_hybrid|electric`; body style `sedan|hatchback|suv|other|unknown`; source market `US|CA|GH|OTHER|UNKNOWN`; driving condition `normal|primarily_dirt_or_dusty|other_special_use|unknown`; reminder state `ok|approaching|overdue|unknown`; availability `available|busy|unavailable|unknown`; verification `assessed|self_reported|pending`.

## Endpoint index

| Method | Path | Purpose | Auth | Story · screen |
|---|---|---|---|---|
| `POST` | `/api/v1/auth/register` | Register | none | US-01 · Sign up |
| `POST` | `/api/v1/auth/login` | Log in | none | US-01 |
| `POST` | `/api/v1/auth/verify/send` | Send a new sign-up code | signed in | A8 · Confirm |
| `POST` | `/api/v1/auth/verify` | Confirm the account | signed in | A8 · Confirm |
| `POST` | `/api/v1/auth/password/forgot` | Send a reset code | none | A9 · Reset password |
| `POST` | `/api/v1/auth/password/reset` | Set a new password | none | A9 · Reset password |
| `POST` | `/api/v1/auth/refresh` | Stay signed in | none (refresh token) | all screens |
| `POST` | `/api/v1/auth/logout` | Sign this device out | none (refresh token) | Account |
| `GET` | `/api/v1/auth/me` | Current user | any | all screens |
| `DELETE` | `/api/v1/auth/me` | Delete or schedule deletion of own account | driver | G4, G4d, G4x · AC-06 |
| `GET` | `/api/v1/vehicle-models` | List catalogue | none | US-02 · Register vehicle |
| `GET` | `/api/v1/vehicles` | List my vehicles | driver | US-01 (empty garage), US-02 |
| `POST` | `/api/v1/vehicles` | Register vehicle | driver | US-02, US-03 · Register vehicle |
| `GET` | `/api/v1/vehicles/{vehicle_id}` | Get vehicle | owner | US-02 |
| `PATCH` | `/api/v1/vehicles/{vehicle_id}` | Update vehicle | owner | US-02 |
| `DELETE` | `/api/v1/vehicles/{vehicle_id}` | Delete vehicle | owner | AC-06 |
| `PUT` | `/api/v1/vehicles/{vehicle_id}/photo` | Upload car photo | owner | US-02, US-19 · C5 |
| `GET` | `/api/v1/vehicles/{vehicle_id}/photo` | Car photo | owner | US-19 · B4 |
| `DELETE` | `/api/v1/vehicles/{vehicle_id}/photo` | Remove car photo | owner | US-19 |
| `GET` | `/api/v1/vehicles/{vehicle_id}/service-logs` | Service history | owner | US-04 · Log service |
| `POST` | `/api/v1/vehicles/{vehicle_id}/service-logs` | Log service | owner | US-04 · Log service |
| `GET` | `/api/v1/vehicles/{vehicle_id}/odometer-readings` | Odometer history | owner | US-02 |
| `POST` | `/api/v1/vehicles/{vehicle_id}/odometer-readings` | Record odometer | owner | US-02, US-05 |
| `GET` | `/api/v1/vehicles/{vehicle_id}/reminders` | Reminder view | owner | US-05, US-06, US-07 · Reminder view |
| `POST` | `/api/v1/vehicles/{vehicle_id}/reminders/{rule_id}/snooze` | Snooze | owner | Reminder view |
| `POST` | `/api/v1/vehicles/{vehicle_id}/reminders/{rule_id}/complete` | Mark done | owner | US-04, US-05 |
| `GET` | `/api/v1/vehicles/{vehicle_id}/minder-prompts` | List Minder prompts | owner | RT-15 · Reminder view |
| `POST` | `/api/v1/vehicles/{vehicle_id}/minder-prompts` | Report Minder prompt | owner | RT-15 · Reminder view |
| `POST` | `/api/v1/vehicles/{vehicle_id}/minder-prompts/{prompt_id}/clear` | Clear Minder prompt | owner | RT-15 |
| `GET` | `/api/v1/service-categories` | Service list | none | US-08 · Mechanic search |
| `GET` | `/api/v1/neighbourhoods` | Neighbourhood list | none | US-08, US-09 |
| `GET` | `/api/v1/mechanics/search` | Search | none | US-08, US-09, US-10 · Mechanic search |
| `GET` | `/api/v1/mechanics/{mechanic_id}` | Mechanic profile | none | US-11 · Mechanic profile |
| `PUT` | `/api/v1/mechanics/{mechanic_id}/availability` | Report availability | mechanic (own) or admin | US-13, US-27 · M2, M3 |
| `GET` | `/api/v1/mechanic/listing` | My listing | mechanic | US-13, US-27 · M1–M3 |
| `POST` | `/api/v1/mechanics/{mechanic_id}/requests` | Request service | driver | US-24 · F11, F12 |
| `GET` | `/api/v1/me/requests` | My sent requests | driver | US-24 · My requests |
| `POST` | `/api/v1/me/requests/{request_id}/cancel` | Cancel my request | driver (own) | US-24 · My requests |
| `POST` | `/api/v1/me/devices` | Register for push | any signed-in user | US-24, US-25, US-26 |
| `DELETE` | `/api/v1/me/devices/{token}` | Stop push | any signed-in user | US-24, US-25, US-26 |
| `GET` | `/api/v1/mechanic/requests` | My requests | mechanic (own) | US-24 · M4, M4e, M7 |
| `POST` | `/api/v1/mechanic/requests/{request_id}/accept` | Accept request | mechanic (own) | US-25 · M5 |
| `POST` | `/api/v1/mechanic/requests/{request_id}/decline` | Decline request | mechanic (own) | US-26 · M6 |
| `POST` | `/api/v1/auth/invites/check` | Check invite code | none | US-23 · M0 |
| `POST` | `/api/v1/auth/invites/accept` | Set password from invite | none | US-23 · M0 |
| `POST` | `/api/v1/admin/mechanics` | Add a mechanic | owner or reviewer | US-28 · H6, H6s |
| `POST` | `/api/v1/admin/mechanics/{mechanic_id}/invite` | New invite code | owner or reviewer | US-23 · H6s |
| `GET` | `/api/v1/admin/mechanics` | List listings | admin | Admin: review |
| `GET` | `/api/v1/admin/mechanics/{mechanic_id}` | Listing detail | admin | MT-14 |
| `PUT` | `/api/v1/admin/mechanics/{mechanic_id}/assessment` | Update assessment | admin | US-12, US-14 · Admin: review |
| `GET` | `/api/v1/admin/mechanics/{mechanic_id}/complaints` | List complaints | admin | US-14 · Admin: complaints |
| `POST` | `/api/v1/admin/mechanics/{mechanic_id}/complaints` | Record complaint | admin | US-14 |
| `PATCH` | `/api/v1/admin/complaints/{complaint_id}` | Respond / resolve | admin | US-14 |
| `GET` | `/api/v1/admin/staff` | List staff | owner | #226 · Staff |
| `POST` | `/api/v1/admin/staff` | Issue a staff account | owner | #226 · Staff |
| `PATCH` | `/api/v1/admin/staff/{user_id}` | Change staff role | owner | #226 · Staff |
| `DELETE` | `/api/v1/admin/staff/{user_id}` | Remove access | owner | #226 · Staff |
| `POST` | `/api/v1/admin/staff/{user_id}/invite` | New one-time code | owner | #226 · Staff |
| `POST` | `/api/v1/auth/staff-invites/check` | Check a staff code | none | #226 · Set your password |
| `POST` | `/api/v1/auth/staff-invites/accept` | Set password from a staff code | none | #226 · Set your password |
| `GET` | `/api/v1/admin/users` | Users (masked) | owner | #226 · Users |
| `GET` | `/api/v1/admin/usage` | Usage counts | any staff role | #226 · Usage, Overview |
| `POST` | `/api/v1/ussd` | USSD screens | gateway signature | US-22 · USSD (U1–U9) |
| `POST` | `/api/v1/assistant/messages` | Assistant chat turn | any | AutoCare assistant |
| `GET` | `/api/v1/admin/assistant/usage` | Assistant usage | admin | Admin: assistant usage |

## Seed fields → API (#35)

| Seed field | Exposed as |
|---|---|
| rule `applicability[]` (market, years, powertrain, body style) | Matched against `VehicleIn` `source_market`, `model_year`, `powertrain`, `body_style`; result shown as `VehicleOut.reminder_support` and `VehicleReminders.schedule` |
| rule `source_miles`, `interval_km`, `interval_months` (nullable) | `ReminderOut.interval_km` (exact), `interval_months`; null = dimension not used |
| rule sources | `ReminderOut.sources[]` |
| `condition_input_note` inputs | `VehicleIn.driving_condition`, `regular_dusty_gravel_or_visible_soot` (Honda R10), `last_oil_meets_spec`; `ServiceLogIn.oil_meets_spec`, `minder_reset_on` |
| rule `search_service` (matching spec, "Reminder to search mapping") | `ReminderOut.search_service`, used as `service` for `/mechanics/search`; null = no "Find a mechanic" action |
| Dashboard prompts (rule spec, RT-15) | `/vehicles/{vehicle_id}/minder-prompts` |
| mechanic `services[].verification` | `SearchResult.service_verification`; profile `assessed_services` vs `other_services` |
| `service_radius_km` | `MechanicProfile.service_radius_km` (filtering happens server-side) |
| `availability_status`, `availability_updated_at` | `AvailabilityOut` (`status` effective after the 24 h rule, `reported_status`, `reported_at`) |
| `assessment_status`, `assessed_on`, `assessor`, `assessment_basis` | Profile and admin listing |
| (no seed field; set by admins) per-service `basis` | `services[].basis` on profile and admin listing; seeded as `null` |
| `suspension_reason`, `published` | Admin listing only; drivers get 404 |
| `is_demo`, `contact_mode` | `SearchResult.is_demo`, `MechanicProfile.contact` (demo dialog, never a phone number) |
| `lat`/`lng`, neighbourhood centroids | Not exposed; only `distance_km` |
| `test_purpose`, `seed_reference_time` | Not exposed (fixture/test only) |

## Decisions (Elise, #68 review)

- **Mileage confirmation (D-001, D-002, D-006, D-010):** `409 odometer_lower_than_latest` asks the driver to confirm with `confirm_lower: true`. A confirmed reading becomes current when it is the newest. An increase of more than 1,000 km per elapsed Africa/Accra calendar day returns `409 odometer_jump_unusual` unless `confirm_jump: true`. Same-day readings use one day. Both checks use the previous reading for that point in the vehicle's history. Both errors include `details.latest_odometer_km` for the comparison reading. A backdated reading higher than the next later reading returns `409 odometer_higher_than_later` (with `details.later_odometer_km`) unless `confirm_jump: true` (#144).
- **Phone:** a country picker defaulting to Ghana, stored as E.164. A local `0…` number is accepted for Ghana (#91).
- **Snooze:** at most 30 days, and overdue reminders can't be snoozed (risk R-12). *Alice to add snooze to US-05/US-06.*
- **Odometer update screen:** `POST /odometer-readings` has no story or screen yet. *Alice and Elise to add one.*

## Open questions

- **Air-filter search links:** R05, R08 and R10 have no `search_service` until a matching category exists. *Germain to confirm.*

## Auth

### POST `/api/v1/auth/register` — Register

- **Purpose:** Create a **driver** account with email **or** phone (spaces in the phone are ignored) and log in. A `role` in the body is ignored; admins and mechanics are created with `python -m app.modules.auth.cli`.
- **Auth:** none
- **Supports:** US-01 · Sign up
- **Implemented in:** #49 (done)
- **Success:** `201`
- **Errors:** 422 `validation_error` (neither email nor phone, non-international phone, password under 8, blank name) · 409 `account_exists` ("An account with this email exists" / "...phone number exists")

Request:

```json
{
  "full_name": "Ama Mensah",
  "email": "ama@example.com",
  "phone": "024 123 4567",
  "phone_country": "GH",
  "password": "Demo-pass-2026"
}
```

Response:

```json
{
  "access_token": "eyJzdWIiOjEsInJvbGUiOiJkcml2ZXIi...signature",
  "token_type": "bearer",
  "expires_in": 43200,
  "refresh_token": "u3Jx…",
  "user": {
    "id": 1,
    "full_name": "Ama Mensah",
    "email": "ama@example.com",
    "phone": "+233241234567",
    "role": "driver"
  }
}
```

### POST `/api/v1/auth/login` — Log in

- **Purpose:** Exchange email-or-phone + password for a bearer token (`expires_in` seconds, default 12 h).
- **Auth:** none
- **Supports:** US-01
- **Implemented in:** #49 (done)
- **Success:** `200`
- **Errors:** 401 `invalid_credentials` (same response for an unknown account, an expired deletion window or an incorrect password). When correct credentials match a driver inside their 30-day window, return 409 `account_pending_deletion`. To explicitly restore the account, send the same credentials with `"restore_account": true` before the deadline. A successful restoration returns a fresh token and preserves the existing records.

Request:

```json
{
  "login": "ama@example.com",
  "password": "Demo-pass-2026"
}
```

Response:

```json
{
  "access_token": "eyJzdWIiOjEsInJvbGUiOiJkcml2ZXIi...signature",
  "token_type": "bearer",
  "expires_in": 43200,
  "refresh_token": "u3Jx…",
  "user": {
    "id": 1,
    "full_name": "Ama Mensah",
    "email": "ama@example.com",
    "phone": "+233241234567",
    "role": "driver"
  }
}
```

### Sign-up codes and password reset (OTP)

With `REQUIRE_VERIFICATION=true` (off by default; switched on per environment once a test code has arrived), new accounts confirm they own their phone or email with a **6-digit code**: by SMS through the shared toolkit (#204) when they gave a phone, otherwise by email (SMTP). Until then `user.verified` is `false`, `GET /auth/me` and the routes below work, and every other route answers **403 `verification_required`**. Accounts made before this, by the admin CLI, or by a mechanic invite count as confirmed.

- Codes last **10 minutes** and allow **5 wrong tries**. A new code replaces the old one.
- **60 s** between codes and at most **5 an hour** per account: 429 `too_many_codes` with `details.retry_after` (seconds).
- SMS codes for all users together stop at `CODE_SMS_DAILY_LIMIT` (20) a day, so the toolkit's 50 texts still cover job requests. Past it, sending a code is 429 `too_many_codes`.
- Only an HMAC of each code is stored.
- **Sign-up:** `POST /auth/register` sends the first code. Sign-up is never refused for lack of a code: if that channel can't send on this server (no toolkit keys, no `SMTP_*` for an email-only account, or today's SMS codes are used up) the account is created already confirmed. On a laptop (`APP_ENV=dev`) codes are logged instead.
- **Emails** (accounts with an email address): codes come in a branded HTML email with a plain-text copy. Confirming the account also sends a welcome email, and `POST /auth/password/reset` always sends a "your password was changed" notice. Images are attached inline from the toolkit's storage, so there are no external image links.
- **Log-in throttling:** 5 wrong passwords in a row lock that account's log-in for 5 minutes: 429 `too_many_attempts` with `details.retry_after`.

#### POST `/api/v1/auth/verify/send` — Send a new sign-up code

- **Auth:** signed in (unconfirmed is fine) · **Success:** `202` `{"channel": "sms", "sent_to": "+233 •••• 4567", "resend_after": 60}`
- **Errors:** 409 `already_verified` · 429 `too_many_codes` · 503 `sms_unavailable` / `email_unavailable`

#### POST `/api/v1/auth/verify` — Confirm the account

- **Auth:** signed in · **Request:** `{"code": "123456"}` · **Success:** `200`, the user with `"verified": true`
- **Errors:** 400 `invalid_code` (`details.tries_left`) · 410 `code_expired` (expired, out of tries, or replaced) · 409 `already_verified`

#### POST `/api/v1/auth/password/forgot` — Send a reset code

- **Auth:** none · **Request:** `{"login": "024 123 4567"}` (email or phone)
- **Success:** always `202` with no body, whether or not the account exists, so it can't be used to find out who has an account. Rate limits apply silently.

#### POST `/api/v1/auth/password/reset` — Set a new password

- **Auth:** none · **Request:** `{"login": "024 123 4567", "code": "123456", "password": "New-pass-2026"}`
- **Success:** `200`, the same shape as log-in. Every other device is signed out (all refresh tokens revoked), log-in is unlocked, and the account counts as confirmed.
- **Errors:** 400 `invalid_code` (also for an unknown login) · 410 `code_expired` · 422 (password under 8)

### POST `/api/v1/auth/refresh` — Stay signed in

- **Purpose:** The access token lasts 12 hours (`expires_in`). Log-in, sign-up and this route also return a `refresh_token` that lasts 30 days (`REFRESH_TTL_DAYS`). When an authenticated call gets `401`, the app sends the refresh token here once, stores the new pair, and retries the call. Each refresh token works **once**: using it revokes it and returns the next one, so a device stays signed in for as long as it's used at least every 30 days. Reusing an already-used token revokes that device's whole chain (only a stolen copy would do that). Only a SHA-256 hash is stored.
- **Auth:** none; the refresh token is the credential.
- **Success:** `200`, the same shape as log-in.
- **Errors:** `401 invalid_refresh_token` (unknown, expired, revoked or reused): the app clears its tokens and shows sign-in.

Request: `{"refresh_token": "u3Jx…"}`

### POST `/api/v1/auth/logout` — Sign this device out

- **Purpose:** Revokes this device's refresh token chain. Other devices stay signed in. Access tokens are stateless, so one already issued keeps working until it expires (up to `TOKEN_TTL_MINUTES`, 12 hours by default) even after logout. The app deletes it from the phone at logout.
- **Auth:** none; the refresh token is the credential.
- **Success:** `204`, also for an unknown token.

Request: `{"refresh_token": "u3Jx…"}`

### GET `/api/v1/auth/me` — Current user

- **Purpose:** Who am I, and which role.
- **Auth:** any
- **Supports:** all screens
- **Implemented in:** #49 (done)
- **Success:** `200`
- **Errors:** 401 `unauthorized` (missing, invalid or expired token)

Response:

```json
{
  "id": 1,
  "full_name": "Ama Mensah",
  "email": "ama@example.com",
  "phone": "+233241234567",
  "role": "driver"
}
```


### DELETE `/api/v1/auth/me` — Delete driver account

- **Auth:** Driver bearer token. The token identifies the account to delete.
- **Supports:** NFR-06, AC-06, D-014 (#168)
- **Request:** `{"password":"current-password","mode":"immediate"}` or the same body with `"mode":"grace_period"`.
- **Success:** `200 OK`. Immediate deletion returns `{"status":"deleted","deletion_due_at":null}`. The grace period returns `{"status":"scheduled","deletion_due_at":"2027-01-14T10:00:00Z"}` with the account's actual UTC deadline.
- **Errors:** 400 `incorrect_password`, 401 `unauthorized`, 403 `forbidden` for non-drivers, 409 `account_changed` if another request already changed the account, or 422 for an invalid body.

Flutter sends `mode: "immediate"`. The grace period is available through the API. Both modes revoke all existing access and refresh tokens. During the grace period the driver can restore only through the explicit login flow above. The API checks for expired accounts at startup and once per minute while running. Restoration closes at the deadline even if the next purge has yet to run. Registration also processes expired accounts so the driver can reuse their email or phone after deletion.

Permanent deletion cascades to the driver's vehicles, odometer readings, service logs, reminder snoozes and Minder prompts. It also requests deletion of the vehicles’ photos from toolkit storage after the database commit. Anonymised mechanic audit events retain the listing, field and timestamp. They return `actor_id: null`, `actor_deleted: true` and null change values.

## Vehicle catalogue

### GET `/api/v1/vehicle-models` — List catalogue

- **Purpose:** Picker for register-vehicle. Optional case-insensitive `make`, `model` filters. Not paginated (8 rows).
- **Auth:** none
- **Supports:** US-02 · Register vehicle
- **Implemented in:** #50 (done)
- **Success:** `200`
- **Errors:** —

Response:

```json
[
  {
    "catalogue_id": "V01",
    "make": "Toyota",
    "model": "Corolla",
    "year_from": 2014,
    "year_to": 2018,
    "powertrains": [
      "petrol"
    ],
    "rules_supported": false,
    "note": "Catalogue entry only. Match an owner handbook before enabling a schedule."
  }
]
```


## Vehicles

### GET `/api/v1/vehicles` — List my vehicles

- **Purpose:** Caller's own vehicles only. Paginated. A new driver gets `items: []` (empty garage).
- **Auth:** driver
- **Supports:** US-01 (empty garage), US-02
- **Implemented in:** #50 (done)
- **Success:** `200`
- **Errors:** 401

Response:

```json
{
  "items": [
    {
      "id": 1,
      "catalogue_id": "V03",
      "make": "Toyota",
      "model": "Corolla",
      "model_year": 2025,
      "powertrain": "petrol",
      "body_style": "sedan",
      "source_market": "US",
      "driving_condition": "normal",
      "regular_dusty_gravel_or_visible_soot": null,
      "last_oil_meets_spec": true,
      "handbook_confirmed": true,
      "nickname": null,
      "photo_updated_at": null,
      "reminder_support": "supported",
      "latest_odometer_km": 48000.0,
      "latest_odometer_at": "2026-11-29T12:06:09.336938Z"
    }
  ],
  "page": 1,
  "page_size": 20,
  "total": 1
}
```

### POST `/api/v1/vehicles` — Register vehicle

- **Purpose:** Create a vehicle and its first odometer reading. Without `catalogue_id`, the server matches make + model + year + powertrain against the catalogue (case-insensitive) and stores the catalogue spelling; no match = manual car (`catalogue_id: null`). `reminder_support` is `supported` only when a rule's applicability matches the exact market, year, powertrain and body style; otherwise `limited`, which drives the "reminders may be limited" message.
- **Auth:** driver
- **Supports:** US-02, US-03 · Register vehicle
- **Implemented in:** #50 (done)
- **Success:** `201`
- **Errors:** 401 · 422 (odometer missing, fractional, negative or over 1,000,000; blank make/model; bad enum) · 400 `unknown_catalogue_id`, `catalogue_mismatch` (explicit `catalogue_id` doesn't cover the car)

Request:

```json
{
  "make": "Toyota",
  "model": "Corolla",
  "model_year": 2025,
  "powertrain": "petrol",
  "body_style": "sedan",
  "source_market": "US",
  "driving_condition": "normal",
  "last_oil_meets_spec": true,
  "handbook_confirmed": true,
  "odometer_km": 48000
}
```

Response:

```json
{
  "id": 1,
  "catalogue_id": "V03",
  "make": "Toyota",
  "model": "Corolla",
  "model_year": 2025,
  "powertrain": "petrol",
  "body_style": "sedan",
  "source_market": "US",
  "driving_condition": "normal",
  "regular_dusty_gravel_or_visible_soot": null,
  "last_oil_meets_spec": true,
  "handbook_confirmed": true,
  "nickname": null,
  "photo_updated_at": null,
  "reminder_support": "supported",
  "latest_odometer_km": 48000.0,
  "latest_odometer_at": "2026-11-29T12:06:09.336938Z"
}
```

### GET `/api/v1/vehicles/{vehicle_id}` — Get vehicle

- **Purpose:** One vehicle.
- **Auth:** owner
- **Supports:** US-02
- **Implemented in:** #50 (done)
- **Success:** `200`
- **Errors:** 401 · 404 if missing **or** owned by someone else

Response:

```json
{
  "id": 1,
  "catalogue_id": "V03",
  "make": "Toyota",
  "model": "Corolla",
  "model_year": 2025,
  "powertrain": "petrol",
  "body_style": "sedan",
  "source_market": "US",
  "driving_condition": "normal",
  "regular_dusty_gravel_or_visible_soot": null,
  "last_oil_meets_spec": true,
  "handbook_confirmed": true,
  "nickname": null,
  "photo_updated_at": null,
  "reminder_support": "supported",
  "latest_odometer_km": 48000.0,
  "latest_odometer_at": "2026-11-29T12:06:09.336938Z"
}
```

### PATCH `/api/v1/vehicles/{vehicle_id}` — Update vehicle

- **Purpose:** Change configuration fields used by rule matching; `reminder_support` is recomputed. `null` for a required field (e.g. `body_style`) is ignored. Odometer goes through odometer-readings.
- **Auth:** owner
- **Supports:** US-02
- **Implemented in:** #50 (done)
- **Success:** `200`
- **Errors:** 401 · 404 · 422

Request:

```json
{
  "nickname": "Blue"
}
```

Response:

```json
{
  "id": 1,
  "catalogue_id": "V03",
  "make": "Toyota",
  "model": "Corolla",
  "model_year": 2025,
  "powertrain": "petrol",
  "body_style": "sedan",
  "source_market": "US",
  "driving_condition": "normal",
  "regular_dusty_gravel_or_visible_soot": null,
  "last_oil_meets_spec": true,
  "handbook_confirmed": true,
  "nickname": "Blue",
  "photo_updated_at": null,
  "reminder_support": "supported",
  "latest_odometer_km": 48000.0,
  "latest_odometer_at": "2026-11-29T12:06:09.336938Z"
}
```

### DELETE `/api/v1/vehicles/{vehicle_id}` — Delete vehicle

- **Purpose:** Deletes the vehicle with its readings, logs, snoozes and Minder prompts.
- **Auth:** owner
- **Supports:** AC-06
- **Implemented in:** #50 (done)
- **Success:** `204`
- **Errors:** 401 · 404


**Toolkit limits (#204):** the shared toolkit allows each app **50 SMS a day** and **100 MB of storage**. Past the SMS limit, texts are skipped: the action they belong to still succeeds, and nothing is retried. Past the storage limit, an upload gets `503 storage_unavailable` ("Photo upload isn't available right now") and the car keeps its current photo or illustration.

### PUT `/api/v1/vehicles/{vehicle_id}/photo` — Upload car photo

- **Purpose:** Stores or replaces the car's photo in the shared toolkit's storage (#204). The **request body is the image itself**, not JSON or a form. The server checks the file's own bytes, so a wrong `Content-Type` doesn't matter. The photo is private: it's never given a public link, and only the owner can fetch it.
- **Auth:** owner
- **Supports:** US-02, US-19 · C5
- **Implemented in:** #204
- **Success:** `200` with the vehicle, where `photo_updated_at` is now set
- **Errors:** 400 `invalid_content_length` (a `Content-Length` that isn't a number) · 401 · 404 not yours · 413 `photo_too_large` (over 5 MB) · 415 `unsupported_photo` (not JPEG, PNG or WebP) · 503 `storage_unavailable` (storage not configured in this environment, or down)

```http
PUT /api/v1/vehicles/1/photo
Authorization: Bearer <token>
Content-Type: image/jpeg

<jpeg bytes>
```

### GET `/api/v1/vehicles/{vehicle_id}/photo` — Car photo

- **Purpose:** The image bytes, with its own `Content-Type` and `Cache-Control: private, max-age=86400`. Load it with the bearer token, for example `Image.network(url, headers: {...})`. Add `?v=<photo_updated_at>` so a new photo isn't served from the cache.
- **Auth:** owner
- **Supports:** US-19 · B4
- **Success:** `200` image
- **Errors:** 401 · 404 not yours or no photo (show the illustration) · 503 `storage_unavailable`

### DELETE `/api/v1/vehicles/{vehicle_id}/photo` — Remove car photo

- **Purpose:** Removes the photo, and the garage goes back to the illustration (US-19). Deleting the car also deletes its photo.
- **Auth:** owner
- **Success:** `200` with the vehicle, where `photo_updated_at` is `null`
- **Errors:** 401 · 404

## Service logs and odometer

### GET `/api/v1/vehicles/{vehicle_id}/service-logs` — Service history

- **Purpose:** Newest first (`service_date` desc, then `id` desc). Paginated.
- **Auth:** owner
- **Supports:** US-04 · Log service
- **Implemented in:** #82
- **Success:** `200`
- **Errors:** 401 · 404 · 422 (invalid pagination)

Response:

```json
{
  "items": [
    {
      "id": 1,
      "service_key": "engine_oil_and_filter",
      "service_date": "2026-06-01",
      "odometer_km": 40000.0,
      "confirmed": true,
      "oil_meets_spec": true,
      "minder_reset_on": null,
      "notes": "0W-16 synthetic",
      "created_at": "2026-11-21T09:00:00Z"
    }
  ],
  "page": 1,
  "page_size": 20,
  "total": 1
}
```

### POST `/api/v1/vehicles/{vehicle_id}/service-logs` — Log service

- **Purpose:** One row per `service_keys` entry (a combined engine+cabin filter job is two keys). Also records one odometer reading if given. For a backdated service, store it at the start of the service date in Africa/Accra and use the most recent existing reading on or before that calendar date for mileage checks. A service dated today uses the current time.
- **Auth:** owner
- **Supports:** US-04 · Log service
- **Implemented in:** #82
- **Success:** `201`
- **Errors:** 400 `future_date` · 401 · 404 · 409 `odometer_lower_than_latest` unless `confirm_lower: true` · 409 `odometer_jump_unusual` or `odometer_higher_than_later` unless `confirm_jump: true` · 422 (invalid input)

Request:

```json
{
  "service_keys": [
    "engine_oil_and_filter"
  ],
  "service_date": "2026-06-01",
  "odometer_km": 40000,
  "oil_meets_spec": true,
  "notes": "0W-16 synthetic"
}
```

Response:

```json
[
  {
    "id": 1,
    "service_key": "engine_oil_and_filter",
    "service_date": "2026-06-01",
    "odometer_km": 40000.0,
    "confirmed": true,
    "oil_meets_spec": true,
    "minder_reset_on": null,
    "notes": "0W-16 synthetic",
    "created_at": "2026-11-21T09:00:00Z"
  }
]
```

### GET `/api/v1/vehicles/{vehicle_id}/odometer-readings` — Odometer history

- **Purpose:** Paginated, newest first.
- **Auth:** owner
- **Supports:** US-02
- **Implemented in:** #82
- **Success:** `200`
- **Errors:** 401 · 404 · 422 (invalid pagination)

Response:

```json
{
  "items": [
    {
      "id": 1,
      "odometer_km": 48000.0,
      "read_at": "2026-11-21T09:00:00Z",
      "source": "manual"
    }
  ],
  "page": 1,
  "page_size": 20,
  "total": 1
}
```

### POST `/api/v1/vehicles/{vehicle_id}/odometer-readings` — Record odometer

- **Purpose:** Add a reading (`source: manual`). `read_at` defaults to now, and timestamps without an offset are interpreted as UTC. The checks use the most recent existing reading at or before `read_at`.
- **Auth:** owner
- **Supports:** US-02, US-05
- **Implemented in:** #82
- **Success:** `201`
- **Errors:** 400 `future_reading` · 401 · 404 · 409 `odometer_lower_than_latest` unless `confirm_lower: true` · 409 `odometer_jump_unusual` or `odometer_higher_than_later` unless `confirm_jump: true` · 422 (invalid input)

Request:

```json
{
  "odometer_km": 53000
}
```

Response:

```json
{
  "id": 1,
  "odometer_km": 53000.0,
  "read_at": "2026-11-27T09:00:00Z",
  "source": "manual"
}
```


## Reminders

### GET `/api/v1/vehicles/{vehicle_id}/reminders` — Reminder view

- **Purpose:** Computed on read by the rule engine. `schedule: unknown` → show "Schedule unknown" with `help_link`. Each card has state in words (`state_label`), thresholds, last service, sources, and missing fields. The API evaluates Corolla oil (R01/R02), tyre rotation (R03), brake inspection (R04), cabin air filter (R05), and Camry oil (R07) and cabin air filter (R08) for verified configurations. Missing service history yields an **Unknown** card within a supported schedule. The Canadian CR-V has an oil fallback (R09) from the earlier of its confirmed oil service and linked Minder reset dates, a separate distance fallback for each filter (R10) with confirmed dusty-gravel or visible-soot exposure, and a brake-fluid fallback (R11). An active reported Minder code A, 0, 2 or 7 makes its matching service due immediately and takes precedence on that card.
- **Auth:** owner
- **Supports:** US-05, US-06, US-07 · Reminder view
- **Implemented in:** #90 (Corolla engine), #106 (API)
- **Success:** `200`
- **Errors:** 404

Response:

```json
{
  "vehicle_id": 1,
  "evaluated_on": "2026-11-21",
  "schedule": "supported",
  "reminders": [
    {
      "rule_id": "R01",
      "service_key": "engine_oil_and_filter",
      "label": "Replace engine oil and filter",
      "state": "approaching",
      "state_label": "Approaching",
      "trigger": "distance",
      "due_date": "2027-06-01",
      "due_odometer_km": 56093.44,
      "interval_months": 12,
      "interval_km": 16093.44,
      "last_service": {
        "service_date": "2026-06-01",
        "odometer_km": 40000.0
      },
      "current_odometer_km": 53000.0,
      "odometer_stale": false,
      "missing_fields": [],
      "explanation": "13,000 km of 16,093 km since your last oil change (81%). Due by 1 June 2027.",
      "sources": [
        {
          "source_id": "S1",
          "title": "Toyota 2025 Corolla maintenance guide",
          "url": "https://www.toyota.com/content/dam/toyota/brochures/pdf/2025/T-MMS-25Corolla.pdf"
        }
      ],
      "snoozed_until": null,
      "search_service": "oil_service",
      "help_link": null
    }
  ]
}
```

### POST `/api/v1/vehicles/{vehicle_id}/reminders/{rule_id}/snooze` — Snooze

- **Purpose:** Hide a card until a future date, **at most 30 days** ahead. Overdue cards can't be snoozed (safety, risk R-12). Stored in `reminder_snoozes`.
- **Auth:** owner
- **Supports:** Reminder view
- **Implemented in:** #106
- **Success:** `200`
- **Errors:** 409 `cannot_snooze_overdue` · 422 `snooze_too_long` · 404 rule not applicable to this vehicle

Request:

```json
{
  "service_key": "engine_oil_and_filter",
  "until": "2026-12-01"
}
```

Response:

```json
{
  "rule_id": "R01",
  "service_key": "engine_oil_and_filter",
  "label": "Replace engine oil and filter",
  "state": "approaching",
  "state_label": "Approaching",
  "trigger": "distance",
  "due_date": "2027-06-01",
  "due_odometer_km": 56093.44,
  "interval_months": 12,
  "interval_km": 16093.44,
  "last_service": {
    "service_date": "2026-06-01",
    "odometer_km": 40000.0
  },
  "current_odometer_km": 53000.0,
  "odometer_stale": false,
  "missing_fields": [],
  "explanation": "13,000 km of 16,093 km since your last oil change (81%). Due by 1 June 2027.",
  "sources": [
    {
      "source_id": "S1",
      "title": "Toyota 2025 Corolla maintenance guide",
      "url": "https://www.toyota.com/content/dam/toyota/brochures/pdf/2025/T-MMS-25Corolla.pdf"
    }
  ],
  "snoozed_until": "2026-12-01",
  "search_service": "oil_service",
  "help_link": null
}
```

### POST `/api/v1/vehicles/{vehicle_id}/reminders/{rule_id}/complete` — Mark done

- **Purpose:** Logs the service and clears its snooze in the same transaction. Returns the re-evaluated card. Use the separate clear endpoint once a dashboard prompt is gone.
- **Auth:** owner
- **Supports:** US-04, US-05
- **Implemented in:** #106
- **Success:** `201`
- **Errors:** Same as POST service-logs

Request:

```json
{
  "service_key": "engine_oil_and_filter",
  "service_date": "2026-11-20"
}
```

Response:

```json
{
  "rule_id": "R01",
  "service_key": "engine_oil_and_filter",
  "label": "Replace engine oil and filter",
  "state": "ok",
  "state_label": "Up to date",
  "trigger": "distance",
  "due_date": "2027-06-01",
  "due_odometer_km": 56093.44,
  "interval_months": 12,
  "interval_km": 16093.44,
  "last_service": {
    "service_date": "2026-06-01",
    "odometer_km": 40000.0
  },
  "current_odometer_km": 53000.0,
  "odometer_stale": false,
  "missing_fields": [],
  "explanation": "13,000 km of 16,093 km since your last oil change (81%). Due by 1 June 2027.",
  "sources": [
    {
      "source_id": "S1",
      "title": "Toyota 2025 Corolla maintenance guide",
      "url": "https://www.toyota.com/content/dam/toyota/brochures/pdf/2025/T-MMS-25Corolla.pdf"
    }
  ],
  "snoozed_until": null,
  "search_service": "oil_service",
  "help_link": null
}
```

### GET `/api/v1/vehicles/{vehicle_id}/minder-prompts` — List Minder prompts

- **Purpose:** Driver-reported Honda Maintenance Minder codes, active and cleared, newest first.
- **Auth:** owner
- **Supports:** RT-15 · Reminder view
- **Implemented in:** #106
- **Success:** `200`
- **Errors:** 404

Response:

```json
[
  {
    "id": 1,
    "code": "7",
    "reported_at": "2026-11-24T08:00:00Z",
    "cleared_at": null
  }
]
```

### POST `/api/v1/vehicles/{vehicle_id}/minder-prompts` — Report Minder prompt

- **Purpose:** The dashboard is authoritative: the matching reminder card becomes due now with `trigger: dashboard`. Server sets `reported_at`.
- **Auth:** owner
- **Supports:** RT-15 · Reminder view
- **Implemented in:** #106
- **Success:** `201`
- **Errors:** 400 `not_a_minder_vehicle` · 404 · 422

Request:

```json
{
  "code": "7"
}
```

Response:

```json
{
  "id": 1,
  "code": "7",
  "reported_at": "2026-11-24T08:00:00Z",
  "cleared_at": null
}
```

### POST `/api/v1/vehicles/{vehicle_id}/minder-prompts/{prompt_id}/clear` — Clear Minder prompt

- **Purpose:** The prompt is gone from the dashboard (for example after the service and a Minder reset).
- **Auth:** owner
- **Supports:** RT-15
- **Implemented in:** #106
- **Success:** `200`
- **Errors:** 404

Response:

```json
{
  "id": 1,
  "code": "7",
  "reported_at": "2026-11-24T08:00:00Z",
  "cleared_at": "2026-11-25T08:00:00Z"
}
```


## Mechanics

### GET `/api/v1/service-categories` — Service list

- **Purpose:** Search picker. `searchable: false` items (EV high-voltage) are shown as unavailable, not searchable.
- **Auth:** none
- **Supports:** US-08 · Mechanic search
- **Implemented in:** #45
- **Success:** `200`
- **Errors:** —

Response:

```json
[
  {
    "id": "brake_service",
    "label": "Brake service",
    "searchable": true
  }
]
```

### GET `/api/v1/neighbourhoods` — Neighbourhood list

- **Purpose:** Typed-area picker. Names only; centroids stay server-side.
- **Auth:** none
- **Supports:** US-08, US-09
- **Implemented in:** #45
- **Success:** `200`
- **Errors:** —

Response:

```json
[
  {
    "name": "Osu"
  }
]
```

### GET `/api/v1/mechanics/search` — Search

- **Purpose:** Query: `service` (required), exactly one origin — `neighbourhood` **or** `lat`+`lng` — `radius_km` 10/20/40 (default 10), `include_unavailable` (default false). Filtering and ranking follow the matching spec (distance to 0.1 km, newest report, stable ID). `hidden_unavailable` counts unavailable matches left out, for the "include unavailable" control. Coordinates are used for the request only: never stored, and redacted (`lat=***&lng=***`) from the server access log.
- `hidden_assessed` counts the hidden matches assessed for the requested service. Both hidden counts are zero with `include_unavailable=true`.
- **Empty results (US-10, wording agreed on #33):** the screens show `message` as-is.
  - No assessed match below 40 km: `"No assessed mechanics here yet"`, with `suggest_radius_km` set to the next step (20, then 40).
  - No assessed match at 40 km: `"No assessed {service} mechanics within 40 km yet"` (service label in lower case), and `suggest_radius_km` is null. Not-assessed results are still returned separately.
  - Assessed matches exist but are all unavailable: `"Mechanics nearby are currently unavailable"`, with `suggest_radius_km` null. The screen offers "Include unavailable" instead of widening.
  - Results present: `message` and `suggest_radius_km` are null.
- **Auth:** none
- **Supports:** US-08, US-09, US-10 · Mechanic search
- **Implemented in:** #45 (engine), #107 (API)
- **Success:** `200`
- **Errors:** 422 `invalid_origin` (both, neither or half a `lat`/`lng` pair) · 422 `invalid_radius` (not 10, 20 or 40) · 422 `validation_error` (coordinates out of range) · 400 `unsupported_service` (incl. `ev_high_voltage`) · 400 `unknown_neighbourhood` with `details.suggestions`. A malformed request (422) is reported before a domain rejection (400).

Response:

```json
{
  "service": "brake_service",
  "radius_km": 10,
  "origin_precision": "neighbourhood",
  "assessed": [
    {
      "id": "M01",
      "name": "DEMO - Kojo Auto Works",
      "neighbourhood": "Osu",
      "distance_km": 0.0,
      "availability": {
        "status": "available",
        "reported_status": "available",
        "reported_at": "2026-11-23T06:00:00Z"
      },
      "assessment_status": "assessed",
      "service_verification": "assessed",
      "assessed_on": "2026-11-15",
      "is_demo": true
    }
  ],
  "not_assessed": [],
  "suggest_radius_km": null,
  "hidden_unavailable": 1,
  "hidden_assessed": 1,
  "message": null
}
```

### GET `/api/v1/mechanics/{mechanic_id}` — Mechanic profile

- **Purpose:** Lists assessed and other services separately. Each service includes its own `assessor`, which is null for unassessed services or if no assessor was recorded. Admin listing responses use the same service fields. Availability includes `reported_at` for "updated X hours ago". Contact is a demo dialog for demo records.
- **Auth:** none
- **Supports:** US-11 · Mechanic profile
- **Implemented in:** #107
- **Success:** `200`
- **Errors:** 404 `not_found` ("This mechanic isn't available") for a missing, suspended or unpublished listing, or a demo record outside demo mode, even from a saved link. `contact.phone` is always null until the live contact option is decided (`contact_mode` TODO(A&E)).

Response:

```json
{
  "id": "M01",
  "name": "DEMO - Kojo Auto Works",
  "neighbourhood": "Osu",
  "service_radius_km": 10.0,
  "assessment_status": "assessed",
  "assessed_on": "2026-11-15",
  "assessor": "Nkenten demo assessor (fictional)",
  "assessment_basis": "Fictional sprint fixture. Service-specific practical assessment.",
  "assessed_services": [
    {
      "category": "brake_service",
      "label": "Brake service",
      "verification": "assessed",
      "assessed_on": "2026-11-15",
      "assessor": "Nkenten demo assessor (fictional)",
      "basis": null
    }
  ],
  "other_services": [
    {
      "category": "diagnostics",
      "label": "Diagnostics",
      "verification": "self_reported",
      "assessed_on": null,
      "assessor": null,
      "basis": null
    }
  ],
  "availability": {
    "status": "available",
    "reported_status": "available",
    "reported_at": "2026-11-23T06:00:00Z"
  },
  "contact": {
    "mode": "demo_dialog",
    "display_name": "DEMO - Kojo Auto Works",
    "phone": null
  },
  "is_demo": true
}
```

### PUT `/api/v1/mechanics/{mechanic_id}/availability` — Report availability

- **Purpose:** Server sets `reported_at`; the change is logged in `mechanic_changes` with the old and new status and who made it (MT-14).
- **Auth:** an admin, or a `mechanic` user linked to this listing (`mechanics.user_id`)
- **Supports:** US-13, US-27 · M2, M3
- **Implemented in:** #107; `listing_paused` in #194
- **Success:** `200`
- **Errors:** 401 not signed in · 403 `forbidden` (driver, or another mechanic's listing) · 404 unknown mechanic · 409 `listing_paused` (a mechanic changing a suspended listing; admins can still change it) · 422 status not `available`, `busy` or `unavailable`

Request:

```json
{
  "status": "busy"
}
```

Response:

```json
{
  "status": "busy",
  "reported_status": "busy",
  "reported_at": "2026-11-23T06:00:00Z"
}
```


## Mechanic app: My listing

Screens M1–M3 (US-13, US-27, #194). Sign-in (M0) and Add a mechanic are in #209.

### GET `/api/v1/mechanic/listing` — My listing

- **Purpose:** The signed-in mechanic's own listing, for My listing (M1), changing availability (M2) and the paused screen (M3). `paused` is true while the listing is suspended, and `paused_reason` is the admin's suspension reason, shown to the mechanic as written (Figma H4: "shown to the mechanic, not to drivers"). `published` is false for a new listing until Nkenten assesses its first service (H6), so M1 can say it isn't in driver searches yet. `availability.reported_at` drives "last updated". Services carry their verification, so the mechanic sees which ones Nkenten has assessed.
- **Privacy:** `paused_reason` is returned only here, to the listing's own mechanic, and on admin routes (as `suspension_reason`). No driver route returns it.
- **Auth:** mechanic (own), with the same rule as every `/mechanic` route (see job requests below)
- **Supports:** US-13, US-27 · M1–M3
- **Implemented in:** #194
- **Success:** `200`
- **Errors:** 401 · 403 `forbidden` (another role, or a mechanic account with no linked listing)

Response:

```json
{
  "id": "M12",
  "name": "DEMO - Kojo Auto Works",
  "neighbourhood": "Osu",
  "service_radius_km": 10.0,
  "services": [
    {
      "category": "brake_service",
      "label": "Brake service",
      "verification": "assessed"
    },
    {
      "category": "diagnostics",
      "label": "Diagnostics",
      "verification": "self_reported"
    }
  ],
  "availability": {
    "status": "available",
    "reported_status": "available",
    "reported_at": "2026-12-14T08:00:00Z"
  },
  "published": true,
  "paused": false,
  "paused_reason": null,
  "is_demo": true
}
```


## Mechanic app: job requests

Screens M4–M7 (US-24 to US-26, FR-18, #194). Every route needs a signed-in `mechanic` user linked to a listing (`mechanics.user_id`): **401** without a token, **403** `forbidden` for other roles or a mechanic account with no linked listing. A request that belongs to another mechanic returns **404**.

Requests come from Nkenten (admins), the seed data (`source: nkenten`) and drivers in the app (`source: driver`, see [Driver app: request a mechanic](#driver-app-request-a-mechanic)).

**Contact rule (FR-18):** `driver` is `null` until the mechanic accepts. On a demo request (`is_demo: true`) `driver.phone` is always `null`, and the app shows the demo dialog instead of calling (D-007). The decline `reason` is stored for Nkenten and never returned on any route.

Enums: source `driver|nkenten`; status `pending|accepted|declined`; decline reason `too_far|busy|not_my_job`.

### GET `/api/v1/mechanic/requests` — My requests

- **Purpose:** The signed-in mechanic's `pending` and `accepted` requests, newest first. Declined requests are left out. The app groups them under NEW and ACCEPTED and shows the age from `created_at`. An empty list is the M7 empty state.
- **Auth:** mechanic (own)
- **Supports:** US-24, US-25 · M4, M4e, M5, M7
- **Implemented in:** #194
- **Success:** `200`
- **Errors:** 401 · 403

Response:

```json
[
  {
    "id": 12,
    "source": "nkenten",
    "title": "Car won't start",
    "neighbourhood": "Osu",
    "distance_km": 0.6,
    "vehicle": "Toyota Corolla 2025",
    "note": "Parked outside the Osu Castle gate.",
    "status": "pending",
    "is_demo": true,
    "created_at": "2026-12-15T09:48:00Z",
    "responded_at": null,
    "driver": null
  },
  {
    "id": 11,
    "source": "nkenten",
    "title": "Flat tyre",
    "neighbourhood": "Labone",
    "distance_km": 1.7,
    "vehicle": "Toyota Corolla 2025",
    "note": "Rear left tyre, parked at Labone Junction.",
    "status": "accepted",
    "is_demo": true,
    "created_at": "2026-12-15T09:40:00Z",
    "responded_at": "2026-12-15T09:44:00Z",
    "driver": {"name": "Ama", "phone": null}
  }
]
```

`vehicle` and `note` may be `null`. `distance_km` runs from the listing's location to the request's neighbourhood.

### POST `/api/v1/mechanic/requests/{request_id}/accept` — Accept

- **Purpose:** Sets `status` to `accepted` and `responded_at` to now, and returns the request with `driver` filled in (M5). US-25: for a non-demo request the driver is then told, after the response: an SMS (shared toolkit, #204) if the request has a phone, and an email if it came from a driver account with an email. See [Notifications](#notifications).
- **Auth:** mechanic (own)
- **Supports:** US-25 · M5
- **Implemented in:** #194
- **Success:** `200`
- **Errors:** 401 · 403 · 404 · 409 `request_closed` (already accepted or declined) · 409 `request_cancelled` (the driver cancelled it) · 409 `listing_paused` (listing suspended, M3)

No request body. Response: one request, as in the list, with `"status": "accepted"` and `driver` set.

### POST `/api/v1/mechanic/requests/{request_id}/decline` — Decline

- **Purpose:** Sets `status` to `declined` and `responded_at` to now, with an optional reason (M6). The request drops out of the list. A request sent from the driver app (`source: driver`) tells the driver by SMS and email, never with the reason; Nkenten jobs aren't told (Nkenten finds another mechanic). See [Notifications](#notifications).
- **Auth:** mechanic (own)
- **Supports:** US-26 · M6
- **Implemented in:** #194
- **Success:** `200`
- **Errors:** 401 · 403 · 404 · 409 `request_closed` · 409 `request_cancelled` · 422 unknown `reason`

Request (the body may be empty or `{}`):

```json
{
  "reason": "busy"
}
```

Response: one request, as in the list, with `"status": "declined"` and `"driver": null`. The reason is not echoed back.

## Driver app: request a mechanic

Screens F3, F7, F10, F11 and F12 (US-24, #216). Every route needs a signed-in `driver`: **401** without a token, **403** `forbidden` for other roles. Sending a request tells the mechanic; the mechanic accepting or declining tells the driver (US-25). See [Notifications](#notifications).

### POST `/api/v1/mechanics/{mechanic_id}/requests` — Request service

- **Purpose:** "Send request" on F11. Creates a `pending` request with `source: driver` for this listing. `title` is the service's label. `neighbourhood` is the driver's search area when they searched by neighbourhood; otherwise (a "near me" search or a profile opened from a link) the listing's own neighbourhood, because search coordinates are never stored (MT-15). `vehicle` is built from one of the driver's own vehicles ("Toyota Corolla 2016"). The driver's name and phone are stored for the mechanic and shown only after they accept (FR-18). On a demo listing (D-007) the request is `is_demo: true` and the phone is never stored.
- **The mechanic is told:** for a non-demo request, the mechanic account linked to the listing gets an SMS if it has a phone and an email if it has an email, after the response: "AutoCare: new request for {service} near {neighbourhood}. Open AutoCare Mechanic to accept or decline." See [Notifications](#notifications).
- **Limits:** one `pending` request per driver per listing. A second one is **409** `request_pending`, not a copy of the first, so the app can say the garage hasn't answered yet. Once the mechanic answers or the driver cancels, the driver can ask again. A driver can send at most 3 real (non-demo) requests in 24 hours, cancelled ones included, because each one texts a mechanic from the toolkit's shared 50 SMS a day (as USSD). The fourth is **429** `daily_limit`.
- **Auth:** driver
- **Supports:** US-24 · F11, F12
- **Implemented in:** #216
- **Success:** `201`
- **Errors:** 401 · 403 · 404 `not_found` (missing or unpublished listing, a demo listing outside demo mode, or a `vehicle_id` that isn't the driver's) · 409 `listing_paused` (listing suspended) · 409 `request_pending` · 429 `daily_limit` (3 real requests in 24 hours) · 400 `service_not_offered` (the listing doesn't list that service) · 400 `unknown_neighbourhood` · 422 validation (`note` over 300 characters)

Request (`service` is required; the rest may be left out):

```json
{
  "service": "brake_service",
  "neighbourhood": "Osu",
  "vehicle_id": 3,
  "note": "Squeals when I stop."
}
```

Response:

```json
{
  "id": 13,
  "mechanic_id": "M01",
  "mechanic_name": "DEMO - Kojo Auto Works",
  "title": "Brake inspection and repair",
  "neighbourhood": "Osu",
  "vehicle": "Toyota Corolla 2016",
  "note": "Squeals when I stop.",
  "status": "pending",
  "is_demo": true,
  "created_at": "2026-12-16T09:48:00Z",
  "responded_at": null,
  "mechanic_phone": null
}
```

`status` is `pending` (waiting for a reply), `accepted`, `declined` or `cancelled` (the driver withdrew it). `mechanic_phone` is the phone on the listing's linked mechanic account, sent only once the request is `accepted` (FR-18), never for a demo listing (D-007), and `null` when that account has no phone.

### GET `/api/v1/me/requests` — My sent requests

- **Purpose:** The signed-in driver's requests, newest first, in every status, each shaped as above. The app's "My requests" screen (from F12 and Account).
- **Auth:** driver
- **Supports:** US-24
- **Implemented in:** #216
- **Success:** `200`
- **Errors:** 401 · 403

### POST `/api/v1/me/requests/{request_id}/cancel` — Cancel my request

- **Purpose:** The driver withdraws a request that is still `pending`. It drops out of the mechanic's list, and accepting or declining it is then **409** `request_cancelled`. The mechanic isn't told. Returns the request with `"status": "cancelled"`.
- **Auth:** driver (own)
- **Supports:** US-24 · My requests
- **Success:** `200`
- **Errors:** 401 · 403 · 404 (missing or another driver's) · 409 `request_closed` (already answered or cancelled)

No request body.

### Notifications

Job request updates go out by SMS (shared toolkit, #204) and email (any SMTP provider, `SMTP_*` settings; Resend in hosted environments), from `app/modules/job_requests/notify.py`:

| When | Who | SMS | Email |
| --- | --- | --- | --- |
| A driver sends a request | the listing's linked mechanic account | if it has a phone | if it has an email |
| The mechanic accepts | the driver | if the request has a phone | if it came from a driver account with an email |
| The mechanic declines a `source: driver` request | the driver | as above | as above |

Each message is one SMS (160 characters or fewer; names are cut to fit) and the email body is the same text. They're sent after the response and are best effort: a failed or skipped send never fails the API call. Demo requests (D-007) never text or email anyone. Phone numbers and emails are never logged. The toolkit's 50-a-day SMS limit applies. With the toolkit or SMTP unset (dev, CI), sends are skipped.

## Push notifications

The apps get Firebase Cloud Messaging pushes (Android only; iOS will not get push): the mechanic on a new driver request, the driver when it is accepted or declined. Demo requests never push (D-007). The server sends only when `FIREBASE_SERVICE_ACCOUNT_JSON` or `FIREBASE_SERVICE_ACCOUNT_FILE` is set; it removes tokens FCM reports as unregistered. Each push carries `data.type` (`new_request`, `request_accepted`, `request_declined`) and `data.request_id`, so a tap opens the right screen.

### POST `/api/v1/me/devices` — Register for push

- **Purpose:** Save this phone's FCM token after sign-in and whenever it changes. Body: `{"token": "...", "platform": "android" | "ios", "app": "driver" | "mechanic"}`. A token already saved (even for another account on the same phone) moves to the caller.
- **Auth:** any signed-in user
- **Success:** `204`
- **Errors:** 401 · 422

### DELETE `/api/v1/me/devices/{token}` — Stop push

- **Purpose:** Called on sign-out. Removes the token if it is the caller's. The token is redacted from the access log.
- **Auth:** any signed-in user
- **Success:** `204` (also when there was nothing to remove)
- **Errors:** 401

## USSD

### POST `/api/v1/ussd` — USSD screens

- **Purpose:** AutoCare's app on the shared USSD gateway (`*920*260#`, https://ussd.mesorablocks.online). The caller picks a problem, then an area, then sees up to three checked mechanics nearby and one mechanic's details. The search widens from 10 to 20 to 40 km when nothing is found (US-10). On the details screen, `1. Send my request` opens a confirm screen that says the caller will be texted and the mechanic gets their number once they accept (`1. Send`, `2. Cancel`; Cancel sends nothing). `1. Send` creates a job request (`source: driver`, `note: "Sent by USSD"`) that the mechanic sees in `GET /mechanic/requests`. For a real mechanic the caller's number is stored on that request, the mechanic gets an SMS if their listing has an account with a phone, and the caller gets an SMS naming the mechanic; when the mechanic accepts, the caller gets the accept SMS too (#204). The request goes to the mechanic whose details the caller opened in that session, even if the search has reordered since. Each session sends at most once: retries of the same `session_id` send nothing new, and different sessions are never merged. Pressing 1 in a session that never opened a mechanic sends nothing. Demo garages keep their DEMO label, get the request, and never text anyone (D-007). Simulator sessions (`simulated: true`) only reach demo garages. A caller number can send at most 3 requests to real mechanics in 24 hours; the next ends with "You've sent 3 requests today. Please try again tomorrow." The caller's number is blanked 30 days after the request is accepted or declined (NFR-06).
- **Auth:** gateway signature. `X-USSD-Signature` is the hex HMAC-SHA256 of `X-USSD-Timestamp + "." + raw body`, keyed with `USSD_GATEWAY_SECRET`. Timestamps more than 300 s old are rejected.
- **Supports:** US-22 · USSD U1–U9
- **Success:** `200`. Every `message` is 160 characters or fewer.
- **Errors:** `401 invalid_signature` · `503 ussd_disabled` (no secret set)

Request (sent by the gateway). `path` holds everything typed since AutoCare was chosen; `0` on the area menu means "More":

```json
{
  "session_id": "nalo:8f2c",
  "phone": "233200000000",
  "network": "MTN",
  "input": "1",
  "path": ["1", "1"],
  "simulated": false
}
```

Response:

```json
{
  "message": "Checked, 10 km of Osu:\n1. DEMO Kojo Auto Works 0km\n2. DEMO Labone Brake & Tyre… 1.6km (busy)",
  "end": false
}
```

## Mechanic invites (#162)

An admin adds a listing (H6). The owner gets a one-time code by SMS through the shared toolkit (#204) and types it into the app (M0) to set a password. Codes look like `K7QM-2XWD-9HNP`; case, spaces and dashes are ignored. They are single use, expire after 7 days, and only a SHA-256 hash is stored. A newer code for the same listing cancels older ones. Codes only travel in request bodies, never in a URL, so they never reach the access logs (review of #197). There is no invite link: nothing serves one yet, and a typed code works without deep-link setup.

**When drivers see the listing (H6):** it's created unpublished. Setting the password links the account but keeps it unpublished. It's published when an admin first marks a service `assessed` (`PUT /admin/mechanics/{id}/assessment`), and that change is written to the history. Owner details and `references` are returned on admin routes only.

### POST `/api/v1/admin/mechanics` — Add a mechanic

- **Purpose:** Creates the listing from the H6 form with the next ID (`M13`, …) at the neighbourhood's centre. Overall status `pending`, every service `self_reported`, `contact_mode: phone`, not published. Texts the owner their code and also returns it once (H6s), so the admin can pass it on if the SMS doesn't arrive. The creation is written to the change history.
- **Auth:** owner or reviewer (D-016; a viewer gets 403)
- **Supports:** US-28 · H6, H6s
- **Implemented in:** #162
- **Success:** `201`
- **Errors:** 401 · 403 · 400 `unknown_neighbourhood` · 400 `unknown_category` · 409 `account_exists` (the owner's phone already has an account) · 422 `validation_error` (blank name or owner name, not a Ghana mobile, radius outside 1–50 km, no services)

Request:

```json
{
  "name": "Kojo Auto Works",
  "owner_name": "Kojo Mensah",
  "owner_phone": "020 000 0099",
  "neighbourhood": "Osu",
  "service_radius_km": 8,
  "services": ["brake_service", "tyre_service"],
  "references": "Known to the Osu taxi rank"
}
```

Response: the listing (Listing detail shape, plus `owner_name`, `owner_phone` and `references`) and the invite. `sms_sent` is `false` when the toolkit isn't configured or the SMS failed; the code still works.

```json
{
  "mechanic": {
    "id": "M13",
    "name": "Kojo Auto Works",
    "assessment_status": "pending",
    "published": false,
    "owner_name": "Kojo Mensah",
    "owner_phone": "+233200000099",
    "references": "Known to the Osu taxi rank",
    "...": "the other Listing detail fields"
  },
  "invite": {
    "code": "K7QM-2XWD-9HNP",
    "expires_at": "2026-11-30T08:00:00Z",
    "sms_sent": true
  }
}
```

SMS (at most 160 characters): `AutoCare: Kojo Mensah, Kojo Auto Works is listed. Enter code K7QM-2XWD-9HNP in the AutoCare Mechanic app to set a password. 7 days.`

### POST `/api/v1/admin/mechanics/{mechanic_id}/invite` — New invite code

- **Purpose:** For a lost or expired code. Cancels older codes, texts a new one, and returns it (same `invite` shape as above).
- **Auth:** admin
- **Supports:** US-23 · H6s
- **Implemented in:** #162
- **Success:** `201`
- **Errors:** 401 · 403 · 404 · 400 `no_owner_phone` (a listing that wasn't added with an owner, e.g. the seed) · 409 `account_exists` (the owner already set a password, so they should log in)

### POST `/api/v1/auth/invites/check` — Check invite code

- **Purpose:** M0 greets the owner by name before they choose a password.
- **Auth:** none
- **Supports:** US-23 · M0
- **Implemented in:** #162
- **Success:** `200`
- **Errors:** 404 `not_found` (wrong code) · 410 `invite_expired` (used, replaced by a newer code, or past `expires_at`)

Request: `{"code": "K7QM-2XWD-9HNP"}`

Response:

```json
{
  "mechanic_name": "Kojo Auto Works",
  "owner_name": "Kojo Mensah",
  "phone": "+233200000099",
  "expires_at": "2026-11-30T08:00:00Z"
}
```

### POST `/api/v1/auth/invites/accept` — Set password from invite

- **Purpose:** Creates the owner's `mechanic` account with the owner's name and phone, links it to the listing (`mechanics.user_id`), uses up the code and logs them in. The listing stays unpublished until a service is assessed (see above). Afterwards they sign in with `POST /auth/login` and their phone.
- **Auth:** none
- **Supports:** US-23 · M0
- **Implemented in:** #162
- **Success:** `201`, the same shape as log-in.
- **Errors:** 404 `not_found` · 410 `invite_expired` · 409 `account_exists` (the phone now belongs to another account) · 422 `validation_error` (password under 8 characters)

Request: `{"code": "K7QM-2XWD-9HNP", "password": "Kojo-pass-2026"}`

## Assistant

### POST `/api/v1/assistant/messages` — Assistant chat turn

- **Purpose:** one turn of the AutoCare assistant chat. The driver sends text, a short engine-sound recording and/or a photo; the server answers with Claude's reply. When a recording is sent and the engine-sound model is installed, the reply also carries the model's top guesses. When the driver asks for a mechanic ("find me a mechanic for my brakes in Osu"), the assistant runs the same search as `GET /mechanics/search` and the reply carries up to 5 results in `mechanics`; for "near me" without a shared location it sets `needs_location` instead of guessing. The server is stateless: the app sends the conversation so far in `history` on every turn and keeps it on the device. Message text, photos and audio are not stored or logged, and the user's name and email are not sent to Anthropic. Each user gets **30 answered messages per 24 hours** (D-018); a failed call doesn't count. Only the user and the time are kept for this (`assistant_uses`), for 24 hours.
- **Auth:** any signed-in user.
- **Request:** `multipart/form-data`. At least one of `text`, `audio`, `image`.

  | Field | Type | Rules |
  |---|---|---|
  | `history` | string (JSON) | optional, default `[]`. Array of `{"role": "user"\|"assistant", "text": string}`, oldest first. Only the last 20 turns are used. |
  | `text` | string | optional, at most 2000 characters |
  | `audio` | file | optional. WAV, 16 kHz, mono, 16-bit PCM, at most 30 s and 2 MB |
  | `image` | file | optional. JPEG or PNG, at most 5 MB |
  | `lat`, `lng` | number | optional, both or neither (else `422`). Send only after the driver tapped "Use my location" for this message (US-09). Used for this request's mechanic search only: never stored, logged or sent to Anthropic (Claude is told only that a location was shared). |

- **Success:** `200`.

  | Field | Type | Meaning |
  |---|---|---|
  | `reply` | string | The answer, never empty. Plain text: only `**bold**` and lines starting `- ` are used. It does not state the urgency; the app shows that from `urgency`. |
  | `urgency` | `"none"` \| `"soon"` \| `"stop"` | default `"none"`. `none` while the assistant is still asking questions or saw no urgent signs; `soon` drive gently to a mechanic soon; `stop` stop driving now. There is no "safe to drive" verdict (R-12, D-018). The app shows "This isn't a mechanic's inspection." under every reply with an urgency. |
  | `suggestions` | string[] | default `[]`. Up to 3 short replies the driver can tap, written as the driver. Blank entries are dropped. |
  | `find_mechanic` | boolean | default `false`. `true` when the driver should see a mechanic; the app shows a button to the Mechanics tab. |
  | `needs_location` | boolean | default `false`. `true` when the driver asked for mechanics near them and sent no `lat`/`lng`: the app offers "Use my location" and then resends the driver's last message with `lat`/`lng`. Always `false` when `lat`/`lng` were sent. |
  | `mechanics` | object[] | default `[]`. Up to 5 mechanics from the search, in its order (checked first), built by the server from the search result: `{id, name, neighbourhood, distance_km, availability, service, assessed_for_service, is_demo}`. `availability` is the effective status (`available`, `busy`, `unknown`; unavailable mechanics are left out), `service` the label of the service searched, `assessed_for_service` whether the mechanic was checked for it. Open `GET /mechanics/{id}` for the profile. |
  | `sound` | object \| null | `null` when no recording was sent or the sound model is not installed. `confidence` is 0–1; `top` holds up to three guesses, best first. Sound labels are hints, not a diagnosis. |

  If Claude declines to answer, `reply` is a short fixed message and the other fields keep their defaults. If the reply was cut off, its text comes back as `reply` with the defaults.
- **Errors:** `401 unauthorized` · `413 file_too_large` · `422 validation_error` (nothing sent, `text` too long, malformed `history`, only one of `lat`/`lng`, out of range) · `422 invalid_audio` (not a 16 kHz mono 16-bit WAV, or longer than 30 s) · `422 invalid_image` (not JPEG/PNG) · `429 daily_limit` (30 answered messages in the last 24 hours; the message says to try again tomorrow) · `503 assistant_unavailable` (no `ANTHROPIC_API_KEY` set, or Claude did not answer)

Request (as form fields):

```text
history = [{"role": "user", "text": "My car makes a noise"}, {"role": "assistant", "text": "When do you hear it?"}]
text    = On cold mornings, a high squeal for a minute
audio   = squeal.wav
```

Response:

```json
{
  "reply": "That sounds most like a **slipping drive belt**, which often squeals on cold mornings.\n- Have it checked this week\n- Don't drive far if the squeal turns into a grinding noise",
  "urgency": "soon",
  "suggestions": ["It stops when warm", "It squeals when I turn"],
  "find_mechanic": true,
  "needs_location": false,
  "mechanics": [],
  "sound": {
    "label": "belt_squeal",
    "confidence": 0.81,
    "top": [
      {"label": "belt_squeal", "confidence": 0.81},
      {"label": "normal_idle", "confidence": 0.12},
      {"label": "knocking", "confidence": 0.04}
    ]
  }
}
```

Finding a mechanic (`text = Find me a mechanic for my brakes near Osu`), response excerpt:

```json
{
  "reply": "I searched for **brake** mechanics within 10 km of Osu. Checked mechanics are first; tap one to see the profile and request service.",
  "find_mechanic": true,
  "needs_location": false,
  "mechanics": [
    {"id": "M01", "name": "DEMO - Kojo Auto Works", "neighbourhood": "Osu", "distance_km": 0.0, "availability": "available", "service": "Brake inspection and repair", "assessed_for_service": true, "is_demo": true}
  ]
}
```

### GET `/api/v1/admin/assistant/usage` — Assistant usage

- **Purpose:** What kind of messages the assistant gets, for the admin web page. Every assistant message writes one row to `assistant_events` with only the day (no time), the outcome (`ok`, `error` when Claude didn't answer, `limited` by the daily cap), which inputs came with it (text, photo, sound), whether `find_mechanics` ran, `needs_location`, `urgency`, a coarse `topic` the model picks (`brakes`, `engine`, `electrical`, `tyres`, `cooling`, `other`; never sent to the app) and the time to answer in ms. **No user, message text, photo, audio or location is stored in it** (NFR-06), so a row can't be traced back to a driver.
- **Auth:** admin
- **Query:** `days`, 1–30, default `7` (the page offers 7 and 30). Today (UTC) is the last day.
- **Success:** `200`. `totals.messages`, `by_input`, `by_topic`, `by_urgency`, `searched_mechanics`, `needs_location` and `avg_latency_ms` count answered messages only; `errors` and `limited` count the others. A message with a photo and text counts once in each input. `by_day` lists every day in the range, oldest first, zeros included.
- **Errors:** 401 · 403 · 422 `validation_error` (`days` outside 1–30)

Response (`?days=7`, shortened):

```json
{
  "days": 7,
  "since": "2026-12-11",
  "totals": {"messages": 42, "errors": 1, "limited": 3, "searched_mechanics": 9, "needs_location": 4, "avg_latency_ms": 3810},
  "by_day": [{"date": "2026-12-11", "messages": 5, "errors": 0, "limited": 0}],
  "by_input": {"text": 40, "photo": 6, "sound": 3},
  "by_topic": {"brakes": 11, "engine": 14, "electrical": 6, "tyres": 3, "cooling": 5, "other": 3},
  "by_urgency": {"none": 25, "soon": 14, "stop": 3}
}
```

## Admin

### GET `/api/v1/admin/mechanics` — List listings

- **Purpose:** All listings, including suspended, unpublished and demo records (in any mode), ordered by ID. `?status=` filters by assessment status, and `?q=` searches the garage name, ID and area (case doesn't matter, at most 80 characters). Paginated. Each item carries its change `history`, newest first.
- **Auth:** admin (every `/admin` route, complaint stubs included)
- **Supports:** Admin: review
- **Implemented in:** #108
- **Success:** `200`
- **Errors:** 401 not signed in · 403 driver or mechanic · 422 unknown `status`

Response:

```json
{
  "items": [
    {
      "id": "M01",
      "name": "DEMO - Kojo Auto Works",
      "neighbourhood": "Osu",
      "service_radius_km": 10.0,
      "assessment_status": "assessed",
      "assessed_on": "2026-11-15",
      "assessor": "Nkenten demo assessor (fictional)",
      "assessment_basis": "Fictional sprint fixture. Service-specific practical assessment.",
      "assessed_services": [
        {
          "category": "brake_service",
          "label": "Brake service",
          "verification": "assessed",
          "assessed_on": "2026-11-15",
          "assessor": "Nkenten demo assessor (fictional)",
          "basis": null
        }
      ],
      "other_services": [
        {
          "category": "diagnostics",
          "label": "Diagnostics",
          "verification": "self_reported",
          "assessed_on": null,
          "assessor": null,
          "basis": null
        }
      ],
      "availability": {
        "status": "available",
        "reported_status": "available",
        "reported_at": "2026-11-23T06:00:00Z"
      },
      "contact": {
        "mode": "demo_dialog",
        "display_name": "DEMO - Kojo Auto Works",
        "phone": null
      },
      "is_demo": true,
      "published": true,
      "suspension_reason": null,
      "history": []
    }
  ],
  "page": 1,
  "page_size": 20,
  "total": 1
}
```

### GET `/api/v1/admin/mechanics/{mechanic_id}` — Listing detail

- **Purpose:** One listing, including suspended and unpublished ones (MT-14), with `history`: every change as field, old value, new value, who and when, newest first.
- **Auth:** admin
- **Supports:** MT-14
- **Implemented in:** #108
- **Success:** `200`
- **Errors:** 401 · 403 · 404

Response:

```json
{
  "id": "M01",
  "name": "DEMO - Kojo Auto Works",
  "neighbourhood": "Osu",
  "service_radius_km": 10.0,
  "assessment_status": "assessed",
  "assessed_on": "2026-11-15",
  "assessor": "Nkenten demo assessor (fictional)",
  "assessment_basis": "Fictional sprint fixture. Service-specific practical assessment.",
  "assessed_services": [
    {
      "category": "brake_service",
      "label": "Brake service",
      "verification": "assessed",
      "assessed_on": "2026-11-15",
      "assessor": "Nkenten demo assessor (fictional)",
      "basis": null
    }
  ],
  "other_services": [
    {
      "category": "diagnostics",
      "label": "Diagnostics",
      "verification": "self_reported",
      "assessed_on": null,
      "assessor": null,
      "basis": null
    }
  ],
  "availability": {
    "status": "available",
    "reported_status": "available",
    "reported_at": "2026-11-23T06:00:00Z"
  },
  "contact": {
    "mode": "demo_dialog",
    "display_name": "DEMO - Kojo Auto Works",
    "phone": null
  },
  "is_demo": true,
  "published": true,
  "suspension_reason": null,
  "history": []
}
```

### PUT `/api/v1/admin/mechanics/{mechanic_id}/assessment` — Update assessment

- **Purpose:** Updates the overall assessment and the listed services (US-12, US-14). Overall fields left out of the request (`assessed_on`, `assessor`, `assessment_basis`) keep their current value, and an explicit `null` clears one, so suspending with just a status and a reason keeps who assessed the garage and when. Services not in `services` are left unchanged. Every changed field is written to the change history (field names like `assessment_status`, `published`, `services.brake_service.verification`); unchanged values write nothing.
  - `assessed` (overall, or a service's `verification`) requires `assessor` and `assessed_on`.
  - Each service may carry an optional `basis` (what its assessment was based on, up to 500 characters; admin Figma H2). As with the overall fields, a `basis` left out keeps its current value and `null` (or blank) clears it. Only an `assessed` service keeps a basis; setting a service to `self_reported` or `pending` clears it, as it does the service's assessor and date. Changes are logged as `services.<category>.basis`.
  - `suspended` requires `suspension_reason` and **unpublishes** the listing, so it leaves search and its public profile returns 404 at once.
  - Moving out of `suspended` **republishes** the listing and clears the reason. A listing that was already unpublished before it was suspended also comes back published, because the contract has no separate publish control yet.
- **Auth:** admin
- **Supports:** US-12, US-14 · Admin: review
- **Implemented in:** #108
- **Success:** `200` with the updated listing (as in the detail view)
- **Errors:** 401 · 403 · 404 · 422 missing assessor/date/reason, blank reason, or a category listed twice · 400 `future_date` (an assessment date after today) · 400 `unknown_category` (`details` lists them)

Request:

```json
{
  "assessment_status": "suspended",
  "suspension_reason": "Complaint upheld"
}
```

Response:

```json
{
  "id": "M01",
  "name": "DEMO - Kojo Auto Works",
  "neighbourhood": "Osu",
  "service_radius_km": 10.0,
  "assessment_status": "assessed",
  "assessed_on": "2026-11-15",
  "assessor": "Nkenten demo assessor (fictional)",
  "assessment_basis": "Fictional sprint fixture. Service-specific practical assessment.",
  "assessed_services": [
    {
      "category": "brake_service",
      "label": "Brake service",
      "verification": "assessed",
      "assessed_on": "2026-11-15",
      "assessor": "Nkenten demo assessor (fictional)",
      "basis": null
    }
  ],
  "other_services": [
    {
      "category": "diagnostics",
      "label": "Diagnostics",
      "verification": "self_reported",
      "assessed_on": null,
      "assessor": null,
      "basis": null
    }
  ],
  "availability": {
    "status": "available",
    "reported_status": "available",
    "reported_at": "2026-11-23T06:00:00Z"
  },
  "contact": {
    "mode": "demo_dialog",
    "display_name": "DEMO - Kojo Auto Works",
    "phone": null
  },
  "is_demo": true,
  "published": true,
  "suspension_reason": null,
  "history": []
}
```

### GET `/api/v1/admin/mechanics/{mechanic_id}/complaints` — List complaints

- **Purpose:** Complaints for one listing.
- **Auth:** admin
- **Supports:** US-14 · Admin: complaints
- **Implemented in:** #49
- **Success:** `200`
- **Errors:** 403 · 404

Response:

```json
[
  {
    "id": 1,
    "mechanic_id": "M08",
    "description": "Demo complaint",
    "mechanic_response": null,
    "status": "open",
    "created_at": "2026-11-23T06:00:00Z",
    "resolved_at": null
  }
]
```

### POST `/api/v1/admin/mechanics/{mechanic_id}/complaints` — Record complaint

- **Purpose:** New complaint, status `open`.
- **Auth:** admin
- **Supports:** US-14
- **Implemented in:** #49
- **Success:** `201`
- **Errors:** 403 · 404 · 422

Request:

```json
{
  "description": "No-show"
}
```

Response:

```json
{
  "id": 1,
  "mechanic_id": "M08",
  "description": "Demo complaint",
  "mechanic_response": null,
  "status": "open",
  "created_at": "2026-11-23T06:00:00Z",
  "resolved_at": null
}
```

### PATCH `/api/v1/admin/complaints/{complaint_id}` — Respond / resolve

- **Purpose:** Attach mechanic response and/or set `dismissed` / `upheld`. Upholding does **not** auto-suspend; use the assessment endpoint.
- **Auth:** admin
- **Supports:** US-14
- **Implemented in:** #49
- **Success:** `200`
- **Errors:** 403 · 404

Request:

```json
{
  "status": "upheld"
}
```

Response:

```json
{
  "id": 1,
  "mechanic_id": "M08",
  "description": "Demo complaint",
  "mechanic_response": null,
  "status": "open",
  "created_at": "2026-11-23T06:00:00Z",
  "resolved_at": null
}
```


## Staff roles and insights (#226)

**Staff roles (RBAC).** A user with `role: "admin"` is Nkenten staff, and their console role is `staff_role`, returned by `/auth/login` and `/auth/me` (null for drivers and mechanics):

| `staff_role` | Can |
|---|---|
| `owner` | Everything, including staff accounts and the Users page |
| `reviewer` | Read, and change listings, availability and complaints |
| `viewer` | Read only: listings, complaints, Overview and Usage |

Every `/admin` route needs a staff role (401 without a token, 403 otherwise). Changes (assessment, complaints, an admin setting availability) need `owner` or `reviewer`. `/admin/staff` and `/admin/users` need `owner`. Admins created before #226 count as Owners. Role changes and removals apply to the very next request, even with an existing token. A removed person can't log in.

**Last sign-in.** `/auth/login`, `/auth/register` and accepting a staff code store the time of the latest sign-in on the user. There's no history, IP address or device. Only Owners see it, on the Users and Staff pages.

### GET `/api/v1/admin/staff` — List staff

- **Purpose:** Everyone with console access, including people who were invited but haven't set a password (`invited`) and people whose access was removed (`removed`, with `role: null`).
- **Auth:** owner
- **Success:** `200`

```json
[
  {"id": 1, "full_name": "Efua Admin", "email": "efua@nkenten.example", "role": "owner", "status": "active", "last_sign_in_at": "2026-12-15T09:58:00Z"},
  {"id": 9, "full_name": "Kofi Asante", "email": "kofi@nkenten.example", "role": "reviewer", "status": "invited", "last_sign_in_at": null}
]
```

### POST `/api/v1/admin/staff` — Issue a staff account

- **Purpose:** Creates the account and returns a **one-time code** (7 days, single use, only a hash is stored). The Owner passes it on, and the new person enters it on "Set your password". Nobody shares a password.
- **Auth:** owner
- **Success:** `201`
- **Errors:** 409 `account_exists` (the email already has an account) · 422 (blank name, bad email, unknown role)

Request:

```json
{"full_name": "Kofi Asante", "email": "kofi@nkenten.example", "role": "reviewer"}
```

Response:

```json
{
  "staff": {"id": 9, "full_name": "Kofi Asante", "email": "kofi@nkenten.example", "role": "reviewer", "status": "invited", "last_sign_in_at": null},
  "invite": {"code": "K7QM-2XWD-9HNP", "expires_at": "2026-12-22T10:00:00Z"}
}
```

### PATCH `/api/v1/admin/staff/{user_id}` — Change staff role

- **Auth:** owner · **Success:** `200`, the updated staff row
- **Errors:** 404 · 409 `last_owner` (there must always be an active Owner) · 409 `staff_removed`

Request: `{"role": "viewer"}`

### DELETE `/api/v1/admin/staff/{user_id}` — Remove access

- **Purpose:** Access ends at once, and unused codes are cancelled. The account is kept, so the change history still shows who did what.
- **Auth:** owner · **Success:** `204`
- **Errors:** 404 · 409 `cannot_remove_self` · 409 `last_owner`

### POST `/api/v1/admin/staff/{user_id}/invite` — New one-time code

- **Purpose:** For a lost or expired code. Cancels older ones.
- **Auth:** owner · **Success:** `201`, `{"code": "...", "expires_at": "..."}`
- **Errors:** 404 · 409 `account_active` (they've already set a password) · 409 `staff_removed`

### POST `/api/v1/auth/staff-invites/check` — Check a staff code

- **Purpose:** "Set your password" greets the person. The code goes in the body, never in a URL path, so it never reaches access logs. Case, spaces and dashes are ignored.
- **Auth:** none · **Success:** `200`
- **Errors:** 404 `not_found` (wrong code) · 410 `invite_expired`

Request: `{"code": "K7QM-2XWD-9HNP"}` · Response: `{"full_name": "Kofi Asante", "email": "kofi@nkenten.example", "role": "reviewer"}`

### POST `/api/v1/auth/staff-invites/accept` — Set password from a staff code

- **Purpose:** Sets the password, uses up the code (single use, even with two requests at once) and signs them in.
- **Auth:** none · **Success:** `200`, the same shape as log-in, with `user.staff_role`
- **Errors:** 404 · 410 `invite_expired` · 422 (password under 8 characters)

Request: `{"code": "K7QM-2XWD-9HNP", "password": "Staff-pass-2026"}`

### GET `/api/v1/admin/users` — Users (masked)

- **Purpose:** Everyone with an account, newest first, with as little personal data as possible (Ghana Data Protection Act, NFR-06, NFR-07). Contact details are **masked**. There are no vehicle details, service history or locations. `?role=` filters by role. `?q=` finds an **exact** email or phone number (a local `024…` works), with no partial matching, so the list can't be used to trawl for people. Paginated.
- **Auth:** owner
- **Success:** `200`

```json
{
  "items": [
    {
      "id": 4,
      "full_name": "Ama Mensah",
      "role": "driver",
      "staff_role": null,
      "email": "a***@example.com",
      "phone": "+233 24 *** 4567",
      "joined_at": "2026-12-01T08:00:00Z",
      "last_sign_in_at": "2026-12-15T09:00:00Z",
      "vehicles": 1,
      "services_logged": 3
    }
  ],
  "page": 1,
  "page_size": 20,
  "total": 1
}
```

### GET `/api/v1/admin/usage` — Usage counts

- **Purpose:** Totals and weekly trends for the Usage and Overview pages, worked out from stored data when the page loads. `?weeks=` sets the trend length (1 to 52, default 8); `?since=YYYY-MM-DD` starts it on that date's week instead (400 `future_date` after today, at most 52 weeks). `period_start`, `period_sign_ups` and `period_services_logged` cover the chosen period. Nothing new is recorded, and there are no third-party analytics. **Counts about drivers from 1 to 4 are `null`**, shown as "fewer than 5", so no one can be singled out. 0 stays 0. Counts about listings, job requests and complaints are about businesses, so they're shown in full. `weekly` runs oldest first, and each `week_start` is a Monday.
- **Auth:** any staff role
- **Success:** `200`

```json
{
  "generated_at": "2026-12-15T10:00:00Z",
  "min_count": 5,
  "drivers": 11,
  "new_drivers_7d": 5,
  "vehicles": null,
  "vehicles_by_model": [{"label": "Toyota Corolla", "count": null}],
  "services_logged": 0,
  "services_logged_7d": 0,
  "weekly": [{"week_start": "2026-12-14", "sign_ups": 5, "services_logged": 0}],
  "listings": 10,
  "listings_by_status": [{"label": "assessed", "count": 4}, {"label": "pending", "count": 3}, {"label": "self_reported", "count": 2}, {"label": "suspended", "count": 1}],
  "published": 9,
  "available_now": 3,
  "job_requests_by_status": [{"label": "pending", "count": 20}, {"label": "accepted", "count": 0}, {"label": "declined", "count": 0}],
  "complaints_by_status": [{"label": "open", "count": 0}, {"label": "dismissed", "count": 0}, {"label": "upheld", "count": 0}]
}
```
