"""AutoCare on the shared USSD gateway (US-22 demo scope): signed requests, stateless menus
built from `path`, and screens that fit on a phone. Runs on the real seed at its fixed time."""

import hashlib
import hmac
import json
import time

import pytest

from app.core import clock
from app.core.config import get_settings
from app.core.db import get_db
from app.main import app
from app.modules.ussd import menu
from app.seed import DEFAULT_DIR, load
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


def call(client, path, *, secret=SECRET, ts=None):
    raw = json.dumps(
        {
            "session_id": "s1",
            "phone": "233200000000",
            "input": (path or [""])[-1],
            "path": path,
            "simulated": True,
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


def screen(client, *path):
    res = call(client, list(path))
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
    assert detail["end"] is True
    assert detail["message"].startswith("DEMO Kojo Auto Works\nOsu, 0 km\nAvailable, reported ")
    assert "no call or SMS is sent" in detail["message"]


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
