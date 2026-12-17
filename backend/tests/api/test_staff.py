"""Staff roles (RBAC) and staff accounts for the admin console (#226)."""

from datetime import timedelta

import pytest

from app.core import clock
from app.main import app
from tests.api.test_job_requests import NOW, V, db, user  # noqa: F401  (db is a fixture)

ASSESS = f"{V}/admin/mechanics/M01/assessment"
SUSPEND = {"assessment_status": "suspended", "suspension_reason": "Checking a complaint"}


@pytest.fixture
def owner(client, db):  # noqa: F811
    """An admin from before #226: no staff_roles row, so an Owner."""
    return user(client, db, "owner@nkenten.example", role="admin")


def issue(client, owner, email="kofi@nkenten.example", role="reviewer", name="Kofi Asante"):
    res = client.post(
        f"{V}/admin/staff", json={"full_name": name, "email": email, "role": role}, headers=owner
    )
    assert res.status_code == 201, res.text
    return res.json()


def accept(client, code, password="Staff-pass-2026"):
    return client.post(f"{V}/auth/staff-invites/accept", json={"code": code, "password": password})


def staff_member(client, owner, role, email):
    """Issue an account, accept it, and return that person's auth header."""
    body = issue(client, owner, email=email, role=role)
    res = accept(client, body["invite"]["code"])
    assert res.status_code == 200, res.text
    return {"Authorization": f"Bearer {res.json()['access_token']}"}, body["staff"]["id"]


def test_existing_admins_are_owners(client, db, owner):  # noqa: F811
    me = client.get(f"{V}/auth/me", headers=owner).json()
    assert me["role"] == "admin" and me["staff_role"] == "owner"
    assert client.get(f"{V}/admin/staff", headers=owner).json()[0]["role"] == "owner"


def test_owner_issues_an_account_with_a_one_time_code(client, db, owner):  # noqa: F811
    body = issue(client, owner)
    code = body["invite"]["code"]
    assert body["staff"] == {
        "id": body["staff"]["id"],
        "full_name": "Kofi Asante",
        "email": "kofi@nkenten.example",
        "role": "reviewer",
        "status": "invited",
        "last_sign_in_at": None,
    }
    assert len(code) == 14 and code.count("-") == 2
    assert body["invite"]["expires_at"] == "2026-12-22T10:00:00Z"  # 7 days

    # They can't log in before setting a password.
    bad = client.post(f"{V}/auth/login", json={"login": "kofi@nkenten.example", "password": "x"})
    assert bad.status_code == 401

    check = client.post(f"{V}/auth/staff-invites/check", json={"code": code.lower()})
    assert check.json() == {
        "full_name": "Kofi Asante",
        "email": "kofi@nkenten.example",
        "role": "reviewer",
    }
    res = accept(client, code.replace("-", " "))  # case, spaces and dashes don't matter
    assert res.status_code == 200, res.text
    assert res.json()["user"]["staff_role"] == "reviewer"

    again = accept(client, code)
    assert again.status_code == 410 and again.json()["error"]["code"] == "invite_expired"
    login = client.post(
        f"{V}/auth/login", json={"login": "kofi@nkenten.example", "password": "Staff-pass-2026"}
    )
    assert login.status_code == 200 and login.json()["user"]["staff_role"] == "reviewer"
    listed = {s["email"]: s for s in client.get(f"{V}/admin/staff", headers=owner).json()}
    assert listed["kofi@nkenten.example"]["status"] == "active"
    assert listed["kofi@nkenten.example"]["last_sign_in_at"] == "2026-12-15T10:00:00Z"


def test_codes_expire_and_a_new_one_cancels_the_old(client, db, owner):  # noqa: F811
    body = issue(client, owner)
    old, uid = body["invite"]["code"], body["staff"]["id"]
    new = client.post(f"{V}/admin/staff/{uid}/invite", headers=owner)
    assert new.status_code == 201
    assert accept(client, old).status_code == 410
    app.dependency_overrides[clock.now] = lambda: NOW + timedelta(days=7)
    assert accept(client, new.json()["code"]).status_code == 410
    assert (
        client.post(f"{V}/auth/staff-invites/check", json={"code": "AAAA-BBBB-CCCC"}).status_code
        == 404
    )


def test_issuing_needs_a_new_email(client, db, owner):  # noqa: F811
    res = client.post(
        f"{V}/admin/staff",
        json={"full_name": "Again", "email": "OWNER@nkenten.example", "role": "viewer"},
        headers=owner,
    )
    assert res.status_code == 409 and res.json()["error"]["code"] == "account_exists"


@pytest.mark.parametrize(
    ("role", "read", "change", "owner_only"),
    [("owner", 200, 200, 200), ("reviewer", 200, 200, 403), ("viewer", 200, 403, 403)],
)
def test_what_each_role_can_do(client, db, owner, role, read, change, owner_only):  # noqa: F811
    auth, _ = staff_member(client, owner, role, f"{role}-staff@nkenten.example")
    assert client.get(f"{V}/admin/mechanics", headers=auth).status_code == read
    assert client.get(f"{V}/admin/usage", headers=auth).status_code == read
    assert client.put(ASSESS, json=SUSPEND, headers=auth).status_code == change
    availability = client.put(
        f"{V}/mechanics/M02/availability", json={"status": "busy"}, headers=auth
    )
    assert availability.status_code == change
    complaint = client.patch(f"{V}/admin/complaints/1", json={"status": "upheld"}, headers=auth)
    assert complaint.status_code == change
    assert client.get(f"{V}/admin/users", headers=auth).status_code == owner_only
    assert client.get(f"{V}/admin/staff", headers=auth).status_code == owner_only


def test_drivers_and_mechanics_have_no_console_access(client, db):  # noqa: F811
    for email, role in [("ama@example.com", "driver"), ("kojo@example.com", "mechanic")]:
        auth = user(client, db, email, role=role)
        assert client.get(f"{V}/admin/mechanics", headers=auth).status_code == 403
        assert client.get(f"{V}/admin/usage", headers=auth).status_code == 403
        assert client.get(f"{V}/auth/me", headers=auth).json()["staff_role"] is None
    assert client.get(f"{V}/admin/usage").status_code == 401


def test_changing_a_role_takes_effect_at_once(client, db, owner):  # noqa: F811
    auth, uid = staff_member(client, owner, "reviewer", "kofi@nkenten.example")
    assert client.put(ASSESS, json=SUSPEND, headers=auth).status_code == 200
    res = client.patch(f"{V}/admin/staff/{uid}", json={"role": "viewer"}, headers=owner)
    assert res.status_code == 200 and res.json()["role"] == "viewer"
    assert client.put(ASSESS, json=SUSPEND, headers=auth).status_code == 403  # same token


def test_removing_access_ends_it_at_once(client, db, owner):  # noqa: F811
    auth, uid = staff_member(client, owner, "reviewer", "kofi@nkenten.example")
    assert client.delete(f"{V}/admin/staff/{uid}", headers=owner).status_code == 204
    assert client.get(f"{V}/admin/mechanics", headers=auth).status_code == 403  # same token
    login = client.post(
        f"{V}/auth/login", json={"login": "kofi@nkenten.example", "password": "Staff-pass-2026"}
    )
    assert login.status_code == 401
    listed = {s["id"]: s for s in client.get(f"{V}/admin/staff", headers=owner).json()}
    assert listed[uid]["status"] == "removed" and listed[uid]["role"] is None


def test_there_is_always_an_owner(client, db, owner):  # noqa: F811
    me = client.get(f"{V}/auth/me", headers=owner).json()["id"]
    demote = client.patch(f"{V}/admin/staff/{me}", json={"role": "viewer"}, headers=owner)
    assert demote.status_code == 409 and demote.json()["error"]["code"] == "last_owner"
    self_remove = client.delete(f"{V}/admin/staff/{me}", headers=owner)
    assert self_remove.json()["error"]["code"] == "cannot_remove_self"

    # An invited Owner who hasn't set a password doesn't count yet.
    issue(client, owner, email="efua@nkenten.example", role="owner")
    demote = client.patch(f"{V}/admin/staff/{me}", json={"role": "viewer"}, headers=owner)
    assert demote.status_code == 409

    second, _ = staff_member(client, owner, "owner", "yaw@nkenten.example")
    res = client.patch(f"{V}/admin/staff/{me}", json={"role": "viewer"}, headers=second)
    assert res.status_code == 200


def login(client, email, password="Staff-pass-2026"):
    res = client.post(f"{V}/auth/login", json={"login": email, "password": password})
    assert res.status_code == 200, res.text
    return res.json()


def test_refresh_keeps_the_staff_role_and_refuses_removed_staff(client, db, owner):  # noqa: F811
    _, uid = staff_member(client, owner, "reviewer", "kofi@nkenten.example")
    first = login(client, "kofi@nkenten.example")
    res = client.post(f"{V}/auth/refresh", json={"refresh_token": first["refresh_token"]})
    assert res.status_code == 200 and res.json()["user"]["staff_role"] == "reviewer"

    assert client.delete(f"{V}/admin/staff/{uid}", headers=owner).status_code == 204
    again = client.post(f"{V}/auth/refresh", json={"refresh_token": res.json()["refresh_token"]})
    assert again.status_code == 401 and again.json()["error"]["code"] == "invalid_refresh_token"


def test_each_owner_has_their_own_sign_in(client, db, owner):  # noqa: F811
    """The staff role must never end up as the refresh token family (#227 review): then one
    Owner logging out would sign out every Owner."""
    staff_member(client, owner, "owner", "yaw@nkenten.example")
    staff_member(client, owner, "owner", "efua@nkenten.example")
    yaw, efua = login(client, "yaw@nkenten.example"), login(client, "efua@nkenten.example")
    assert yaw["user"]["staff_role"] == efua["user"]["staff_role"] == "owner"
    client.post(f"{V}/auth/logout", json={"refresh_token": yaw["refresh_token"]})
    still = client.post(f"{V}/auth/refresh", json={"refresh_token": efua["refresh_token"]})
    assert still.status_code == 200


# Add a mechanic (#209) and assistant usage (#251) use the staff roles too (review of #227).
NEW_MECHANIC = {
    "name": "Kojo Auto Works",
    "owner_name": "Kojo Mensah",
    "owner_phone": "020 000 0099",  # fictional (D-007)
    "neighbourhood": "Osu",
    "service_radius_km": 8,
    "services": ["brake_service"],
}


@pytest.fixture
def no_texts(monkeypatch):
    """A refused request must never send an SMS."""
    from app.core import toolkit

    def fail(to, msg):
        raise AssertionError(f"SMS sent to {to}")

    monkeypatch.setattr(toolkit, "send_sms", fail)


def mechanic_and_usage_access(client, auth):
    add = client.post(f"{V}/admin/mechanics", json=NEW_MECHANIC, headers=auth)
    invite = client.post(f"{V}/admin/mechanics/M01/invite", headers=auth)
    usage = client.get(f"{V}/admin/assistant/usage", headers=auth)
    return add.status_code, invite.status_code, usage.status_code


def test_a_viewer_cannot_add_a_mechanic_or_send_codes(client, db, owner, no_texts):  # noqa: F811
    auth, _ = staff_member(client, owner, "viewer", "viewer-staff@nkenten.example")
    assert mechanic_and_usage_access(client, auth) == (403, 403, 200)


def test_removed_staff_lose_both_at_once(client, db, owner, no_texts):  # noqa: F811
    auth, uid = staff_member(client, owner, "reviewer", "kofi@nkenten.example")
    assert client.get(f"{V}/admin/assistant/usage", headers=auth).status_code == 200
    assert client.delete(f"{V}/admin/staff/{uid}", headers=owner).status_code == 204
    assert mechanic_and_usage_access(client, auth) == (403, 403, 403)  # same token
