"""The FCM sender, with Google's token and send endpoints mocked."""

import io
import json
import urllib.error
import urllib.parse
from datetime import UTC, datetime

import pytest
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric import rsa
from sqlalchemy import create_engine, select
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.db import create_all
from app.modules.auth.models import User
from app.modules.devices import push
from app.modules.devices.models import Device

KEY = rsa.generate_private_key(public_exponent=65537, key_size=2048).private_bytes(
    serialization.Encoding.PEM, serialization.PrivateFormat.PKCS8, serialization.NoEncryption()
)
ACCOUNT = {
    "project_id": "demo-project",
    "client_email": "push@demo-project.iam.gserviceaccount.com",
    "private_key_id": "k1",
    "private_key": KEY.decode(),
    "token_uri": "https://oauth2.googleapis.com/token",
}
NOW = datetime(2026, 12, 16, tzinfo=UTC)


@pytest.fixture(autouse=True)
def configured(monkeypatch):
    monkeypatch.setenv("FIREBASE_SERVICE_ACCOUNT_JSON", json.dumps(ACCOUNT))
    get_settings.cache_clear()
    push._access = None
    yield
    push._access = None
    get_settings.cache_clear()


def test_sends_and_drops_unregistered_tokens(monkeypatch, tmp_path):
    engine = create_engine(f"sqlite:///{tmp_path / 't.db'}")
    create_all(engine)
    with Session(engine) as s:
        s.add(User(id=1, email="a@example.com", password_hash="x", full_name="A"))
        s.add_all(
            Device(user_id=1, token=t, platform="android", app="driver", updated_at=NOW)
            for t in ("good", "gone", "flaky")
        )
        s.commit()
    calls = []

    def fake_urlopen(req, timeout):
        calls.append(req)
        if req.full_url == ACCOUNT["token_uri"]:
            return io.BytesIO(b'{"access_token": "ya29.x", "expires_in": 3599}')
        token = json.loads(req.data)["message"]["token"]
        if token == "gone":
            body = io.BytesIO(b'{"error": {"details": [{"errorCode": "UNREGISTERED"}]}}')
            raise urllib.error.HTTPError(req.full_url, 404, "Not Found", {}, body)
        if token == "flaky":
            raise urllib.error.HTTPError(req.full_url, 503, "Unavailable", {}, io.BytesIO())
        return io.BytesIO(b'{"name": "projects/demo-project/messages/1"}')

    monkeypatch.setattr("urllib.request.urlopen", fake_urlopen)
    data = {"type": "new_request", "request_id": "7"}
    push._send(engine, ["good", "gone", "flaky"], "New request", "Brakes near Osu", data)

    grant = urllib.parse.parse_qs(calls[0].data.decode())
    assert grant["grant_type"] == ["urn:ietf:params:oauth:grant-type:jwt-bearer"]
    sends = calls[1:]
    assert sends[0].full_url == (
        "https://fcm.googleapis.com/v1/projects/demo-project/messages:send"
    )
    assert sends[0].get_header("Authorization") == "Bearer ya29.x"
    message = json.loads(sends[0].data)["message"]
    assert message["notification"] == {"title": "New request", "body": "Brakes near Osu"}
    assert message["data"] == data
    with Session(engine) as s:
        assert sorted(s.scalars(select(Device.token))) == ["flaky", "good"]  # "gone" removed

    calls.clear()
    push._send(engine, ["good"], "t", "b", {})
    assert [c.full_url for c in calls] == [sends[0].full_url]  # access token reused
    engine.dispose()


def test_never_raises(monkeypatch):
    def down(req, timeout):
        raise urllib.error.URLError("offline")

    monkeypatch.setattr("urllib.request.urlopen", down)
    push._send(None, ["t"], "t", "b", {})  # no exception, nothing to delete
