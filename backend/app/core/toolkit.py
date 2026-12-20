"""Client for the class's shared toolkit (https://kit.asumics.online): SMS and file
storage (#204). AutoCare is app TOOLKIT_APP_ID there, with its own secret.

Standard library only. With TOOLKIT_APP_ID or TOOLKIT_APP_SECRET unset (dev, CI, tests), SMS
is skipped and storage raises StorageUnavailable, so nothing reaches the real service.
Phone numbers are never logged (MT-15).
"""

import json
import logging
import urllib.error
import urllib.request
from urllib.parse import quote

from app.core.config import get_settings

log = logging.getLogger(__name__)
TIMEOUT = 10  # seconds


class StorageUnavailable(Exception):
    """Storage isn't configured, or the toolkit didn't answer."""


def enabled() -> bool:
    s = get_settings()
    return bool(s.toolkit_app_id and s.toolkit_app_secret)


def _call(method: str, path: str, body: bytes | None = None, ctype: str = "application/json"):
    s = get_settings()
    req = urllib.request.Request(
        f"{s.toolkit_url}/api/apps/{s.toolkit_app_id}{path}",
        data=body,
        method=method,
        # The toolkit's Cloudflare rejects urllib's default User-Agent (error 1010).
        headers={
            "X-App-Secret": s.toolkit_app_secret,
            "Content-Type": ctype,
            "User-Agent": "AutoCare",
        },
    )
    with urllib.request.urlopen(req, timeout=TIMEOUT) as res:
        data = res.read()
    return json.loads(data) if data else None


def send_sms(to: str, message: str) -> bool:
    """Best effort: True if the toolkit accepted it. Never raises, so a failed text never
    fails the request that caused it."""
    if not enabled():
        return False
    try:
        _call("POST", "/sms", json.dumps({"to": to, "message": message}).encode())
        return True
    except (urllib.error.URLError, TimeoutError, ValueError) as e:
        log.warning("SMS not sent: %s", getattr(e, "code", type(e).__name__))
        return False


def put_file(name: str, data: bytes, ctype: str) -> None:
    if not enabled():
        raise StorageUnavailable("Storage is not set up")
    try:
        _call("PUT", f"/files/{quote(name)}", data, ctype)
    except (urllib.error.URLError, TimeoutError, ValueError) as e:
        raise StorageUnavailable("Couldn't store the file") from e


def get_file(name: str) -> bytes:
    """The file's bytes, fetched through a short-lived signed link."""
    if not enabled():
        raise StorageUnavailable("Storage is not set up")
    try:
        link = _call("GET", f"/files/{quote(name)}")["url"]
        with urllib.request.urlopen(link, timeout=TIMEOUT) as res:
            return res.read()
    except (urllib.error.URLError, TimeoutError, ValueError, KeyError, TypeError) as e:
        raise StorageUnavailable("Couldn't fetch the file") from e


def delete_file(name: str) -> None:
    """Best effort: a leftover file is better than a failed delete."""
    if not enabled():
        return
    try:
        _call("DELETE", f"/files/{quote(name)}")
    except (urllib.error.URLError, TimeoutError, ValueError) as e:
        log.warning("Couldn't delete %s from storage: %s", name, getattr(e, "code", e))
