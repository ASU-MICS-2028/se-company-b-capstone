"""My listing for the mechanic app (#194): US-13, US-27, Figma M1-M3."""

import pytest

from tests.api.test_job_requests import V, db, user  # noqa: F401  (db is a fixture)

ASSESS = f"{V}/admin/mechanics/{{}}/assessment"
AVAILABILITY = f"{V}/mechanics/{{}}/availability"
REASON = "Two upheld complaints about brake work. Call Nkenten to discuss."


@pytest.fixture
def kojo(client, db):  # noqa: F811
    return user(client, db, "kojo@example.com", listing="M01")


@pytest.fixture
def admin(client, db):  # noqa: F811
    return user(client, db, "admin@example.com", role="admin")


def listing(client, auth):
    res = client.get(f"{V}/mechanic/listing", headers=auth)
    assert res.status_code == 200, res.text
    return res.json()


def suspend(client, admin, mechanic_id="M01"):
    body = {"assessment_status": "suspended", "suspension_reason": REASON}
    res = client.put(ASSESS.format(mechanic_id), json=body, headers=admin)
    assert res.status_code == 200, res.text


def test_needs_a_signed_in_mechanic_with_a_listing(client, db):  # noqa: F811
    assert client.get(f"{V}/mechanic/listing").status_code == 401
    for email, role in [
        ("driver@example.com", "driver"),
        ("admin2@example.com", "admin"),
        ("nolisting@example.com", "mechanic"),
    ]:
        res = client.get(f"{V}/mechanic/listing", headers=user(client, db, email, role))
        assert res.status_code == 403
        assert res.json()["error"]["code"] == "forbidden"


def test_shows_the_mechanics_own_listing(client, db, kojo):  # noqa: F811
    body = listing(client, kojo)
    assert body["id"] == "M01" and body["is_demo"] is True
    assert body["published"] is True
    assert body["paused"] is False and body["paused_reason"] is None
    assert body["services"], "M01 has services in the seed"
    assert set(body["services"][0]) == {"category", "label", "verification"}
    assert set(body["availability"]) == {"status", "reported_status", "reported_at"}


def test_availability_change_shows_as_last_updated(client, db, kojo):  # noqa: F811
    res = client.put(AVAILABILITY.format("M01"), json={"status": "busy"}, headers=kojo)
    assert res.status_code == 200, res.text
    availability = listing(client, kojo)["availability"]
    assert availability["reported_status"] == "busy"
    assert availability["reported_at"] == "2026-12-15T10:00:00Z"


def test_paused_listing_shows_why_and_blocks_availability(client, db, kojo, admin):  # noqa: F811
    suspend(client, admin)
    body = listing(client, kojo)
    assert body["paused"] is True and body["paused_reason"] == REASON
    assert body["published"] is False

    res = client.put(AVAILABILITY.format("M01"), json={"status": "busy"}, headers=kojo)
    assert res.status_code == 409
    assert res.json()["error"]["code"] == "listing_paused"

    # Admins can still change it (contract: listing_paused is for the mechanic only).
    res = client.put(AVAILABILITY.format("M01"), json={"status": "busy"}, headers=admin)
    assert res.status_code == 200


def test_lifting_the_suspension_clears_the_reason(client, db, kojo, admin):  # noqa: F811
    suspend(client, admin)
    lift = {"assessment_status": "assessed", "assessor": "Nkenten", "assessed_on": "2026-12-01"}
    res = client.put(ASSESS.format("M01"), json=lift, headers=admin)
    assert res.status_code == 200, res.text
    body = listing(client, kojo)
    assert body["paused"] is False and body["paused_reason"] is None


def test_no_driver_route_returns_the_paused_reason(client, db, admin):  # noqa: F811
    """Figma H4: the reason is shown to the mechanic, not to drivers. A suspended listing is
    hidden from drivers, so check every driver-facing mechanic route, before and after."""
    driver = user(client, db, "ama@example.com", role="driver")
    suspend(client, admin)
    responses = [
        client.get(f"{V}/mechanics/M01", headers=driver),
        client.get(
            f"{V}/mechanics/search",
            params={"service": "brake_service", "neighbourhood": "Osu", "radius_km": 40},
            headers=driver,
        ),
        client.get(f"{V}/mechanic/requests", headers=driver),
        client.get(f"{V}/mechanic/listing", headers=driver),
    ]
    for res in responses:
        assert REASON not in res.text
        assert "paused_reason" not in res.text and "suspension_reason" not in res.text
