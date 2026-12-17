"""Sign-up codes (SMS or email), password reset and login throttling."""

from datetime import UTC, datetime, timedelta

import pytest

from app.core import clock
from app.core.config import get_settings
from app.main import app
from app.modules.auth import verification

V = "/api/v1"
T0 = datetime(2026, 12, 15, 9, 0, tzinfo=UTC)
AMA = {"full_name": "Ama Mensah", "phone": "020 000 0001", "password": "Demo-pass-2026"}


@pytest.fixture
def at(client, monkeypatch):
    """Codes on, a movable clock, and every code that would have been sent."""
    monkeypatch.setattr(get_settings(), "require_verification", True)
    t = {"now": T0}
    app.dependency_overrides[clock.now] = lambda: t["now"]
    t["sent"] = []
    monkeypatch.setattr(
        verification,
        "deliver",
        lambda kind, to, purpose, code: t["sent"].append((kind, to, purpose, code)),
    )
    return t


def sign_up(client, **body):
    res = client.post(f"{V}/auth/register", json=AMA | body)
    assert res.status_code == 201, res.text
    return res.json(), {"Authorization": f"Bearer {res.json()['access_token']}"}


def verify(client, auth, code):
    return client.post(f"{V}/auth/verify", json={"code": code}, headers=auth)


def test_sign_up_sends_an_sms_code_and_waits_for_it(client, at):
    body, auth = sign_up(client)
    assert body["user"]["verified"] is False
    [(kind, to, purpose, code)] = at["sent"]
    assert (kind, to, purpose, len(code)) == ("sms", "+233200000001", "verify", 6)
    blocked = client.get(f"{V}/vehicles", headers=auth)
    assert (blocked.status_code, blocked.json()["error"]["code"]) == (403, "verification_required")
    assert client.get(f"{V}/auth/me", headers=auth).json()["verified"] is False

    wrong = verify(client, auth, "000000" if code != "000000" else "111111")
    assert (wrong.status_code, wrong.json()["error"]["details"]) == (400, {"tries_left": 4})
    ok = verify(client, auth, code)
    assert ok.status_code == 200 and ok.json()["verified"] is True
    assert client.get(f"{V}/vehicles", headers=auth).status_code == 200
    assert verify(client, auth, code).json()["error"]["code"] == "already_verified"


def test_resend_waits_60_seconds_and_replaces_the_old_code(client, at):
    _, auth = sign_up(client)
    first = at["sent"][-1][3]
    early = client.post(f"{V}/auth/verify/send", headers=auth)
    assert early.status_code == 429 and early.json()["error"]["details"]["retry_after"] == 61
    at["now"] += timedelta(seconds=61)
    res = client.post(f"{V}/auth/verify/send", headers=auth)
    assert res.status_code == 202
    assert res.json() == {"channel": "sms", "sent_to": "+233 •••• 0001", "resend_after": 60}
    assert verify(client, auth, first).status_code == 400  # replaced: counts as a wrong try
    assert verify(client, auth, at["sent"][-1][3]).status_code == 200


def test_at_most_5_codes_an_hour(client, at):
    _, auth = sign_up(client)
    for _ in range(4):
        at["now"] += timedelta(seconds=61)
        assert client.post(f"{V}/auth/verify/send", headers=auth).status_code == 202
    at["now"] += timedelta(seconds=61)
    assert client.post(f"{V}/auth/verify/send", headers=auth).status_code == 429


def test_five_wrong_tries_kill_the_code(client, at):
    _, auth = sign_up(client)
    code = at["sent"][-1][3]
    bad = "123456" if code != "123456" else "654321"
    for _ in range(4):
        assert verify(client, auth, bad).status_code == 400
    assert verify(client, auth, bad).status_code == 410
    assert verify(client, auth, code).status_code == 410  # even the right one now


def test_codes_expire_after_10_minutes(client, at):
    _, auth = sign_up(client)
    at["now"] += timedelta(minutes=10)
    assert verify(client, auth, at["sent"][-1][3]).json()["error"]["code"] == "code_expired"


def me(client, auth):
    return client.get(f"{V}/auth/me", headers=auth).json()


def test_verification_is_off_by_default(client):
    _, auth = sign_up(client)
    assert me(client, auth)["verified"] is True


def test_email_sign_up_without_a_provider_skips_the_code(client, at, monkeypatch):
    # US-01: email sign-up keeps working on a server with no SMTP provider.
    monkeypatch.setattr(get_settings(), "app_env", "staging")
    _, auth = sign_up(client, phone=None, email="ama@example.com")
    assert me(client, auth)["verified"] is True and at["sent"] == []
    monkeypatch.setattr(get_settings(), "smtp_host", "smtp.example.com")
    monkeypatch.setattr(get_settings(), "smtp_from", "AutoCare <no-reply@example.com>")
    _, auth = sign_up(client, phone=None, email="kofi@example.com")
    assert me(client, auth)["verified"] is False
    assert at["sent"][-1][:3] == ("email", "kofi@example.com", "verify")


def test_sms_sign_up_without_the_toolkit_skips_the_code(client, at, monkeypatch):
    monkeypatch.setattr(get_settings(), "app_env", "staging")
    _, auth = sign_up(client)
    assert me(client, auth)["verified"] is True and at["sent"] == []


def test_sms_codes_stop_at_the_daily_limit(client, at, monkeypatch):
    # Codes can't use up the toolkit's texts that job requests need (review of #212).
    monkeypatch.setattr(get_settings(), "code_sms_daily_limit", 2)
    _, first = sign_up(client)
    _, second = sign_up(client, phone="020 000 0002")
    assert me(client, first)["verified"] is False and me(client, second)["verified"] is False
    at["now"] += timedelta(minutes=2)
    again = client.post(f"{V}/auth/verify/send", headers=first)
    assert again.status_code == 429 and again.json()["error"]["code"] == "too_many_codes"
    _, third = sign_up(client, phone="020 000 0003")
    assert me(client, third)["verified"] is True and len(at["sent"]) == 2
    at["now"] += timedelta(days=1)
    assert client.post(f"{V}/auth/verify/send", headers=first).status_code == 202


def test_forgot_password_never_reveals_who_has_an_account(client, at):
    unknown = client.post(f"{V}/auth/password/forgot", json={"login": "024 999 9999"})
    assert unknown.status_code == 202 and unknown.content == b""
    assert at["sent"] == []


def test_reset_password_signs_out_other_devices(client, at):
    body, _ = sign_up(client)
    old_refresh = body["refresh_token"]
    old_access = {"Authorization": f"Bearer {body['access_token']}"}
    assert client.post(f"{V}/auth/password/forgot", json={"login": "0200000001"}).status_code == 202
    kind, _, purpose, code = at["sent"][-1]
    assert (kind, purpose) == ("sms", "reset")
    reset = client.post(
        f"{V}/auth/password/reset",
        json={"login": "+233200000001", "code": code, "password": "New-pass-2026"},
    )
    assert reset.status_code == 200, reset.text
    assert reset.json()["user"]["verified"] is True  # the code proved the phone
    refused = client.post(f"{V}/auth/refresh", json={"refresh_token": old_refresh})
    assert refused.status_code == 401
    # an access token from before the reset is refused too, not only the refresh token
    assert client.get(f"{V}/auth/me", headers=old_access).status_code == 401
    new_access = {"Authorization": f"Bearer {reset.json()['access_token']}"}
    assert client.get(f"{V}/auth/me", headers=new_access).status_code == 200
    login = lambda pw: client.post(f"{V}/auth/login", json={"login": "0200000001", "password": pw})  # noqa: E731
    assert login("Demo-pass-2026").status_code == 401
    assert login("New-pass-2026").status_code == 200


def test_reset_with_an_unknown_login_looks_like_a_wrong_code(client, at):
    res = client.post(
        f"{V}/auth/password/reset",
        json={"login": "024 999 9999", "code": "123456", "password": "New-pass-2026"},
    )
    assert (res.status_code, res.json()["error"]["code"]) == (400, "invalid_code")


def test_five_wrong_passwords_lock_sign_in_for_5_minutes(client, at):
    sign_up(client)

    def login(pw):
        return client.post(f"{V}/auth/login", json={"login": "0200000001", "password": pw})

    for _ in range(5):
        assert login("wrong-password").status_code == 401
    locked = login("Demo-pass-2026")
    assert (locked.status_code, locked.json()["error"]["code"]) == (429, "too_many_attempts")
    at["now"] += timedelta(minutes=5, seconds=1)
    assert login("Demo-pass-2026").status_code == 200


def test_masking():
    assert verification.mask("sms", "+233241234567") == "+233 •••• 4567"
    assert verification.mask("email", "ama@example.com") == "a•••@example.com"


def test_email_accounts_get_a_welcome_and_a_password_changed_notice(client, at, monkeypatch):
    sent = []
    monkeypatch.setattr("app.emails.send", lambda to, kind, **ctx: sent.append((to, kind)))
    _, auth = sign_up(client, phone=None, email="ama@example.com")
    assert verify(client, auth, at["sent"][-1][3]).status_code == 200
    assert sent == [("ama@example.com", "welcome")]
    at["now"] += timedelta(minutes=2)
    client.post(f"{V}/auth/password/forgot", json={"login": "ama@example.com"})
    res = client.post(
        f"{V}/auth/password/reset",
        json={"login": "ama@example.com", "code": at["sent"][-1][3], "password": "New-pass-2026"},
    )
    assert res.status_code == 200
    assert sent[-1] == ("ama@example.com", "password_changed")
