# ADR-006: Flutter app with Clean Architecture and BLoC

**Status:** Proposed · **Date:** 2026-11-30 · **Owner:** Alice

## Context

The driver and mechanic app is written in Flutter. The repo's `frontend/` currently holds a React + Vite scaffold, and issues #51, #78, #79 and #80 were written against it, so this ADR also needs the team to confirm that Flutter replaces it.

The app has to work on patchy, costly mobile data (proposal §5, 30 Nov meeting), so readings and service logs must save without internet and sync later (ADR-007). Screens are being built by one developer (Alice) in the time left before the 10 December demo, and the logic behind them (offline saving, validation, reminder display) needs tests that don't build widgets.

The backend already uses modules (ADR-001) with layers that point inward (ADR-002). Using the same shape on the app keeps one mental model for the whole team.

## Decision

Use **Clean Architecture, organised by feature**, with **BLoC** (`flutter_bloc`) for state management.

```
lib/
  core/              API client, local database, sync queue, network status, theme, errors
  features/
    auth/
    vehicles/
    service_logs/
    reminders/
    mechanics/
      data/          repository implementation, remote source (API), local source (SQLite), DTOs
      domain/        entities, repository interface, use cases
      presentation/  screens and widgets, Blocs/Cubits
```

- Features match the backend modules in ADR-001, so a change to one API module maps to one app folder.
- Dependencies point inward: presentation → domain ← data. Domain is plain Dart and imports neither Flutter nor any storage or HTTP package.
- **Blocs and Cubits** take user actions and emit screen states. They call domain interfaces only. They never check the network or touch SQLite.
- **Repositories** are the only place that knows about both the API and the local database. They decide what is stored on the phone and what is sent, and return the result to the Bloc (for example "saved" or "saved, waiting to sync"). See ADR-007.
- Use a **Cubit** for simple screens (forms, lists, toggles). Use a full **Bloc** with events only where a screen has a multi-step flow or several event sources, for example logging a service or showing sync status.
- Use cases are optional. Where a use case would only pass a call straight through to a repository, the Bloc may call the repository interface directly. Same allowance as ADR-002 for thin services.

## Consequences

- Blocs, Cubits and repositories can be unit-tested with fakes (`bloc_test`, `mocktail`), without widgets, a server or a database.
- Offline behaviour lives in one layer, so screens don't change when the sync logic changes.
- More files per feature than putting logic in widgets. Accepted for testability and so review can check the boundaries.
- BLoC adds boilerplate (states, events) compared with lighter options. Cubits keep most screens short.
- Boundaries are a convention, enforced in code review, as in ADR-001. A widget importing a repository or the database directly should be rejected in review.

## Alternatives considered

- **Riverpod (MVVM with Notifiers):** lighter and popular, but the developer writing the app hasn't used it, and learning it before the 10 December demo is a risk.
- **Provider with `ChangeNotifier`:** simple, but state changes are less explicit than BLoC's states, which makes multi-step flows and the sync status harder to follow and test.
- **MVP:** the presenter has to call the view back, which fights Flutter's reactive, rebuild-on-state model.
- **No layering (logic in widgets):** fastest to start, but offline logic would spread across screens and couldn't be tested without widgets.
- **Keep the React + Vite web frontend:** already scaffolded, but the team chose Flutter for the app. Building two frontends for one MVP isn't realistic in the timeline. *To confirm with Eugene.*
