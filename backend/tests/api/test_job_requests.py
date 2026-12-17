"""Job requests for the mechanic app (#194): FR-18, US-24 to US-26, Figma M4-M7."""

from datetime import UTC, datetime

import pytest
from sqlalchemy import select

from app.core import clock, toolkit
from app.core.db import get_db
from app.main import app
from app.modules.auth.models import User
from app.modules.job_requests.models import JobRequest
from app.modules.mechanics.models import Mechanic
from app.seed import DEFAULT_DIR, load

V = "/api/v1"
NOW = datetime(2026, 12, 15, 10, 0, tzinfo=UTC)


@pytest.fixture
def db(client):
    session = next(app.dependency_overrides[get_db]())
    load(DEFAULT_DIR, session.get_bind(), demo=True)
    app.dependency_overrides[clock.now] = lambda: NOW
    yield session
    session.close()


def user(client, db, email, role="mechanic", listing=None):
    res = client.post(
        f"{V}/auth/register",
        json={"full_name": email, "email": email, "password": "Demo-pass-2026"},
    )
    uid = res.json()["user"]["id"]
    db.get(User, uid).role = role
    if listing:
        db.get(Mechanic, listing).user_id = uid
    db.commit()
    return {"Authorization": f"Bearer {res.json()['access_token']}"}


def requests(client, auth):
    res = client.get(f"{V}/mechanic/requests", headers=auth)
    assert res.status_code == 200, res.text
    return res.json()


def test_needs_a_signed_in_mechanic_with_a_listing(client, db):
    assert client.get(f"{V}/mechanic/requests").status_code == 401
    for email, role in [("driver@example.com", "driver"), ("nolisting@example.com", "mechanic")]:
        res = client.get(f"{V}/mechanic/requests", headers=user(client, db, email, role))
        assert res.status_code == 403


def test_seeded_demo_requests_hide_the_driver_until_accepted(client, db):
    body = requests(client, user(client, db, "kojo@example.com", listing="M01"))
    assert [r["title"] for r in body] == ["Flat tyre", "Car won't start"]  # newest first
    for r in body:
        assert r["status"] == "pending" and r["driver"] is None and r["is_demo"] is True
        assert r["source"] == "nkenten" and r["neighbourhood"] == "Osu"
        assert isinstance(r["distance_km"], float)


def test_accept_shares_the_driver_but_never_a_demo_number(client, db, monkeypatch):
    texts = []
    monkeypatch.setattr(toolkit, "send_sms", lambda to, msg: texts.append(to))
    auth = user(client, db, "kojo@example.com", listing="M01")
    rid = requests(client, auth)[0]["id"]
    res = client.post(f"{V}/mechanic/requests/{rid}/accept", headers=auth)
    assert res.status_code == 200, res.text
    assert res.json()["status"] == "accepted"
    assert res.json()["responded_at"] == "2026-12-15T10:00:00Z"
    assert res.json()["driver"] == {"name": "Ama", "phone": None}  # D-007
    assert texts == []  # demo requests never send an SMS

    again = client.post(f"{V}/mechanic/requests/{rid}/accept", headers=auth)
    assert again.status_code == 409 and again.json()["error"]["code"] == "request_closed"
    assert [r["status"] for r in requests(client, auth)] == ["accepted", "pending"]


def test_real_request_shows_the_phone_only_after_accepting(client, db, monkeypatch):
    texts = []
    monkeypatch.setattr(toolkit, "send_sms", lambda to, msg: texts.append((to, msg)))
    auth = user(client, db, "kojo@example.com", listing="M01")
    r = JobRequest(
        mechanic_id="M01",
        source="nkenten",
        title="Brakes squeal",
        neighbourhood="Labone",
        driver_name="Efua",
        driver_phone="+233200000001",
        created_at=NOW,
    )
    db.add(r)
    db.commit()
    assert requests(client, auth)[0]["driver"] is None
    res = client.post(f"{V}/mechanic/requests/{r.id}/accept", headers=auth)
    assert res.json()["driver"] == {"name": "Efua", "phone": "+233200000001"}
    # US-25: the driver is told who's coming. 160 characters fits one SMS.
    assert texts == [
        (
            "+233200000001",
            "AutoCare: DEMO - Kojo Auto Works accepted your request (Brakes squeal) "
            "and will call you soon.",
        )
    ]


def test_decline_keeps_the_reason_private_and_drops_the_request(client, db):
    auth = user(client, db, "kojo@example.com", listing="M01")
    first, second = (r["id"] for r in requests(client, auth))
    res = client.post(
        f"{V}/mechanic/requests/{first}/decline", json={"reason": "busy"}, headers=auth
    )
    assert res.status_code == 200, res.text
    assert res.json()["status"] == "declined" and "reason" not in res.text
    assert client.post(f"{V}/mechanic/requests/{second}/decline", headers=auth).status_code == 200
    assert requests(client, auth) == []  # M7 empty state
    db.expire_all()
    assert db.get(JobRequest, first).decline_reason == "busy"

    bad = client.post(
        f"{V}/mechanic/requests/{first}/decline", json={"reason": "rude"}, headers=auth
    )
    assert bad.status_code == 422


def test_another_mechanics_request_is_404(client, db):
    auth = user(client, db, "kojo@example.com", listing="M01")
    other = db.scalar(select(JobRequest.id).where(JobRequest.mechanic_id == "M02"))
    for action in ("accept", "decline"):
        res = client.post(f"{V}/mechanic/requests/{other}/{action}", headers=auth)
        assert res.status_code == 404


def test_paused_listing_cannot_accept(client, db):
    auth = user(client, db, "dansoman@example.com", listing="M08")  # suspended in the seed
    rid = requests(client, auth)[0]["id"]
    res = client.post(f"{V}/mechanic/requests/{rid}/accept", headers=auth)
    assert res.status_code == 409 and res.json()["error"]["code"] == "listing_paused"


def test_reseeding_keeps_answered_requests(client, db):
    auth = user(client, db, "kojo@example.com", listing="M01")
    rid = requests(client, auth)[0]["id"]
    client.post(f"{V}/mechanic/requests/{rid}/accept", headers=auth)
    counts = load(DEFAULT_DIR, db.get_bind(), demo=True)
    assert counts["demo_job_requests"] == 0
    assert [r["status"] for r in requests(client, auth)] == ["accepted", "pending"]
