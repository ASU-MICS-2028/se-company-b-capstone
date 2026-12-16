"""Ranking strategies (ranking.py): baseline parity and the weighted multi-criteria model."""

import json
from dataclasses import replace
from datetime import timedelta
from decimal import Decimal
from pathlib import Path

import pytest

from app.modules.mechanics.matching import Match, from_seed, neighbourhood_origin, search
from app.modules.mechanics.ranking import (
    DEFAULT_WEIGHTS,
    DISTANCE_ONLY,
    WeightedMultiCriteria,
    factor_scores,
)

SEED = Path(__file__).resolve().parents[3] / "data" / "seed" / "mechanics.json"


@pytest.fixture(scope="module")
def seed():
    return from_seed(json.loads(SEED.read_text(encoding="utf-8")))


def match(mid, km, availability="available", age_h=1.0, verification="assessed",
          status="assessed", now=None):
    return Match(
        mechanic_id=mid,
        name=mid,
        neighbourhood="Osu",
        distance_km=Decimal(str(round(km, 1))),
        distance_km_exact=km,
        availability=availability,
        reported_at=None if age_h is None else now - timedelta(hours=age_h),
        assessment_status=status,
        service_verification=verification,
        assessed_on=None,
        is_demo=True,
    )


def ids(ms):
    return [m.mechanic_id for m in ms]


@pytest.mark.parametrize(
    "service,area,radius,include",
    [
        ("brake_service", "Osu", 10, False),
        ("brake_service", "Osu", 10, True),
        ("brake_service", "Osu", 20, False),
        ("oil_service", "East Legon", 10, False),
        ("oil_service", "Madina", 40, True),
        ("tyre_service", "Kasoa", 40, False),
    ],
)
def test_default_ranking_is_the_spec_distance_only_order(seed, service, area, radius, include):
    common = dict(
        service=service,
        origin=neighbourhood_origin(area, seed.neighbourhoods),
        radius_km=radius,
        include_unavailable=include,
        now=seed.reference_time,
        demo_mode=True,
    )
    default = search(seed.listings, seed.categories, **common)
    explicit = search(seed.listings, seed.categories, ranking=DISTANCE_ONLY, **common)
    assert default == explicit


def test_weighted_keeps_the_same_candidates_and_lists(seed):
    common = dict(
        service="brake_service",
        origin=neighbourhood_origin("Osu", seed.neighbourhoods),
        radius_km=40,
        include_unavailable=True,
        now=seed.reference_time,
        demo_mode=True,
    )
    base = search(seed.listings, seed.categories, **common)
    weighted = search(seed.listings, seed.categories, ranking=WeightedMultiCriteria(), **common)
    assert sorted(ids(base.assessed)) == sorted(ids(weighted.assessed))
    assert sorted(ids(base.not_assessed)) == sorted(ids(weighted.not_assessed))
    assert base.hidden_unavailable == weighted.hidden_unavailable


def test_weighted_prefers_a_slightly_further_available_mechanic(seed):
    now = seed.reference_time
    near_busy = match("A", 2.0, "busy", now=now)
    far_free = match("B", 3.0, "available", now=now)
    assert ids(DISTANCE_ONLY.rank([near_busy, far_free], radius_km=10, now=now)) == ["A", "B"]
    assert ids(WeightedMultiCriteria().rank([near_busy, far_free], radius_km=10, now=now)) == [
        "B",
        "A",
    ]


def test_weighted_still_prefers_a_much_nearer_mechanic(seed):
    now = seed.reference_time
    near_busy = match("A", 0.5, "busy", now=now)
    far_free = match("B", 9.5, "available", now=now)
    assert ids(WeightedMultiCriteria().rank([near_busy, far_free], radius_km=10, now=now)) == [
        "A",
        "B",
    ]


def test_factor_scores_are_normalised(seed):
    now = seed.reference_time
    f = factor_scores(match("A", 5.0, "busy", age_h=12, now=now), radius_km=10, now=now)
    assert f == pytest.approx(
        {"distance": 0.5, "availability": 0.5, "freshness": 0.5, "verification": 1.0}
    )
    stale = factor_scores(match("B", 10.0, "unknown", age_h=None, now=now), radius_km=10, now=now)
    assert stale["distance"] == 0.0 and stale["freshness"] == 0.0
    pending = match("C", 1.0, verification="self_reported", status="pending", now=now)
    assert factor_scores(pending, radius_km=10, now=now)["verification"] == 0.25


def test_equal_scores_fall_back_to_the_baseline_order(seed):
    now = seed.reference_time
    a = match("M02", 3.0, now=now)
    b = replace(a, mechanic_id="M01")
    assert ids(WeightedMultiCriteria().rank([a, b], radius_km=10, now=now)) == ["M01", "M02"]


def test_distance_only_weights_reduce_to_the_baseline(seed):
    now = seed.reference_time
    ms = [match("A", 4.0, "busy", now=now), match("B", 1.0, "unknown", now=now),
          match("C", 2.5, "available", now=now)]
    w = WeightedMultiCriteria(
        weights={"distance": 1.0, "availability": 0.0, "freshness": 0.0, "verification": 0.0}
    )
    assert ids(w.rank(ms, radius_km=10, now=now)) == ids(
        DISTANCE_ONLY.rank(ms, radius_km=10, now=now)
    )


@pytest.mark.parametrize(
    "weights",
    [
        {"distance": 0.5, "availability": 0.5, "freshness": 0.1, "verification": 0.0},
        {"distance": 1.2, "availability": -0.2, "freshness": 0.0, "verification": 0.0},
        {"distance": 0.5, "rating": 0.5},
    ],
)
def test_invalid_weights_are_rejected(weights):
    with pytest.raises(ValueError):
        WeightedMultiCriteria(weights=weights)


def test_default_weights_sum_to_one():
    assert sum(DEFAULT_WEIGHTS.values()) == pytest.approx(1.0)
