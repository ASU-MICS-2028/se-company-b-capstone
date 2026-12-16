# ADR-008: English and French in the app and the admin console

**Status:** Accepted · **Date:** 2026-12-15 · **Owner:** Alice

## Context

Drivers, mechanics and Nkenten staff need to use AutoCare in English or French. French copy is reviewed by Henry and Eugene.

The backend sends English text for some things (error messages, service names from the seed, reminder explanations). The team decided that translation happens in the front ends only: the Flutter app in `mobile/` (driver and mechanic flows, ADR-006) and the React admin console in `web/`. **No backend changes.**

## Decision

### 1. Mobile: Flutter gen-l10n with ARB files

- Strings live in `mobile/lib/l10n/app_en.arb` and `app_fr.arb`, configured in `l10n.yaml`. The generated code in `lib/l10n/gen/` is committed, so CI doesn't depend on generation.
- Screens read text with `context.l10n`. Plurals use ICU messages (French `one` covers 0 and 1).
- The language setting is System / English / French, stored with the other comfort settings.

### 2. Web: typed dictionaries, no i18n library

- Strings live in `web/src/i18n/en.ts`. `fr.ts` has the type `Messages = typeof en`, so a missing or extra French key fails `tsc`. Text with values in it is a function, for example `listingCount(n)`.
- `useT()` reads the current language from a React context. Without a provider it returns English, so unit tests don't need a wrapper.
- An EN / FR switch sits in the sidebar and on the log-in page. The choice is saved in `localStorage` (`autocare.lang`). On a first visit the console uses French if the browser language starts with `fr`, and English otherwise. `<html lang>` follows the choice.
- Dates and numbers use the dictionary's `locale` (`en-GB` / `fr-FR`).

### 3. Shared rules for both front ends

- **Labels come from codes, not from server text:** statuses, availability, history fields, service categories. An unknown code falls back to the server's English label.
- **Errors:** in English the app shows the server's message, as before. In French it maps the error code (`invalid_credentials`, `not_found`, `network_error`...) and falls back to a general message. State keeps the error itself, not a string, so switching language re-translates it.
- **Free text stays as typed:** garage names, neighbourhoods, assessor names, assessment basis, suspension reasons.
- **The same words in both front ends:** the console reuses the app's French terms ("Évalué par Nkenten", "Autodéclaré, non vérifié").
- **French typography:** a no-break space (U+00A0) before `? ! : ;`, inside `« »`, and between a number and its unit.

## Consequences

- Adding a language later means one new ARB file and one new dictionary. TypeScript and the parity tests point out every missing string.
- Every new screen must add its strings in both languages. Hard-coded text is a review finding.
- Text the backend writes in English stays English in French mode, apart from the mapped error codes. Today that's mainly the reminder explanations in `backend/app/modules/reminders/`. Translating them would need the API to send codes instead of sentences, which is a separate decision.
- French text is about 20% longer. Screens are tested in French at phone width (360 px) to catch overflow.

## Alternatives considered

- **Translate on the backend (an `Accept-Language` header):** one place for all text, but it touches every module and the team chose front-end only.
- **react-i18next for the web:** mature, but adds two dependencies and string keys TypeScript can't check without extra setup, for about 150 strings.
- **The `easy_localization` package for Flutter:** loads JSON at runtime, but gen-l10n is Flutter's built-in tool and gives typed getters.
