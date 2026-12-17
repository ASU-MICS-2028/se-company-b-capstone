"""Push notifications through Firebase Cloud Messaging (HTTP v1 API).

Off unless FIREBASE_SERVICE_ACCOUNT_JSON or FIREBASE_SERVICE_ACCOUNT_FILE is set (dev, CI,
tests). Best effort like SMS: sent after the response, never raises, never fails the request
that caused it. Tokens FCM no longer knows are removed. Tokens, phones and emails are never
logged (MT-15). Callers skip demo records (D-007).
"""

import json
import logging
import threading
import time
import urllib.error
import urllib.parse
import urllib.request

from fastapi import BackgroundTasks
from google.auth import crypt, jwt
from sqlalchemy import Engine, delete, select
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.modules.devices.models import Device

log = logging.getLogger(__name__)
SCOPE = "https://www.googleapis.com/auth/firebase.messaging"
TIMEOUT = 10  # seconds
_lock = threading.Lock()
_access: tuple[str, float] | None = None  # (OAuth access token, expiry epoch seconds)


def enabled() -> bool:
    s = get_settings()
    return bool(s.firebase_service_account_json or s.firebase_service_account_file)


def _account() -> dict:
    s = get_settings()
    if s.firebase_service_account_json:
        return json.loads(s.firebase_service_account_json)
    with open(s.firebase_service_account_file) as f:
        return json.load(f)


def _post(url: str, data: bytes, headers: dict) -> dict:
    req = urllib.request.Request(url, data=data, method="POST", headers=headers)
    with urllib.request.urlopen(req, timeout=TIMEOUT) as res:
        return json.loads(res.read() or b"{}")


def _access_token(account: dict) -> str:
    """Service account -> OAuth access token (JWT bearer grant), reused until a minute
    before it expires."""
    global _access
    with _lock:
        if _access is None or _access[1] < time.time() + 60:
            now = int(time.time())
            claims = {
                "iss": account["client_email"],
                "scope": SCOPE,
                "aud": account["token_uri"],
                "iat": now,
                "exp": now + 3600,
            }
            assertion = jwt.encode(crypt.RSASigner.from_service_account_info(account), claims)
            form = {
                "grant_type": "urn:ietf:params:oauth:grant-type:jwt-bearer",
                "assertion": assertion.decode(),
            }
            res = _post(
                account["token_uri"],
                urllib.parse.urlencode(form).encode(),
                {"Content-Type": "application/x-www-form-urlencoded"},
            )
            _access = (res["access_token"], now + int(res.get("expires_in", 3600)))
        return _access[0]


def _send(engine: Engine, tokens: list[str], title: str, body: str, data: dict) -> None:
    dead = []
    try:
        account = _account()
        url = f"https://fcm.googleapis.com/v1/projects/{account['project_id']}/messages:send"
        headers = {
            "Authorization": f"Bearer {_access_token(account)}",
            "Content-Type": "application/json",
        }
        for token in tokens:
            message = {
                "token": token,
                "notification": {"title": title, "body": body},
                "data": data,
                "android": {"priority": "high"},
            }
            try:
                _post(url, json.dumps({"message": message}).encode(), headers)
            except urllib.error.HTTPError as e:
                if e.code == 404 or b"UNREGISTERED" in (e.read() or b""):
                    dead.append(token)
                else:
                    log.warning("Push not sent: HTTP %s", e.code)
    except Exception as e:  # best effort: a failed push never surfaces anywhere
        log.warning("Push not sent: %s", type(e).__name__)
    if dead:
        with Session(engine) as s:
            s.execute(delete(Device).where(Device.token.in_(dead)))
            s.commit()


def notify(
    background: BackgroundTasks,
    db: Session,
    user_id: int | None,
    app: str,
    title: str,
    body: str,
    **data: object,
) -> None:
    """Queue a push to every phone where `user_id` is signed in to `app` ("driver" or
    "mechanic"); `data` (strings on the phone) tells the app which screen to open."""
    if user_id is None or not enabled():
        return
    tokens = list(
        db.scalars(select(Device.token).where(Device.user_id == user_id, Device.app == app))
    )
    if tokens:
        strings = {k: str(v) for k, v in data.items()}
        background.add_task(_send, db.get_bind(), tokens, title, body, strings)
