"""NFR-06: a USSD caller's number is kept until the request is closed, then 30 days;
session picks are dropped after a day."""

from datetime import timedelta

from app.core.db import get_db
from app.main import app
from app.modules.job_requests.models import JobRequest
from app.modules.ussd.models import USSD_NOTE, UssdPick
from app.modules.ussd.retention import purge
from app.seed import DEFAULT_DIR, load
from tests.api.test_mechanics import SEED_TIME

NOW = SEED_TIME
PHONE = "+233200000000"


def job(responded_days_ago, note=USSD_NOTE):
    return JobRequest(
        mechanic_id="M01",
        source="driver",
        title="Brakes",
        neighbourhood="Osu",
        note=note,
        driver_name="USSD caller",
        driver_phone=PHONE,
        status="pending" if responded_days_ago is None else "accepted",
        created_at=NOW - timedelta(days=60),
        responded_at=None
        if responded_days_ago is None
        else NOW - timedelta(days=responded_days_ago),
    )


def test_purge_blanks_old_ussd_numbers_and_drops_old_picks(client):
    db = next(app.dependency_overrides[get_db]())
    load(DEFAULT_DIR, db.get_bind(), demo=True)
    old, recent, pending, app_job = job(31), job(29), job(None), job(31, note="From the app")
    db.add_all([old, recent, pending, app_job])
    db.add_all(
        [
            UssdPick(session_id="old", mechanic_id="M01", created_at=NOW - timedelta(hours=25)),
            UssdPick(session_id="new", mechanic_id="M01", created_at=NOW - timedelta(hours=1)),
        ]
    )
    db.commit()

    purge(db, NOW)

    assert old.driver_phone is None
    assert [recent.driver_phone, pending.driver_phone, app_job.driver_phone] == [PHONE] * 3
    assert [p.session_id for p in db.query(UssdPick).all()] == ["new"]
    db.close()
