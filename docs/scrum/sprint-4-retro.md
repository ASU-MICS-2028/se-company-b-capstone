# Sprint 4 review and retrospective, and Sprint 5 planning

**Sprint:** 30 November – 2 December 2026 · **Goal:** reminder UI and mechanic search API; user interviews · **Scrum Master:** Henry

> Draft written on 2 December from the board and GitHub history. To be confirmed with the team.

## Result

The goal was **partly met**. **2 of 9 planned tasks are done:** the mechanic search API and the mobile design system. The user-story issues (#56–#58) aren't counted, because they close when their screens ship.

| Goal | Result |
|---|---|
| Mechanic search API | Done: #115 merged 2 Dec, closing #107 |
| Reminder UI | Not done. The React screens (#110) were closed when the team moved the driver app to Flutter (D-009). The work continues as M-05 (#121) |
| User interviews | Not done (#28). The personas still rest on assumptions |

The team merged 11 pull requests this sprint, but most of the work was outside the plan: Sprint 3 work landing late, and the move to Flutter.

| Delivered | Where |
|---|---|
| First release to staging | #105, 1 Dec |
| Mechanic search, profile and availability API | #115 |
| Mobile app scaffold and design system | #101, #116 |
| Architecture decisions for the Flutter app and offline use | #104 (ADR-006, ADR-007) |
| Product decision log | #98 |
| Acceptance cases for US-01, US-02, US-04, using Ama's demo car | #88, #113 |
| Availability probe for the 72-hour reliability run | #114 |
| Seed and vehicle fixes | #100, #102 |

Not delivered:
- **The reminders API (#106).** It wasn't started, and it's on the critical path for the reminder screens and the demo.
- **The staging certificate (#109).** Staging still serves Traefik's self-signed certificate, so the release build of the app can't connect to it.
- **The service-log API (#82, carried from Sprint 3).** It remained undelivered at the sprint cutoff. On 2 Dec, Germain pushed the replacement PR #133 against `dev`. Backend CI passed and #95 was closed as superseded. Review and Isaac's US-04 acceptance rerun were still pending.
- The interviews (#28), the admin table view (#34), and matching the requirement targets to the test plan (#37).

## Decisions made
- **Demo car (1 Dec, #32):** a 2025 US petrol Corolla sedan.
- **D-009 (2 Dec):** the driver and mechanic app is built in Flutter, and the React app becomes the admin console. The React driver-screen issues (#51, #78, #79, #80, #110) were closed and replaced by mobile issues M-01 to M-06 (#117–#122), plus an admin web issue (#127).
- **D-010 (2 Dec):** a confirmed lower odometer reading becomes the car's mileage, and reminders recalculate from it.

## What went well
- **Reviews caught real problems before they shipped.** Isaac's probe found the search-radius bug in #115. The #95 review exposed a conflict between the rule spec and D-001. The #116 review caught that two kinds of "unknown" reminder shared one label.
- **Decisions are written down.** The log now runs to D-010, and code reviews point to it.
- **Acceptance cases came before the screens,** so the mobile slices have clear targets.
- **The merge queue was cleared on 2 Dec,** with six PRs merged.

## What didn't go well
- **The plan and the work drifted apart.** Sprint 3 carry-over and the Flutter change took the time, and nobody re-planned when it happened.
- **Critical-path work slipped.** The reminders API did not start during the sprint, and the service-log rework was still awaiting review on #133 at the end of 2 Dec.
- **Reviews were the bottleneck** until the end of the sprint.
- **Stacked PRs caused trouble again.** #128 was briefly closed when #116's branch was deleted after merging, and it now needs a rebase.
- **The board needed hand-fixing.** Its auto-add and item-closed workflows fired unreliably.

## Actions

| Action | Owner |
|---|---|
| Owners of critical-path work report progress or blockers at every stand-up | Henry, everyone |
| Re-plan the sprint the same day the scope changes | Henry |
| Every PR gets a named reviewer when it opens | Henry |
| Before merging a PR that others build on, retarget the stacked PRs to `dev` | Whoever merges |
| Fix the staging certificate before any mobile build points at staging | Eugene |

## Sprint 5 planning (3–5 December)

**Proposed goal:** Ama's whole journey works through the API on staging, and the mobile app covers sign-up and adding a car.

*Proposed, to be agreed at planning on 3 December.*

| Issue | Task | Owner | Notes |
|---|---|---|---|
| #82 | Service-log API, rebuilt on `dev` | Germain | PR #133 passed Backend CI. Review and acceptance rerun pending. |
| #106 | Reminders API | Elise, with Germain once #82 lands | Carried from Sprint 4 |
| #108 | Admin API: listings and assessments | Isaac | Trimmed on 2 Dec |
| #109 | Staging certificate | Eugene | Carried. The rest of #109 moves to Sprint 6 |
| #112 | Staging check after the next release | Eugene | Carried |
| #118 | Mobile sign-up and log-in | Eugene | PR #128 |
| #119 | Mobile garage and add a car | To be confirmed | |
| #125 | Keep coordinates out of the nginx log | Isaac | |
| #85 | End-to-end API check on staging | Isaac | After #82 merges |
| #28 | Interview 2 drivers and 1 mechanic | Henry | Carried. Mechanic interview first (R-04) |

Moved to Sprint 6: the mobile log service, reminders and mechanic screens (#120–#122), the admin web (#127), the admin table view (#34), and matching the requirement targets to the test plan (#37).

*Board screenshot: to be added.*
