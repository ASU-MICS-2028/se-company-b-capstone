"""The shared toolkit client (#204): off when unconfigured, and SMS never raises."""

import io
import json
import urllib.error

import pytest

from app.core import toolkit
from app.core.config import get_settings


@pytest.fixture(autouse=True)
def fresh_settings():
    """Settings changed here never reach later tests, even when an assertion fails."""
    get_settings.cache_clear()
    yield
    get_settings.cache_clear()


def configure(monkeypatch):
    monkeypatch.setenv("TOOLKIT_APP_ID", "app1")
    monkeypatch.setenv("TOOLKIT_APP_SECRET", "s3cret")
    get_settings.cache_clear()


def test_sms_is_skipped_when_not_configured(monkeypatch):
    monkeypatch.setattr("urllib.request.urlopen", lambda *a, **k: 1 / 0)  # must not be called
    assert toolkit.send_sms("0241234567", "hi") is False


def test_sms_request_shape_and_failure(monkeypatch):
    configure(monkeypatch)
    sent = []

    def fake_urlopen(req, timeout):
        sent.append(req)
        return io.BytesIO(b'{"sent": true}')

    monkeypatch.setattr("urllib.request.urlopen", fake_urlopen)
    assert toolkit.send_sms("0241234567", "hi") is True
    req = sent[0]
    assert req.full_url == "https://kit.asumics.online/api/apps/app1/sms"
    assert req.get_header("X-app-secret") == "s3cret"
    assert req.get_header("User-agent") == "AutoCare"
    assert json.loads(req.data) == {"to": "0241234567", "message": "hi"}

    def down(req, timeout):
        raise urllib.error.HTTPError(req.full_url, 502, "bad", {}, None)

    monkeypatch.setattr("urllib.request.urlopen", down)
    assert toolkit.send_sms("0241234567", "hi") is False
