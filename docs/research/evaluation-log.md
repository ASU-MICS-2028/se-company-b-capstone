# Evaluation log

One entry per evaluation run. Fields from the planning guide: experiment ID, date, research question, baselines, dataset and scenarios, metrics and results, limitations.

## Template

```
## EXP-NN: <short title>, <date>

- Research question: RQ1 / RQ2 / RQ3
- Models: v0 (DistanceOnly) vs v1 (WeightedMultiCriteria); git commit <sha>
- Dataset: data/eval/mechanics-eval.json (eval-1, seed 2026); docs/research/scenarios.json v1 (15 scenarios)
- Judges: <roles only, e.g. "mechanic, outside team"; no names>; agreement: <exact %, within-1 %>
- Command: python tools/eval/evaluate.py run docs/research/judgements/judge-*.csv --k 3 --json <file>

| Strategy | P@3 | NDCG@3 | MRR | Mean km@3 |
|---|---|---|---|---|
| v0 distance_only | | | | |
| v1 weighted | | | | |

- NDCG@3 per scenario, v1 vs v0: <n> better, <n> same, <n> worse
- Success criterion met? <yes/no, against the protocol>
- Sensitivity (±0.05 per weight): <holds / changes>
- Limitations: <anything that happened in this run>
```

## Planned

- **EXP-01:** main comparison, v0 vs v1, once at least two judges have graded `judgements/judge-sheet.csv`.
- **EXP-02:** sensitivity of v1's weights (protocol, "Rules that keep the result honest").
- **System performance and availability:** the 72 h probe run (#39), 10–13 Dec, reported from `tools/probe/analyse.py`.
- **Usability:** task completion and SUS from the #147 sessions.
