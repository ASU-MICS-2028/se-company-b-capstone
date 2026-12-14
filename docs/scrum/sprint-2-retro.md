# Sprint 2 review and retrospective

**Sprint:** 24–26 November 2026 · **Goal:** close integration gaps; commit docs to the repo; schema, API contract and seed mapping; start engine v1 · **Scrum Master:** Henry

> Written on 1 December from the board and GitHub history. Delivery metrics added on 3 December in place of the team's own points.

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

## Delivery metrics (from the board)

> Added 3 December. The team's own retrospective points weren't collected, so this section estimates the retrospective from the Scrum board instead: how many tasks closed, and how long they took. User-story issues are left out, because they close when their screens ship. Each task counts once for every owner, so the per-owner rows can add up to more than the total. There is no story-point field on the board, so tasks are counted, not sized.

| Measure | Value |
|---|---|
| Planned tasks | 35 |
| Completed | 25 (71%) |
| Completed by the sprint end | 13 on time, 12 late, a median of 3 days late (max 6) |
| Dropped (closed as not planned) | 1 |
| Still open on 3 Dec | 9 |
| By priority (done of planned) | medium 5 of 10, high 20 of 25 |
| Median time to complete (tasks opened in the sprint) | 0.9 days |

| Owner | Tasks | Done on time | Done late | Still open |
|---|---|---|---|---|
| Alice | 6 | 0 | 2 | 4 |
| Elise | 5 | 0 | 0 | 4 |
| Eugene | 6 | 2 | 4 | 0 |
| Germain | 5 | 1 | 3 | 1 |
| Isaac | 6 | 3 | 2 | 1 |
| Henry | 14 | 8 | 3 | 3 |

**What the numbers suggest**

- **About two-thirds done, half of it late.** 25 of 35 tasks were completed, but only 13 by the end of the sprint. The rest closed a median of 3 days late, up to 6.
- **Medium-priority work slipped most.** 5 of 10 medium tasks were done, against 20 of 25 high.
- **The documentation tasks stalled.** Alice and Elise finished none of their Sprint 2 tasks on time, and 6 are still open (#30, #31, #33, #42, #71, #76). Most are document work that was overtaken by code and decisions rather than abandoned.
- **Scrum Master load.** Henry held 14 tasks, the most of anyone, and finished 8 on time.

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

*Board snapshot: the delivery metrics above, taken from the Scrum board on 3 December.*
