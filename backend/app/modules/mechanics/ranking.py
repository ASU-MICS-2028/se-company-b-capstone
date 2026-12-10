"""Swappable ranking strategies for mechanic search (Strategy pattern, ADR-005).

The matching engine filters candidates and splits them into ``assessed`` and
``not_assessed``. A strategy only orders each list. ``DistanceOnly`` is the
production ranking in docs/rules/02-mechanic-matching-spec.md (step 5) and the
research baseline. ``WeightedMultiCriteria`` is the transparent multi-criteria model
under evaluation (docs/research/). It is not used by the API until the evaluation
supports it.

Strategies are pure: same matches, radius and time give the same order.
"""

from __future__ import annotations

import math
from collections.abc import Mapping, Sequence
from dataclasses import dataclass, field
from datetime import datetime, timedelta
from types import MappingProxyType
from typing import TYPE_CHECKING, Protocol

if TYPE_CHECKING:  # avoid a runtime import cycle with matching.py
    from app.modules.mechanics.matching import Match

FRESHNESS = timedelta(hours=24)  # same window as matching.FRESHNESS


class RankingStrategy(Protocol):
    name: str
    version: str

    def rank(self, matches: Sequence[Match], *, radius_km: int, now: datetime) -> list[Match]:
        """Return ``matches`` in display order. Must not add or drop candidates."""
        ...


@dataclass(frozen=True)
class DistanceOnly:
    """Spec step 5: rounded distance, then newest report (missing last), then stable ID."""

    name: str = "distance_only"
    version: str = "1"

    def rank(self, matches: Sequence[Match], *, radius_km: int, now: datetime) -> list[Match]:
        def key(m: Match) -> tuple:
            newest_first = -m.reported_at.timestamp() if m.reported_at else math.inf
            return (m.distance_km, newest_first, m.mechanic_id)

        return sorted(matches, key=key)


# Factor values are fixed a priori (docs/research/model-changelog.md, v1), not fitted.
AVAILABILITY_SCORE = MappingProxyType(
    {"available": 1.0, "busy": 0.5, "unknown": 0.3, "unavailable": 0.0}
)
VERIFICATION_SCORE = MappingProxyType({"assessed": 1.0, "self_reported": 0.5})
PENDING_SCORE = 0.25  # overall assessment still pending

DEFAULT_WEIGHTS = MappingProxyType(
    {"distance": 0.45, "availability": 0.35, "freshness": 0.10, "verification": 0.10}
)


def factor_scores(m: Match, *, radius_km: int, now: datetime) -> dict[str, float]:
    """Each factor normalised to [0, 1], 1 = best. Shown to explain a ranking."""
    distance = max(0.0, 1.0 - m.distance_km_exact / radius_km)
    availability = AVAILABILITY_SCORE.get(m.availability, AVAILABILITY_SCORE["unknown"])
    if m.reported_at is None or m.reported_at > now:
        freshness = 0.0
    else:
        freshness = max(0.0, 1.0 - (now - m.reported_at) / FRESHNESS)
    if m.assessment_status == "pending":
        verification = PENDING_SCORE
    else:
        verification = VERIFICATION_SCORE.get(m.service_verification, 0.0)
    return {
        "distance": distance,
        "availability": availability,
        "freshness": freshness,
        "verification": verification,
    }


@dataclass(frozen=True)
class WeightedMultiCriteria:
    """Weighted sum of normalised factors. Ties fall back to the baseline order."""

    weights: Mapping[str, float] = field(default_factory=lambda: dict(DEFAULT_WEIGHTS))
    name: str = "weighted_multi_criteria"
    version: str = "1"

    def __post_init__(self):
        unknown = set(self.weights) - set(DEFAULT_WEIGHTS)
        if unknown:
            raise ValueError(f"Unknown factors: {sorted(unknown)}")
        if any(w < 0 for w in self.weights.values()):
            raise ValueError("Weights must be non-negative")
        if not math.isclose(sum(self.weights.values()), 1.0, abs_tol=1e-9):
            raise ValueError("Weights must sum to 1")

    def score(self, m: Match, *, radius_km: int, now: datetime) -> float:
        f = factor_scores(m, radius_km=radius_km, now=now)
        return sum(self.weights.get(k, 0.0) * v for k, v in f.items())

    def rank(self, matches: Sequence[Match], *, radius_km: int, now: datetime) -> list[Match]:
        baseline = DistanceOnly().rank(matches, radius_km=radius_km, now=now)
        position = {m.mechanic_id: i for i, m in enumerate(baseline)}

        def key(m: Match) -> tuple:
            # Round so float noise can't reorder equal scores; ties keep the baseline order.
            return (-round(self.score(m, radius_km=radius_km, now=now), 9), position[m.mechanic_id])

        return sorted(matches, key=key)


DISTANCE_ONLY = DistanceOnly()
