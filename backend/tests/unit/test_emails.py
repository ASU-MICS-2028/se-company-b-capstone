"""Branded emails: content, inline images from toolkit storage, and the SMTP message shape."""

import smtplib
from datetime import UTC, datetime

import pytest

from app import emails
from app.core import mailer, toolkit
from app.core.config import get_settings


@pytest.fixture(autouse=True)
def fresh_cache():
    emails._cache.clear()


@pytest.mark.parametrize(
    "kind,ctx,must",
    [
        ("verify", {"code": "482193"}, ["482193", "Confirm it's you", "10 minutes"]),
        ("reset", {"code": "907315"}, ["907315", "Reset your password"]),
        ("welcome", {"name": "Ama Mensah"}, ["You're in, Ama", "Add your car"]),
        (
            "password_changed",
            {"when": datetime(2026, 12, 15, 14, 30, tzinfo=UTC)},
            ["15 Dec 2026 at 14:30 GMT", "signed out"],
        ),
    ],
)
def test_every_email_has_html_and_plain_text(kind, ctx, must):
    subject, text, html = emails.render(kind, **ctx)
    assert subject and "cid:header" in html and "cid:mark" in html
    for bit in must:
        assert bit in text and bit.replace("'", "&#x27;") in html


def test_names_are_escaped_in_html():
    _, _, html = emails.render("welcome", name="<script>x</script>")
    assert "<script>x" not in html and "&lt;script&gt;x" in html


def test_images_come_from_storage_and_fall_back_to_the_bundled_copy(monkeypatch):
    monkeypatch.setattr(toolkit, "get_file", lambda name: b"from-storage:" + name.encode())
    assert emails.asset("mark.png") == b"from-storage:brand/email/mark.png"

    def down(name):
        raise toolkit.StorageUnavailable("down")

    emails._cache.clear()
    monkeypatch.setattr(toolkit, "get_file", down)
    assert emails.asset("mark.png") == (emails.ASSETS / "mark.png").read_bytes()


def test_the_message_carries_text_html_and_inline_images(monkeypatch):
    s = get_settings()
    monkeypatch.setattr(s, "smtp_host", "smtp.example.com")
    monkeypatch.setattr(s, "smtp_from", "AutoCare <no-reply@example.com>")
    monkeypatch.setattr(toolkit, "get_file", lambda name: b"img")
    sent = []

    class FakeSMTP:
        def __init__(self, *a, **k):
            pass

        def __enter__(self):
            return self

        def __exit__(self, *a):
            return False

        def starttls(self):
            pass

        def login(self, *a):
            pass

        def send_message(self, msg):
            sent.append(msg)

    monkeypatch.setattr(smtplib, "SMTP", FakeSMTP)
    assert emails.send("ama@example.com", "verify", code="482193") is True
    msg = sent[0]
    assert msg["Subject"] == "Your AutoCare sign-up code"
    text = msg.get_body(("plain",)).get_content()
    html_part = msg.get_body(("related", "html"))
    assert "482193" in text and html_part.get_content_type() == "multipart/related"
    cids = {p["Content-ID"] for p in html_part.iter_parts() if p.get_content_maintype() == "image"}
    assert cids == {"<header>", "<mark>"}


def test_nothing_is_sent_without_smtp(monkeypatch):
    monkeypatch.setattr(mailer, "send", lambda *a, **k: pytest.fail("should not send"))
    assert emails.send("ama@example.com", "verify", code="1") is False
