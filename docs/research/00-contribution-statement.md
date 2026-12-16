# Contribution statement

**Status: draft, 10 Dec 2026. Needs team agreement and supervisor sign-off.** Template from the planning guide, section 3, filled in for the system as built.

## Research problem

Drivers in Accra choosing a mechanic face providers that differ in distance, whether they are assessed for the specific service, whether they are available now, and how recent that availability report is. Ranking by distance alone, as most directory apps and our current app do, can put a busy or unverified mechanic above a slightly further one who is assessed and free.

## Artifact

A **transparent, multi-criteria, location-aware ranking model** for mechanic recommendations (the research contribution), demonstrated in the Nkenten AutoCare app (the supporting product: reminders, service log and mechanic search, in Flutter with a FastAPI back end).

The model scores each candidate on four normalised factors (distance within the search radius, availability, report freshness, service verification), combines them with fixed weights, and can explain every ranking factor by factor. Location is used for the request only and never stored or logged (NFR-06, MT-15).

## Research questions

- **RQ1 (quality):** Does the weighted multi-criteria ranking produce better-ranked recommendations than distance-only ranking, measured by NDCG@3, Precision@3 and MRR against judged scenarios?
- **RQ2 (convenience):** How much further, on average, are the top-3 recommendations under the weighted model?
- **RQ3 (feasibility):** Can the model run inside a privacy-preserving, explainable mobile service within its performance and usability targets (NFR-03, NFR-09)?

## Knowledge contribution

Evidence on whether, and by how much, a transparent multi-criteria ranking improves recommendation quality over a distance-only baseline for automotive services in an Accra setting, and at what cost in distance.

## Evaluation criteria (set before judging)

| Criterion | Measure | Source |
|---|---|---|
| Ranking quality | NDCG@3, Precision@3, MRR | Offline evaluation ([protocol](01-evaluation-protocol.md)) |
| Geographic convenience | Mean distance of the top 3 (km) | Offline evaluation |
| System performance | API response time and availability | 72 h probe (#39) |
| Usability | Task completion (NFR-03) and System Usability Scale (SUS) | Driver sessions (#147) |

## Baselines

1. **Distance-only ranking** (production order, matching spec step 5): `DistanceOnly`, model v0.
2. **Transparent weighted multi-criteria ranking**: `WeightedMultiCriteria`, model v1.
3. Machine-learned ranking is **out of scope**: there is no labelled interaction data to train on. Future work.

## Scope limits (stated up front)

- The listings are fictional (`data/eval/`), and there is no service-quality or rating data, so "quality" in the guide is represented only by assessment and verification status.
- The judges are a small, local panel. Results are evidence for this setting, not a general claim.
