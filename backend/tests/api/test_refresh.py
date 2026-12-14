"""Staying signed in (refresh tokens): rotation, reuse detection, expiry and sign-out."""

from datetime import UTC, datetime, timedelta

from sqlalchemy import update

from app.core.db import get_db
from app.main import app
from app.modules.auth.models import RefreshToken
from tests.api.test_auth import bearer, register

V = "/api/v1/auth"


def refresh(client, token):
    return client.post(f"{V}/refresh", json={"refresh_token": token})


def test_refresh_gives_a_working_new_pair(client):
    first = register(client).json()
    res = refresh(client, first["refresh_token"])
    assert res.status_code == 200, res.text
    pair = res.json()
    assert pair["refresh_token"] != first["refresh_token"]
    assert pair["user"]["id"] == first["user"]["id"]
    assert client.get(f"{V}/me", headers=bearer(res)).status_code == 200


def test_login_also_returns_a_refresh_token(client):
    register(client)
    res = client.post(f"{V}/login", json={"login": "ama@example.com", "password": "Demo-pass-2026"})
    assert refresh(client, res.json()["refresh_token"]).status_code == 200


def test_reusing_an_old_token_signs_the_device_out(client):
    old = register(client).json()["refresh_token"]
    new = refresh(client, old).json()["refresh_token"]
    reused = refresh(client, old)
    assert (reused.status_code, reused.json()["error"]["code"]) == (401, "invalid_refresh_token")
    assert refresh(client, new).status_code == 401  # the whole family is revoked


def test_other_devices_stay_signed_in(client):
    phone = register(client).json()["refresh_token"]
    laptop = client.post(
        f"{V}/login", json={"login": "ama@example.com", "password": "Demo-pass-2026"}
    ).json()["refresh_token"]
    assert client.post(f"{V}/logout", json={"refresh_token": phone}).status_code == 204
    assert refresh(client, phone).status_code == 401
    assert refresh(client, laptop).status_code == 200


def test_expired_and_unknown_tokens_are_401(client):
    token = register(client).json()["refresh_token"]
    db = next(app.dependency_overrides[get_db]())
    db.execute(update(RefreshToken).values(expires_at=datetime.now(UTC) - timedelta(seconds=1)))
    db.commit()
    assert refresh(client, token).status_code == 401
    assert refresh(client, "not-a-token").status_code == 401


def test_logout_of_an_unknown_token_is_still_204(client):
    assert client.post(f"{V}/logout", json={"refresh_token": "x"}).status_code == 204


def test_only_a_hash_is_stored(client):
    token = register(client).json()["refresh_token"]
    db = next(app.dependency_overrides[get_db]())
    assert token not in {r.token_hash for r in db.query(RefreshToken)}
