# Product and requirements decisions

This log records product, UX and requirements decisions: what the app should do and why.
Architecture decisions (how it's built) live in [ADRs](../adr/).

## How to use this log

- **Add a row** whenever a decision changes a story, an acceptance criterion, a screen or an API behaviour. Link the PR or issue where it was discussed.
- **Don't rewrite an old decision.** To change one, add a new row and set the old row's status to `Superseded by D-xxx`.
- **Status values:**
  - `Proposed`: suggested, waiting for agreement
  - `Accepted`: agreed and should be built
  - `Superseded`: replaced by a later decision

| ID | Date | Decision | Why | Status | Decided by | Links |
|---|---|---|---|---|---|---|
| D-001 | 2026-11-28 | **Odometer lower than the last reading: ask the user to confirm, don't reject.** The API returns `409 odometer_lower_than_latest` unless `confirm_lower: true` is sent. | Typos happen and odometers get replaced, so rejecting the reading would block real users. This keeps US-04 as written. | Accepted | Elise | #68 |
| D-002 | 2026-11-28 | **Odometer input checks, to cut typos.** Whole kilometres only, from 0 to 1,000,000. If the reading has risen by more than about 1,000 km per day since the last reading, ask the user to confirm. The frontend shows a numeric keypad, thousands separators and the last reading next to the field. | The exact number is needed for distance reminders, so we use typed input with checks rather than a dropdown. 1,000 km/day is about 12 hours of motorway driving. | Accepted (1,000 km/day confirmed by Germain for #82) | Elise | #68, #82 |
| D-003 | 2026-11-28 | **Phone: country picker plus local number, stored in E.164.** Sign-up and login screens have a country picker (default Ghana +233). The backend stores `+233241234567`. | Makes expanding to other countries easier: we add a country to the picker, with no data changes. | Accepted | Elise | #68, #91 |
| D-004 | 2026-11-30 | **Phone: the backend turns local numbers into E.164.** The frontend sends the number as typed (`024 123 4567`) plus `phone_country` from the picker. The backend drops the local leading 0 and adds the country code, giving `+233241234567`. This is done in one place (`normalise_phone`) for both sign-up and login. Ghana only for now; other countries get their own entry when added. | Users type numbers the local way (`024…`). Without this, the same person could end up with two accounts or fail to log in. One rule in the backend protects every client. | Accepted | Elise, Eugene | #91, #96 |
| D-005 | 2026-11-28 | **Reminder snooze: keep it, with limits.** At most 30 days. Overdue reminders can't be snoozed. | Snoozing is useful, but hiding an overdue reminder could lead a driver to think the car is fine (risk R-12). | Accepted (story pending; Alice to add to US-05/US-06) | Elise | #68 |
| D-006 | 2026-11-30 | **Backdated mileage checks use the readings around the entry.** Store a service reading at its `service_date`. The lower-mileage (D-001) and jump (D-002) checks use the latest reading on or before that date. For both service logs and manual odometer entries, a backdated reading above the next later reading requires `confirm_jump: true`. Once saved, the later reading remains current if it is the newest (D-010). | In workflow W1, a driver registers the car with today's odometer and then logs an earlier service at a naturally lower mileage. Checking the next later reading only for a historical value above it preserves that workflow and catches likely typos. | Accepted | Elise | #95, #88, #144, #149 |
| D-007 | 2026-11-30 | **Demo mechanics stay on in production for the course demo.** `DEMO_MODE=true` in staging and production, so the fictional mechanics load. They must always be visibly labelled as demo (`is_demo`, demo contact dialog, never a real phone number). Set `DEMO_MODE=false` only once real, assessed mechanics are onboarded. | Production hosts the final demo (10 and 18 Dec). There are no real mechanics yet, so turning demo data off would leave mechanic search empty. Clear labels stop anyone mistaking a fictional mechanic for a real one. | Accepted | Elise | #69, #94 |
| D-008 | 2026-11-30 | **Usability tests use prepared test accounts.** Participants sign in with accounts and phone numbers we create in advance, not their own. | Keeps real personal data off the staging server (NFR-06, privacy) and makes sessions repeatable. | Accepted | Elise | #94 |
