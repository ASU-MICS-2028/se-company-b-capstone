"""AC-06: driver deletion, restoration, audit retention and session revocation."""

from datetime import UTC, datetime, timedelta

import pytest
from sqlalchemy import select, update

from app.core.db import get_db
from app.main import app
from app.modules.auth import deletion
from app.modules.auth.models import User
from app.modules.job_requests.models import JobRequest
from app.modules.mechanics.models import MechanicChange
from app.modules.reminders.models import ReminderSnooze
from app.modules.service_logs.models import OdometerReading, ServiceLog
from app.modules.vehicles.models import Vehicle
from app.seed import DEFAULT_DIR, load

AUTH = "/api/v1/auth"
VEHICLES = "/api/v1/vehicles"
PASSWORD = "Demo-pass-2026"
EMAIL = "ama@example.com"
PHONE = "+233241234567"


@pytest.fixture
def db(client):
    with next(app.dependency_overrides[get_db]()) as session:
        load(DEFAULT_DIR, session.get_bind(), demo=True)
        yield session


def register(client, email=EMAIL, phone=PHONE):
    return client.post(
        f"{AUTH}/register",
        json={"email": email, "phone": phone, "password": PASSWORD, "full_name": "Ama"},
    )


def headers(response):
    return {"Authorization": f"Bearer {response.json()['access_token']}"}


def login(client, restore=False, password=PASSWORD):
    return client.post(
        f"{AUTH}/login",
        json={"login": EMAIL, "password": password, "restore_account": restore},
    )


def remove(client, auth=None, mode="immediate", password=PASSWORD, **extra):
    return client.request(
        "DELETE", f"{AUTH}/me", headers=auth, json={"mode": mode, "password": password, **extra}
    )


def add_records(client, db, registration):
    uid = registration.json()["user"]["id"]
    vehicle = client.post(
        VEHICLES,
        headers=headers(registration),
        json={
            "make": "Toyota",
            "model": "Corolla",
            "model_year": 2025,
            "body_style": "sedan",
            "powertrain": "petrol",
            "source_market": "US",
            "handbook_confirmed": True,
            "odometer_km": 48000,
        },
    )
    assert vehicle.status_code == 201, vehicle.text
    vehicle_id = vehicle.json()["id"]
    today = datetime.now(UTC).date()
    db.add_all(
        [
            ServiceLog(vehicle_id=vehicle_id, service_key="engine_oil", service_date=today),
            ReminderSnooze(
                vehicle_id=vehicle_id,
                rule_id="R01",
                service_key="engine_oil",
                snoozed_until=today,
            ),
            MechanicChange(
                mechanic_id="M01", actor_id=uid, field="notes", new_value=f"Contact {EMAIL}"
            ),
        ]
    )
    db.commit()
    return uid, vehicle_id


def assert_purged(db, uid, vehicle_id):
    assert db.get(User, uid) is None
    assert db.get(Vehicle, vehicle_id) is None
    for table in (OdometerReading, ServiceLog, ReminderSnooze):
        assert db.scalar(select(table).where(table.vehicle_id == vehicle_id)) is None
    event = db.scalar(select(MechanicChange).where(MechanicChange.field == "notes"))
    assert event.actor_deleted is True and event.actor_id is None
    assert event.old_value is None and event.new_value is None


def test_immediate_delete_requires_owner_and_password_and_cascades(client, db):
    driver = register(client)
    uid, vehicle_id = add_records(client, db, driver)
    auth = headers(driver)
    assert remove(client).status_code == 401
    assert remove(client, auth, password="incorrect").status_code == 400

    admin = register(client, "admin@example.com", None)
    admin_id = admin.json()["user"]["id"]
    db.get(User, admin_id).role = "admin"
    db.commit()
    assert remove(client, headers(admin), user_id=uid).status_code == 403

    other = register(client, "other@example.com", None)
    # The endpoint uses the authenticated user even if a different ID is supplied.
    assert remove(client, headers(other), user_id=uid).status_code == 200
    assert client.get(f"{VEHICLES}/{vehicle_id}", headers=auth).status_code == 200
    assert remove(client, auth).json() == {"status": "deleted", "deletion_due_at": None}
    assert client.get(f"{AUTH}/me", headers=auth).status_code == 401
    assert login(client).status_code == 401
    assert_purged(db, uid, vehicle_id)

    assert register(client).status_code == 201
    assert client.get(f"{AUTH}/me", headers=auth).status_code == 401


def test_restore_requires_explicit_confirmation_and_never_revives_old_tokens(client, db):
    driver = register(client)
    _, vehicle_id = add_records(client, db, driver)
    auth = headers(driver)
    response = remove(client, auth, "grace_period")
    assert response.status_code == 200
    assert response.json()["status"] == "scheduled"
    deadline = datetime.fromisoformat(response.json()["deletion_due_at"])
    assert timedelta(days=29, hours=23) < deadline - datetime.now(UTC) <= timedelta(days=30)
    assert client.get(f"{VEHICLES}/{vehicle_id}", headers=auth).status_code == 401
    assert login(client, restore=True, password="incorrect").status_code == 401
    pending = login(client)
    assert pending.status_code == 409
    assert pending.json()["error"]["code"] == "account_pending_deletion"
    assert register(client).status_code == 409

    old_refresh = {"refresh_token": driver.json()["refresh_token"]}
    assert client.post(f"{AUTH}/refresh", json=old_refresh).status_code == 401

    restored = login(client, restore=True)
    assert restored.status_code == 200
    assert client.get(f"{VEHICLES}/{vehicle_id}", headers=headers(restored)).status_code == 200
    assert client.get(f"{AUTH}/me", headers=auth).status_code == 401
    assert client.post(f"{AUTH}/refresh", json=old_refresh).status_code == 401


def test_grace_period_expiry_purges_records_and_releases_contact_details(client, db):
    driver = register(client)
    uid, vehicle_id = add_records(client, db, driver)
    assert remove(client, headers(driver), "grace_period").status_code == 200
    db.execute(update(User).where(User.id == uid).values(deletion_due_at=datetime.now(UTC)))
    db.commit()
    assert login(client, restore=True).status_code == 401

    deletion.purge_expired(db)
    assert_purged(db, uid, vehicle_id)
    assert register(client).status_code == 201
    assert client.get(f"{AUTH}/me", headers=headers(driver)).status_code == 401


def test_upgrading_existing_database_preserves_users_and_revokes_legacy_tokens(client, db):
    from app.core.config import get_settings
    from app.core.db import create_all
    from app.modules.auth.security import create_token

    uid = register(client).json()["user"]["id"]
    legacy_token = create_token(uid, "driver", get_settings().secret_key, 60)
    auth = {"Authorization": f"Bearer {legacy_token}"}
    engine = db.get_bind()
    with engine.begin() as connection:
        connection.exec_driver_sql("ALTER TABLE users DROP COLUMN session_version")
        connection.exec_driver_sql("ALTER TABLE users DROP COLUMN deletion_due_at")
        connection.exec_driver_sql("ALTER TABLE mechanic_changes DROP COLUMN actor_deleted")
    create_all(engine)

    assert client.get(f"{AUTH}/me", headers=auth).status_code == 200
    assert remove(client, auth, "grace_period").status_code == 200
    assert login(client, restore=True).status_code == 200
    assert client.get(f"{AUTH}/me", headers=auth).status_code == 401


def test_delete_blanks_the_drivers_copies_on_their_app_requests(client, db):
    driver = register(client)
    uid = driver.json()["user"]["id"]
    mine = JobRequest(
        mechanic_id="M01",
        source="driver",
        title="Brakes",
        neighbourhood="Osu",
        driver_id=uid,
        driver_name="Ama",
        driver_phone=PHONE,
        status="pending",
    )
    nkenten = JobRequest(
        mechanic_id="M01",
        source="nkenten",
        title="Brakes",
        neighbourhood="Osu",
        driver_name="Kofi",
        driver_phone="+233200000001",
        status="pending",
    )
    db.add_all([mine, nkenten])
    db.commit()
    assert remove(client, headers(driver)).status_code == 200
    db.expire_all()
    assert (mine.driver_id, mine.driver_name, mine.driver_phone) == (None, "", None)
    assert (nkenten.driver_name, nkenten.driver_phone) == ("Kofi", "+233200000001")  # D-014
