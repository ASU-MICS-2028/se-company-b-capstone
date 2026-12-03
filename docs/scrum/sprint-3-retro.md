# Sprint 3 review and retrospective, and Sprint 4 planning

**Sprint:** 27–29 November 2026 · **Goal:** auth, vehicle and service-log API; high-fidelity wireframes; first frontend screens · **Scrum Master:** Henry

> Draft written on 1 December from the board and GitHub history. To be confirmed with the team.

## Result

The goal was **not met**. **4 of 19 issues closed.** The backend half was delivered, a day late; the frontend half wasn't started.

| Delivered | Where |
|---|---|
| Schema and API contract merged | #67 (27 Nov), #68 (29 Nov) |
| Sign-up, login and roles API | #91, merged 30 Nov |
| Register-vehicle API | #92, merged 30 Nov |
| Seed loader | #69, merged 30 Nov |
| Docker and Compose stack for staging | #94, merged 30 Nov; first release to staging on 1 Dec (#105) |

Isaac ran the acceptance cases against the API on 30 November: **10 of 14 checks pass**. All sign-up (US-01) and register-vehicle (US-02) checks pass. All four failures are in the service-log API (#95).

Not delivered:
- The service-log API (#82) remained undelivered at the sprint cutoff. The original PR (#95) still targeted the vehicle API branch at the time. See the Sprint 4 retrospective for the replacement.
- All frontend work: the mock API layer, the sign-up, register-vehicle and log-service screens, and the high-fidelity wireframes.
- The browser end-to-end check (#85), because there are no screens to test.

## What went well
- **Reviews got better.** Elise's review of #91 caught a phone-number bug (#96), which was fixed before merging.
- **Testing against the API early paid off.** Isaac found the service-log defects before any screen existed.
- **Decisions are now recorded.** Elise started a product decision log (#98) with eight entries.

## What didn't go well
- **The frontend fell behind.** The backend moved ahead while no screens were built, so nothing can be demoed in a browser.
- **17 endpoints had no owner.** Reminders, mechanic search and admin weren't planned; Elise raised it on 30 November (#103).
- **Work started outside the plan.** A Flutter mobile app (#101) and two architecture decisions for it (#104) were started without a team decision, using time the web screens needed.
- **Stacked PRs went stale.** #95 still targeted the vehicle API branch after it merged, so Backend CI did not run on that PR.

## Actions

| Action | Owner |
|---|---|
| Frontend screens are the top priority until the end-to-end check passes | Alice, Elise |
| Every planned task has one owner at sprint planning | Henry |
| Scope changes, such as the Flutter app, go to a team decision before any work | Henry, everyone |
| Retarget PRs to `dev` once their base branch merges | PR authors |

## Sprint 4 planning (30 Nov – 2 Dec)

**Goal:** reminder UI and mechanic search API; user interviews.

| Issue | Task | Owner |
|---|---|---|
| #106 | Reminders API | Elise |
| #107 | Mechanic search and profile API | Isaac |
| #108 | Admin API | Eugene |
| #109 | Staging follow-ups | Eugene |
| #110 | Reminder view and detail screens | To be confirmed |
| #28 | Interview 2 drivers and 1 mechanic | Alice |
| #34 | Admin table view | Elise |
| #37 | Reconcile requirement targets with the test plan | Isaac |

The demo car was decided on 1 December: a 2025 US petrol Corolla sedan (#32).

*Board screenshot: to be added.*
