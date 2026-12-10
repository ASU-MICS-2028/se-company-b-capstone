# Recommendation model changelog

One entry per model version. Fields from the planning guide: version, date, factors and weights, changes, reason, evaluation status.

## v1: weighted multi-criteria (`WeightedMultiCriteria`), 10 Dec 2026

**Factors** (each normalised to 0–1, 1 = best; `ranking.factor_scores`):

| Factor | Weight | Score |
|---|---|---|
| Distance | 0.45 | 1 − distance / search radius |
| Availability | 0.35 | available 1.0 · busy 0.5 · unknown 0.3 · unavailable 0.0 (only listed when the driver includes unavailable) |
| Report freshness | 0.10 | 1 − report age / 24 h; 0 if missing or older |
| Verification | 0.10 | assessed 1.0 · self-reported 0.5 · overall assessment pending 0.25 |

- **Score:** the weighted sum. Ties fall back to the v0 order, so equal scores rank exactly as in the baseline.
- **Changes from v0:** availability, freshness and verification now affect the order, not just break ties.
- **Reason:** the planning guide's research problem. A free, assessed mechanic slightly further away should be able to rank above a busy one next door, while a much nearer mechanic should still win (see `test_ranking.py`).
- **How the weights were set:** a priori, before any judging. Distance stays the largest factor because a driver's travel cost is real. Availability comes second because a busy mechanic delays the repair. Freshness and verification refine the order. Verification has little effect inside the *assessed* list, where every candidate is assessed; it mostly orders the *not assessed* list.
- **Evaluation status:** not yet evaluated. Weights frozen for the main run ([protocol](01-evaluation-protocol.md)).

## v0: distance-only baseline (`DistanceOnly`), Sprint 2

- **Order:** distance rounded to 0.1 km, then the newest valid availability report (missing last), then mechanic ID. Matching spec step 5, `matching.py` since #107/#115.
- **Reason:** simple, predictable and easy to test. This was the first version that could be shipped.
- **Evaluation status:** production order. Used as the baseline.
