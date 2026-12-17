"""Push notification devices and the job request pushes (FCM is never called here)."""

import pytest

from app.core.config import get_settings
from app.core.log_redaction import redact
from app.modules.devices import push
from app.modules.devices.models import Device
from app.modules.job_requests.models import JobRequest
from app.modules.mechanics.models import Mechanic
from tests.api.test_driver_requests import driver, send
from tests.api.test_job_requests import V, db, requests, user  # noqa: F401  (db is a fixture)


@pytest.fixture
def pushes(monkeypatch):
    """Push switched on, with every send captured instead of reaching FCM."""
    monkeypatch.setenv("FIREBASE_SERVICE_ACCOUNT_JSON", "{}")
    get_settings.cache_clear()
    sent = []

    def capture(engine, tokens, title, body, data):
        sent.append((tokens, title, body, data))

    monkeypatch.setattr(push, "_send", capture)
    yield sent
    get_settings.cache_clear()


def register(client, auth, token, app="driver"):
    body = {"token": token, "platform": "android", "app": app}
    return client.post(f"{V}/me/devices", json=body, headers=auth)


def test_register_moves_and_deletes_tokens(client, db):  # noqa: F811
    assert register(client, {}, "t1").status_code == 401
    efua, efua_id = driver(client)
    kofi, kofi_id = driver(client, phone="+233200000010")
    assert register(client, efua, "t1").status_code == 204
    assert register(client, efua, "t1").status_code == 204  # again: still one row
    assert [(d.user_id, d.app) for d in db.query(Device)] == [(efua_id, "driver")]
    web = {"token": "t2", "platform": "web", "app": "driver"}
    assert client.post(f"{V}/me/devices", json=web, headers=efua).status_code == 422

    assert register(client, kofi, "t1").status_code == 204  # same phone, new account
    db.expire_all()
    assert [d.user_id for d in db.query(Device)] == [kofi_id]
    assert client.delete(f"{V}/me/devices/t1", headers=efua).status_code == 204
    assert db.query(Device).count() == 1  # not efua's any more
    assert client.delete(f"{V}/me/devices/t1", headers=kofi).status_code == 204
    assert db.query(Device).count() == 0


def test_mechanic_and_driver_get_pushes(client, db, pushes):  # noqa: F811
    db.get(Mechanic, "M02").is_demo = False
    db.commit()
    mechanic = user(client, db, "labone@example.com", listing="M02")
    register(client, mechanic, "mech-token", app="mechanic")
    auth, _ = driver(client)
    register(client, auth, "driver-token")
    register(client, auth, "driver-other-app", app="mechanic")  # wrong app: never used

    rid = send(client, auth, mechanic="M02", neighbourhood="osu").json()["id"]
    assert pushes == [
        (
            ["mech-token"],
            "New request",
            "Brake inspection and repair near Osu. Open to accept or decline.",
            {"type": "new_request", "request_id": str(rid)},
        )
    ]
    client.post(f"{V}/mechanic/requests/{rid}/accept", headers=mechanic)
    assert pushes[-1][0] == ["driver-token"] and pushes[-1][3]["type"] == "request_accepted"

    db.query(JobRequest).delete()
    db.commit()
    rid = send(client, auth, mechanic="M02").json()["id"]
    client.post(f"{V}/mechanic/requests/{rid}/decline", headers=mechanic)
    assert pushes[-1][1] == "Request declined"
    assert pushes[-1][3] == {"type": "request_declined", "request_id": str(rid)}


def test_demo_requests_never_push(client, db, pushes):  # noqa: F811
    mechanic = user(client, db, "kojo@example.com", listing="M01")
    register(client, mechanic, "mech-token", app="mechanic")
    auth, _ = driver(client)
    register(client, auth, "driver-token")
    assert send(client, auth).status_code == 201
    seen = next(r for r in requests(client, mechanic) if r["source"] == "driver")
    client.post(f"{V}/mechanic/requests/{seen['id']}/accept", headers=mechanic)
    assert pushes == []  # D-007


def test_push_off_without_a_service_account(client, db, monkeypatch):  # noqa: F811
    monkeypatch.setattr(push, "_send", lambda *a: 1 / 0)  # must not be queued
    db.get(Mechanic, "M02").is_demo = False
    db.commit()
    mechanic = user(client, db, "labone@example.com", listing="M02")
    register(client, mechanic, "mech-token", app="mechanic")
    auth, _ = driver(client)
    assert send(client, auth, mechanic="M02").status_code == 201


def test_tokens_are_redacted_from_the_access_log():
    assert redact('"DELETE /api/v1/me/devices/abc:APA91b-x_y HTTP/1.1" 204') == (
        '"DELETE /api/v1/me/devices/*** HTTP/1.1" 204'
    )
