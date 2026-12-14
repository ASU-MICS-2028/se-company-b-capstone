# Sprint 1 review and retrospective

**Sprint:** 9–23 November 2026 · **Goal:** discovery and specs (UX, reminder rules, mechanic matching, test plan, risks, repo scaffold) · **Scrum Master:** Henry

> Written on 1 December from the board and GitHub history. Delivery metrics added on 3 December in place of the team's own points.

## Result

The goal was met: **14 of 14 planned tasks done**. The 23 November debrief accepted the UX documents, the rules spec and the test plan.

| Area | Delivered |
|---|---|
| UX and requirements (Alice, Elise) | 3 personas, 3 workflows, 14 user stories with acceptance criteria, 5 low-fidelity wireframes, requirements v1 (12 functional, 10 non-functional) |
| Intelligence and quality (Germain, Isaac) | Reminder rules spec (10 sourced rules), matching spec, vehicle catalogue (8 rows), 10 labelled demo mechanics, test plan outline, risk register (13 risks), availability formulas |
| Architecture (Eugene) | FastAPI and React skeletons talking to each other through the health check |

Carried into Sprint 2: the repo set-up (P2-01), the C4 diagrams, schema and API contract (P2-04 to P2-06), and the Scrum set-up tasks (SM-01 to SM-09).

## Delivery metrics (from the board)

> Added 3 December. The team's own retrospective points weren't collected, so this section estimates the retrospective from the Scrum board instead: how many tasks closed, and how long they took. User-story issues are left out, because they close when their screens ship. Each task counts once for every owner, so the per-owner rows can add up to more than the total. There is no story-point field on the board, so tasks are counted, not sized.

| Measure | Value |
|---|---|
| Planned tasks | 14 |
| Completed | 14 (100%) |
| Completed by the sprint end | Not measurable (see below) |
| Dropped (closed as not planned) | 0 |
| Still open on 3 Dec | 0 |
| By priority (done of planned) | low 1 of 1, medium 6 of 6, high 7 of 7 |

| Owner | Tasks | Done on time | Done late | Still open |
|---|---|---|---|---|
| Alice | 5 | – | – | 0 |
| Elise | 5 | – | – | 0 |
| Eugene | 2 | – | – | 0 |
| Germain | 7 | – | – | 0 |
| Isaac | 7 | – | – | 0 |

*On-time and late columns are left blank for Sprint 1, because the GitHub dates show the import, not the work.*

**What the numbers suggest**

- **Everything planned was done.** All 14 discovery and spec tasks closed.
- **Timing can't be measured from GitHub.** The tasks were moved from the spreadsheet tracker into GitHub on 24 Nov and closed the same day, so their GitHub dates show the import, not when the work was finished. The tracker showed them done by the end of the sprint.
- **The load was uneven.** Germain and Isaac carried 7 tasks each, while Eugene had 2.

## What went well
- The specs are thorough and sourced. Every reminder threshold names its manufacturer document.
- Specs and seed data were ready before any feature code, so Sprint 2 could build on them.

## What didn't go well
- **The work lived outside the repo.** At the end of the sprint, `docs/` and `data/seed/` were empty on every branch.
- **The README said the architecture docs were in progress, but nothing was committed.**
- **The Scrum set-up came late.** The board, roles, standup time and burndown were only recorded on 24 November.
- **Commits went straight to `dev`** from one author, with no pull requests.
- **The sprint planned an end-to-end thin slice (SM-02)** but delivered specs, so the plan and the goal didn't match.

## Actions for Sprint 2

| Action | Owner | Outcome |
|---|---|---|
| Commit all Sprint 1 documents and seed files through PRs | Germain, Isaac, Alice | Done for specs and seed (#87); UX document still open (P1-13) |
| Turn on branch protection and the PR workflow | Eugene | Done 24 Nov (#40) |
| Set up the board, roles and burndown | Henry | Done 24 Nov |

*Board snapshot: the delivery metrics above, taken from the Scrum board on 3 December.*
