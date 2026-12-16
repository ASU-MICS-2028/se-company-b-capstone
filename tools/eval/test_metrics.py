"""Metric checks against hand-computed values, plus a smoke test of the whole pipeline.

Run: python -m pytest tools/eval -q   (needs no backend install beyond the standard library)
"""

import csv
import math
import subprocess
import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parent))

from metrics import dcg_at_k, mean, ndcg_at_k, precision_at_k, reciprocal_rank  # noqa: E402

HERE = Path(__file__).resolve().parent


def test_precision_at_k_counts_empty_slots_as_not_relevant():
    assert precision_at_k([3, 1, 2], 3) == pytest.approx(2 / 3)
    assert precision_at_k([3], 3) == pytest.approx(1 / 3)
    assert precision_at_k([], 3) == 0
    with pytest.raises(ValueError):
        precision_at_k([1], 0)


def test_dcg_matches_hand_computation():
    # (2^3-1)/log2(2) + (2^2-1)/log2(3) + (2^0-1)/log2(4)
    assert dcg_at_k([3, 2, 0], 3) == pytest.approx(7 + 3 / math.log2(3))


def test_ndcg_is_one_for_the_ideal_order_and_lower_otherwise():
    judged = [3, 2, 1, 0]
    assert ndcg_at_k([3, 2, 1], judged, 3) == pytest.approx(1.0)
    worse = ndcg_at_k([1, 2, 3], judged, 3)
    assert 0 < worse < 1


def test_ndcg_penalises_a_missing_good_candidate():
    # The strategy never returned the grade-3 candidate, but it was judged.
    assert ndcg_at_k([2, 1], [3, 2, 1], 3) < 1


def test_ndcg_undefined_when_nothing_is_relevant():
    assert ndcg_at_k([0, 0], [0, 0, 0], 3) is None


def test_reciprocal_rank():
    assert reciprocal_rank([1, 0, 2, 3]) == pytest.approx(1 / 3)
    assert reciprocal_rank([3]) == 1
    assert reciprocal_rank([1, 1]) == 0


def test_mean_skips_none():
    assert mean([1.0, None, 0.0]) == 0.5
    assert mean([None]) is None


def test_pipeline_sheet_then_run(tmp_path):
    """Generate the sheet, fill it with synthetic test grades, and score both strategies."""
    sheet = tmp_path / "sheet.csv"
    run = [sys.executable, str(HERE / "evaluate.py")]
    subprocess.run([*run, "sheet", "--out", str(sheet)], check=True, capture_output=True)
    rows = list(csv.DictReader(sheet.open(encoding="utf-8")))
    assert rows and {"scenario_id", "mechanic_id", "grade"} <= rows[0].keys()
    # Synthetic test grades only: available + near = 3, else 1. Never used as evidence.
    for r in rows:
        r["grade"] = 3 if r["availability"] == "available" and float(r["distance_km"]) < 5 else 1
    graded = tmp_path / "judge-test.csv"
    with graded.open("w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, rows[0].keys())
        w.writeheader()
        w.writerows(rows)
    out = subprocess.run(
        [*run, "run", str(graded), "--k", "3", "--json", str(tmp_path / "r.json")],
        check=True, capture_output=True, text=True,
    ).stdout
    assert "| distance_only |" in out and "| weighted_v1 |" in out
    assert "NDCG@3 per scenario" in out
