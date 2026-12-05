from contextlib import contextmanager
from datetime import UTC, datetime, timedelta

import pytest

from app.core.db import get_db
from app.main import app
from app.modules.service_logs import service

V = "/api/v1"


def register(client, email):
    response = client.post(
        f"{V}/auth/register",
        json={"full_name": "Ama", "email": email, "password": "Demo-pass-2026"},
    )
    assert response.status_code == 201, response.text
    return {"Authorization": f"Bearer {response.json()['access_token']}"}


@pytest.fixture
def vehicle(client):
    headers = register(client, "ama@example.com")
    response = client.post(
        f"{V}/vehicles",
        headers=headers,
        json={
            "make": "Toyota",
            "model": "Corolla",
            "model_year": 2014,
            "powertrain": "petrol",
            "odometer_km": 142000,
        },
    )
    assert response.status_code == 201, response.text
    return f"{V}/vehicles/{response.json()['id']}", headers


def service_body(day_offset=0, **fields):
    service_date = datetime.now(UTC).date() + timedelta(days=day_offset)
    return {"service_keys": ["engine_oil_and_filter"], "service_date": str(service_date), **fields}


def test_service_history_is_ordered_and_paginated(client, vehicle):
    car, headers = vehicle
    url = f"{car}/service-logs"
    assert client.get(url, headers=headers).json()["items"] == []

    ids = []
    for day in (0, -1, 0):
        response = client.post(url, headers=headers, json=service_body(day))
        assert response.status_code == 201, response.text
        ids.append(response.json()[0]["id"])

    first = client.get(url, headers=headers, params={"page_size": 2}).json()
    second = client.get(url, headers=headers, params={"page_size": 2, "page": 2}).json()
    empty = client.get(url, headers=headers, params={"page_size": 2, "page": 3}).json()
    assert [item["id"] for item in first["items"]] == [ids[2], ids[0]]
    assert [item["id"] for item in second["items"]] == [ids[1]]
    assert empty["items"] == []
    assert first["total"] == second["total"] == empty["total"] == 3
    assert client.get(f"{car}/odometer-readings", headers=headers).json()["total"] == 1


def test_combined_service_saves_two_logs_and_one_reading(client, vehicle):
    car, headers = vehicle
    body = service_body(
        service_keys=["engine_air_filter", "cabin_air_filter"],
        odometer_km=143000,
        notes="Replaced both filters",
    )
    response = client.post(f"{car}/service-logs", headers=headers, json=body)
    assert response.status_code == 201, response.text
    logs = response.json()
    assert [log["service_key"] for log in logs] == body["service_keys"]
    for log in logs:
        assert log["confirmed"] is True
        assert log["service_date"] == body["service_date"]
        assert log["odometer_km"] == body["odometer_km"]
        assert log["notes"] == body["notes"]
    assert client.get(f"{car}/service-logs", headers=headers).json()["items"] == logs[::-1]
    readings = client.get(f"{car}/odometer-readings", headers=headers).json()
    assert [reading["odometer_km"] for reading in readings["items"]] == [143000, 142000]


@pytest.mark.parametrize("field", ["service_date", "minder_reset_on"])
def test_future_dates_save_neither_service_nor_reading(client, vehicle, field):
    car, headers = vehicle
    tomorrow = service_body(1)["service_date"]
    body = service_body(odometer_km=143000, **{field: tomorrow})
    response = client.post(f"{car}/service-logs", headers=headers, json=body)
    assert response.status_code == 400, response.text
    assert response.json()["error"]["code"] == "future_date"
    assert client.get(f"{car}/service-logs", headers=headers).json()["items"] == []
    assert client.get(f"{car}/odometer-readings", headers=headers).json()["total"] == 1


def test_lower_service_mileage_saves_only_after_confirmation(client, vehicle):
    car, headers = vehicle
    url = f"{car}/service-logs"
    corrected = service_body(odometer_km=143000)
    assert client.post(url, headers=headers, json=corrected).status_code == 201
    body = service_body(odometer_km=142500)
    response = client.post(url, headers=headers, json=body)
    assert response.status_code == 409, response.text
    assert response.json()["error"]["code"] == "odometer_lower_than_latest"
    assert response.json()["error"]["details"] == {"latest_odometer_km": 143000}
    assert client.get(url, headers=headers).json()["total"] == 1
    assert client.get(f"{car}/odometer-readings", headers=headers).json()["total"] == 2
    confirmed = client.post(url, headers=headers, json={**body, "confirm_lower": True})
    assert confirmed.status_code == 201, confirmed.text
    assert client.get(car, headers=headers).json()["latest_odometer_km"] == 142500

    with contextmanager(app.dependency_overrides[get_db])() as db:
        vehicle_id = int(car.rsplit("/", 1)[-1])
        assert [row.odometer_km for row in service.confirmed_decreases(db, vehicle_id)] == [142500]


def test_backdated_service_does_not_replace_current_mileage(client, vehicle):
    car, headers = vehicle
    url = f"{car}/service-logs"
    body = service_body(-180, odometer_km=135000)
    response = client.post(url, headers=headers, json=body)
    assert response.status_code == 201, response.text
    assert response.json()[0]["service_date"] == body["service_date"]

    # Higher than the later 135,000 km reading: asks to confirm first (#144).
    older_body = service_body(-181, odometer_km=145000)
    older = client.post(url, headers=headers, json=older_body)
    assert older.status_code == 409, older.text
    assert older.json()["error"]["code"] == "odometer_higher_than_later"
    older = client.post(url, headers=headers, json={**older_body, "confirm_jump": True})
    assert older.status_code == 201, older.text
    rows = client.get(f"{car}/odometer-readings", headers=headers).json()["items"]
    assert [row["odometer_km"] for row in rows] == [142000, 135000, 145000]
    assert datetime.fromisoformat(rows[1]["read_at"]) == datetime.fromisoformat(
        body["service_date"]
    ).replace(tzinfo=UTC)
    assert client.get(car, headers=headers).json()["latest_odometer_km"] == 142000


@pytest.mark.parametrize("resource", ["service-logs", "odometer-readings"])
def test_backdated_reading_higher_than_a_later_one_needs_confirmation(client, vehicle, resource):
    """#144: registered at 142,000 km today; 150,000 km 90 days ago is almost certainly a typo."""
    car, headers = vehicle
    url = f"{car}/{resource}"

    def body(km, days_ago=90):
        if resource == "service-logs":
            return service_body(-days_ago, odometer_km=km)
        return {
            "odometer_km": km,
            "read_at": f"{service_body(-days_ago)['service_date']}T09:00:00Z",
        }

    # Equal to the later reading is fine. 100 days back keeps the next step under the
    # 1,000 km/day jump limit (+8,000 km over 10 days), so only the new check fires.
    equal = client.post(url, headers=headers, json=body(142000, days_ago=100))
    assert equal.status_code == 201, equal.text

    response = client.post(url, headers=headers, json=body(150000))
    assert response.status_code == 409, response.text
    assert response.json()["error"]["code"] == "odometer_higher_than_later"
    assert response.json()["error"]["details"] == {"later_odometer_km": 142000}
    assert client.get(f"{car}/odometer-readings", headers=headers).json()["total"] == 2

    confirmed = client.post(url, headers=headers, json={**body(150000), "confirm_jump": True})
    assert confirmed.status_code == 201, confirmed.text
    # A confirmed backdated reading never replaces the current one.
    assert client.get(car, headers=headers).json()["latest_odometer_km"] == 142000


def test_backdated_service_uses_previous_reading_on_same_date(client, vehicle):
    car, headers = vehicle
    body = service_body(-180, odometer_km=135000)
    prior = client.post(
        f"{car}/odometer-readings",
        headers=headers,
        json={"odometer_km": 136000, "read_at": f"{body['service_date']}T14:00:00Z"},
    )
    assert prior.status_code == 201, prior.text
    response = client.post(f"{car}/service-logs", headers=headers, json=body)
    assert response.status_code == 409, response.text
    assert response.json()["error"]["details"] == {"latest_odometer_km": 136000}


@pytest.mark.parametrize("resource", ["service-logs", "odometer-readings"])
def test_same_day_jump_threshold_and_confirmation(client, vehicle, resource):
    car, headers = vehicle
    url = f"{car}/{resource}"
    body = (
        service_body(odometer_km=143000) if resource == "service-logs" else {"odometer_km": 143000}
    )
    boundary = client.post(url, headers=headers, json=body)
    assert boundary.status_code == 201, boundary.text
    body["odometer_km"] = 144001
    response = client.post(url, headers=headers, json=body)
    assert response.status_code == 409, response.text
    assert response.json()["error"]["code"] == "odometer_jump_unusual"
    history = client.get(f"{car}/odometer-readings", headers=headers).json()
    assert history["total"] == 2
    if resource == "service-logs":
        assert client.get(url, headers=headers).json()["total"] == 1
    confirmed = client.post(url, headers=headers, json={**body, "confirm_jump": True})
    assert confirmed.status_code == 201, confirmed.text
    assert client.get(car, headers=headers).json()["latest_odometer_km"] == 144001


def test_jump_uses_elapsed_calendar_days_and_historical_baseline(client, vehicle):
    car, headers = vehicle
    url = f"{car}/service-logs"
    for offset, mileage in ((-5, 40000), (-3, 42000)):
        response = client.post(url, headers=headers, json=service_body(offset, odometer_km=mileage))
        assert response.status_code == 201, response.text
    response = client.post(url, headers=headers, json=service_body(-1, odometer_km=44001))
    assert response.status_code == 409, response.text
    assert response.json()["error"]["code"] == "odometer_jump_unusual"
    assert response.json()["error"]["details"] == {"latest_odometer_km": 42000}


@pytest.mark.parametrize("resource", ["service-logs", "odometer-readings"])
def test_owner_only_for_reads_and_writes(client, vehicle, resource):
    car, _ = vehicle
    outsider = register(client, "outside@example.com")
    url = f"{car}/{resource}"
    body = {"odometer_km": 143000} if resource == "odometer-readings" else service_body()
    assert client.get(url).status_code == 401
    assert client.post(url, json=body).status_code == 401
    assert client.get(url, headers=outsider).status_code == 404
    assert client.post(url, headers=outsider, json=body).status_code == 404


def test_manual_reading_shares_mileage_validation_with_service_logs(client, vehicle):
    car, headers = vehicle
    url = f"{car}/odometer-readings"
    future = (datetime.now(UTC) + timedelta(days=1)).isoformat()
    response = client.post(url, headers=headers, json={"odometer_km": 144000, "read_at": future})
    assert response.status_code == 400, response.text
    assert response.json()["error"]["code"] == "future_reading"
    assert client.get(url, headers=headers).json()["total"] == 1

    reading = client.post(url, headers=headers, json={"odometer_km": 143000})
    assert reading.status_code == 201, reading.text
    assert reading.json()["source"] == "manual"
    assert client.get(url, headers=headers).json()["items"][0] == reading.json()

    body = {"odometer_km": 142500}
    assert client.post(url, headers=headers, json=body).status_code == 409
    assert (
        client.post(
            f"{car}/service-logs", headers=headers, json=service_body(odometer_km=142500)
        ).status_code
        == 409
    )
    assert client.get(url, headers=headers).json()["total"] == 2
    confirmed = client.post(url, headers=headers, json={**body, "confirm_lower": True})
    assert confirmed.status_code == 201, confirmed.text
    assert client.get(car, headers=headers).json()["latest_odometer_km"] == 142500


@pytest.mark.parametrize("mileage", [142000.5, 1000001])
def test_odometer_inputs_require_whole_km_in_range(client, vehicle, mileage):
    car, headers = vehicle
    for resource, body in (
        ("service-logs", service_body(odometer_km=mileage)),
        ("odometer-readings", {"odometer_km": mileage}),
    ):
        response = client.post(f"{car}/{resource}", headers=headers, json=body)
        assert response.status_code == 422, response.text
        assert response.json()["error"]["details"][0]["loc"] == ["body", "odometer_km"]
