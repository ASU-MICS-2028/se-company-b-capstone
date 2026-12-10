"""Generate the fictional evaluation listings (data/eval/mechanics-eval.json).

The demo seed has 10 mechanics, so most searches return 1-3 candidates: too few to
tell ranking strategies apart. This builds a larger, clearly fictional set in the same
format as data/seed/mechanics.json, reusing its categories and neighbourhoods.
Deterministic: the same --seed always gives the same file. Not loaded by the app.

    python tools/eval/make_fixture.py            # writes data/eval/mechanics-eval.json
"""

from __future__ import annotations

import argparse
import json
import math
import random
from datetime import datetime, timedelta
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SEED = ROOT / "data" / "seed" / "mechanics.json"
OUT = ROOT / "data" / "eval" / "mechanics-eval.json"


def jitter(lat: float, lng: float, km: float, rng: random.Random) -> tuple[float, float]:
    """A point up to ``km`` from (lat, lng), uniform over the disc."""
    r = km * math.sqrt(rng.random())
    theta = rng.uniform(0, 2 * math.pi)
    dlat = (r * math.cos(theta)) / 111.32
    dlng = (r * math.sin(theta)) / (111.32 * math.cos(math.radians(lat)))
    return round(lat + dlat, 4), round(lng + dlng, 4)


def build(seed_data: dict, per_area: int, seed: int) -> dict:
    rng = random.Random(seed)
    ref = datetime.fromisoformat(seed_data["seed_reference_time"].replace("Z", "+00:00"))
    searchable = [c["id"] for c in seed_data["service_categories"] if c.get("searchable", True)]
    common = ["oil_service", "brake_service", "tyre_service"]
    mechanics = []
    n = 0
    for hood in seed_data["neighbourhoods"]:
        for _ in range(per_area):
            n += 1
            lat, lng = jitter(hood["lat"], hood["lng"], 2.5, rng)
            status = rng.choices(
                ["assessed", "pending", "self_reported", "suspended"], [75, 10, 10, 5]
            )[0]
            k = rng.randint(2, 4)
            cats = set(rng.sample(common, rng.randint(1, 2)))
            cats |= set(rng.sample(searchable, k))
            services = [
                {
                    "category": c,
                    "verification": (
                        "assessed"
                        if status == "assessed" and rng.random() < 0.8
                        else "self_reported"
                    ),
                }
                for c in sorted(cats)
            ]
            avail = rng.choices(["available", "busy", "unavailable", None], [50, 25, 15, 10])[0]
            age_h = rng.choice([rng.uniform(0, 6), rng.uniform(6, 24), rng.uniform(24, 72)])
            updated = None if avail is None else (ref - timedelta(hours=age_h))
            mechanics.append(
                {
                    "id": f"E{n:02d}",
                    "is_demo": True,
                    "name": f"EVAL - Mechanic E{n:02d}",
                    "neighbourhood": hood["name"],
                    "lat": lat,
                    "lng": lng,
                    "service_radius_km": rng.choice([8, 10, 12, 15, 20]),
                    "assessment_status": status,
                    "assessed_on": "2026-11-15" if status == "assessed" else None,
                    "services": services,
                    "availability_status": avail,
                    "availability_updated_at": (
                        updated.strftime("%Y-%m-%dT%H:%M:%SZ") if updated else None
                    ),
                    "published": status != "suspended",
                }
            )
    return {
        "version": "eval-1",
        "generated": f"tools/eval/make_fixture.py --seed {seed} --per-area {per_area}",
        "disclaimer": "Fictional mechanics for offline ranking evaluation only. Not real "
        "businesses. Never loaded by the app.",
        "seed_reference_time": seed_data["seed_reference_time"],
        "service_categories": seed_data["service_categories"],
        "neighbourhoods": seed_data["neighbourhoods"],
        "mechanics": mechanics,
    }


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    p.add_argument("--seed", type=int, default=2026)
    p.add_argument("--per-area", type=int, default=4)
    p.add_argument("--out", type=Path, default=OUT)
    a = p.parse_args()
    data = build(json.loads(SEED.read_text(encoding="utf-8")), a.per_area, a.seed)
    a.out.parent.mkdir(parents=True, exist_ok=True)
    a.out.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
    print(f"Wrote {len(data['mechanics'])} mechanics to {a.out.relative_to(ROOT)}")
