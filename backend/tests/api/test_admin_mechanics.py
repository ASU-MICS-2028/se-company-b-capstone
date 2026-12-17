"""Admin listings and assessment API (#108): US-12, US-14, MT-14.

Runs against the real seed at its fixed seed_reference_time, like test_mechanics.py.
"""

from datetime import UTC, datetime

import pytest
from sqlalchemy import select

from app.core import clock
from app.core.config import get_settings
from app.core.db import get_db
from app.main import app
from app.modules.auth.models import User
from app.modules.mechanics.models import Mechanic, MechanicChange
from app.seed import DEFAULT_DIR, load

V = "/api/v1"
ASSESS = f"{V}/admin/mechanics/{{}}/assessment"
SEED_TIME = datetime(2026, 11, 23, 8, 0, tzinfo=UTC)  # mechanics.json seed_reference_time


@pytest.fixture
def db(client):
    session = next(app.dependency_overrides[get_db]())
    load(DEFAULT_DIR, session.get_bind(), demo=True)
    app.dependency_overrides[clock.now] = lambda: SEED_TIME
    yield session
    session.close()


def user(client, db, email, role):
    res = client.post(
        f"{V}/auth/register",
        json={"full_name": email, "email": email, "password": "Demo-pass-2026"},
    )
    uid = res.json()["user"]["id"]
    db.get(User, uid).role = role
    db.commit()
    return uid, {"Authorization": f"Bearer {res.json()['access_token']}"}


@pytest.fixture
def admin(client, db):
    return user(client, db, "admin@example.com", "admin")


def brake_osu(client):
    body = client.get(
        f"{V}/mechanics/search", params={"service": "brake_service", "neighbourhood": "Osu"}
    ).json()
    return [m["id"] for m in body["assessed"]]


def changes(db, mechanic_id):
    db.expire_all()
    rows = db.scalars(select(MechanicChange).where(MechanicChange.mechanic_id == mechanic_id))
    return {(c.field, c.old_value, c.new_value) for c in rows}


# --- Access: all six admin routes (#108) -------------------------------------------------

ROUTES = [
    ("get", "/admin/mechanics", None),
    ("get", "/admin/mechanics/M01", None),
    ("put", "/admin/mechanics/M01/assessment", {"assessment_status": "pending"}),
    ("get", "/admin/mechanics/M08/complaints", None),
    ("post", "/admin/mechanics/M08/complaints", {"description": "No-show"}),
    ("patch", "/admin/complaints/1", {"status": "upheld"}),
]


@pytest.mark.parametrize(("method", "path", "body"), ROUTES, ids=[f"{m} {p}" for m, p, _ in ROUTES])
@pytest.mark.parametrize(("role", "status"), [(None, 401), ("driver", 403), ("mechanic", 403)])
def test_admin_routes_are_admin_only(client, db, method, path, body, role, status):
    headers = user(client, db, f"{role}@example.com", role)[1] if role else {}
    res = client.request(method, V + path, json=body, headers=headers)
    assert res.status_code == status, res.text
    assert db.get(Mechanic, "M01").assessment_status == "assessed"  # nothing changed


# --- List and detail --------------------------------------------------------------------


def test_list_includes_suspended_unpublished_and_demo(client, db, admin, monkeypatch):
    monkeypatch.setattr(get_settings(), "demo_mode", False)  # admins see demos in any mode
    body = client.get(f"{V}/admin/mechanics", headers=admin[1]).json()
    assert body["total"] == 10 and [m["id"] for m in body["items"]][:2] == ["M01", "M02"]
    m08 = next(m for m in body["items"] if m["id"] == "M08")
    assert m08["assessment_status"] == "suspended" and m08["published"] is False
    assert m08["suspension_reason"]
    assert all(m["is_demo"] for m in body["items"])


def test_list_filters_by_status_and_paginates(client, db, admin):
    res = client.get(f"{V}/admin/mechanics", params={"status": "suspended"}, headers=admin[1])
    assert [m["id"] for m in res.json()["items"]] == ["M08"] and res.json()["total"] == 1
    page2 = client.get(
        f"{V}/admin/mechanics", params={"page": 2, "page_size": 4}, headers=admin[1]
    ).json()
    assert [m["id"] for m in page2["items"]] == ["M05", "M06", "M07", "M08"]
    assert page2["total"] == 10
    bad = client.get(f"{V}/admin/mechanics", params={"status": "nope"}, headers=admin[1])
    assert bad.status_code == 422


def test_detail_opens_a_suspended_listing(client, db, admin):
    """MT-14: drivers get 404 for M08, admins see it with its history."""
    assert client.get(f"{V}/mechanics/M08").status_code == 404
    body = client.get(f"{V}/admin/mechanics/M08", headers=admin[1]).json()
    assert body["id"] == "M08" and body["published"] is False and body["history"] == []
    assert client.get(f"{V}/admin/mechanics/M99", headers=admin[1]).status_code == 404


# --- Suspend and reinstate (US-14) ------------------------------------------------------


def test_suspending_removes_the_listing_from_search_and_profile_at_once(client, db, admin):
    assert brake_osu(client) == ["M01", "M02"]
    before = client.get(f"{V}/admin/mechanics/M01", headers=admin[1]).json()
    res = client.put(
        ASSESS.format("M01"),
        json={"assessment_status": "suspended", "suspension_reason": "Complaint upheld"},
        headers=admin[1],
    )
    assert res.status_code == 200, res.text
    body = res.json()
    assert body["assessment_status"] == "suspended" and body["published"] is False
    assert body["suspension_reason"] == "Complaint upheld"
    # Suspending keeps the assessment record (US-12, #157 review): only the status changes.
    for field in ("assessor", "assessed_on", "assessment_basis"):
        assert body[field] == before[field] and body[field] is not None
    assert brake_osu(client) == ["M02"]
    assert client.get(f"{V}/mechanics/M01").status_code == 404
    logged = changes(db, "M01")
    assert ("assessment_status", "assessed", "suspended") in logged
    assert ("published", "true", "false") in logged  # JSON-style, shown as-is in the console
    assert not {f for f, _, _ in logged} & {"assessor", "assessed_on", "assessment_basis"}
    assert ("suspension_reason", None, "Complaint upheld") in logged
    actor = db.scalar(select(MechanicChange.actor_id).where(MechanicChange.mechanic_id == "M01"))
    assert actor == admin[0]
    # history comes back newest first on the detail view
    detail = client.get(f"{V}/admin/mechanics/M01", headers=admin[1]).json()
    assert {h["field"] for h in detail["history"]} >= {"assessment_status", "published"}


def test_reinstating_republishes_and_clears_the_reason(client, db, admin):
    m08 = client.get(f"{V}/admin/mechanics/M08", headers=admin[1]).json()
    res = client.put(
        ASSESS.format("M08"),
        json={
            "assessment_status": "assessed",
            "assessed_on": m08["assessed_on"] or "2026-11-20",
            "assessor": m08["assessor"] or "Nkenten assessor",
            "assessment_basis": m08["assessment_basis"],
        },
        headers=admin[1],
    )
    assert res.status_code == 200, res.text
    assert res.json()["published"] is True and res.json()["suspension_reason"] is None
    assert client.get(f"{V}/mechanics/M08").status_code == 200
    assert ("published", "false", "true") in changes(db, "M08")


def test_suspend_then_reinstate_with_just_status_assessor_and_date(client, db, admin):
    """#157 review: reinstating M01 needs only what the schema asks for; the basis survives."""
    basis = client.get(f"{V}/admin/mechanics/M01", headers=admin[1]).json()["assessment_basis"]
    client.put(
        ASSESS.format("M01"),
        json={"assessment_status": "suspended", "suspension_reason": "Complaint upheld"},
        headers=admin[1],
    )
    res = client.put(
        ASSESS.format("M01"),
        json={
            "assessment_status": "assessed",
            "assessor": "Nkenten assessor",
            "assessed_on": "2026-11-20",
        },
        headers=admin[1],
    )
    assert res.status_code == 200, res.text
    body = res.json()
    assert body["published"] is True and body["suspension_reason"] is None
    assert body["assessment_basis"] == basis and body["assessed_on"] == "2026-11-20"
    assert brake_osu(client) == ["M01", "M02"]


def test_explicit_null_clears_a_field(client, db, admin):
    res = client.put(
        ASSESS.format("M01"),
        json={"assessment_status": "pending", "assessment_basis": None},
        headers=admin[1],
    )
    assert res.status_code == 200, res.text
    body = res.json()
    assert body["assessment_basis"] is None and body["assessor"]  # omitted -> kept
    assert any(f == "assessment_basis" and new is None for f, _, new in changes(db, "M01"))


def test_suspension_needs_a_reason(client, db, admin):
    res = client.put(
        ASSESS.format("M01"), json={"assessment_status": "suspended"}, headers=admin[1]
    )
    assert res.status_code == 422
    blank = client.put(
        ASSESS.format("M01"),
        json={"assessment_status": "suspended", "suspension_reason": "   "},
        headers=admin[1],
    )
    assert blank.status_code == 422


# --- Per-service assessment (US-12) -----------------------------------------------------


def test_assessing_a_service_needs_assessor_and_date(client, db, admin):
    res = client.put(
        ASSESS.format("M06"),
        json={
            "assessment_status": "pending",
            "services": [{"category": "brake_service", "verification": "assessed"}],
        },
        headers=admin[1],
    )
    assert res.status_code == 422
    overall = client.put(
        ASSESS.format("M06"), json={"assessment_status": "assessed"}, headers=admin[1]
    )
    assert overall.status_code == 422


def test_assessing_a_service_moves_the_mechanic_into_assessed_results(client, db, admin):
    """M06 (Spintex) is self-reported for brakes, so at 20 km it's only in not_assessed."""
    params = {"service": "brake_service", "neighbourhood": "Osu", "radius_km": 20}
    before = client.get(f"{V}/mechanics/search", params=params).json()
    assert "M06" in [m["id"] for m in before["not_assessed"]]
    res = client.put(
        ASSESS.format("M06"),
        json={
            "assessment_status": "assessed",
            "assessed_on": "2026-11-22",
            "assessor": "Nkenten assessor",
            "services": [
                {
                    "category": "brake_service",
                    "verification": "assessed",
                    "assessor": "Nkenten assessor",
                    "assessed_on": "2026-11-22",
                }
            ],
        },
        headers=admin[1],
    )
    assert res.status_code == 200, res.text
    assert "brake_service" in [s["category"] for s in res.json()["assessed_services"]]
    after = client.get(f"{V}/mechanics/search", params=params).json()
    assert "M06" in [m["id"] for m in after["assessed"]]
    logged = changes(db, "M06")
    assert ("services.brake_service.verification", "self_reported", "assessed") in logged
    assert ("services.brake_service.assessed_on", None, "2026-11-22") in logged
    # services not in the request are untouched
    m06 = db.get(Mechanic, "M06")
    assert {s.category_id: s.verification for s in m06.services}["oil_service"] == "self_reported"


BRAKES = {
    "category": "brake_service",
    "verification": "assessed",
    "assessor": "Nkenten assessor",
    "assessed_on": "2026-11-22",
}
OVERALL = {
    "assessment_status": "assessed",
    "assessor": "Nkenten assessor",
    "assessed_on": "2026-11-22",
}
CHARGING = "Practical check: diagnosed and fixed a charging fault on a test car"


def service(body, category):
    return next(
        s for s in body["assessed_services"] + body["other_services"] if s["category"] == category
    )


def test_each_service_returns_its_own_assessor(client, db, admin):
    res = client.put(
        ASSESS.format("M01"),
        json=OVERALL
        | {
            "services": [
                BRAKES | {"assessor": "Brake assessor"},
                BRAKES | {"category": "oil_service", "assessor": "Oil assessor"},
            ]
        },
        headers=admin[1],
    )
    assert res.status_code == 200, res.text

    detail = client.get(f"{V}/admin/mechanics/M01", headers=admin[1])
    assert detail.status_code == 200, detail.text
    public = client.get(f"{V}/mechanics/M01")
    assert public.status_code == 200, public.text
    for body in (detail.json(), public.json()):
        assert body["assessor"] == OVERALL["assessor"]
        assert service(body, "brake_service")["assessor"] == "Brake assessor"
        assert service(body, "oil_service")["assessor"] == "Oil assessor"
        assert service(body, "diagnostics")["assessor"] is None


def test_service_basis_is_saved_logged_and_shown(client, db, admin):
    """Admin Figma H2: each service records what its assessment was based on (#157)."""
    res = client.put(
        ASSESS.format("M01"),
        json=OVERALL | {"services": [BRAKES | {"basis": CHARGING}]},
        headers=admin[1],
    )
    assert res.status_code == 200, res.text
    assert service(res.json(), "brake_service")["basis"] == CHARGING
    assert ("services.brake_service.basis", None, CHARGING) in changes(db, "M01")
    detail = client.get(f"{V}/admin/mechanics/M01", headers=admin[1]).json()
    assert service(detail, "brake_service")["basis"] == CHARGING


def test_service_basis_omitted_keeps_null_clears_and_unassessing_drops_it(client, db, admin):
    def put(svc):
        res = client.put(
            ASSESS.format("M01"),
            json=OVERALL | {"services": [svc]},
            headers=admin[1],
        )
        assert res.status_code == 200, res.text
        return service(res.json(), "brake_service")["basis"]

    assert put(BRAKES | {"basis": CHARGING}) == CHARGING
    assert put(BRAKES | {"assessed_on": "2026-11-23"}) == CHARGING  # omitted -> kept
    assert put(BRAKES | {"basis": "   "}) is None  # blank counts as null -> cleared
    put(BRAKES | {"basis": CHARGING})
    unassessed = put({"category": "brake_service", "verification": "self_reported"})
    assert unassessed is None  # like assessor and date, only an assessed service has a basis


def test_service_basis_is_at_most_500_characters(client, db, admin):
    res = client.put(
        ASSESS.format("M01"),
        json=OVERALL | {"services": [BRAKES | {"basis": "x" * 501}]},
        headers=admin[1],
    )
    assert res.status_code == 422


def test_adding_a_new_service_logs_it_from_empty(client, db, admin):
    res = client.put(
        ASSESS.format("M02"),
        json={
            "assessment_status": "assessed",
            "assessed_on": "2026-11-15",
            "assessor": "Nkenten demo assessor (fictional)",
            "services": [{"category": "oil_service", "verification": "self_reported"}],
        },
        headers=admin[1],
    )
    assert res.status_code == 200, res.text
    assert ("services.oil_service.verification", None, "self_reported") in changes(db, "M02")


def test_unchanged_values_write_no_history(client, db, admin):
    m01 = client.get(f"{V}/admin/mechanics/M01", headers=admin[1]).json()
    body = {k: m01[k] for k in ("assessment_status", "assessed_on", "assessor", "assessment_basis")}
    assert client.put(ASSESS.format("M01"), json=body, headers=admin[1]).status_code == 200
    assert changes(db, "M01") == set()


@pytest.mark.parametrize(
    ("body", "code"),
    [
        (
            {
                "assessment_status": "assessed",
                "assessed_on": "2026-11-24",  # the day after the frozen clock
                "assessor": "A",
            },
            "future_date",
        ),
        (
            {
                "assessment_status": "pending",
                "services": [{"category": "rocket_repair", "verification": "self_reported"}],
            },
            "unknown_category",
        ),
    ],
)
def test_domain_rejections(client, db, admin, body, code):
    res = client.put(ASSESS.format("M01"), json=body, headers=admin[1])
    assert res.status_code == 400 and res.json()["error"]["code"] == code
    assert changes(db, "M01") == set()


def test_duplicate_service_category_is_422(client, db, admin):
    svc = {"category": "brake_service", "verification": "self_reported"}
    res = client.put(
        ASSESS.format("M01"),
        json={"assessment_status": "pending", "services": [svc, svc]},
        headers=admin[1],
    )
    assert res.status_code == 422


def test_assessment_for_unknown_mechanic_is_404(client, db, admin):
    res = client.put(ASSESS.format("M99"), json={"assessment_status": "pending"}, headers=admin[1])
    assert res.status_code == 404


def test_search_finds_listings_by_name_id_or_area(client, db, admin):
    def ids(q):
        res = client.get(f"{V}/admin/mechanics", params={"q": q}, headers=admin[1])
        assert res.status_code == 200, res.text
        return [m["id"] for m in res.json()["items"]]

    assert ids("kojo") == ["M01"]  # name, any case
    assert ids("m01") == ["M01"]  # ID
    assert "M01" in ids("OSU")  # area
    assert ids("no such garage") == []
    both = client.get(
        f"{V}/admin/mechanics", params={"q": "osu", "status": "suspended"}, headers=admin[1]
    ).json()
    assert all(m["assessment_status"] == "suspended" for m in both["items"])
