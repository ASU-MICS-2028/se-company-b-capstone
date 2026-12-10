"""Ranking-quality metrics for the offline evaluation (docs/research/01-evaluation-protocol.md).

Grades are graded relevance judgements: 0 not relevant, 1 acceptable, 2 good, 3 best.
``ranked`` is the grade of each returned candidate in display order.
A candidate counts as relevant when its grade is at least ``threshold`` (default 2).
"""

from __future__ import annotations

import math
from collections.abc import Sequence

RELEVANT = 2


def precision_at_k(ranked: Sequence[float], k: int, threshold: float = RELEVANT) -> float:
    """Relevant results in the top k, divided by k (empty slots count as not relevant)."""
    if k <= 0:
        raise ValueError("k must be positive")
    return sum(1 for g in ranked[:k] if g >= threshold) / k


def dcg_at_k(ranked: Sequence[float], k: int) -> float:
    """Discounted cumulative gain with exponential gain (2^g - 1) / log2(i + 1)."""
    return sum((2**g - 1) / math.log2(i + 2) for i, g in enumerate(ranked[:k]))


def ndcg_at_k(ranked: Sequence[float], judged: Sequence[float], k: int) -> float | None:
    """DCG of the ranking over DCG of the ideal order of every judged candidate.

    ``judged`` holds all grades for the scenario (both strategies' candidates), so a
    strategy that leaves out a good candidate is penalised. None if nothing is relevant.
    """
    ideal = dcg_at_k(sorted(judged, reverse=True), k)
    if ideal == 0:
        return None
    return dcg_at_k(ranked, k) / ideal


def reciprocal_rank(ranked: Sequence[float], threshold: float = RELEVANT) -> float:
    """1 / position of the first relevant result; 0 if none is returned."""
    for i, g in enumerate(ranked, start=1):
        if g >= threshold:
            return 1 / i
    return 0.0


def mean(values: Sequence[float | None]) -> float | None:
    xs = [v for v in values if v is not None]
    return sum(xs) / len(xs) if xs else None
