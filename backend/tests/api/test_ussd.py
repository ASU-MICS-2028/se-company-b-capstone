"""AutoCare on the shared USSD gateway (US-22 demo scope): signed requests, stateless menus
built from `path`, and screens that fit on a phone. Runs on the real seed at its fixed time."""

import hashlib
import hmac
import json
import threading
import time
from datetime import timedelta

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import select

from app.core import clock, toolkit
from app.core.config import get_settings
from app.core.db import get_db
from app.main import app
from app.modules.auth.models import User
from app.modules.job_requests.models import JobRequest
from app.modules.mechanics import service
from app.modules.mechanics.models import Mechanic
from app.modules.ussd import menu
from app.seed import DEFAULT_DIR, load
from tests.api.test_job_requests import requests, user
from tests.api.test_mechanics import SEED_TIME

URL = "/api/v1/ussd"
SECRET = "test-gateway-secret"


@pytest.fixture
def db(client, monkeypatch):
    session = next(app.dependency_overrides[get_db]())
    load(DEFAULT_DIR, session.get_bind(), demo=True)
    app.dependency_overrides[clock.now] = lambda: SEED_TIME
    monkeypatch.setattr(get_settings(), "ussd_gateway_secret", SECRET)
    yield session
    session.close()


def call(client, path, *, secret=SECRET, ts=None, simulated=True, session="s1"):
    raw = json.dumps(
        {
            "session_id": session,
            "phone": "233200000000",
            "input": (path or [""])[-1],
            "path": path,
            "simulated": simulated,
        }
    ).encode()
    ts = str(int(time.time()) if ts is None else ts)
    sig = hmac.new(secret.encode(), ts.encode() + b"." + raw, hashlib.sha256).hexdigest()
    return client.post(
        URL,
        content=raw,
        headers={
            "Content-Type": "application/json",
            "X-USSD-Timestamp": ts,
            "X-USSD-Signature": sig,
        },
    )


def screen(client, *path, simulated=True, session="s1"):
    res = call(client, list(path), simulated=simulated, session=session)
    assert res.status_code == 200, res.text
    body = res.json()
    assert len(body["message"]) <= menu.MAX_CHARS, body["message"]
    return body


def area_path(client, service, name):
    """Path that picks `name` on the area menu, paging with 0 as needed."""
    path = [service]
    while True:
        lines = screen(client, *path)["message"].split("\n")
        hit = next((line for line in lines if line.endswith(f". {name}")), None)
        if hit:
            return [*path, hit.split(".")[0]]
        assert "0. More" in lines, f"{name} not offered"
        path.append("0")


def test_main_menu_lists_services(client, db):
    body = screen(client)
    assert body["end"] is False
    assert body["message"].startswith("AutoCare: what do you need?\n1. Brakes")


def test_brakes_in_osu_lists_checked_mechanics_then_details(client, db):
    assert "0. More" in screen(client, "1")["message"]
    osu = area_path(client, "1", "Osu")
    results = screen(client, *osu)
    assert results["end"] is False
    assert "1. DEMO Kojo Auto Works 0km\n" in results["message"]  # available: no flag
    detail = screen(client, *osu, "1")
    assert detail["end"] is False
    assert detail["message"].startswith("DEMO Kojo Auto Works\nOsu, 0 km\nAvailable, reported ")
    assert detail["message"].endswith("\n1. Send my request")


def test_second_area_page(client, db):
    tema = area_path(client, "4", "Tema Community 1")  # oil service, on page 2
    assert tema[-2] == "0" and "More" not in screen(client, "4", "0")["message"]
    assert "Tema Hybrid Care" in screen(client, *tema)["message"]


def test_search_widens_to_20_km(client, db):
    found = screen(client, *area_path(client, "3", "Dansoman"))["message"]  # battery
    assert found.startswith("Checked, 20 km of Dansoman:"), found


def test_nothing_nearby_ends_politely(client, db):
    # Gearbox is only assessed at East Legon; Kasoa is more than 40 km away.
    body = screen(client, *area_path(client, "8", "Kasoa"))
    assert body["end"] is True
    assert body["message"].startswith("No assessed ")
    assert " mechanics within 40 km yet" in body["message"]


@pytest.mark.parametrize("path", [["99"], ["1", "9"], ["1", "1", "7"], ["x"]])
def test_invalid_choices_end_the_session(client, db, path):
    body = screen(client, *path)
    assert body == {"message": "Invalid choice. Dial again to start over.", "end": True}


def test_bad_or_stale_signature_is_401(client, db):
    assert call(client, [], secret="wrong").status_code == 401
    assert call(client, [], ts=int(time.time()) - 301).status_code == 401
    res = client.post(URL, json={"session_id": "s1", "path": []})
    assert res.status_code == 401 and res.json()["error"]["code"] == "invalid_signature"


def test_off_without_secret(client, db, monkeypatch):
    monkeypatch.setattr(get_settings(), "ussd_gateway_secret", "")
    assert call(client, []).status_code == 503


def ussd_requests(db):
    return db.scalars(select(JobRequest).where(JobRequest.note == "Sent by USSD")).all()


def send(client, path, **kw):
    """Open the mechanic's details, press 1, then confirm with 1, as a caller does."""
    assert screen(client, *path, **kw)["message"].endswith("1. Send my request")
    assert screen(client, *path, "1", **kw)["message"].endswith("\n1. Send\n2. Cancel")
    return screen(client, *path, "1", "1", **kw)


@pytest.fixture
def texts(monkeypatch):
    sent = []
    monkeypatch.setattr(toolkit, "send_sms", lambda to, msg: sent.append((to, msg)))
    return sent


def test_demo_garage_gets_the_request_but_nobody_is_texted(client, db, texts):
    auth = user(client, db, "kojo@example.com", listing="M01")
    done = send(client, [*area_path(client, "1", "Osu"), "1"])
    assert done == {
        "message": "Request sent to DEMO Kojo Auto Works.\nDemo garage: no call or SMS is sent.",
        "end": True,
    }
    [r] = [r for r in requests(client, auth) if r["source"] == "driver"]  # mechanic app (M4)
    assert (r["title"], r["neighbourhood"], r["source"], r["is_demo"]) == (
        "Brakes",
        "Osu",
        "driver",
        True,
    )
    assert texts == []  # D-007


def test_real_mechanic_and_caller_are_texted_once(client, db, texts):
    db.get(Mechanic, "M01").is_demo = False
    user(client, db, "kojo@example.com", listing="M01")
    db.scalar(select(User).where(User.email == "kojo@example.com")).phone = "+233241234567"
    db.commit()
    path = [*area_path(client, "1", "Osu"), "1"]
    done = send(client, path, simulated=False)
    assert done["message"].endswith("You will get an SMS when they accept.")
    assert [to for to, _ in texts] == ["+233241234567", "+233200000000"]
    assert all(len(msg) <= 160 for _, msg in texts)
    screen(client, *path, "1", "1", simulated=False)  # a gateway retry sends nothing new
    assert len(texts) == 2
    [r] = ussd_requests(db)
    assert (r.driver_phone, r.is_demo) == ("+233200000000", False)


def test_simulator_never_reaches_a_real_mechanic(client, db, texts):
    db.get(Mechanic, "M01").is_demo = False
    db.commit()
    done = send(client, [*area_path(client, "1", "Osu"), "1"])
    assert done["message"].startswith("Simulator:")
    assert ussd_requests(db) == [] and texts == []


def test_send_goes_to_the_mechanic_on_screen_even_if_results_reorder(
    client, db, texts, monkeypatch
):
    path = [*area_path(client, "1", "Osu"), "1"]
    assert screen(client, *path)["message"].startswith("DEMO Kojo Auto Works")
    search = service.search

    def reordered(*a, **kw):
        res = search(*a, **kw)
        return res.model_copy(update={"assessed": res.assessed[::-1]})

    monkeypatch.setattr(service, "search", reordered)
    assert not screen(client, *path[:-1])["message"].split("\n")[1].startswith("1. DEMO Kojo")
    done = screen(client, *path, "1", "1")
    assert done["message"].startswith("Request sent to DEMO Kojo Auto Works.")
    assert [r.mechanic_id for r in ussd_requests(db)] == ["M01"]


def test_separate_callers_to_one_demo_garage_are_separate_requests(client, db, texts):
    path = [*area_path(client, "1", "Osu"), "1"]
    send(client, path, session="caller-a")
    send(client, path, session="caller-b")
    screen(client, *path, "1", "1", session="caller-a")  # retry of the first
    assert len(ussd_requests(db)) == 2


def test_send_without_seeing_details_sends_nothing(client, db, texts):
    done = screen(client, *area_path(client, "1", "Osu"), "1", "1", "1", session="fresh")
    assert done["message"].startswith("This session has expired")
    assert ussd_requests(db) == []


def test_retried_details_step_keeps_the_first_mechanic(client, db, texts, monkeypatch):
    path = [*area_path(client, "1", "Osu"), "1"]
    first = screen(client, *path)["message"]
    assert first.startswith("DEMO Kojo Auto Works")
    search = service.search

    def reordered(*a, **kw):
        res = search(*a, **kw)
        return res.model_copy(update={"assessed": res.assessed[::-1]})

    monkeypatch.setattr(service, "search", reordered)
    assert screen(client, *path)["message"] == first  # gateway retry of the details step
    done = screen(client, *path, "1", "1")
    assert done["message"].startswith("Request sent to DEMO Kojo Auto Works.")
    assert [r.mechanic_id for r in ussd_requests(db)] == ["M01"]


def test_overlapping_details_requests_show_the_same_mechanic(client, db, texts, monkeypatch):
    """Both requests finish searching before either saves (barrier), then race to insert the
    session. One sees the results reversed. Both must succeed and show the same mechanic."""
    path = [*area_path(client, "1", "Osu"), "1"]
    search, gate, local = service.search, threading.Barrier(2, timeout=10), threading.local()

    def racing(*a, **kw):
        res = search(*a, **kw)
        if not getattr(local, "waited", False):
            local.waited = True
            gate.wait()
        flip = getattr(local, "flip", False)
        return res.model_copy(update={"assessed": res.assessed[::-1]}) if flip else res

    monkeypatch.setattr(service, "search", racing)
    results = [None, None]

    def details(i):
        local.flip = i == 1
        with TestClient(app) as c:
            results[i] = call(c, path, session="race")

    threads = [threading.Thread(target=details, args=(i,)) for i in (0, 1)]
    for t in threads:
        t.start()
    for t in threads:
        t.join()
    assert [r.status_code for r in results] == [200, 200], [r.text for r in results]
    first, second = (r.json()["message"] for r in results)
    assert first == second
    monkeypatch.setattr(service, "search", search)
    done = screen(client, *path, "1", "1", session="race")
    assert done["message"].startswith(f"Request sent to {first.split(chr(10))[0]}.")


def real_kojo(client, db):
    """M01 as a real garage whose owner has a phone, so sends are texted."""
    m = db.get(Mechanic, "M01")
    m.is_demo, m.name = False, "Kojo Auto Works"
    user(client, db, "kojo@example.com", listing="M01")
    db.scalar(select(User).where(User.email == "kojo@example.com")).phone = "+233241234567"
    db.commit()


def test_confirm_screen_asks_before_texting(client, db, texts):
    real_kojo(client, db)
    path = [*area_path(client, "1", "Osu"), "1"]
    screen(client, *path, simulated=False)
    ask = screen(client, *path, "1", simulated=False)
    assert ask == {
        "message": "We'll text you, and give Kojo Auto Works your number once they accept."
        "\n1. Send\n2. Cancel",
        "end": False,
    }
    assert ussd_requests(db) == [] and texts == []  # nothing sent until confirmed


def test_confirm_sends_once(client, db, texts):
    real_kojo(client, db)
    path = [*area_path(client, "1", "Osu"), "1"]
    send(client, path, simulated=False)
    screen(client, *path, "1", "1", simulated=False)  # gateway retry
    assert len(ussd_requests(db)) == 1 and len(texts) == 2
    mechanic_sms = texts[0][1]
    assert "Open AutoCare Mechanic to accept or decline." in mechanic_sms


def test_cancel_sends_nothing(client, db, texts):
    real_kojo(client, db)
    path = [*area_path(client, "1", "Osu"), "1"]
    screen(client, *path, simulated=False)
    screen(client, *path, "1", simulated=False)
    done = screen(client, *path, "1", "2", simulated=False)
    assert done == {"message": menu.CANCELLED, "end": True}
    assert ussd_requests(db) == [] and texts == []


@pytest.mark.parametrize("is_demo", [False, True])
def test_confirm_screen_fits_with_the_longest_name(is_demo):
    text = menu.confirm_text("W" * 120, is_demo)  # mechanics.name is String(120)
    assert len(text) <= menu.MAX_CHARS, len(text)
    assert "W" * (menu.NAME_CHARS - 1) + "…" in text


def test_caller_can_send_three_real_requests_a_day(client, db, texts):
    real_kojo(client, db)
    path = [*area_path(client, "1", "Osu"), "1"]
    for i in range(3):
        assert send(client, path, simulated=False, session=f"s{i}")["message"].startswith(
            "Request sent"
        )
    capped = send(client, path, simulated=False, session="s3")
    assert capped == {
        "message": "You've sent 3 requests today. Please try again tomorrow.",
        "end": True,
    }
    assert len(ussd_requests(db)) == 3 and len(texts) == 6
    screen(client, *path, "1", "1", simulated=False, session="s2")  # retry of the 3rd
    assert len(ussd_requests(db)) == 3
    app.dependency_overrides[clock.now] = lambda: SEED_TIME + timedelta(hours=25)
    assert send(client, path, simulated=False, session="s4")["message"].startswith("Request sent")


def test_demo_sends_are_not_capped(client, db, texts):
    path = [*area_path(client, "1", "Osu"), "1"]
    for i in range(4):
        send(client, path, simulated=False, session=f"d{i}")
    assert len(ussd_requests(db)) == 4
