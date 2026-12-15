"""Staff roles and staff invites for the admin console (#226, RBAC).

A user with `role = "admin"` is Nkenten staff. Their console permissions come from
`staff_roles`: owner, reviewer or viewer. Admins created before #226 have no row and count as
owners, so existing accounts on staging and production keep working.
"""

from datetime import datetime

from sqlalchemy import ForeignKey, String, func
from sqlalchemy.orm import Mapped, mapped_column

from app.core.db import Base, UTCDateTime, choice

STAFF_ROLES = ("owner", "reviewer", "viewer")


class StaffRole(Base):
    __tablename__ = "staff_roles"

    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), primary_key=True
    )
    role: Mapped[str] = mapped_column(choice("staff_role", *STAFF_ROLES))
    granted_by: Mapped[int | None] = mapped_column(ForeignKey("users.id"))
    granted_at: Mapped[datetime] = mapped_column(UTCDateTime, server_default=func.now())
    removed_at: Mapped[datetime | None] = mapped_column(UTCDateTime)  # access removed


class StaffInvite(Base):
    """A one-time code a new staff member uses to set their password. Only a hash is stored.
    A newer invite for the same person cancels this one."""

    __tablename__ = "staff_invites"

    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"))
    code_hash: Mapped[str] = mapped_column(String(64), unique=True)
    expires_at: Mapped[datetime] = mapped_column(UTCDateTime)
    used_at: Mapped[datetime | None] = mapped_column(UTCDateTime)
    cancelled_at: Mapped[datetime | None] = mapped_column(UTCDateTime)
    created_by: Mapped[int | None] = mapped_column(ForeignKey("users.id"))
    created_at: Mapped[datetime] = mapped_column(UTCDateTime, server_default=func.now())
