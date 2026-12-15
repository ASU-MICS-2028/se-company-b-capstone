"""NFR-01 response-time measurement (#192). Method: docs/test/03-test-plan-outline.md.

Three subcommands, standard library only:

  run      Sends a light, labelled load to a deployed build and writes one CSV row per request:
           100 sequential calls per endpoint, then 10 concurrent clients for 60 s.
           Endpoints: health, reminder (a prepared driver's car), search (brake, Osu, 10 km).
           Every request carries the user agent "nfr01-bench/<run-id>/<phase>", so the
           server's access log lines for the run can be picked out afterwards.
  summary  Client-side table from one or more run CSVs.
  nginx    Server-side table from the web container's nginx access log (the no_query
           format in web/nginx.conf ends with $request_time). Only lines with the
           nfr01-bench user agent are used.

Each table gives n, errors, p50, p95, p99, max and the share of responses under 500 ms,
per phase and endpoint. Percentiles use the nearest-rank method.

The password is read from PROBE_PASSWORD so it never appears in shell history or logs.
"""

import argparse
import csv
import json
import math
import os
import re
import sys
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
from collections import defaultdict
from datetime import UTC, datetime

UA_PREFIX = "nfr01-bench"
ENDPOINTS = ("health", "reminder", "search")
TARGET_MS = 500

FIELDS = [
    "run_id",
    "phase",  # sequential | concurrent
    "client",  # 0 for sequential, 0..N-1 for concurrent
    "endpoint",  # health | reminder | search
    "started_utc",
    "elapsed_ms",
    "http_status",  # empty if no response
    "ok",  # true if HTTP 200 arrived
    "error",  # exception name if no response
    "build",
    "env",
]


def request(method, url, timeout, user_agent, token=None, body=None):
    """Return (status, parsed_json_or_None, elapsed_ms, error_text)."""
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, method=method)
    req.add_header("Accept", "application/json")
    req.add_header("User-Agent", user_agent)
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
    except Exception as e:  # timeout or network error: no response
        return None, None, (time.monotonic() - start) * 1000, type(e).__name__
    elapsed = (time.monotonic() - start) * 1000
    try:
        parsed = json.loads(raw) if raw else None
    except ValueError:
        parsed = None
    return status, parsed, elapsed, ""


class Bench:
    def __init__(self, a):
        self.a = a
        self.base = a.base_url.rstrip("/")
        self.token = None
        self.lock = threading.Lock()
        self.rows = []
        q = urllib.parse.urlencode(
            {
                "service": a.search_service,
                "neighbourhood": a.search_area,
                "radius_km": a.search_radius,
            }
        )
        self.urls = {
            "health": f"{self.base}/api/health",
            "reminder": f"{self.base}/api/v1/vehicles/{a.vehicle_id}/reminders",
            "search": f"{self.base}/api/v1/mechanics/search?{q}",
        }

    def ua(self, phase):
        return f"{UA_PREFIX}/{self.a.run_id}/{phase}"

    def login(self, phase="login"):
        status, body, _, err = request(
            "POST",
            f"{self.base}/api/v1/auth/login",
            self.a.timeout,
            self.ua(phase),
            body={"login": self.a.email, "password": os.environ.get("PROBE_PASSWORD", "")},
        )
        token = body.get("access_token") if status == 200 and isinstance(body, dict) else None
        with self.lock:
            self.token = token
        return token is not None

    def call(self, phase, client, endpoint):
        token = self.token if endpoint == "reminder" else None
        started = datetime.now(UTC)
        status, _, ms, err = request(
            "GET", self.urls[endpoint], self.a.timeout, self.ua(phase), token
        )
        if status == 401 and endpoint == "reminder" and self.login(phase):
            # Token expired mid-run: log in again and time only the retried call.
            started = datetime.now(UTC)
            status, _, ms, err = request(
                "GET", self.urls[endpoint], self.a.timeout, self.ua(phase), self.token
            )
        row = {
            "run_id": self.a.run_id,
            "phase": phase,
            "client": client,
            "endpoint": endpoint,
            "started_utc": started.isoformat(timespec="milliseconds"),
            "elapsed_ms": f"{ms:.1f}",
            "http_status": status or "",
            "ok": str(status == 200).lower(),
            "error": err,
            "build": self.a.build,
            "env": self.a.env,
        }
        with self.lock:
            self.rows.append(row)

    def sequential(self):
        for endpoint in ENDPOINTS:
            for _ in range(self.a.sequential):
                self.call("sequential", 0, endpoint)
                time.sleep(self.a.pause)

    def concurrent(self):
        deadline = time.monotonic() + self.a.seconds

        def client(i):
            n = i  # stagger the starting endpoint so the mix stays even
            while time.monotonic() < deadline:
                self.call("concurrent", i, ENDPOINTS[n % len(ENDPOINTS)])
                n += 1
                time.sleep(self.a.pause)

        threads = [threading.Thread(target=client, args=(i,)) for i in range(self.a.clients)]
        for t in threads:
            t.start()
        for t in threads:
            t.join()


def percentile(values, p):
    """Nearest-rank percentile: the smallest value with at least p% of values at or below it."""
    if not values:
        return None
    s = sorted(values)
    return s[max(0, math.ceil(p / 100 * len(s)) - 1)]


def table(samples):
    """samples: {(phase, endpoint): [(ms_or_None, ok)]} -> markdown table lines."""
    lines = [
        "| Phase | Endpoint | n | Errors | p50 ms | p95 ms | p99 ms | Max ms | Under 500 ms |",
        "|---|---|---|---|---|---|---|---|---|",
    ]
    order = {e: i for i, e in enumerate(ENDPOINTS)}
    for phase, endpoint in sorted(
        samples, key=lambda k: (k[0] != "sequential", order.get(k[1], 9))
    ):
        rows = samples[(phase, endpoint)]
        times = [ms for ms, ok in rows if ok and ms is not None]
        errors = sum(1 for _, ok in rows if not ok)
        # An error never counts as fast: the share is over all requests, errors included.
        under = sum(1 for ms, ok in rows if ok and ms is not None and ms < TARGET_MS)

        def fmt(v):
            return "–" if v is None else f"{v:.0f}"

        lines.append(
            f"| {phase} | {endpoint} | {len(rows)} | {errors} ({errors / len(rows):.1%}) "
            f"| {fmt(percentile(times, 50))} | {fmt(percentile(times, 95))} "
            f"| {fmt(percentile(times, 99))} | {fmt(max(times) if times else None)} "
            f"| {under / len(rows):.1%} |"
        )
    return lines


def load_run_csv(paths):
    samples = defaultdict(list)
    for path in paths:
        with open(path, newline="") as f:
            for r in csv.DictReader(f):
                ok = r["ok"] == "true"
                samples[(r["phase"], r["endpoint"])].append((float(r["elapsed_ms"]), ok))
    return samples


# '... "GET /api/v1/mechanics/search HTTP/1.1" 200 1234 "nfr01-bench/<run>/<phase>" 0.042'
NGINX_LINE = re.compile(
    r'"(?P<method>[A-Z]+) (?P<path>\S+) [^"]*" (?P<status>\d{3}) \S+ '
    r'"(?P<ua>[^"]*)" (?P<rt>\d+(?:\.\d+)?)\s*$'
)


def endpoint_of(path):
    if path == "/api/health":
        return "health"
    if re.fullmatch(r"/api/v1/vehicles/\d+/reminders", path):
        return "reminder"
    if path == "/api/v1/mechanics/search":
        return "search"
    return None


def load_nginx(lines, run_id=None):
    """Parse access-log lines; keep only this tool's requests (optionally one run)."""
    samples = defaultdict(list)
    for line in lines:
        m = NGINX_LINE.search(line.rstrip("\n"))
        if not m or not m["ua"].startswith(UA_PREFIX + "/"):
            continue
        parts = m["ua"].split("/")
        if len(parts) < 3 or (run_id and parts[1] != run_id):
            continue
        endpoint = endpoint_of(m["path"])
        if endpoint is None:
            continue  # e.g. the login calls
        samples[(parts[2], endpoint)].append((float(m["rt"]) * 1000, m["status"] == "200"))
    return samples


def cmd_run(a):
    if not os.environ.get("PROBE_PASSWORD"):
        print("Set PROBE_PASSWORD first.", file=sys.stderr)
        return 2
    b = Bench(a)
    if not b.login():
        print("Login failed; check the account and PROBE_PASSWORD.", file=sys.stderr)
        return 1
    os.makedirs(os.path.dirname(os.path.abspath(a.out)), exist_ok=True)
    print(f"run {a.run_id}: user agent {UA_PREFIX}/{a.run_id}/<phase>", file=sys.stderr)
    first = datetime.now(UTC)
    if a.sequential:
        b.sequential()
    if a.clients and a.seconds:
        time.sleep(a.gap)
        b.concurrent()
    last = datetime.now(UTC)
    with open(a.out, "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=FIELDS)
        w.writeheader()
        w.writerows(sorted(b.rows, key=lambda r: r["started_utc"]))
    print(
        f"{len(b.rows)} requests, {first.isoformat(timespec='seconds')} to "
        f"{last.isoformat(timespec='seconds')}, written to {a.out}",
        file=sys.stderr,
    )
    print("\n".join(table(load_run_csv([a.out]))))
    return 0


def cmd_summary(a):
    print("\n".join(table(load_run_csv(a.csv))))
    return 0


def cmd_nginx(a):
    if a.log == "-":
        samples = load_nginx(sys.stdin, a.run_id)
    else:
        with open(a.log, encoding="utf-8", errors="replace") as f:
            samples = load_nginx(f, a.run_id)
    if not samples:
        print("No nfr01-bench lines found.", file=sys.stderr)
        return 1
    print("\n".join(table(samples)))
    return 0


def parse_args(argv=None):
    p = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    sub = p.add_subparsers(dest="cmd", required=True)

    r = sub.add_parser("run", help="send the load and write a CSV")
    r.add_argument("--base-url", required=True)
    r.add_argument("--build", required=True, help="Deployed build under test, e.g. v0.2.0")
    r.add_argument("--env", default="staging")
    r.add_argument("--email", required=True, help="Prepared probe driver account (D-008)")
    r.add_argument("--vehicle-id", type=int, required=True)
    r.add_argument("--search-service", default="brake_service")
    r.add_argument("--search-area", default="Osu")
    r.add_argument("--search-radius", type=int, default=10)
    r.add_argument("--sequential", type=int, default=100, help="Calls per endpoint, one at a time")
    r.add_argument("--clients", type=int, default=10)
    r.add_argument("--seconds", type=float, default=60)
    r.add_argument(
        "--pause",
        type=float,
        default=0.5,
        help="Seconds each client waits between calls (keeps the load light)",
    )
    r.add_argument("--gap", type=float, default=5, help="Seconds between the two phases")
    r.add_argument("--timeout", type=float, default=10)
    r.add_argument("--run-id", default=datetime.now(UTC).strftime("%Y%m%dT%H%M%SZ"))
    r.add_argument("--out", required=True)
    r.set_defaults(func=cmd_run)

    s = sub.add_parser("summary", help="client-side table from run CSVs")
    s.add_argument("csv", nargs="+")
    s.set_defaults(func=cmd_summary)

    n = sub.add_parser("nginx", help="server-side table from an nginx access log")
    n.add_argument("log", help="Log file, or - for stdin")
    n.add_argument("--run-id", help="Only this run (default: every nfr01-bench line)")
    n.set_defaults(func=cmd_nginx)
    return p.parse_args(argv)


def main(argv=None):
    a = parse_args(argv)
    return a.func(a)


if __name__ == "__main__":
    sys.exit(main())
