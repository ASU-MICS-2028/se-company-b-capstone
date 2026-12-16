# Mechanic app: job requests (M4–M7) — design

Issue #194 (US-24 to US-26, FR-18). Figma sheet "v2 · Mechanic & admin", frames M4, M4e, M5, M6, M7.
API: docs/api/contract.md § "Mechanic app: job requests" (merged in #199). Approved in conversation
on 2026-12-15 ("check updates and start working").

## What
- **M4 Requests:** groups NEW · n (pending) and ACCEPTED. Card: wrench icon, title, "Labone · 1.7 km away"
  or "Assigned by Nkenten · Osu · 0.6 km" for `source: nkenten`, the age ("4 min", "Now"), Details toggle,
  Decline / Accept.
- **M4e Details:** car, note, "Their number is shared once you accept."
- **M5 Accepted:** moves to ACCEPTED with "Driver: Ama · number", car, note, **Call driver**; snackbar
  "Accepted. Call Ama to confirm."
- **M6 Decline:** bottom sheet with an optional reason (Too far / Busy right now / Not a job I do) and
  "Decline job". The request leaves the list.
- **M7 Empty:** illustration (`no_requests.svg`), "No requests right now", and a button to My listing.
- **Tabs:** the mechanic area gets the floating pill bar: Requests · My listing. Log-in still lands on My
  listing (Figma note "Log-in routing").

## How
- `features/mechanic_app/`: `JobRequest` entity, `JobRequestsRepository` (list, accept, decline), a remote
  data source, and `RequestsCubit`, in the same shape as My listing.
- Refresh: on open, pull to refresh, and when the app returns to the foreground. No push (future work).
- Call driver: `is_demo` or no phone → the demo dialog (D-007). A real number → the phone's dialer through
  `url_launcher` (new dependency, `tel:` query declared for Android 11+).
- Errors: `request_closed` and `listing_paused` show a clear message and reload. Others use
  `failureMessage`. Offline: the standard network error with Try again (ADR-007 §4: live data).
- English and French from the start (ARB keys prefixed `mr`).
- Tests first: JSON parsing, cubit, page states (EN, and FR at 360 px), router tabs.
