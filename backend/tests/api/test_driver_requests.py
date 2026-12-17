"""Drivers request a mechanic from the app (#216, Figma F11/F12): `source: driver`, FR-18."""

from datetime import timedelta

from app.core import mailer, toolkit
from app.core.config import get_settings
from app.modules.auth.models import User
from app.modules.job_requests.models import JobRequest
from app.modules.job_requests.notify import decision_text, new_request_text
from app.modules.mechanics.models import Mechanic
from app.modules.vehicles.models import Vehicle
from tests.api.test_job_requests import V, db, requests, user  # noqa: F401  (db is a fixture)


def driver(client, phone="+233200000009"):
    res = client.post(
        f"{V}/auth/register",
        json={"full_name": "Efua", "phone": phone, "password": "Demo-pass-2026"},
    )
    assert res.status_code == 201, res.text
    return {"Authorization": f"Bearer {res.json()['access_token']}"}, res.json()["user"]["id"]


def send(client, auth, mechanic="M01", **body):
    return client.post(
        f"{V}/mechanics/{mechanic}/requests", json={"service": "brake_service"} | body, headers=auth
    )


def test_needs_a_driver(client, db):  # noqa: F811
    assert send(client, {}).status_code == 401
    mechanic = user(client, db, "kojo@example.com", listing="M01")
    assert send(client, mechanic).status_code == 403
    assert client.get(f"{V}/me/requests", headers=mechanic).status_code == 403


def texts(monkeypatch):
    sent = []
    monkeypatch.setattr(toolkit, "send_sms", lambda to, msg: sent.append((to, msg)))
    return sent


def test_demo_request_reaches_the_mechanic_without_a_phone(client, db, monkeypatch):  # noqa: F811
    sent = texts(monkeypatch)
    mechanic = user(client, db, "kojo@example.com", listing="M01")
    db.get(User, db.get(Mechanic, "M01").user_id).phone = "+233200000002"
    db.commit()
    auth, uid = driver(client)
    res = send(client, auth, neighbourhood="labone", note="Squeals when I stop")
    assert res.status_code == 201, res.text
    body = res.json()
    assert body["title"] == "Brake inspection and repair" and body["status"] == "pending"
    assert body["neighbourhood"] == "Labone" and body["is_demo"] is True
    assert body["created_at"] == "2026-12-15T10:00:00Z"
    row = db.get(JobRequest, body["id"])
    assert (row.source, row.driver_id, row.driver_phone) == ("driver", uid, None)  # D-007
    assert sent == []  # demo requests never text the mechanic

    seen = next(r for r in requests(client, mechanic) if r["source"] == "driver")
    assert seen["driver"] is None  # FR-18
    accepted = client.post(f"{V}/mechanic/requests/{seen['id']}/accept", headers=mechanic)
    assert accepted.json()["driver"] == {"name": "Efua", "phone": None}

    mine = client.get(f"{V}/me/requests", headers=auth).json()
    assert [(r["mechanic_id"], r["status"]) for r in mine] == [("M01", "accepted")]


def test_real_listing_shares_the_phone_only_after_accepting(client, db):  # noqa: F811
    db.get(Mechanic, "M02").is_demo = False
    db.commit()
    auth, uid = driver(client)
    v = Vehicle(owner_id=uid, make="Toyota", model="Corolla", model_year=2016, powertrain="petrol")
    db.add(v)
    db.commit()
    res = send(client, auth, mechanic="M02", vehicle_id=v.id)
    assert res.status_code == 201, res.text
    assert res.json()["vehicle"] == "Toyota Corolla 2016"
    assert res.json()["neighbourhood"] == "Labone"  # no search area: the listing's own

    mechanic = user(client, db, "labone@example.com", listing="M02")
    seen = next(r for r in requests(client, mechanic) if r["source"] == "driver")
    assert seen["driver"] is None and "+233" not in str(seen)
    res = client.post(f"{V}/mechanic/requests/{seen['id']}/accept", headers=mechanic)
    assert res.json()["driver"] == {"name": "Efua", "phone": "+233200000009"}


def test_real_request_texts_the_mechanic(client, db, monkeypatch):  # noqa: F811
    sent = texts(monkeypatch)
    db.get(Mechanic, "M02").is_demo = False
    user(client, db, "labone@example.com", listing="M02")
    db.commit()
    auth, _ = driver(client)
    assert send(client, auth, mechanic="M02").status_code == 201
    assert sent == []  # the mechanic's account has no phone: nothing to text

    db.get(User, db.get(Mechanic, "M02").user_id).phone = "+233200000003"
    db.query(JobRequest).delete()
    db.commit()
    assert send(client, auth, mechanic="M02", neighbourhood="osu").status_code == 201
    assert sent == [
        (
            "+233200000003",
            "AutoCare: new request for Brake inspection and repair near Osu. "
            "Open AutoCare Mechanic to accept or decline.",
        )
    ]


def test_three_real_requests_a_day(client, db, monkeypatch):  # noqa: F811
    texts(monkeypatch)
    db.get(Mechanic, "M02").is_demo = False
    db.commit()
    auth, _ = driver(client)

    def close_all():  # one pending request per garage: answer each before the next
        db.query(JobRequest).update({"status": "declined"})
        db.commit()

    for _ in range(3):
        assert send(client, auth, mechanic="M02").status_code == 201
        close_all()
    res = send(client, auth, mechanic="M02")
    assert res.status_code == 429
    assert res.json()["error"]["code"] == "daily_limit"
    assert "3 requests today" in res.json()["error"]["message"]
    assert send(client, auth).status_code == 201  # demo requests text no one (D-007)

    for r in db.query(JobRequest):
        r.created_at = r.created_at - timedelta(hours=25)
    db.commit()
    assert send(client, auth, mechanic="M02").status_code == 201


def test_new_request_text_fits_one_sms():
    r = JobRequest(title="x" * 80, neighbourhood="y" * 60)  # the column maximums
    assert len(new_request_text(r)) <= 160


def test_one_pending_request_per_garage(client, db):  # noqa: F811
    auth, _ = driver(client)
    assert send(client, auth).status_code == 201
    again = send(client, auth, service="tyre_service")
    assert again.status_code == 409 and again.json()["error"]["code"] == "request_pending"
    assert send(client, auth, mechanic="M02").status_code == 201  # another garage is fine


def test_rejections(client, db, monkeypatch):  # noqa: F811
    auth, _ = driver(client)
    paused = send(client, auth, mechanic="M08")
    assert paused.status_code == 409 and paused.json()["error"]["code"] == "listing_paused"
    db.get(Mechanic, "M02").published = False
    db.commit()
    assert send(client, auth, mechanic="M02").status_code == 404
    assert send(client, auth, mechanic="M99").status_code == 404
    other = send(client, auth, service="air_conditioning")
    assert other.status_code == 400 and other.json()["error"]["code"] == "service_not_offered"
    area = send(client, auth, neighbourhood="Atlantis")
    assert area.status_code == 400 and area.json()["error"]["code"] == "unknown_neighbourhood"
    assert send(client, auth, vehicle_id=999).status_code == 404
    monkeypatch.setattr(get_settings(), "demo_mode", False)
    assert send(client, auth).status_code == 404  # demo listings exist only in demo mode
    assert db.query(JobRequest).filter_by(source="driver").count() == 0


def emails(monkeypatch):
    sent = []
    monkeypatch.setattr(mailer, "send", lambda to, subject, body: sent.append((to, body)))
    return sent


def real_garage(client, db, phone="+233200000003"):  # noqa: F811
    """M02 as a real listing whose linked account has a phone and an email."""
    db.get(Mechanic, "M02").is_demo = False
    mechanic = user(client, db, "labone@example.com", listing="M02")
    db.get(User, db.get(Mechanic, "M02").user_id).phone = phone
    db.commit()
    return mechanic


def test_new_request_texts_and_emails_the_mechanic(client, db, monkeypatch):  # noqa: F811
    sent, mail = texts(monkeypatch), emails(monkeypatch)
    real_garage(client, db)
    auth, _ = driver(client)
    assert send(client, auth, mechanic="M02").status_code == 201
    assert [to for to, _ in sent] == ["+233200000003"]
    assert [to for to, _ in mail] == ["labone@example.com"]
    assert mail[0][1] == sent[0][1]


def test_driver_hears_about_accept_and_decline(client, db, monkeypatch):  # noqa: F811
    sent, mail = texts(monkeypatch), emails(monkeypatch)
    mechanic = real_garage(client, db)
    auth, uid = driver(client)
    db.get(User, uid).email = "efua@example.com"
    db.commit()
    rid = send(client, auth, mechanic="M02").json()["id"]
    assert client.get(f"{V}/me/requests", headers=auth).json()[0]["mechanic_phone"] is None
    sent.clear(), mail.clear()

    assert client.post(f"{V}/mechanic/requests/{rid}/accept", headers=mechanic).status_code == 200
    assert [to for to, _ in sent] == ["+233200000009"] and "accepted your request" in sent[0][1]
    assert [to for to, _ in mail] == ["efua@example.com"]
    mine = client.get(f"{V}/me/requests", headers=auth).json()[0]
    assert (mine["status"], mine["mechanic_phone"]) == ("accepted", "+233200000003")  # FR-18

    sent.clear(), mail.clear()
    rid = send(client, auth, mechanic="M02", service="tyre_service").json()["id"]
    sent.clear(), mail.clear()
    res = client.post(f"{V}/mechanic/requests/{rid}/decline", headers=mechanic, json={})
    assert res.status_code == 200
    assert [to for to, _ in sent] == ["+233200000009"] and "can't take" in sent[0][1]
    assert [to for to, _ in mail] == ["efua@example.com"]
    mine = client.get(f"{V}/me/requests", headers=auth).json()[0]
    assert (mine["status"], mine["mechanic_phone"]) == ("declined", None)


def test_demo_and_nkenten_declines_notify_no_one(client, db, monkeypatch):  # noqa: F811
    sent, mail = texts(monkeypatch), emails(monkeypatch)
    mechanic = user(client, db, "kojo@example.com", listing="M01")
    db.get(User, db.get(Mechanic, "M01").user_id).phone = "+233200000002"
    db.commit()
    auth, uid = driver(client)
    db.get(User, uid).email = "efua@example.com"
    db.commit()
    rid = send(client, auth).json()["id"]  # M01 is a demo listing (D-007)
    client.post(f"{V}/mechanic/requests/{rid}/decline", headers=mechanic)
    nkenten = next(r for r in requests(client, mechanic) if r["source"] == "nkenten")
    db.get(Mechanic, "M01").is_demo = False
    row = db.get(JobRequest, nkenten["id"])
    row.is_demo, row.driver_phone = False, "+233200000001"
    db.commit()
    client.post(f"{V}/mechanic/requests/{row.id}/decline", headers=mechanic)
    assert sent == [] and mail == []


def test_failed_sends_never_fail_the_call(client, db, monkeypatch):  # noqa: F811
    settings = get_settings()
    for key, value in [
        ("toolkit_app_id", "x"),
        ("toolkit_app_secret", "x"),
        ("smtp_host", "smtp.invalid"),
        ("smtp_from", "x@example.com"),
    ]:
        monkeypatch.setattr(settings, key, value)

    def no_toolkit(*_, **__):
        raise toolkit.urllib.error.URLError("down")

    def no_smtp(*_, **__):
        raise OSError("down")

    monkeypatch.setattr(toolkit.urllib.request, "urlopen", no_toolkit)
    monkeypatch.setattr(mailer.smtplib, "SMTP", no_smtp)
    real_garage(client, db)
    auth, _ = driver(client)
    assert send(client, auth, mechanic="M02").status_code == 201


def test_decision_texts_fit_one_sms():
    m = Mechanic(name="x" * 120)
    for status in ("accepted", "declined"):
        r = JobRequest(title="y" * 80, status=status)
        assert len(decision_text(m, r)) <= 160


def test_driver_cancels_a_pending_request(client, db, monkeypatch):  # noqa: F811
    sent = texts(monkeypatch)
    mechanic = real_garage(client, db)
    auth, _ = driver(client)
    rid = send(client, auth, mechanic="M02").json()["id"]
    other, _ = driver(client, phone="+233200000010")
    assert client.post(f"{V}/me/requests/{rid}/cancel", headers=other).status_code == 404
    assert client.post(f"{V}/me/requests/{rid}/cancel", headers=mechanic).status_code == 403

    res = client.post(f"{V}/me/requests/{rid}/cancel", headers=auth)
    assert res.status_code == 200, res.text
    assert res.json()["status"] == "cancelled" and res.json()["responded_at"] is None
    assert client.get(f"{V}/me/requests", headers=auth).json()[0]["status"] == "cancelled"
    again = client.post(f"{V}/me/requests/{rid}/cancel", headers=auth)
    assert again.status_code == 409 and again.json()["error"]["code"] == "request_closed"

    assert all(r["id"] != rid for r in requests(client, mechanic))  # gone from M4
    late = client.post(f"{V}/mechanic/requests/{rid}/accept", headers=mechanic)
    assert late.status_code == 409 and late.json()["error"]["code"] == "request_cancelled"
    sent.clear()
    assert send(client, auth, mechanic="M02").status_code == 201  # can ask again

    rid = client.get(f"{V}/me/requests", headers=auth).json()[0]["id"]
    client.post(f"{V}/mechanic/requests/{rid}/accept", headers=mechanic)
    answered = client.post(f"{V}/me/requests/{rid}/cancel", headers=auth)
    assert answered.status_code == 409 and answered.json()["error"]["code"] == "request_closed"
