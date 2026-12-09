from contextlib import contextmanager
from datetime import UTC, date, datetime, timedelta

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


def test_corolla_base_rules_do_not_require_a_known_driving_condition(client, garage):
    add, headers, today = garage
    car = add(driving_condition="unknown")
    keys = ["tyre_rotation", "brake_inspection"]
    cards = reminder_cards(client, car, headers)
    for key in keys:
        assert cards[key]["state"] == "unknown"
        assert cards[key]["missing_fields"] == ["last_service"]
        assert cards[key]["interval_months"] == 6

    log_reminder_service(client, car, headers, keys, today, odometer_km=40000)
    cards = reminder_cards(client, car, headers)
    for key in keys:
        assert cards[key]["state"] == "ok"
        assert cards[key]["due_odometer_km"] == 48046.72
        assert cards[key]["missing_fields"] == []
    for key in (OIL, "cabin_air_filter"):
        assert cards[key]["state"] == "unknown"
        assert cards[key]["missing_fields"] == ["driving_condition"]
        assert cards[key]["interval_months"] is None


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
        ({"model": "Corolla", "model_year": 2014}, "limited", "unknown"),
        ({"model": "Camry", "model_year": 2023}, "supported", "supported"),
        ({"model": "Camry", "model_year": 2024}, "supported", "supported"),
        ({"model": "Camry", "powertrain": "hybrid"}, "supported", "supported"),
        (
            {"model": "CR-V", "make": "Honda", "source_market": "CA", "body_style": "suv"},
            "supported",
            "supported",
        ),
    ],
    ids=[
        "confirmed",
        "handbook not confirmed",
        "manual",
        "legacy Corolla",
        "2023 Camry",
        "2024 Camry",
        "2025 hybrid Camry",
        "2025 CR-V",
    ],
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
    card = reminder_cards(client, honda, headers)["brake_fluid"]
    assert (card["rule_id"], card["trigger"], card["state"]) == ("R11", "dashboard", "overdue")
    assert "Honda" in card["sources"][0]["title"]
    response = client.post(f"{toyota}/minder-prompts/{prompt['id']}/clear", headers=headers)
    assert response.status_code == 404
    response = client.post(f"{url}/{prompt['id']}/clear", headers=headers)
    assert response.status_code == 200, response.text
    assert response.json()["cleared_at"] is not None
    assert client.get(url, headers=headers).json() == [response.json()]
    card = reminder_cards(client, honda, headers)["brake_fluid"]
    assert (card["trigger"], card["state"]) == ("time", "overdue")
    assert card["last_service"]["service_date"] == str(last_replacement)
    assert card["due_date"] == str(today.replace(day=1))


def reminder_cards(client, car, headers):
    response = client.get(f"{car}/reminders", headers=headers)
    assert response.status_code == 200, response.text
    cards = response.json()["reminders"]
    by_service = {card["service_key"]: card for card in cards}
    assert len(by_service) == len(cards)
    return by_service


def log_reminder_service(client, car, headers, keys, on, **fields):
    response = client.post(
        f"{car}/service-logs",
        headers=headers,
        json={"service_keys": keys, "service_date": str(on), **fields},
    )
    assert response.status_code == 201, response.text


def test_camry_cards_follow_individual_services_and_latest_oil_spec(client, garage):
    add, headers, today = garage
    car = add(model="Camry", powertrain="hybrid", last_oil_meets_spec=None)
    cards = reminder_cards(client, car, headers)
    assert {card["rule_id"] for card in cards.values()} == {"R07", "R08"}
    assert cards[OIL]["missing_fields"] == ["last_oil_meets_spec"]
    assert cards["cabin_air_filter"]["missing_fields"] == ["last_service"]

    oil_date = today - timedelta(days=180)
    log_reminder_service(
        client, car, headers, [OIL], oil_date, odometer_km=30000, oil_meets_spec=True
    )
    cards = reminder_cards(client, car, headers)
    oil = cards[OIL]
    assert oil["state"] == "ok"
    assert oil["last_service"]["service_date"] == str(oil_date)
    assert oil["interval_km"] == 16093.44 and oil["interval_months"] == 12
    assert oil["due_odometer_km"] == 46093.44 and oil["search_service"] == "oil_service"
    assert oil["sources"][0]["source_id"] == "S3"
    assert cards["cabin_air_filter"]["last_service"] is None

    log_reminder_service(client, car, headers, ["cabin_air_filter"], today, odometer_km=40000)
    log_reminder_service(client, car, headers, [OIL], today, oil_meets_spec=False)
    cards = reminder_cards(client, car, headers)
    assert cards[OIL]["state"] == "unknown" and cards[OIL]["interval_months"] is None
    cabin = cards["cabin_air_filter"]
    assert cabin["state"] == "ok" and cabin["due_odometer_km"] == 56093.44
    assert cabin["last_service"]["service_date"] == str(today)
    assert cabin["search_service"] is None


def test_crv_oil_fallback_uses_linked_reset_and_dashboard_takes_precedence(client, garage):
    add, headers, _ = garage
    now = datetime(2026, 12, 9, 12, tzinfo=UTC)
    app.dependency_overrides[clock.now] = lambda: now
    car = add(make="Honda", model="CR-V", source_market="CA", body_style="suv")
    oil = reminder_cards(client, car, headers)["engine_oil"]
    assert oil["rule_id"] == "R09" and oil["missing_fields"] == ["last_service"]
    log_reminder_service(client, car, headers, [OIL], date(2025, 12, 12))
    oil = reminder_cards(client, car, headers)["engine_oil"]
    assert oil["missing_fields"] == ["minder_reset_on"] and oil["due_date"] is None

    log_reminder_service(
        client, car, headers, [OIL], date(2025, 12, 12), minder_reset_on="2025-12-09"
    )
    first_approaching = datetime(2026, 9, 27, 12, tzinfo=UTC)
    for when, state in (
        (first_approaching - timedelta(days=1), "ok"),
        (first_approaching, "approaching"),
        (now - timedelta(days=1), "approaching"),
        (now, "overdue"),
    ):
        app.dependency_overrides[clock.now] = lambda when=when: when
        oil = reminder_cards(client, car, headers)["engine_oil"]
        assert oil["state"] == state and oil["due_date"] == "2026-12-09"
        assert oil["interval_km"] is None and oil["missing_fields"] == []
        assert oil["last_service"]["service_date"] == "2025-12-12"
        assert "Check the Maintenance Minder" in oil["explanation"]

    app.dependency_overrides[clock.now] = lambda: now
    log_reminder_service(
        client, car, headers, ["engine_oil"], now.date(), minder_reset_on=str(now.date())
    )
    assert reminder_cards(client, car, headers)["engine_oil"]["state"] == "ok"
    prompt = client.post(f"{car}/minder-prompts", headers=headers, json={"code": "A"})
    assert prompt.status_code == 201, prompt.text
    oil = reminder_cards(client, car, headers)["engine_oil"]
    assert (oil["state"], oil["trigger"], oil["due_date"]) == ("overdue", "dashboard", "2026-12-09")
    cleared = client.post(f"{car}/minder-prompts/{prompt.json()['id']}/clear", headers=headers)
    assert cleared.status_code == 200, cleared.text
    assert reminder_cards(client, car, headers)["engine_oil"]["due_date"] == "2027-12-09"


def test_crv_filter_fallback_uses_separate_distance_baselines(client, garage, monkeypatch):
    add, headers, today = garage
    car = add(make="Honda", model="CR-V", source_market="CA", body_style="suv")
    keys = ["engine_air_filter", "cabin_air_filter"]
    cards = reminder_cards(client, car, headers)
    assert all(
        cards[key]["missing_fields"] == ["regular_dusty_gravel_or_visible_soot"] for key in keys
    )

    def set_exposure(value):
        response = client.patch(
            car, headers=headers, json={"regular_dusty_gravel_or_visible_soot": value}
        )
        assert response.status_code == 200, response.text

    set_exposure(False)
    assert not set(keys).intersection(reminder_cards(client, car, headers))
    prompt = client.post(f"{car}/minder-prompts", headers=headers, json={"code": "2"})
    assert prompt.status_code == 201, prompt.text
    cards = reminder_cards(client, car, headers)
    assert all(
        (cards[key]["state"], cards[key]["trigger"]) == ("overdue", "dashboard") for key in keys
    )
    cleared = client.post(f"{car}/minder-prompts/{prompt.json()['id']}/clear", headers=headers)
    assert cleared.status_code == 200, cleared.text

    set_exposure(True)
    log_reminder_service(client, car, headers, keys, today - timedelta(days=10), odometer_km=40000)
    for km, state in (
        (59199, "ok"),
        (59200, "approaching"),
        (63999, "approaching"),
        (64000, "overdue"),
    ):
        response = client.post(
            f"{car}/odometer-readings",
            headers=headers,
            json={"odometer_km": km, "confirm_jump": True},
        )
        assert response.status_code == 201, response.text
        cards = reminder_cards(client, car, headers)
        for key in keys:
            assert (cards[key]["rule_id"], cards[key]["state"]) == ("R10", state)
            assert cards[key]["due_odometer_km"] == 64000 and cards[key]["due_date"] is None
            assert cards[key]["missing_fields"] == [] and cards[key]["search_service"] is None

    log_reminder_service(client, car, headers, [keys[0]], today, odometer_km=64000)
    cards = reminder_cards(client, car, headers)
    assert (cards[keys[0]]["state"], cards[keys[0]]["due_odometer_km"]) == ("ok", 88000)
    assert (cards[keys[1]]["state"], cards[keys[1]]["due_odometer_km"]) == ("overdue", 64000)

    later = datetime.combine(today + timedelta(days=31), datetime.min.time(), tzinfo=UTC)
    app.dependency_overrides[clock.now] = lambda: later
    cards = reminder_cards(client, car, headers)
    assert all(cards[key]["state"] == "unknown" and cards[key]["odometer_stale"] for key in keys)

    monkeypatch.setattr(clock, "now", lambda: later)
    confirmed = client.post(
        f"{car}/odometer-readings",
        headers=headers,
        json={"odometer_km": 5000, "confirm_lower": True},
    )
    assert confirmed.status_code == 201, confirmed.text
    cards = reminder_cards(client, car, headers)
    assert all(cards[key]["due_odometer_km"] == 29000 for key in keys)
    assert all(cards[key]["state"] == "ok" for key in keys)
    assert cards[keys[0]]["last_service"]["odometer_km"] == 64000
    assert cards[keys[1]]["last_service"]["odometer_km"] == 40000
