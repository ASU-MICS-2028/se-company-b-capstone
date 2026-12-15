# ADR-007: Offline-first saving in the app, USSD for emergencies

**Status:** Proposed · **Date:** 2026-11-30 · **Owner:** Alice

## Context

Many drivers in Ghana, especially outside Accra, have weak or no mobile data (personas, 30 Nov team meeting). The team agreed on two scenarios:

- **Low internet:** the app must still let drivers log services and odometer readings.
- **No internet at all:** drivers may still need a mechanic in an emergency.

A request on a weak signal can hang for tens of seconds before timing out. If the app is closed or killed by the OS during that wait, anything held only in memory is lost. Android and iOS don't let an app run in the background all the time. They pause it, and run background work only when the OS chooses.

Real-time services (mechanic search, availability) need fresh server data and can't work offline.

## Decision

### 1. Save locally first, sync afterwards

- When the user saves a reading or a service log, the Bloc calls the **repository** (ADR-006). The repository writes the record to the **local SQLite database** straight away, marked `pending`, and returns "saved" to the Bloc at once.
- The repository then tries to send pending records to the API. On success it marks them `synced`. On a network failure it leaves them `pending`.
- The screen shows "Saved on your phone. It'll sync when you're back online." while records are pending (design: G8, offline banner G3).

### 2. When syncing happens

The sync queue (in `core/`) sends pending records:

- when the **network comes back** while the app is open (network-status listener)
- when the **app opens or returns to the foreground**
- in a **scheduled background task** that the OS runs when it allows (Android WorkManager, iOS background fetch). This is not instant, and the design must not promise it is.

Failed attempts retry with **backoff** (for example 5 s, 30 s, 2 min, then wait for the next trigger), so a dead network doesn't drain battery or data. A manual "Sync now" is an optional backup, not the main way.

### 3. When the server rejects a pending record

*Open, to agree with the team.* Example: a queued reading is lower than one the server already has (`409 odometer_lower_than_latest`). The user isn't watching the screen when this sync runs. Proposed: keep the record on the phone marked `needs attention`, and show it the next time the user opens the app, with the same confirm-or-change choice as the online flow (design: D3c).

### 4. Offline, real-time services are switched off

Mechanic search and the mechanic profile need internet. Offline, the app says so and points to the USSD code instead (design: G9). It never shows stale availability as if it were current.

### 5. USSD for emergencies with no internet

A USSD menu (provider to be chosen, for example Nalo) lets a driver request a mechanic from any phone, smart or basic, with no data. It covers only a few services: problem type, area, confirm. The request goes to checked mechanics by SMS, and the driver gets an SMS back (design: page "USSD · emergency", U1–U9). The phone number identifies the user, and no account is needed. Whether to require an account later is open, and USSD is presented as an extension beyond the MVP.

## Consequences

- No reading or service log is lost to a weak signal or a closed app, and saving feels instant.
- The app now has two copies of some data, local and server. The repository owns keeping them in step, and tests must cover pending, synced, retry and rejected records.
- Sync is "eventually", not "immediately". Reminder statuses shown offline use the last synced data plus local pending records, and the UI must say when data was last updated.
- The local schema needs a sync status per record (`pending`, `synced`, `needs attention`) and a client-generated ID so a retried upload isn't saved twice on the server. *API change to raise on #68: accept a client ID and treat repeats as the same record.*
- USSD needs a provider account, a short code and SMS costs. These are outside the MVP budget and timeline unless the team decides otherwise.

## Alternatives considered

- **Send to the server first, save locally only if it fails:** loses the record if the app closes while a slow request is waiting, and makes saving feel slow on weak signals.
- **Block saving when offline:** simplest, but fails the low-internet persona this ADR exists for.
- **Rely on the app running in the background:** the OS doesn't allow it reliably, especially on iOS.
- **Call centre instead of USSD:** works for low-literacy users, but the team doesn't have the capacity to staff one. Kept as a possible "Call me back" option in the USSD menu.
