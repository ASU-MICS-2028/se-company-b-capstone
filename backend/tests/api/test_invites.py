"""Add a mechanic and invite the owner by SMS (#162, US-23, US-28, FR-19; H6, H6s, M0)."""

from datetime import timedelta

import pytest

from app.core import clock, toolkit
from app.core.db import get_db
from app.main import app
from app.modules.mechanics.models import Mechanic
from app.seed import DEFAULT_DIR, load
from tests.api.test_admin_mechanics import ASSESS, SEED_TIME, V, changes, user

PHONE = "+233200000099"  # fictional (D-007)
NEW = {
    "name": "Kojo Auto Works",
    "owner_name": "Kojo Mensah",
    "owner_phone": "020 000 0099",
    "neighbourhood": "Osu",
    "service_radius_km": 8,
    "services": ["brake_service", "tyre_service"],
    "references": "Known to the Osu taxi rank",
}


@pytest.fixture
def db(client):
    session = next(app.dependency_overrides[get_db]())
    load(DEFAULT_DIR, session.get_bind(), demo=True)
    app.dependency_overrides[clock.now] = lambda: SEED_TIME
    yield session
    session.close()


@pytest.fixture
def admin(client, db):
    return user(client, db, "admin@example.com", "admin")[1]


@pytest.fixture
def texts(monkeypatch):
    sent = []

    def fake(to, msg):
        sent.append((to, msg))
        return True

    monkeypatch.setattr(toolkit, "send_sms", fake)
    return sent


def add(client, admin, **over):
    return client.post(f"{V}/admin/mechanics", json={**NEW, **over}, headers=admin)


def check(client, code):
    return client.post(f"{V}/auth/invites/check", json={"code": code})


def accept(client, code, password="Kojo-pass-2026"):
    return client.post(f"{V}/auth/invites/accept", json={"code": code, "password": password})


def test_add_creates_a_hidden_pending_listing_and_texts_the_code(client, db, admin, texts):
    res = add(client, admin)
    assert res.status_code == 201, res.text
    m, invite = res.json()["mechanic"], res.json()["invite"]
    assert (m["assessment_status"], m["published"], m["neighbourhood"]) == ("pending", False, "Osu")
    assert m["assessed_services"] == []
    assert {s["verification"] for s in m["other_services"]} == {"self_reported"}
    assert (m["owner_name"], m["owner_phone"], m["references"]) == (
        "Kojo Mensah",
        PHONE,
        "Known to the Osu taxi rank",
    )
    assert invite["sms_sent"] is True
    [(to, msg)] = texts
    assert to == PHONE and invite["code"] in msg and len(msg) <= 160
    assert ("created", None, "Kojo Auto Works") in changes(db, m["id"])
    # Not in driver search or profile until assessed (H6).
    found = client.get(
        f"{V}/mechanics/search", params={"service": "brake_service", "neighbourhood": "Osu"}
    ).json()
    assert m["id"] not in [x["id"] for x in found["assessed"] + found["not_assessed"]]
    assert client.get(f"{V}/mechanics/{m['id']}").status_code == 404


def test_longest_names_still_fit_one_sms(client, db, admin, texts):
    add(client, admin, name="N" * 120, owner_name="O" * 120)
    assert len(texts[0][1]) <= 160


def test_ids_follow_the_seed(client, db, admin, texts):
    first = add(client, admin).json()["mechanic"]["id"]
    second = add(client, admin, owner_phone="020 000 0098").json()["mechanic"]["id"]
    assert int(second[1:]) == int(first[1:]) + 1


def test_code_still_returned_when_sms_is_off(client, db, admin):
    invite = add(client, admin).json()["invite"]  # tests have no toolkit app id
    assert invite["sms_sent"] is False and len(invite["code"]) == 14


@pytest.mark.parametrize(
    ("over", "status", "code"),
    [
        ({"neighbourhood": "Atlantis"}, 400, "unknown_neighbourhood"),
        ({"services": ["teleport"]}, 400, "unknown_category"),
        ({"owner_phone": "12345"}, 422, "validation_error"),
        ({"service_radius_km": 60}, 422, "validation_error"),
        ({"services": []}, 422, "validation_error"),
        ({"name": "  "}, 422, "validation_error"),
    ],
)
def test_bad_listing_is_rejected(client, db, admin, over, status, code):
    res = add(client, admin, **over)
    assert (res.status_code, res.json()["error"]["code"]) == (status, code)


def test_only_admins_add(client, db):
    _, driver = user(client, db, "ama@example.com", "driver")
    assert add(client, driver).status_code == 403
    assert client.post(f"{V}/admin/mechanics", json=NEW).status_code == 401


def test_owner_phone_with_an_account_is_409(client, db, admin, texts):
    client.post(
        f"{V}/auth/register",
        json={"full_name": "Kojo", "phone": PHONE, "password": "Demo-pass-2026"},
    )
    assert add(client, admin).json()["error"]["code"] == "account_exists"


def test_owner_checks_then_accepts_and_signs_in(client, db, admin, texts):
    added = add(client, admin).json()
    code, mid = added["invite"]["code"], added["mechanic"]["id"]
    typed = code.replace("-", " ").lower()  # however they type it
    assert check(client, typed).json() == {
        "mechanic_name": "Kojo Auto Works",
        "owner_name": "Kojo Mensah",
        "phone": PHONE,
        "expires_at": added["invite"]["expires_at"],
    }
    res = accept(client, typed)
    assert res.status_code == 201, res.text
    assert res.json()["user"]["role"] == "mechanic"
    auth = {"Authorization": f"Bearer {res.json()['access_token']}"}
    assert client.get(f"{V}/mechanic/requests", headers=auth).status_code == 200
    db.expire_all()
    m = db.get(Mechanic, mid)
    assert m.user_id == res.json()["user"]["id"] and m.published is False  # H6
    # Single use, and they log in with their phone from now on.
    assert accept(client, code).status_code == 410
    login = client.post(
        f"{V}/auth/login", json={"login": "020 000 0099", "password": "Kojo-pass-2026"}
    )
    assert login.status_code == 200


def test_wrong_code_and_short_password(client, db, admin, texts):
    code = add(client, admin).json()["invite"]["code"]
    assert check(client, "AAAA-BBBB-CCCC").json()["error"]["code"] == "not_found"
    assert accept(client, code, password="short").status_code == 422
    assert accept(client, code).status_code == 201  # the 422 didn't use it up


def test_code_expires_after_7_days(client, db, admin, texts):
    code = add(client, admin).json()["invite"]["code"]
    app.dependency_overrides[clock.now] = lambda: SEED_TIME + timedelta(days=7)
    assert check(client, code).json()["error"]["code"] == "invite_expired"


def test_new_invite_replaces_the_old_code(client, db, admin, texts):
    added = add(client, admin).json()
    old, mid = added["invite"]["code"], added["mechanic"]["id"]
    res = client.post(f"{V}/admin/mechanics/{mid}/invite", headers=admin)
    assert res.status_code == 201
    new = res.json()["code"]
    assert len(texts) == 2 and new in texts[1][1]
    assert check(client, old).status_code == 410
    assert accept(client, new).status_code == 201
    again = client.post(f"{V}/admin/mechanics/{mid}/invite", headers=admin)
    assert again.json()["error"]["code"] == "account_exists"


def test_seed_listing_has_no_owner_to_invite(client, db, admin):
    res = client.post(f"{V}/admin/mechanics/M01/invite", headers=admin)
    assert res.json()["error"]["code"] == "no_owner_phone"
    assert client.post(f"{V}/admin/mechanics/M99/invite", headers=admin).status_code == 404


def test_first_assessed_service_publishes_it(client, db, admin, texts):
    mid = add(client, admin).json()["mechanic"]["id"]
    pending = {"assessment_status": "pending"}
    assert client.put(ASSESS.format(mid), json=pending, headers=admin).json()["published"] is False
    res = client.put(
        ASSESS.format(mid),
        json={
            **pending,
            "services": [
                {
                    "category": "brake_service",
                    "verification": "assessed",
                    "assessor": "Nkenten",
                    "assessed_on": "2026-11-20",
                }
            ],
        },
        headers=admin,
    )
    assert res.json()["published"] is True
    assert ("published", "false", "true") in changes(db, mid)
    assert client.get(f"{V}/mechanics/{mid}").status_code == 200


def test_lifting_a_suspension_keeps_an_unassessed_listing_hidden(client, db, admin, texts):
    mid = add(client, admin).json()["mechanic"]["id"]
    suspend = {"assessment_status": "suspended", "suspension_reason": "Checking references"}
    assert client.put(ASSESS.format(mid), json=suspend, headers=admin).status_code == 200
    lifted = {"assessment_status": "pending"}
    assert client.put(ASSESS.format(mid), json=lifted, headers=admin).json()["published"] is False
    assert client.get(f"{V}/mechanics/{mid}").status_code == 404


def test_simultaneous_accepts_give_one_account_and_a_410(client, db, admin, texts, monkeypatch):
    # Both requests pass the checks before either claims the code: replay that by letting the
    # second one through the checks too. Only the claim stops it, as a 410 rather than a 500.
    from app.modules.invites import router

    code = add(client, admin).json()["invite"]["code"]
    inv, m = router._open_invite(db, code, SEED_TIME)
    db.expunge_all()
    assert accept(client, code).status_code == 201
    monkeypatch.setattr(router, "_open_invite", lambda *_: (inv, m))
    monkeypatch.setattr(router.users, "get_by_phone", lambda *_: None)
    res = accept(client, code)
    assert res.status_code == 410
    assert res.json()["error"]["code"] == "invite_expired"


def test_driver_profile_never_shows_owner_details(client, db, admin, texts):
    body = client.get(f"{V}/mechanics/M01").json()
    assert not {"owner_name", "owner_phone", "references"} & set(body)
