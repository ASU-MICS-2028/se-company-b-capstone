# Availability run results: `sha-dcab130` on staging (#39, NFR-09)

**Window:** Thu 10 Dec 2026 18:00 to Sun 13 Dec 2026 18:00 UTC (72 h, 4,320 one-minute slots) · **Build:** `sha-dcab130` · **Environment:** staging, https://autocare.mesorablocks.online · **Fixture:** `seed-1.0-sprint1` · **Method:** [05-availability-reliability.md](05-availability-reliability.md) · **Tools:** [`tools/probe`](../../tools/probe/)

## Result

**NFR-09 is met.** All three workflows were above the agreed target of at least 99.0%, with 100% probe coverage (target at least 95%; agreed on #39, 14 Dec).

| Check | Availability | Coverage | Target | Verdict |
|---|---|---|---|---|
| health (`GET /api/health`) | **99.93%** | 100% | at least 99.0%, at least 95% coverage | Met |
| reminder (driver's demo car, R01 `ok`) | **99.72%** | 100% | at least 99.0%, at least 95% coverage | Met |
| search (brake service in Osu, IDs M01, M02, M07) | **99.54%** | 100% | at least 99.0%, at least 95% coverage | Met |

These figures come from the primary probe host alone, counted by the rules in the method. They are the conservative figures: every slow answer counts as down.

There was **no outage longer than one minute.** Every failed check was a single minute, and the next minute was up. No check returned an error status or a wrong answer. The failures were answers that arrived after the 2-second limit, plus one login failure in the very first minute.

## Probe hosts

| | Primary | Secondary |
|---|---|---|
| Host | Eugene's Hostinger VPS, a systemd service (separate from the Contabo server that runs staging) | Isaac's laptop, on a home connection |
| File | [`probe-sha-dcab130-eugene.csv`](../../tools/probe/runs/probe-sha-dcab130-eugene.csv) | [`probe-sha-dcab130.csv`](../../tools/probe/runs/probe-sha-dcab130.csv) |
| Slots recorded | 4,320 of 4,320 (100%) | 1,038 of 4,320 (24%) |
| Settings | `sha-dcab130`, vehicle 2, R01 `ok`, brake service in Osu within 10 km, M01, M02, M07, 2 s timeout | identical |

The laptop was the planned primary host on #39. Shortly before the start, it was agreed with Eugene that his VPS would carry the run, but that change wasn't recorded on #39 before the run. Either way, the laptop could not have been the primary: it recorded 24% of the window, and the method needs at least 95% coverage for a result. It was asleep or restarting for system updates for the rest, so it's used only as a cross-check. Its log ends at 19:02 on 12 Dec.

## Primary host: full report

```
python tools/probe/analyse.py tools/probe/runs/probe-sha-dcab130-eugene.csv --start 2026-12-10T18:00:00Z --hours 72
```

| Probe | Up / down / unknown slots | Coverage | Availability | Bounds | Incidents (censored) | MTBF | MTTR | R(0.5 h) |
|---|---|---|---|---|---|---|---|---|
| health | 4317 / 3 / 0 | 100.00% | 99.9306% | 99.93%–99.93% | 2 (1) | 35.98 h | 1.0 min | 98.62% |
| reminder | 4308 / 12 / 0 | 100.00% | 99.7222% | 99.72%–99.72% | 11 (1) | 6.53 h | 1.0 min | 92.63% |
| search | 4300 / 20 / 0 | 100.00% | 99.5370% | 99.54%–99.54% | 20 (0) | 3.58 h | 1.0 min | 86.98% |

The figure in brackets counts incidents that cross a window boundary. Each one is at 18:00 on 10 Dec: the first slot was down, so its onset falls before the window.

### What the failures were

| Kind | health | reminder | search | What it means |
|---|---|---|---|---|
| Slow: correct answer after more than 2 s (2.0–5.3 s) | 3 | 7 | 10 | Counted as down by the method |
| Timeout: no answer within 2 s | 0 | 4 | 9 | Counted as down |
| Connection error | 0 | 0 | 1 | Counted as down (20:10 on 10 Dec) |
| Login failed | 0 | 1 | 0 | 18:00 on 10 Dec, the first slot of the run only |
| **Total** | **3** | **12** | **20** | |

Latency on the primary host, all checks: median 119 ms (health), 180 ms (reminder) and 166 ms (search); 95th percentile 487, 737 and 758 ms. The failures are rare latency spikes above a normally fast response, spread across the whole window, not a period of degraded service. Search failed most often, being the heaviest request.

**Reading MTBF and R(0.5 h):** with the strict 2-second rule, each slow answer is a "failure". So MTBF (3.6–36 h) and the 30-minute reliability (87–99%) describe how often *one request is slower than 2 s*. They do not describe how often the service goes down. Every incident was repaired within one minute (MTTR 1.0 min).

## Cross-check with the secondary host

The two hosts were compared minute by minute, where both have a row.

| Check | Both up | Primary down only | Laptop down only | Both down |
|---|---|---|---|---|
| health | 965 | 1 | 72 | 0 |
| reminder | 957 | 4 | 76 | **1** |
| search | 961 | 6 | 71 | 0 |

- **219 of the laptop's 220 failed checks were up on the primary host.** They cluster around the laptop sleeping, waking and restarting: connection errors while the Wi-Fi reconnected. They measure the laptop's network, not staging. On its own, the laptop file gives 93% availability, with bounds of 22%–98% because of its 24% coverage, so it can't support a result.
- **Only one minute failed on both hosts:** reminder at 05:35 UTC on 11 Dec (a 2.3 s answer on the primary host). This is the only failure confirmed from two networks.
- Of the primary host's failures that the laptop also observed (12 minutes), 11 were **up** on the laptop. It's likely that some of those were the primary host's own network, so the primary-host figures may slightly understate staging.

**This report departs from the combining rule agreed on #39** (down on both hosts means staging down; down on one host means that host's network). The rule needs both hosts, and the laptop covered only 24% of the window, so it could only be applied to about a quarter of the minutes. For the rest, the primary host is the only observer. The result therefore uses the primary host alone, counting every primary failure as down, even when the laptop saw that minute up.

Applying the #39 rule where the laptop has data, and the primary host elsewhere, gives 99.95% (health), 99.81% (reminder) and 99.68% (search). Those figures are reported here as a sensitivity check only. The stricter primary-host figures are the result, because they have full coverage and come from one consistent vantage point.

## Limits

- **One vantage point for most of the window.** For 76% of the minutes, only the primary host observed. Its failures can include its own network.
- **Strict success rule.** A correct answer in 2.1 s counts as down. That is right for a user-facing target, but it makes MTBF look short.
- **Constant-rate assumptions** apply to MTBF and R(t), for this build, configuration and probe load only (method, "Formulas"). Real use with more users may differ.
- **The staging freeze held.** No deploys, restarts or fixture changes were made between 10 Dec 18:00 and 13 Dec 18:00 (#183). Results apply to `sha-dcab130`, not to `v0.2.0`.

## Lessons for the next run

- Run the primary probe on an always-on server separate from the system under test. A laptop is only useful as a second view.
- Pause operating system updates on any probe host for the window.
- Agree in advance, in writing, how two hosts are combined, and what happens if one host's coverage is too low for the rule to apply. This run had to fall back to the primary host alone.
- Record any change of probe host on the issue before the run starts.
