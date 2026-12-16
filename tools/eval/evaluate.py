"""Offline ranking evaluation: distance-only baseline vs weighted multi-criteria model.

Protocol: docs/research/01-evaluation-protocol.md. Standard library only; imports the
matching engine from backend/app (no database, no server).

    # 1. Blind judge sheet: the pooled top candidates of both strategies, in ID order
    python tools/eval/evaluate.py sheet --depth 5

    # 2. After judges fill in the `grade` column (one CSV per judge):
    python tools/eval/evaluate.py run docs/research/judgements/judge-*.csv --k 3

Each result list is the assessed list followed by the not-assessed list, as the app
shows them. Judging uses depth pooling (standard in IR evaluation): only the union of
each strategy's top ``--depth`` candidates is graded, and anything outside the pool
counts as grade 0. Keep --depth >= --k. Ungraded pooled candidates are reported.
"""

from __future__ import annotations

import argparse
import csv
import json
import statistics
import sys
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "backend"))
sys.path.insert(0, str(Path(__file__).resolve().parent))

from metrics import mean, ndcg_at_k, precision_at_k, reciprocal_rank  # noqa: E402

from app.modules.mechanics.matching import from_seed, neighbourhood_origin, search  # noqa: E402
from app.modules.mechanics.ranking import (  # noqa: E402
    DISTANCE_ONLY,
    WeightedMultiCriteria,
    factor_scores,
)

SCENARIOS = ROOT / "docs" / "research" / "scenarios.json"
SHEET_FIELDS = [
    "scenario_id", "service", "neighbourhood", "radius_km", "urgency", "situation",
    "mechanic_id", "list", "distance_km", "availability", "report_age_h", "verification",
    "grade", "judge_note",
]


def load(scenarios_path: Path):
    reg = json.loads(scenarios_path.read_text(encoding="utf-8"))
    snap = from_seed(json.loads((ROOT / reg["listings"]).read_text(encoding="utf-8")))
    return reg, snap


def strategies():
    return {"distance_only": DISTANCE_ONLY, "weighted_v1": WeightedMultiCriteria()}


def ranked_list(snap, sc, strategy):
    res = search(
        snap.listings,
        snap.categories,
        service=sc["service"],
        origin=neighbourhood_origin(sc["neighbourhood"], snap.neighbourhoods),
        radius_km=sc["radius_km"],
        include_unavailable=sc.get("include_unavailable", False),
        now=snap.reference_time,
        demo_mode=True,
        ranking=strategy,
    )
    return [(m, "assessed") for m in res.assessed] + [(m, "not_assessed") for m in res.not_assessed]


def cmd_sheet(a):
    reg, snap = load(a.scenarios)
    rows = []
    for sc in reg["scenarios"]:
        seen = {}
        for strat in strategies().values():
            for m, lst in ranked_list(snap, sc, strat)[: a.depth]:
                seen[m.mechanic_id] = (m, lst)
        if len(seen) < 3:
            print(f"warning: {sc['id']} has only {len(seen)} candidates", file=sys.stderr)
        for mid in sorted(seen):  # ID order: judges never see either strategy's ranking
            m, lst = seen[mid]
            age = (
                round((snap.reference_time - m.reported_at).total_seconds() / 3600, 1)
                if m.reported_at else ""
            )
            rows.append({
                **{k: sc.get(k, "") for k in
                   ("service", "neighbourhood", "radius_km", "urgency", "situation")},
                "scenario_id": sc["id"], "mechanic_id": mid, "list": lst,
                "distance_km": str(m.distance_km), "availability": m.availability,
                "report_age_h": age, "verification": m.service_verification
                if m.assessment_status != "pending" else "pending",
                "grade": "", "judge_note": "",
            })
    a.out.parent.mkdir(parents=True, exist_ok=True)
    with a.out.open("w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, SHEET_FIELDS)
        w.writeheader()
        w.writerows(rows)
    print(f"Wrote {len(rows)} candidates for {len(reg['scenarios'])} scenarios to {a.out}")


def read_grades(paths):
    """Mean grade per (scenario, mechanic) across judges, plus per-judge grades."""
    per_judge = {}
    for p in paths:
        with open(p, newline="", encoding="utf-8") as f:
            per_judge[Path(p).stem] = {
                (r["scenario_id"], r["mechanic_id"]): float(r["grade"])
                for r in csv.DictReader(f) if r.get("grade", "").strip()
            }
    pooled = defaultdict(list)
    for grades in per_judge.values():
        for key, g in grades.items():
            pooled[key].append(g)
    return {k: statistics.mean(v) for k, v in pooled.items()}, per_judge


def cmd_run(a):
    reg, snap = load(a.scenarios)
    grades, per_judge = read_grades(a.judgements)
    k = a.k
    results = {name: [] for name in strategies()}
    ungraded = set()
    for sc in reg["scenarios"]:
        lists = {name: ranked_list(snap, sc, s) for name, s in strategies().items()}
        pool = {m.mechanic_id for lst in lists.values() for m, _ in lst[:k]}
        ungraded |= {(sc["id"], mid) for mid in pool if (sc["id"], mid) not in grades}
        judged = [g for (sid, _), g in grades.items() if sid == sc["id"]]
        for name, lst in lists.items():
            ranked = [grades.get((sc["id"], m.mechanic_id), 0.0) for m, _ in lst]
            top = [m for m, _ in lst[:k]]
            results[name].append({
                "scenario": sc["id"],
                "order": [m.mechanic_id for m, _ in lst],
                f"p@{k}": precision_at_k(ranked, k),
                f"ndcg@{k}": ndcg_at_k(ranked, judged, k),
                "rr": reciprocal_rank(ranked),
                f"mean_km@{k}": mean([m.distance_km_exact for m in top]),
            })

    metrics = [f"p@{k}", f"ndcg@{k}", "rr", f"mean_km@{k}"]
    print(f"Judges: {', '.join(per_judge) or 'none'}; scenarios: {len(reg['scenarios'])}; K = {k}")
    if ungraded:
        print(f"warning: {len(ungraded)} top-{k} candidates ungraded (counted as 0): "
              f"{sorted(ungraded)[:10]}", file=sys.stderr)
    print("\n| Strategy | " + " | ".join(m.replace("rr", "MRR") for m in metrics) + " |")
    print("|---|" + "---|" * len(metrics))
    for name, rows in results.items():
        cells = []
        for m in metrics:
            v = mean([r[m] for r in rows])
            cells.append("n/a" if v is None else f"{v:.3f}")
        print(f"| {name} | " + " | ".join(cells) + " |")

    base, model = results["distance_only"], results["weighted_v1"]
    wins = sum(1 for b, w in zip(base, model) if (w[f"ndcg@{k}"] or 0) > (b[f"ndcg@{k}"] or 0))
    losses = sum(1 for b, w in zip(base, model) if (w[f"ndcg@{k}"] or 0) < (b[f"ndcg@{k}"] or 0))
    print(f"\nNDCG@{k} per scenario, weighted vs baseline: {wins} better, "
          f"{len(base) - wins - losses} same, {losses} worse")
    if a.json:
        a.json.write_text(json.dumps(results, indent=2, default=str), encoding="utf-8")
        print(f"Per-scenario results: {a.json}")


def cmd_explain(a):
    """Print each factor and the weighted score for one scenario (transparency check)."""
    reg, snap = load(a.scenarios)
    sc = next(s for s in reg["scenarios"] if s["id"] == a.scenario)
    model = WeightedMultiCriteria()
    for m, lst in ranked_list(snap, sc, model):
        f = factor_scores(m, radius_km=sc["radius_km"], now=snap.reference_time)
        s = model.score(m, radius_km=sc["radius_km"], now=snap.reference_time)
        parts = " ".join(f"{k}={v:.2f}" for k, v in f.items())
        print(f"{m.mechanic_id} {lst:<12} {m.distance_km} km {m.availability:<11} score={s:.3f}  {parts}")


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    p.add_argument("--scenarios", type=Path, default=SCENARIOS)
    sub = p.add_subparsers(dest="cmd", required=True)
    s = sub.add_parser("sheet", help="Write the blind judge sheet")
    s.add_argument("--out", type=Path, default=ROOT / "docs/research/judgements/judge-sheet.csv")
    s.add_argument("--depth", type=int, default=5, help="Pool depth per strategy")
    r = sub.add_parser("run", help="Score both strategies against judge grades")
    r.add_argument("judgements", nargs="+")
    r.add_argument("--k", type=int, default=3)
    r.add_argument("--json", type=Path)
    e = sub.add_parser("explain", help="Show factor scores for one scenario")
    e.add_argument("scenario")
    a = p.parse_args()
    {"sheet": cmd_sheet, "run": cmd_run, "explain": cmd_explain}[a.cmd](a)
