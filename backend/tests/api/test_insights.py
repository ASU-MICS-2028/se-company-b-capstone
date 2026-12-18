"""Users and Usage pages for the admin console (#226): masked and count-only."""

from datetime import timedelta

import pytest

from app.modules.auth.models import User
from app.modules.insights.router import k, mask_email, mask_phone
from tests.api.test_job_requests import NOW, V, db, user  # noqa: F401  (db is a fixture)
from tests.api.test_vehicles import COROLLA_2014


@pytest.fixture
def owner(client, db):  # noqa: F811
    return user(client, db, "owner@nkenten.example", role="admin")


def drivers(client, db, n, weeks_ago=0):  # noqa: F811
    ids = []
    for i in range(n):
        res = client.post(
            f"{V}/auth/register",
            json={
                "full_name": f"Driver {weeks_ago}-{i}",
                "email": f"driver{weeks_ago}-{i}@example.com",
                "password": "Demo-pass-2026",
            },
        )
        assert res.status_code == 201, res.text
        ids.append(res.json()["user"]["id"])
    for uid in ids:
        db.get(User, uid).created_at = NOW - timedelta(weeks=weeks_ago)
    db.commit()


def test_masks():
    assert mask_email("ama.mensah@gmail.com") == "a***@gmail.com"
    assert mask_phone("+233241234567") == "+233 24 *** 4567"
    assert mask_phone("+15550100123") == "+155 *** 0123"
    assert mask_email(None) is None and mask_phone(None) is None
    assert [k(0), k(1), k(4), k(5)] == [0, None, None, 5]


def test_users_page_shows_masked_contact_details_and_counts(client, db, owner):  # noqa: F811
    res = client.post(
        f"{V}/auth/register",
        json={
            "full_name": "Ama Mensah",
            "email": "ama@example.com",
            "phone": "024 123 4567",
            "password": "Demo-pass-2026",
        },
    )
    ama = {"Authorization": f"Bearer {res.json()['access_token']}"}
    car = COROLLA_2014
    assert client.post(f"{V}/vehicles", json=car, headers=ama).status_code == 201

    body = client.get(f"{V}/admin/users", params={"role": "driver"}, headers=owner).json()
    row = body["items"][0]
    assert row["full_name"] == "Ama Mensah"
    assert row["email"] == "a***@example.com" and row["phone"] == "+233 24 *** 4567"
    assert row["last_sign_in_at"] == "2026-12-15T10:00:00Z"  # sign-up signs them in
    assert row["vehicles"] == 1 and row["services_logged"] == 0
    assert "ama@example.com" not in str(body) and "+233241234567" not in str(body)


def test_users_search_needs_an_exact_email_or_phone(client, db, owner):  # noqa: F811
    user(client, db, "ama@example.com", role="driver")
    find = lambda q: client.get(f"{V}/admin/users", params={"q": q}, headers=owner).json()  # noqa: E731
    assert find("ama@example.com")["total"] == 1
    assert find("AMA@example.com")["total"] == 1
    assert find("ama")["total"] == 0  # no partial matches
    assert find("example.com")["total"] == 0


def test_usage_hides_small_driver_counts(client, db, owner):  # noqa: F811
    drivers(client, db, 3)
    body = client.get(f"{V}/admin/usage", headers=owner).json()
    assert body["min_count"] == 5
    assert body["drivers"] is None and body["new_drivers_7d"] is None  # 3 is "fewer than 5"
    assert body["weekly"][-1]["sign_ups"] is None


def test_usage_counts_and_trends(client, db, owner):  # noqa: F811
    drivers(client, db, 5)
    drivers(client, db, 6, weeks_ago=2)
    body = client.get(f"{V}/admin/usage", headers=owner).json()
    assert body["drivers"] == 11 and body["new_drivers_7d"] == 5
    assert len(body["weekly"]) == 8
    assert [w["sign_ups"] for w in body["weekly"]][-3:] == [6, 0, 5]
    assert body["weekly"][-1]["week_start"] == "2026-12-14"  # Monday
    # Listings are businesses: shown in full, even when small.
    assert body["listings"] == 10
    statuses = {c["label"]: c["count"] for c in body["listings_by_status"]}
    assert set(statuses) == {"assessed", "pending", "self_reported", "suspended"}
    assert sum(statuses.values()) == 10
    jobs = {c["label"]: c["count"] for c in body["job_requests_by_status"]}
    assert jobs["pending"] >= 1


def test_usage_period_can_be_chosen(client, db, owner):  # noqa: F811
    drivers(client, db, 5)
    drivers(client, db, 6, weeks_ago=10)
    four = client.get(f"{V}/admin/usage", params={"weeks": 4}, headers=owner).json()
    assert len(four["weekly"]) == 4 and four["period_start"] == "2026-11-23"
    assert four["period_sign_ups"] == 5  # the 6 from 10 weeks ago are outside
    twelve = client.get(f"{V}/admin/usage", params={"weeks": 12}, headers=owner).json()
    assert twelve["period_sign_ups"] == 11
    since = client.get(f"{V}/admin/usage", params={"since": "2026-12-01"}, headers=owner).json()
    assert since["period_start"] == "2026-11-30" and len(since["weekly"]) == 3
    future = client.get(f"{V}/admin/usage", params={"since": "2027-01-01"}, headers=owner)
    assert future.status_code == 400 and future.json()["error"]["code"] == "future_date"
    assert client.get(f"{V}/admin/usage", params={"weeks": 60}, headers=owner).status_code == 422
