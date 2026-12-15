# Admin web console in English and French (design)

Approved in conversation on 2026-12-15 ("yeah translate the admin too"). Follows the mobile
localization (docs/superpowers/specs, feat/mobile-l10n-en-fr). French copy is reviewed by
Henry and Eugene.

## Intent
Nkenten staff can use the admin console (`web/`) in English or French, with the same words the
driver and mechanic apps use. Front end only: no backend changes.

## Approaches
- **A. Typed dictionary (picked).** `web/src/i18n/en.ts` holds every string (functions for
  interpolation and plurals); `fr.ts` is typed `Messages`, so a missing or extra French key
  fails `tsc`. `Intl` / `toLocaleDateString` handle dates and numbers. No new dependency.
- B. react-i18next. Mature, but adds two dependencies and string keys TypeScript can't check
  without extra setup, for about 150 strings.

## Design
- `I18nProvider` (React context) holds `lang` and `t`. `useT()` outside a provider returns
  English, so existing tests keep working unchanged.
- Choice: EN / FR toggle in the sidebar and on the log-in page, saved in `localStorage`
  (`autocare.lang`). First visit: French if `navigator.language` starts with `fr`, else English.
  `<html lang>` follows the choice.
- Labels are built from codes: assessment status, verification, availability, listing state,
  history fields, and the 10 seed service categories (French only; unknown categories and
  English use the server's label).
- Errors: English shows the server message as before. French maps known codes
  (`invalid_credentials`, `unauthorized`, `forbidden`, `not_found`, `future_date`,
  `validation_error`, `network_error`) and falls back to a generic message. Hooks keep the error
  object, not a string, so switching language re-renders the error.
- Domain functions take `t: Messages = en` as the last argument (English default).
- Free text stays as typed: garage names, neighbourhoods, assessor, basis, suspension reasons.
- French typography: no-break space (U+00A0) before ? ! : ; and inside « ».

## Tests
Existing 60 Vitest tests stay in English. New: French log-in page, French listings page,
French domain labels, key parity and no-empty-string check, language choice persistence.
