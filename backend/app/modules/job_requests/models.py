from datetime import datetime

from sqlalchemy import ForeignKey, String, func
from sqlalchemy.orm import Mapped, mapped_column

from app.core.db import Base, UTCDateTime, choice

SOURCES = ("driver", "nkenten")
STATUSES = ("pending", "accepted", "declined")
DECLINE_REASONS = ("too_far", "busy", "not_my_job")


class JobRequest(Base):
    """A job offered to one mechanic (FR-18, US-24 to US-26). Driver details are stored here
    because Nkenten-assigned jobs have no driver account; they're only shown once accepted."""

    __tablename__ = "job_requests"

    id: Mapped[int] = mapped_column(primary_key=True)
    mechanic_id: Mapped[str] = mapped_column(ForeignKey("mechanics.id", ondelete="CASCADE"))
    source: Mapped[str] = mapped_column(choice("job_source", *SOURCES))
    title: Mapped[str] = mapped_column(String(80))  # "Flat tyre"
    neighbourhood: Mapped[str] = mapped_column(ForeignKey("neighbourhoods.name"))
    vehicle: Mapped[str | None] = mapped_column(String(80))
    note: Mapped[str | None] = mapped_column(String(300))
    # The driver's account for requests sent from the app (#216); null for Nkenten jobs.
    driver_id: Mapped[int | None] = mapped_column(ForeignKey("users.id", ondelete="SET NULL"))
    driver_name: Mapped[str] = mapped_column(String(120))
    driver_phone: Mapped[str | None] = mapped_column(String(20))  # always None when is_demo
    is_demo: Mapped[bool] = mapped_column(default=False)
    status: Mapped[str] = mapped_column(choice("job_status", *STATUSES), default="pending")
    decline_reason: Mapped[str | None] = mapped_column(  # never returned by the API
        choice("job_decline_reason", *DECLINE_REASONS)
    )
    created_at: Mapped[datetime] = mapped_column(UTCDateTime, server_default=func.now())
    responded_at: Mapped[datetime | None] = mapped_column(UTCDateTime)
    # The driver withdrew it while pending. Stored as status "declined" (with no reason) so
    # the mechanic's list drops it and it can't be answered; the driver sees "cancelled".
    # ponytail: the status CHECK can't change on the hosted SQLite without a migration
    # (ADR-003); make "cancelled" a real status once migrations land.
    cancelled_at: Mapped[datetime | None] = mapped_column(UTCDateTime)
