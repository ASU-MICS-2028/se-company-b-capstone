# Research: mechanic ranking (DSR evaluation)

This folder holds the research side of the project, following the team's *Integrated Planning Guide: Agile Scrum within Design Science Research* (November 2026). The guide makes the **mechanic recommendation model** the research contribution and the app the demonstration vehicle. Decision D-011 (proposed) records the switch.

## The six logs from the guide

| Guide log | Where it lives | Status |
|---|---|---|
| Research / Decision Log | [requirements/decisions.md](../requirements/decisions.md) and the [ADRs](../adr/) | Running since Sprint 1 (D-001 to D-011) |
| Evaluation Log | [evaluation-log.md](evaluation-log.md) | Template; first entry after judging |
| Recommendation Model Changelog | [model-changelog.md](model-changelog.md) | v0 (baseline) and v1 (weighted) recorded |
| Stakeholder Feedback Log | [stakeholder-feedback-log.md](stakeholder-feedback-log.md) | Template; filled from #147 sessions and #28 interviews |
| Experiment / Test Case Register | [scenarios.json](scenarios.json) and [judgements/](judgements/) | 15 scenarios; judge sheet ready, grades pending |
| Sprint Research Summary | [sprint-research-summary.md](sprint-research-summary.md) | Template; back-fill from the [Sprint 1-4 retros](../scrum/) |

## Documents

- [00-contribution-statement.md](00-contribution-statement.md): problem, artifact, research questions, criteria and baselines. **Draft for supervisor sign-off.**
- [01-evaluation-protocol.md](01-evaluation-protocol.md): how the offline comparison is run and judged.

## Code

- `backend/app/modules/mechanics/ranking.py`: the ranking strategies (Strategy pattern, ADR-005). `DistanceOnly` is the production order and the baseline; `WeightedMultiCriteria` is the model under test. The API uses `DistanceOnly` only.
- `tools/eval/`: the offline evaluation (judge sheet, metrics, results) and the fictional evaluation listings generator.
- `tools/probe/`: system performance and availability (#39), reported alongside.

## ACM paper sources

| Paper section | Source |
|---|---|
| Introduction | Contribution statement, decision log |
| Approach / System design | Decision log, ADRs, ranking spec, model changelog |
| Evaluation | Evaluation log, probe report (#39), usability sessions with SUS (#147) |
| Discussion | Evaluation log limitations, threats in the protocol |
| Conclusion and future work | Contribution statement; deferred items (ML ranking, booking, payments) |
