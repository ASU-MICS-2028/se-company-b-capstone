"""Mechanic search, profile and availability API (#107): US-08 to US-11, US-13.

Runs against the real seed (data/seed) at its fixed seed_reference_time, so the fixture
cases give exactly the matching spec's expected order (MT-01 to MT-04).
"""

import logging
from datetime import UTC, datetime

import pytest
from sqlalchemy import func, select

from app.core import clock
from app.core.config import get_settings
from app.core.db import Base, get_db
from app.core.log_redaction import RedactCoordinates, redact
from app.main import app
from app.modules.auth.models import User
from app.modules.mechanics.models import Mechanic, MechanicChange
from app.seed import DEFAULT_DIR, load

V = "/api/v1"
SEED_TIME = datetime(2026, 11, 23, 8, 0, tzinfo=UTC)  # mechanics.json seed_reference_time


@pytest.fixture
def db(client):
    """A session on the test database, with the real seed loaded and the clock frozen."""
    session = next(app.dependency_overrides[get_db]())
    load(DEFAULT_DIR, session.get_bind(), demo=True)
    app.dependency_overrides[clock.now] = lambda: SEED_TIME
    yield session
    session.close()


def search(client, **params):
    return client.get(f"{V}/mechanics/search", params=params)


def ids(results):
    return [m["id"] for m in results]


def user(client, db, email, role="driver"):
    """Sign up, set the role directly (self sign-up is always a driver), return (id, auth)."""
    res = client.post(
        f"{V}/auth/register",
        json={"full_name": email, "email": email, "password": "Demo-pass-2026"},
    )
    uid = res.json()["user"]["id"]
    db.get(User, uid).role = role
    db.commit()
    return uid, {"Authorization": f"Bearer {res.json()['access_token']}"}


# --- Reference lists --------------------------------------------------------------------


def test_service_categories_come_from_the_seed(client, db):
    cats = {c["id"]: c for c in client.get(f"{V}/service-categories").json()}
    assert len(cats) == 10
    assert cats["brake_service"] == {
        "id": "brake_service",
        "label": "Brake inspection and repair",
        "searchable": True,
    }
    assert cats["ev_high_voltage"]["searchable"] is False


def test_neighbourhoods_are_names_only(client, db):
    areas = client.get(f"{V}/neighbourhoods").json()
    assert len(areas) == 12 and {"name": "Osu"} in areas
    assert all(set(a) == {"name"} for a in areas)  # centroids stay server-side


# --- Search: fixture cases (MT-01 to MT-04) ----------------------------------------------


def test_mt01_brake_osu_10km(client, db):
    body = search(client, service="brake_service", neighbourhood="Osu").json()
    assert ids(body["assessed"]) == ["M01", "M02"]
    assert [m["availability"]["status"] for m in body["assessed"]] == ["available", "busy"]
    assert body["hidden_unavailable"] == 1  # M07; M08 is suspended and never counted
    assert body["origin_precision"] == "neighbourhood" and body["radius_km"] == 10
    assert body["message"] is None and body["suggest_radius_km"] is None
    m01 = body["assessed"][0]
    assert m01["is_demo"] is True and m01["service_verification"] == "assessed"
    assert m01["distance_km"] == 0.0 and m01["assessed_on"] == "2026-11-15"


def test_mt02_include_unavailable_labels_m07(client, db):
    body = search(
        client, service="brake_service", neighbourhood="Osu", include_unavailable=True
    ).json()
    assert "M07" in ids(body["assessed"])
    m07 = next(m for m in body["assessed"] if m["id"] == "M07")
    assert m07["availability"]["status"] == "unavailable"
    assert body["hidden_unavailable"] == body["hidden_assessed"] == 0


def test_mt03_radius_20_is_accepted_and_widens(client, db):
    """Also the #39 bug: radius_km=10/20/40 sent as a query string used to be a 422."""
    for radius in (10, 20, 40):
        res = search(client, service="brake_service", neighbourhood="Osu", radius_km=radius)
        assert res.status_code == 200, res.text
        assert res.json()["radius_km"] == radius
    body = search(client, service="brake_service", neighbourhood="Osu", radius_km=20).json()
    assert ids(body["assessed"])[:2] == ["M01", "M02"]
    assert "M04" not in ids(body["assessed"])  # outside its own 10 km service radius
    assert "M06" in ids(body["not_assessed"])


def test_mt04_stale_report_shows_unknown_with_last_time(client, db):
    body = search(client, service="oil_service", neighbourhood="East Legon").json()
    m03 = next(m for m in body["assessed"] if m["id"] == "M03")
    assert m03["availability"]["status"] == "unknown"
    assert m03["availability"]["reported_status"] == "available"
    assert m03["availability"]["reported_at"].startswith("2026-11-20T09:00")


# --- Search: empty results and widening (US-10, wording from #33) ------------------------


def test_widen_10_then_20_then_terminal_message_at_40(client, db):
    r10 = search(client, service="air_conditioning", neighbourhood="Adenta").json()
    assert r10["assessed"] == [] and r10["suggest_radius_km"] == 20
    assert r10["message"] == "No assessed mechanics here yet"
    assert ids(r10["not_assessed"]) == ["M05"]  # shown separately, never mixed in
    r20 = search(client, service="air_conditioning", neighbourhood="Adenta", radius_km=20).json()
    assert r20["suggest_radius_km"] == 40
    r40 = search(client, service="air_conditioning", neighbourhood="Adenta", radius_km=40).json()
    assert r40["suggest_radius_km"] is None
    assert r40["message"] == "No assessed air conditioning mechanics within 40 km yet"


def test_only_unavailable_offers_include_unavailable_instead_of_widening(client, db):
    body = search(client, service="suspension_steering", neighbourhood="Osu").json()
    assert body["assessed"] == [] and body["hidden_unavailable"] == 1
    assert body["hidden_assessed"] == 1
    assert body["suggest_radius_km"] is None
    assert body["message"] == "Mechanics nearby are currently unavailable"


def test_unavailable_self_reported_mechanic_does_not_count_as_assessed(client, db):
    mechanic = db.get(Mechanic, "M05")
    mechanic.availability_status = "unavailable"
    mechanic.availability_updated_at = SEED_TIME
    db.commit()

    res = search(client, service="air_conditioning", neighbourhood="Adenta", radius_km=40)
    assert res.status_code == 200, res.text
    body = res.json()
    assert body["assessed"] == body["not_assessed"] == []
    assert body["hidden_unavailable"] == 1
    assert body["hidden_assessed"] == 0
    assert body["message"] == "No assessed air conditioning mechanics within 40 km yet"


# --- Search: origin and input errors ----------------------------------------------------


def test_device_location_origin(client, db):
    body = search(client, service="brake_service", lat=5.556, lng=-0.182).json()
    assert body["origin_precision"] == "device"
    assert ids(body["assessed"]) == ["M01", "M02"]


def test_neighbourhood_name_is_normalised(client, db):
    assert search(client, service="brake_service", neighbourhood="  osu ").status_code == 200


@pytest.mark.parametrize(
    ("params", "status", "code"),
    [
        ({"service": "brake_service"}, 422, "invalid_origin"),  # no origin
        ({"service": "brake_service", "neighbourhood": "Osu", "lat": 5.5, "lng": 0}, 422, None),
        ({"service": "brake_service", "lat": 5.5}, 422, "invalid_origin"),  # half a pair
        ({"service": "brake_service", "neighbourhood": "Osu", "radius_km": 15}, 422, None),
        ({"service": "brake_service", "lat": 91, "lng": 0}, 422, "validation_error"),
        ({"service": "ev_high_voltage", "neighbourhood": "Osu"}, 400, "unsupported_service"),
        ({"service": "not_a_service", "neighbourhood": "Osu"}, 400, "unsupported_service"),
        ({"service": "brake_service", "neighbourhood": "Nkawkaw"}, 400, "unknown_neighbourhood"),
    ],
)
def test_search_rejections(client, db, params, status, code):
    res = search(client, **params)
    assert res.status_code == status, res.text
    expected = code or ("invalid_radius" if "radius_km" in params else "invalid_origin")
    assert res.json()["error"]["code"] == expected


def test_unknown_neighbourhood_suggests_supported_areas(client, db):
    res = search(client, service="brake_service", neighbourhood="Osuu")
    assert res.json()["error"]["details"]["suggestions"] == ["Osu"]


def test_demo_mechanics_hidden_outside_demo_mode(client, db, monkeypatch):
    monkeypatch.setattr(get_settings(), "demo_mode", False)
    body = search(client, service="brake_service", neighbourhood="Osu").json()
    assert body["assessed"] == [] and body["not_assessed"] == []  # every fixture is a demo


# --- MT-15: coordinates never stored or logged ------------------------------------------


def _row_counts(db):
    return {
        t.name: db.scalar(select(func.count()).select_from(t))
        for t in Base.metadata.tables.values()
    }


def test_search_writes_nothing(client, db):
    before = _row_counts(db)
    search(client, service="brake_service", lat=5.556, lng=-0.182)
    search(client, service="brake_service", neighbourhood="Osu")
    assert _row_counts(db) == before


def test_coordinates_are_redacted_from_the_access_log():
    assert (
        redact("/api/v1/mechanics/search?service=brake_service&lat=5.556&lng=-0.182")
        == "/api/v1/mechanics/search?service=brake_service&lat=***&lng=***"
    )
    assert redact("/api/v1/mechanics/search?neighbourhood=Osu") == (
        "/api/v1/mechanics/search?neighbourhood=Osu"
    )
    # Same shape as uvicorn's access record: '%s - "%s %s HTTP/%s" %d'
    record = logging.LogRecord(
        "uvicorn.access",
        logging.INFO,
        __file__,
        1,
        '%s - "%s %s HTTP/%s" %d',
        ("127.0.0.1:5000", "GET", "/api/v1/mechanics/search?lat=5.556&lng=-0.182", "1.1", 200),
        None,
    )
    assert RedactCoordinates().filter(record) is True
    assert "5.556" not in record.getMessage() and "lat=***&lng=***" in record.getMessage()


def test_filter_is_installed_on_the_access_logger():
    assert any(
        isinstance(f, RedactCoordinates) for f in logging.getLogger("uvicorn.access").filters
    )


# --- Profile (US-11) --------------------------------------------------------------------


def test_profile_separates_assessed_and_other_services(client, db):
    p = client.get(f"{V}/mechanics/M01").json()
    assert [s["category"] for s in p["assessed_services"]] == [
        "brake_service",
        "oil_service",
        "tyre_service",
    ]
    assert [(s["category"], s["verification"]) for s in p["other_services"]] == [
        ("diagnostics", "self_reported")
    ]
    assert p["assessed_services"][0]["label"] == "Brake inspection and repair"
    assert p["availability"]["status"] == "available"
    assert p["availability"]["reported_at"].startswith("2026-11-23T06:00")
    assert p["contact"] == {"mode": "demo_dialog", "display_name": p["name"], "phone": None}
    assert p["is_demo"] is True and p["assessor"]


@pytest.mark.parametrize("mechanic_id", ["M08", "M99"])  # suspended, unknown
def test_suspended_or_unknown_profile_is_404(client, db, mechanic_id):
    res = client.get(f"{V}/mechanics/{mechanic_id}")
    assert res.status_code == 404
    assert res.json()["error"]["message"] == "This mechanic isn't available"


def test_unpublished_profile_is_404_and_leaves_search(client, db):
    db.get(Mechanic, "M02").published = False
    db.commit()
    assert client.get(f"{V}/mechanics/M02").status_code == 404
    body = search(client, service="brake_service", neighbourhood="Osu").json()
    assert ids(body["assessed"]) == ["M01"]


def test_demo_profile_is_404_outside_demo_mode(client, db, monkeypatch):
    monkeypatch.setattr(get_settings(), "demo_mode", False)
    assert client.get(f"{V}/mechanics/M01").status_code == 404


# --- Availability (US-13) ---------------------------------------------------------------


def test_availability_needs_sign_in(client, db):
    res = client.put(f"{V}/mechanics/M01/availability", json={"status": "busy"})
    assert res.status_code == 401


@pytest.mark.parametrize("role", ["driver", "mechanic"])  # a mechanic, but not M01's
def test_others_cannot_update_availability(client, db, role):
    _, auth = user(client, db, f"{role}@example.com", role)
    res = client.put(f"{V}/mechanics/M01/availability", json={"status": "busy"}, headers=auth)
    assert res.status_code == 403
    assert db.get(Mechanic, "M01").availability_status == "available"


def test_linked_mechanic_updates_own_availability_and_it_is_logged(client, db):
    uid, auth = user(client, db, "kojo@example.com", "mechanic")
    db.get(Mechanic, "M01").user_id = uid
    db.commit()
    res = client.put(f"{V}/mechanics/M01/availability", json={"status": "busy"}, headers=auth)
    assert res.status_code == 200, res.text
    assert res.json() == {
        "status": "busy",
        "reported_status": "busy",
        "reported_at": "2026-11-23T08:00:00Z",
    }
    db.expire_all()
    assert client.get(f"{V}/mechanics/M01").json()["availability"]["status"] == "busy"
    change = db.scalar(select(MechanicChange).where(MechanicChange.mechanic_id == "M01"))
    assert (change.field, change.old_value, change.new_value, change.actor_id) == (
        "availability_status",
        "available",
        "busy",
        uid,
    )


def test_admin_updates_any_listing(client, db):
    uid, auth = user(client, db, "admin@example.com", "admin")
    res = client.put(
        f"{V}/mechanics/M02/availability", json={"status": "unavailable"}, headers=auth
    )
    assert res.status_code == 200
    body = search(client, service="brake_service", neighbourhood="Osu").json()
    assert ids(body["assessed"]) == ["M01"] and body["hidden_unavailable"] == 2


def test_availability_for_unknown_mechanic_is_404(client, db):
    _, auth = user(client, db, "admin2@example.com", "admin")
    res = client.put(f"{V}/mechanics/M99/availability", json={"status": "busy"}, headers=auth)
    assert res.status_code == 404


def test_availability_rejects_unknown_status(client, db):
    _, auth = user(client, db, "admin3@example.com", "admin")
    res = client.put(f"{V}/mechanics/M01/availability", json={"status": "away"}, headers=auth)
    assert res.status_code == 422
