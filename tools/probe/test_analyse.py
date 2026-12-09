"""Checks the analysis against the worked example in docs/test/05-availability-reliability.md.

Run: python3 -m pytest tools/probe -q
"""

import math

from analyse import metrics


def worked_example():
    # 72 h, 4,320 one-minute slots, full coverage, complete outages of 4, 6 and 2 minutes
    s = ["up"] * 4320
    for start, length in ((600, 4), (2000, 6), (3500, 2)):
        s[start : start + length] = ["down"] * length
    return s


def test_worked_example_matches_spec():
    m = metrics(worked_example())
    assert round(m["availability"] * 100, 4) == 99.7222
    assert m["coverage"] == 1
    assert m["incidents"] == 3
    assert round(m["mtbf_h"], 4) == 23.9333
    assert round(m["mttr_min"], 6) == 4
    assert round(m["failure_rate_per_h"], 5) == 0.04178
    assert round(m["reliability"] * 100, 2) == 97.93  # 30 minutes
    assert round(metrics(worked_example(), mission_h=8)["reliability"] * 100, 2) == 71.59


def test_unknown_gap_breaks_incident_chain_and_is_not_uptime():
    s = ["up"] * 10 + [None] * 5 + ["down"] * 3 + ["up"] * 12
    m = metrics(s)
    assert m["incidents"] == 0  # unknown -> down is not an observed onset
    assert m["complete_outages"] == 0 and m["censored_outages"] == 1
    assert m["availability"] == 22 / 25
    lo, hi = m["availability_bounds"]
    assert math.isclose(lo, 22 / 30) and math.isclose(hi, 27 / 30)


def test_outage_open_at_window_edges_is_censored():
    m = metrics(["down"] * 2 + ["up"] * 10 + ["down"] * 3)
    assert m["incidents"] == 1  # the final onset is observed
    assert m["complete_outages"] == 0 and m["censored_outages"] == 2
    assert m["mttr_min"] is None


def test_zero_failures_reports_upper_bound_not_reliability():
    m = metrics(["up"] * 4320)
    assert m["incidents"] == 0 and m["reliability"] is None and m["mtbf_h"] is None
    assert math.isclose(m["lambda_upper_95"], -math.log(0.05) / 72)
