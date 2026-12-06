# Sprint 2 review and retrospective

**Sprint:** 24–26 November 2026 · **Goal:** close integration gaps; commit docs to the repo; schema, API contract and seed mapping; start engine v1 · **Scrum Master:** Henry

> Draft written on 1 December from the board and GitHub history. To be confirmed with the team.

## Result

The goal was **partly met**. 13 of 35 issues were closed by the end of the sprint, and 10 more closed in the days after. **12 are still open.**

| Delivered | Where |
|---|---|
| Branch protection on `dev`, `staging` and `main`, with one review required | #40 |
| Sprint 1 specs, test plan, risk register and seed files on `dev` | #87 |
| Mechanic matching engine v1 with unit tests | #89 |
| Reminder engine (Corolla oil rules) | #90, merged 27 Nov |
| Schema, API contract, ADRs and C4 diagrams: PRs opened 24 Nov | #67, #68, #52, merged 27–29 Nov |

Still open: the story and UX updates (P1-08, P1-09, P1-11, P1-13, P1-16 to P1-18), exact seed thresholds (P3-08), and the Scrum tasks SM-10 to SM-13.

## What went well
- **The PR workflow took hold quickly.** All new work went through reviewed PRs from day one.
- **Both engines landed with tests**, and the matching engine on day two.
- **Cross-team checks caught problems early.** Isaac's schema-versus-seed check (#72) found five gaps, and all were fixed before the schema merged.

## What didn't go well
- **Reviews were slow.** Eugene's four PRs waited three days for a first review, which blocked the API work.
- **The UX side stalled.** None of the story updates that the engines needed (P1-09, P1-11) started.
- **Decisions came late.** The demo car decision (P1-10) was due 24 November and was only made on 1 December. It blocked the persona update and the test plan.
- **The sprint was too full for three days**: 35 issues, including the Sprint 1 carry-over.

## Actions for Sprint 3

| Action | Owner |
|---|---|
| Review a PR within one working day of it being opened | Everyone |
| Make blocking decisions at the next standup, not by issue | Henry |
| Plan only what fits in three days; move the rest explicitly | Henry |

*Board screenshot: to be added.*
