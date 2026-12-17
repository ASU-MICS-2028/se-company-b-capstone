"""Tell people about job requests by SMS (toolkit) and email (mailer). Push can go beside
these calls later.

Every send runs after the response (BackgroundTasks) and is best effort: send_sms and
mailer.send never raise, so a failed send never fails the API call. Demo requests never
text or email anyone (D-007). Phone numbers and emails are never logged (MT-15).
"""

from fastapi import BackgroundTasks

from app.core import mailer, toolkit
from app.modules.auth.models import User
from app.modules.job_requests.models import JobRequest
from app.modules.mechanics.models import Mechanic


def new_request_text(r: JobRequest) -> str:
    """At most 160 characters (one SMS) even at the longest service and area names."""
    return (
        f"AutoCare: new request for {r.title[:45]} near {r.neighbourhood[:35]}. "
        "Open AutoCare Mechanic to accept or decline."
    )


def decision_text(m: Mechanic, r: JobRequest) -> str:
    """At most 160 characters at the longest garage and service names."""
    if r.status == "accepted":
        return (
            f"AutoCare: {m.name[:60]} accepted your request ({r.title[:40]}) "
            "and will call you soon."
        )
    return (
        f"AutoCare: {m.name[:50]} can't take your request ({r.title[:30]}). "
        "Open AutoCare to find another mechanic."
    )


def _send(
    background: BackgroundTasks, phone: str | None, email: str | None, subject: str, text: str
):
    if phone:
        background.add_task(toolkit.send_sms, phone, text)
    if email:
        background.add_task(mailer.send, email, subject, text)


def notify_mechanic_new_request(
    background: BackgroundTasks, owner: User | None, r: JobRequest
) -> None:
    """The listing's linked account, if any: listings have no phone or email of their own."""
    if r.is_demo or owner is None:
        return
    _send(background, owner.phone, owner.email, "New AutoCare request", new_request_text(r))


def notify_driver_decision(
    background: BackgroundTasks, driver: User | None, m: Mechanic, r: JobRequest
) -> None:
    """US-25: accepted or declined. Nkenten jobs have no driver account and only hear about
    an accept (Nkenten finds them another mechanic after a decline)."""
    if r.is_demo or (r.status == "declined" and r.source != "driver"):
        return
    email = driver.email if driver else None
    _send(background, r.driver_phone, email, "Your AutoCare request", decision_text(m, r))
