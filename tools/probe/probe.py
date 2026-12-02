"""72 h availability probe (P3-10, #39). Spec: docs/test/05-availability-reliability.md.

Every minute, runs three end-to-end checks against a deployed build and appends one CSV
row per check:

  health    GET /api/health                        200, status "ok", db "ok"
  reminder  GET /api/v1/vehicles/{id}/reminders    200, rule --rule-id in --rule-state
  search    GET /api/v1/mechanics/search           200, assessed IDs == --search-ids

A check is "up" when the expected status AND body arrive within --timeout seconds (2 s).
Slots are aligned to the minute in UTC. If a slot is missed (probe host asleep, overrun),
no row is written for it, so the analysis counts it as unknown, never as up.

Standard library only, so it runs on any small host. Example:

  python3 tools/probe/probe.py --base-url https://autocare-staging.example \\
      --build v0.4.0 --env staging --email probe@example.com --vehicle-id 1 \\
      --search-ids M01,M02 --out probe-v0.4.0.csv

The password is read from PROBE_PASSWORD so it never appears in shell history or logs.
"""

import argparse
import csv
import json
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from datetime import UTC, datetime, timedelta

FIELDS = [
    "slot_utc",  # scheduled minute, ISO 8601 UTC
    "started_utc",
    "probe",  # health | reminder | search
    "outcome",  # up | down
    "http_status",  # empty if no response
    "elapsed_ms",
    "correct",  # body matched expectations (true/false/empty if no body)
    "detail",  # short reason for a down result
    "build",
    "env",
    "fixture",
]


def request(method, url, timeout, token=None, body=None):
    """Return (status, parsed_json_or_None, elapsed_ms, error_text)."""
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, method=method)
    req.add_header("Accept", "application/json")
    if data is not None:
        req.add_header("Content-Type", "application/json")
    if token:
        req.add_header("Authorization", f"Bearer {token}")
    start = time.monotonic()
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            raw = resp.read()
            status = resp.status
    except urllib.error.HTTPError as e:
        raw, status = e.read(), e.code
    except Exception as e:  # network error or timeout observed by a working probe = down
        return None, None, round((time.monotonic() - start) * 1000), type(e).__name__
    elapsed = round((time.monotonic() - start) * 1000)
    try:
        parsed = json.loads(raw) if raw else None
    except ValueError:
        parsed = None
    return status, parsed, elapsed, ""


class Prober:
    def __init__(self, args):
        self.a = args
        self.base = args.base_url.rstrip("/")
        self.token = None

    def login(self):
        password = os.environ.get("PROBE_PASSWORD", "")
        status, body, _, err = request(
            "POST",
            f"{self.base}/api/v1/auth/login",
            self.a.timeout,
            body={"login": self.a.email, "password": password},
        )
        self.token = body.get("access_token") if status == 200 and body else None
        return self.token is not None

    def check_health(self):
        status, body, ms, err = request("GET", f"{self.base}/api/health", self.a.timeout)
        ok = (
            status == 200
            and isinstance(body, dict)
            and body.get("status") == "ok"
            and body.get("db") == "ok"
        )
        return status, body, ms, err, ok, "" if ok else f"health body {body}"

    def check_reminder(self):
        url = f"{self.base}/api/v1/vehicles/{self.a.vehicle_id}/reminders"
        if not self.token and not self.login():
            return None, None, 0, "login failed", False, "login failed"
        result = request("GET", url, self.a.timeout, token=self.token)
        if result[0] == 401 and self.login():  # token expired: retry once, timing the retry
            result = request("GET", url, self.a.timeout, token=self.token)
        status, body, ms, err = result
        cards = (
            {r.get("rule_id"): r.get("state") for r in (body or {}).get("reminders", [])}
            if isinstance(body, dict)
            else {}
        )
        state = cards.get(self.a.rule_id)
        ok = status == 200 and state in self.a.rule_state
        return status, body, ms, err, ok, "" if ok else f"{self.a.rule_id} state={state}"

    def check_search(self):
        params = {"service": self.a.search_service, "neighbourhood": self.a.search_area}
        if self.a.search_radius != 10:
            # Sending the default is rejected today: the API declares radius_km as
            # Literal[10, 20, 40] and Pydantic v2 won't coerce the query string "10" (422).
            params["radius_km"] = self.a.search_radius
        q = urllib.parse.urlencode(params)
        status, body, ms, err = request(
            "GET", f"{self.base}/api/v1/mechanics/search?{q}", self.a.timeout
        )
        ids = (
            sorted(m.get("id") for m in (body or {}).get("assessed", []))
            if isinstance(body, dict)
            else []
        )
        ok = status == 200 and ids == sorted(self.a.search_ids)
        return status, body, ms, err, ok, "" if ok else f"assessed={ids}"

    def run_slot(self, slot):
        rows = []
        for name, check in (
            ("health", self.check_health),
            ("reminder", self.check_reminder),
            ("search", self.check_search),
        ):
            started = datetime.now(UTC)
            status, body, ms, err, correct, why = check()
            in_time = ms <= self.a.timeout * 1000
            up = status is not None and correct and in_time
            detail = err or (why if not correct else "") or ("" if in_time else f"slow {ms} ms")
            rows.append(
                {
                    "slot_utc": slot.isoformat(timespec="seconds"),
                    "started_utc": started.isoformat(timespec="milliseconds"),
                    "probe": name,
                    "outcome": "up" if up else "down",
                    "http_status": status or "",
                    "elapsed_ms": ms,
                    "correct": "" if body is None else str(correct).lower(),
                    "detail": "" if up else detail[:200],
                    "build": self.a.build,
                    "env": self.a.env,
                    "fixture": self.a.fixture,
                }
            )
        return rows


def parse_args(argv=None):
    p = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    p.add_argument("--base-url", required=True)
    p.add_argument(
        "--build", required=True, help="Deployed build under test, e.g. v0.4.0 or sha-1a2b3c4"
    )
    p.add_argument("--env", default="staging")
    p.add_argument("--fixture", default="seed-1.0-sprint1", help="Seed/fixture version")
    p.add_argument(
        "--out", required=True, help="CSV file; appended to, so a restarted probe keeps one log"
    )
    p.add_argument("--hours", type=float, default=72)
    p.add_argument("--start", help="ISO UTC start, e.g. 2026-12-10T18:00:00Z; default next minute")
    p.add_argument("--interval", type=int, default=60, help="Seconds between slots")
    p.add_argument(
        "--timeout", type=float, default=2.0, help="Seconds; slower answers count as down"
    )
    p.add_argument("--email", required=True, help="Prepared probe driver account (D-008)")
    p.add_argument(
        "--vehicle-id", type=int, required=True, help="The probe driver's fixed demo car"
    )
    p.add_argument("--rule-id", default="R01")
    p.add_argument(
        "--rule-state",
        default="ok",
        type=lambda s: s.split(","),
        help="Accepted states, comma-separated",
    )
    p.add_argument("--search-service", default="brake_service")
    p.add_argument("--search-area", default="Osu")
    p.add_argument("--search-radius", type=int, default=10)
    p.add_argument(
        "--search-ids",
        required=True,
        type=lambda s: s.split(","),
        help="Expected assessed IDs, e.g. M01,M02",
    )
    p.add_argument("--once", action="store_true", help="Run one slot now and print it (smoke test)")
    return p.parse_args(argv)


def main(argv=None):
    a = parse_args(argv)
    prober = Prober(a)
    if a.once:
        for row in prober.run_slot(datetime.now(UTC).replace(second=0, microsecond=0)):
            print(row)
        return 0

    start = (
        datetime.fromisoformat(a.start.replace("Z", "+00:00"))
        if a.start
        else datetime.now(UTC).replace(second=0, microsecond=0) + timedelta(minutes=1)
    )
    end = start + timedelta(hours=a.hours)
    new_file = not os.path.exists(a.out)
    with open(a.out, "a", newline="") as f:
        w = csv.DictWriter(f, fieldnames=FIELDS)
        if new_file:
            w.writeheader()
        slot = start
        while slot < end:
            wait = (slot - datetime.now(UTC)).total_seconds()
            if wait > 0:
                time.sleep(wait)
            elif wait < -a.interval / 2:  # missed this slot: leave it unknown, don't backfill
                slot += timedelta(seconds=a.interval)
                continue
            w.writerows(prober.run_slot(slot))
            f.flush()
            slot += timedelta(seconds=a.interval)
    return 0


if __name__ == "__main__":
    sys.exit(main())
