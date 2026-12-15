"""Email through any SMTP provider (STARTTLS), stdlib only. The branded templates are in
app/emails; this only builds and sends the message."""

import logging
import smtplib
from email.message import EmailMessage

from app.core.config import get_settings

log = logging.getLogger(__name__)
TIMEOUT = 10  # seconds


def enabled() -> bool:
    s = get_settings()
    return bool(s.smtp_host and s.smtp_from)


def send(
    to: str,
    subject: str,
    body: str,
    html: str | None = None,
    images: dict[str, tuple[bytes, str]] | None = None,
) -> bool:
    """Best effort: True if the server accepted it. Never raises. `body` is the plain-text
    part; `html`, if given, is the alternative, with `images` ({cid: (bytes, subtype)})
    attached inline so `<img src="cid:…">` works without a public link."""
    if not enabled():
        return False
    s = get_settings()
    msg = EmailMessage()
    msg["From"], msg["To"], msg["Subject"] = s.smtp_from, to, subject
    msg.set_content(body)
    if html:
        msg.add_alternative(html, subtype="html")
        html_part = msg.get_payload()[1]
        for cid, (data, subtype) in (images or {}).items():
            html_part.add_related(
                data, "image", subtype, cid=f"<{cid}>", disposition="inline", filename=cid
            )
    try:
        with smtplib.SMTP(s.smtp_host, s.smtp_port, timeout=TIMEOUT) as smtp:
            smtp.starttls()
            if s.smtp_username:
                smtp.login(s.smtp_username, s.smtp_password)
            smtp.send_message(msg)
        return True
    except (smtplib.SMTPException, OSError) as e:
        log.warning("Email not sent: %s", type(e).__name__)
        return False
