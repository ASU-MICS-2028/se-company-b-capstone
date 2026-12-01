# Availability probe (P3-10, #39)

Runs the 72-hour availability measurement defined in [docs/test/05-availability-reliability.md](../../docs/test/05-availability-reliability.md). Python 3.11+, standard library only.

- `probe.py` makes three checks every minute and appends one CSV row per check:
  - `health`: `GET /api/health`
  - `reminder`: a prepared driver's demo car shows the expected R01 state
  - `search`: brake mechanics in Osu return the expected assessed IDs

  A check is `up` only if the expected status and body arrive within 2 s. A missed slot writes no row, so it counts as unknown, not up.
- `analyse.py` turns the CSV into the report table: coverage, availability and bounds, incidents, MTBF, MTTR and mission reliability.
- `test_analyse.py` checks the analysis against the spec's worked example. Run it with `python3 -m pytest tools/probe -q`.

## Run

```bash
# 1. Smoke test: one slot, printed
PROBE_PASSWORD=... python3 tools/probe/probe.py --base-url https://<staging> --build <tag> --env staging \
  --email probe@example.com --vehicle-id <id> --search-ids M01 --out /dev/null --once

# 2. The 72 h run (use nohup, tmux or a systemd unit on the probe host)
PROBE_PASSWORD=... nohup python3 tools/probe/probe.py --base-url https://<staging> --build <tag> --env staging \
  --email probe@example.com --vehicle-id <id> --search-ids M01 \
  --start 2026-12-10T18:00:00Z --hours 72 --out probe-<tag>.csv &

# 3. Report
python3 tools/probe/analyse.py probe-<tag>.csv --start 2026-12-10T18:00:00Z --hours 72
```

- **Password:** set `PROBE_PASSWORD` in the environment, never on the command line.
- **Account:** use a prepared test account, not a real person's (D-008).
- **Restarts:** the CSV is appended to, so a restarted probe keeps one log. The gap shows as unknown.
- **Expected search IDs:** these depend on the demo mechanics' availability timestamps. Fixture availability goes stale after 24 h (MT-13), so check the expected IDs with `--once` right before the run. Keep the fixture fixed for the whole window.
