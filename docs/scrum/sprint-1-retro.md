# Sprint 1 review and retrospective

**Sprint:** 9–23 November 2026 · **Goal:** discovery and specs (UX, reminder rules, mechanic matching, test plan, risks, repo scaffold) · **Scrum Master:** Henry

> Draft written on 1 December from the board and GitHub history. To be confirmed with the team.

## Result

The goal was met: **14 of 14 planned tasks done**. The 23 November debrief accepted the UX documents, the rules spec and the test plan.

| Area | Delivered |
|---|---|
| UX and requirements (Alice, Elise) | 3 personas, 3 workflows, 14 user stories with acceptance criteria, 5 low-fidelity wireframes, requirements v1 (12 functional, 10 non-functional) |
| Intelligence and quality (Germain, Isaac) | Reminder rules spec (10 sourced rules), matching spec, vehicle catalogue (8 rows), 10 labelled demo mechanics, test plan outline, risk register (13 risks), availability formulas |
| Architecture (Eugene) | FastAPI and React skeletons talking to each other through the health check |

Carried into Sprint 2: the repo set-up (P2-01), the C4 diagrams, schema and API contract (P2-04 to P2-06), and the Scrum set-up tasks (SM-01 to SM-09).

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

*Board screenshot: to be added.*
