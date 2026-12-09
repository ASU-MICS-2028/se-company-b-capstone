from contextlib import contextmanager
from datetime import UTC, datetime, timedelta

import pytest

from app.core import clock
from app.core.db import get_db
from app.main import app
from app.seed import load

V = "/api/v1"
OIL = "engine_oil_and_filter"
COROLLA_SERVICES = {
    "R03": ("tyre_rotation", 6, 8046.72, "tyre_service"),
    "R04": ("brake_inspection", 6, 8046.72, "brake_service"),
    "R05": ("cabin_air_filter", 36, 48280.32, None),
}


def auth(client, email):
    response = client.post(
        f"{V}/auth/register",
        json={
            "full_name": "Ama",
            "email": email,
            "password": "Demo-pass-2026",
        },
    )
    assert response.status_code == 201, response.text
    return {"Authorization": f"Bearer {response.json()['access_token']}"}


@pytest.fixture
def garage(client):
    with contextmanager(app.dependency_overrides[get_db])() as db:
        load(engine=db.get_bind())
    now = datetime.now(UTC) + timedelta(seconds=30)
    app.dependency_overrides[clock.now] = lambda: now
    headers = auth(client, "ama@example.com")

    def add(**config):
        response = client.post(
            f"{V}/vehicles",
            headers=headers,
            json={
                "make": "Toyota",
                "model": "Corolla",
                "model_year": 2025,
                "powertrain": "petrol",
                "body_style": "sedan",
                "source_market": "US",
                "driving_condition": "normal",
                "last_oil_meets_spec": True,
                "handbook_confirmed": True,
                "odometer_km": 40000,
                **config,
            },
        )
        assert response.status_code == 201, response.text
        return f"{V}/vehicles/{response.json()['id']}"

    return add, headers, now.date()


@pytest.mark.parametrize(
    ("method", "route", "body"),
    [
        ("GET", "reminders", None),
        ("POST", "reminders/R01/snooze", {"service_key": OIL, "until": "2027-01-01"}),
        ("POST", "reminders/R01/complete", {"service_key": OIL, "service_date": "2026-01-01"}),
        ("GET", "minder-prompts", None),
        ("POST", "minder-prompts", {"code": "7"}),
        ("POST", "minder-prompts/1/clear", None),
    ],
)
def test_reminder_routes_require_an_owned_vehicle(client, garage, method, route, body):
    add, _, _ = garage
    car = add()
    stranger = auth(client, "other@example.com")
    assert client.request(method, f"{car}/{route}", json=body).status_code == 401
    assert client.request(method, f"{car}/{route}", headers=stranger, json=body).status_code == 404


def test_manual_car_has_no_fabricated_schedule(client, garage):
    add, headers, _ = garage
    car = add(make="Unknown", model="Manual")
    result = client.get(f"{car}/reminders", headers=headers).json()
    assert result["schedule"] == "unknown"
    (card,) = result["reminders"]
    assert card["rule_id"] is None and card["state"] == "unknown"
    assert card["due_odometer_km"] is None and card["help_link"] == "manual"


@pytest.mark.parametrize(
    ("elapsed", "expected"), [(30, "ok"), (300, "approaching"), (400, "overdue")]
)
def test_engine_states_and_explanations_reach_the_api(client, garage, elapsed, expected):
    add, headers, today = garage
    car = add()
    service_date = str(today - timedelta(days=elapsed))
    logged = client.post(
        f"{car}/service-logs",
        headers=headers,
        json={
            "service_keys": [OIL],
            "service_date": service_date,
            "odometer_km": 40000,
        },
    )
    assert logged.status_code == 201, logged.text
    result = client.get(f"{car}/reminders", headers=headers).json()
    card = result["reminders"][0]
    assert card["rule_id"] == "R01"
    assert result["schedule"] == "supported"
    assert card["state"] == expected
    assert card["interval_km"] == 16093.44
    assert card["due_odometer_km"] == 56093.44
    assert card["last_service"]["service_date"] == service_date
    assert "Toyota" in card["sources"][0]["title"]
    if expected == "overdue":
        result = client.post(
            f"{car}/reminders/R01/snooze",
            headers=headers,
            json={
                "service_key": OIL,
                "until": str(today + timedelta(days=1)),
            },
        )
        assert result.json()["error"]["code"] == "cannot_snooze_overdue"


def test_corolla_demo_schedule_and_independent_service_history(client, garage):
    add, headers, today = garage
    car = add(odometer_km=48000)
    logged = client.post(
        f"{car}/service-logs",
        headers=headers,
        json={
            "service_keys": [OIL],
            "service_date": str(today - timedelta(days=180)),
            "odometer_km": 40000,
        },
    )
    assert logged.status_code == 201, logged.text
    result = client.get(f"{car}/reminders", headers=headers).json()
    assert result["schedule"] == "supported"
    cards = {card["rule_id"]: card for card in result["reminders"]}
    assert set(cards) == {"R01", *COROLLA_SERVICES}
    assert cards["R01"]["state_label"] == "Up to date"
    for rule_id, (service_key, months, km, category) in COROLLA_SERVICES.items():
        card = cards[rule_id]
        assert card["service_key"] == service_key
        assert card["state_label"] == "Unknown"
        assert card["missing_fields"] == ["last_service"]
        assert card["explanation"] == "Log the last service."
        assert card["last_service"] is None
        assert card["interval_months"] == months
        assert card["interval_km"] == km
        assert card["search_service"] == category
        assert card["sources"][0]["source_id"] == "S1"
        assert "Toyota 2025 Corolla" in card["sources"][0]["title"]

    completed = client.post(
        f"{car}/reminders/R03/complete",
        headers=headers,
        json={"service_key": "tyre_rotation", "service_date": str(today), "odometer_km": 48000},
    )
    assert completed.status_code == 201, completed.text
    assert completed.json()["state_label"] == "Up to date"
    cards = {
        card["rule_id"]: card
        for card in client.get(f"{car}/reminders", headers=headers).json()["reminders"]
    }
    assert cards["R03"]["last_service"]["service_date"] == str(today)
    assert cards["R04"]["last_service"] is None
    assert cards["R05"]["last_service"] is None
    assert cards["R01"]["last_service"]["odometer_km"] == 40000


def test_corolla_dusty_use_keeps_base_rules_and_disables_normal_filter_interval(client, garage):
    add, headers, _ = garage
    car = add(driving_condition="primarily_dirt_or_dusty")
    result = client.get(f"{car}/reminders", headers=headers).json()
    cards = {card["rule_id"]: card for card in result["reminders"]}
    assert set(cards) == {"R02", *COROLLA_SERVICES}
    assert cards["R03"]["interval_months"] == cards["R04"]["interval_months"] == 6
    assert cards["R05"]["state_label"] == "Unknown"
    assert cards["R05"]["interval_months"] is None
    assert cards["R05"]["interval_km"] is None
    assert cards["R05"]["help_link"] == "manual"


def test_confirmed_decrease_restarts_distance_but_keeps_calendar_due_date(client, garage):
    """D-010: all four intervals use the confirmed decrease as the new distance baseline."""
    add, headers, today = garage
    car = add()
    service_date = str(today - timedelta(days=30))
    logged = client.post(
        f"{car}/service-logs",
        headers=headers,
        json={
            "service_keys": [OIL, *(entry[0] for entry in COROLLA_SERVICES.values())],
            "service_date": service_date,
            "odometer_km": 40000,
        },
    )
    assert logged.status_code == 201, logged.text
    before = {
        card["rule_id"]: card
        for card in client.get(f"{car}/reminders", headers=headers).json()["reminders"]
    }

    lower = {"odometer_km": 5000}
    response = client.post(f"{car}/odometer-readings", headers=headers, json=lower)
    assert response.json()["error"]["code"] == "odometer_lower_than_latest"
    response = client.post(
        f"{car}/odometer-readings", headers=headers, json={**lower, "confirm_lower": True}
    )
    assert response.status_code == 201, response.text

    after = client.get(f"{car}/reminders", headers=headers).json()["reminders"]
    assert len(after) == 4
    for card in after:
        previous = before[card["rule_id"]]
        assert previous["due_odometer_km"] == pytest.approx(40000 + card["interval_km"])
        assert card["current_odometer_km"] == 5000
        assert card["due_odometer_km"] == pytest.approx(5000 + card["interval_km"])
        assert card["due_date"] == previous["due_date"]
        assert card["last_service"]["service_date"] == service_date
        assert card["state"] == "ok"


@pytest.mark.parametrize(
    ("config", "support", "schedule"),
    [
        ({}, "supported", "supported"),
        ({"handbook_confirmed": False}, "limited", "unknown"),
        ({"make": "Nissan", "model": "Almera"}, "limited", "unknown"),
    ],
    ids=["confirmed", "handbook not confirmed", "manual"],
)
def test_registration_and_reminders_agree(client, garage, config, support, schedule):
    """#134 review: POST /vehicles reminder_support matches GET /reminders schedule."""
    add, headers, _ = garage
    car = add(**config)
    assert client.get(car, headers=headers).json()["reminder_support"] == support
    assert client.get(f"{car}/reminders", headers=headers).json()["schedule"] == schedule


def test_snooze_and_complete_persist_with_service_validation(client, garage):
    add, headers, today = garage
    car = add()
    url = f"{car}/reminders/R01"
    until = str(today + timedelta(days=30))
    for days, expected_status in [(31, 422), (30, 200)]:
        response = client.post(
            f"{url}/snooze",
            headers=headers,
            json={
                "service_key": OIL,
                "until": str(today + timedelta(days=days)),
            },
        )
        assert response.status_code == expected_status, response.text
    card = client.get(f"{car}/reminders", headers=headers).json()["reminders"][0]
    assert card["rule_id"] == "R01"
    assert card["snoozed_until"] == until

    body = {"service_key": OIL, "service_date": str(today), "odometer_km": 39999}
    response = client.post(f"{url}/complete", headers=headers, json=body)
    assert response.json()["error"]["code"] == "odometer_lower_than_latest"
    assert client.get(f"{car}/service-logs", headers=headers).json()["items"] == []
    response = client.post(f"{url}/complete", headers=headers, json={**body, "confirm_lower": True})
    assert response.status_code == 201, response.text
    assert response.json()["state"] == "ok"
    assert response.json()["snoozed_until"] is None
    assert client.get(f"{car}/service-logs", headers=headers).json()["total"] == 1


def test_dashboard_prompt_report_clear_and_history(client, garage):
    add, headers, today = garage
    honda = add(make="Honda", model="CR-V", source_market="CA", body_style="suv")
    toyota = add()
    last_replacement = today.replace(year=today.year - 3, day=1)
    logged = client.post(
        f"{honda}/service-logs",
        headers=headers,
        json={
            "service_keys": ["brake_fluid"],
            "service_date": str(last_replacement),
        },
    )
    assert logged.status_code == 201, logged.text
    url = f"{honda}/minder-prompts"
    body = {"code": "7"}
    response = client.post(f"{toyota}/minder-prompts", headers=headers, json=body)
    assert response.json()["error"]["code"] == "not_a_minder_vehicle"
    response = client.post(url, headers=headers, json=body)
    assert response.status_code == 201, response.text
    prompt = response.json()
    assert client.post(url, headers=headers, json=body).json()["id"] == prompt["id"]
    (card,) = client.get(f"{honda}/reminders", headers=headers).json()["reminders"]
    assert (card["rule_id"], card["trigger"], card["state"]) == ("R11", "dashboard", "overdue")
    assert "Honda" in card["sources"][0]["title"]
    response = client.post(f"{toyota}/minder-prompts/{prompt['id']}/clear", headers=headers)
    assert response.status_code == 404
    response = client.post(f"{url}/{prompt['id']}/clear", headers=headers)
    assert response.status_code == 200, response.text
    assert response.json()["cleared_at"] is not None
    assert client.get(url, headers=headers).json() == [response.json()]
    (card,) = client.get(f"{honda}/reminders", headers=headers).json()["reminders"]
    assert (card["trigger"], card["state"]) == ("time", "overdue")
    assert card["last_service"]["service_date"] == str(last_replacement)
    assert card["due_date"] == str(today.replace(day=1))
