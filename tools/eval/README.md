# Offline ranking evaluation

Compares the distance-only baseline (v0) with the weighted multi-criteria model (v1) on judged scenarios. Protocol: [docs/research/01-evaluation-protocol.md](../../docs/research/01-evaluation-protocol.md). Python 3.11+, standard library only (it imports the matching engine from `backend/app`).

```bash
python tools/eval/make_fixture.py                 # regenerate data/eval/mechanics-eval.json (deterministic)
python tools/eval/evaluate.py sheet --depth 5     # blind judge sheet -> docs/research/judgements/
python tools/eval/evaluate.py explain S01         # factor scores behind v1's order for one scenario
python tools/eval/evaluate.py run docs/research/judgements/judge-*.csv --k 3 --json results.json
python -m pytest tools/eval -q                    # metric and pipeline tests
```

Don't commit `judge-sheet.csv` with grades in it; judges save their own copies as `judge-<role>.csv`.
