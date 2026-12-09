"""Turn a probe CSV into the availability and reliability report (P3-10, #39).

Formulas and counting rules: docs/test/05-availability-reliability.md.

  python3 tools/probe/analyse.py probe-v0.4.0.csv --start 2026-12-10T18:00:00Z --hours 72

Each scheduled one-minute slot in the window is up, down or unknown (no row: probe host
missed it). Incidents are consecutive observed up->down transitions; an unknown gap breaks
the chain. Outages already in progress at the window start (left-censored) or still open at
the end (right-censored) are reported but excluded from MTTR.
"""

import argparse
import csv
import math
import sys
from collections import defaultdict
from datetime import datetime, timedelta

PROBES = ("health", "reminder", "search")


def parse_time(s):
    return datetime.fromisoformat(s.replace("Z", "+00:00"))


def slot_states(rows, start, slots, interval):
    """Map probe -> list of 'up'/'down'/None (unknown) for each scheduled slot."""
    seen = defaultdict(dict)
    for r in rows:
        t = parse_time(r["slot_utc"])
        i = round((t - start).total_seconds() / interval)
        if 0 <= i < slots:
            # if a slot was logged twice (restart), any down wins: never overstate uptime
            prev = seen[r["probe"]].get(i)
            seen[r["probe"]][i] = "down" if "down" in (prev, r["outcome"]) else r["outcome"]
    return {p: [seen[p].get(i) for i in range(slots)] for p in PROBES}


def metrics(states, interval_s=60, mission_h=0.5):
    """Metrics for one probe's slot list, per the spec's formulas (hours)."""
    h = interval_s / 3600
    U = states.count("up") * h
    D = states.count("down") * h
    X = states.count(None) * h
    T = U + D + X

    # incidents: observed up -> down with no unknown gap between
    onsets = [i for i in range(1, len(states)) if states[i - 1] == "up" and states[i] == "down"]

    # outages: maximal runs of 'down'; complete only if preceded and followed by observed 'up'
    complete, censored = [], 0
    i = 0
    while i < len(states):
        if states[i] == "down":
            j = i
            while j < len(states) and states[j] == "down":
                j += 1
            before = states[i - 1] if i > 0 else "edge"
            after = states[j] if j < len(states) else "edge"
            if before == "up" and after == "up":
                complete.append((j - i) * h)
            else:
                censored += 1
            i = j
        else:
            i += 1

    n = len(onsets)
    out = {
        "observed_h": U + D,
        "up_h": U,
        "down_h": D,
        "unknown_h": X,
        "coverage": (U + D) / T if T else None,
        "availability": U / (U + D) if U + D else None,
        "availability_bounds": (U / T, (U + X) / T) if T else (None, None),
        "incidents": n,
        "complete_outages": len(complete),
        "censored_outages": censored,
        "failure_rate_per_h": n / U if U and n else (0.0 if U else None),
        "mtbf_h": U / n if n else None,
        "mttr_min": sum(complete) / len(complete) * 60 if complete else None,
        "mission_h": mission_h,
    }
    lam = out["failure_rate_per_h"]
    out["reliability"] = math.exp(-lam * mission_h) if lam else None
    # n = 0: report zero observed failures and the optional one-sided 95% upper bound on lambda
    out["lambda_upper_95"] = -math.log(0.05) / U if n == 0 and U else None
    return out


def pct(x, digits=4):
    return "n/a" if x is None else f"{x * 100:.{digits}f}%"


def num(x, fmt="{:.4f}"):
    return "n/a" if x is None else fmt.format(x)


def report(results, meta):
    header = [
        "Probe",
        "Up / down / unknown slots",
        "Coverage",
        "Availability",
        "Bounds",
        "Incidents (censored)",
        "MTBF",
        "MTTR",
        f"R({meta['mission']} h)",
    ]
    lines = [
        f"## Availability run: {meta['build']} on {meta['env']}",
        "",
        f"Window {meta['start']} to {meta['end']} UTC ({meta['hours']} h), "
        f"probe interval {meta['interval']} s, timeout {meta['timeout']} s. "
        "Values are **measured**.",
        "",
        "| " + " | ".join(header) + " |",
        "|" + "---|" * len(header),
    ]
    for p, (m, counts) in results.items():
        lo, hi = m["availability_bounds"]
        if m["incidents"]:
            rel = pct(m["reliability"], 2)
        elif m["lambda_upper_95"]:
            rel = f"zero failures in {m['up_h']:.1f} h; λ ≤ {num(m['lambda_upper_95'])}/h (95%)"
        else:
            rel = "n/a"
        cells = [
            p,
            f"{counts['up']} / {counts['down']} / {counts['unknown']}",
            pct(m["coverage"], 2),
            pct(m["availability"]),
            f"{pct(lo, 2)}–{pct(hi, 2)}",
            f"{m['incidents']} ({m['censored_outages']})",
            num(m["mtbf_h"], "{:.2f} h"),
            num(m["mttr_min"], "{:.1f} min"),
            rel,
        ]
        lines.append("| " + " | ".join(cells) + " |")
    lines += [
        "",
        "Assumptions: constant failure rate for this build, configuration and probe workload; "
        "unknown slots are probe-host gaps, not outages; planned downtime counts as down.",
    ]
    return "\n".join(lines)


def main(argv=None):
    p = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    p.add_argument("csv")
    p.add_argument("--start", required=True, help="Window start, ISO UTC")
    p.add_argument("--hours", type=float, default=72)
    p.add_argument("--interval", type=int, default=60)
    p.add_argument("--mission-hours", type=float, default=0.5)
    a = p.parse_args(argv)

    with open(a.csv, newline="") as f:
        rows = list(csv.DictReader(f))
    start = parse_time(a.start)
    slots = round(a.hours * 3600 / a.interval)
    states = slot_states(rows, start, slots, a.interval)
    results = {}
    for probe, s in states.items():
        counts = {"up": s.count("up"), "down": s.count("down"), "unknown": s.count(None)}
        results[probe] = (metrics(s, a.interval, a.mission_hours), counts)
    builds = sorted({r["build"] for r in rows}) or ["?"]
    envs = sorted({r["env"] for r in rows}) or ["?"]
    if len(builds) > 1:
        print(
            f"WARNING: more than one build in the log: {builds}. Report each build separately.",
            file=sys.stderr,
        )
    print(
        report(
            results,
            {
                "build": ", ".join(builds),
                "env": ", ".join(envs),
                "start": start.isoformat(timespec="minutes"),
                "end": (start + timedelta(hours=a.hours)).isoformat(timespec="minutes"),
                "hours": a.hours,
                "interval": a.interval,
                "timeout": 2,
                "mission": a.mission_hours,
            },
        )
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
