"""Admin assistant usage: anonymous counts per message, no content or identity (NFR-06)."""

import json
from datetime import UTC, datetime, timedelta

import pytest
from sqlalchemy import select

from app.core import clock
from app.core.db import get_db
from app.main import app
from app.modules.assistant import router
from app.modules.assistant.models import AssistantEvent
from app.modules.auth.models import User
from tests.api import test_assistant as base
from tests.api.test_assistant import REPLY, URL, V, wav

# Shared fixtures from the assistant tests.
claude, headers, seeded = base.claude, base.headers, base.seeded

USAGE = f"{V}/admin/assistant/usage"
NOW = datetime(2026, 11, 23, 8, 0, tzinfo=UTC)  # the seed's reference time (`seeded`)


@pytest.fixture
def admin(client, seeded):
    res = client.post(
        f"{V}/auth/register",
        json={"full_name": "Efua", "email": "efua@example.com", "password": "Demo-pass-2026"},
    )
    db = next(app.dependency_overrides[get_db]())
    db.get(User, res.json()["user"]["id"]).role = "admin"
    db.commit()
    db.close()
    return {"Authorization": f"Bearer {res.json()['access_token']}"}


def at(when):
    app.dependency_overrides[clock.now] = lambda: when


def test_counts_by_kind_without_content(client, headers, admin, claude):
    # 1: text about brakes, the model searches Osu
    claude.text = json.dumps({**REPLY, "topic": "brakes", "urgency": "stop"})
    claude.tool_calls = [
        {"service": "brake_service", "neighbourhood": "Osu", "use_device_location": False}
    ]
    assert client.post(URL, headers=headers, data={"text": "Brakes in Osu"}).status_code == 200
    # 2: a recording and a photo, the day before
    at(NOW - timedelta(days=1))
    claude.text = json.dumps({**REPLY, "topic": "engine", "needs_location": True})
    files = {"audio": ("a.wav", wav()), "image": ("p.png", b"\x89PNG\r\n\x1a\n" + b"0" * 10)}
    assert client.post(URL, headers=headers, files=files).status_code == 200
    # 3: Claude fails
    at(NOW)
    claude.text = ""
    assert client.post(URL, headers=headers, data={"text": "Squeal"}).status_code == 503

    res = client.get(USAGE, headers=admin)
    assert res.status_code == 200, res.text
    body = res.json()
    assert body["days"] == 7 and body["since"] == "2026-11-17"
    totals = body["totals"]
    assert totals["messages"] == 2 and totals["errors"] == 1 and totals["limited"] == 0
    assert totals["searched_mechanics"] == 1 and totals["needs_location"] == 1
    assert isinstance(totals["avg_latency_ms"], int)
    assert body["by_input"] == {"text": 1, "photo": 1, "sound": 1}
    assert body["by_topic"]["brakes"] == 1 and body["by_topic"]["engine"] == 1
    assert body["by_urgency"] == {"none": 0, "soon": 1, "stop": 1}
    assert len(body["by_day"]) == 7
    assert body["by_day"][-1] == {"date": "2026-11-23", "messages": 1, "errors": 1, "limited": 0}
    assert body["by_day"][-2]["messages"] == 1

    # The rows hold no user, text or location.
    db = next(app.dependency_overrides[get_db]())
    columns = set(AssistantEvent.__table__.columns.keys())
    assert not columns & {"user_id", "text", "lat", "lng", "created_at"}
    stored = json.dumps([str(r.__dict__) for r in db.scalars(select(AssistantEvent))])
    assert "Brakes in Osu" not in stored and "Osu" not in stored
    db.close()

    assert client.get(USAGE, headers=admin, params={"days": 30}).json()["since"] == "2026-10-25"


def test_capped_messages_are_counted(client, headers, admin, claude, monkeypatch):
    monkeypatch.setattr(router, "DAILY_LIMIT", 1)
    assert client.post(URL, headers=headers, data={"text": "Hi"}).status_code == 200
    assert client.post(URL, headers=headers, data={"text": "Hi"}).status_code == 429
    totals = client.get(USAGE, headers=admin).json()["totals"]
    assert totals["messages"] == 1 and totals["limited"] == 1


@pytest.mark.parametrize("role", [None, "driver"])
def test_admin_only(client, headers, role):
    res = client.get(USAGE, headers=headers if role else {})
    assert res.status_code == (403 if role else 401)


def test_at_most_30_days(client, admin):
    assert client.get(USAGE, headers=admin, params={"days": 31}).status_code == 422
