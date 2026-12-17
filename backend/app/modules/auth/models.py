from datetime import datetime
from uuid import uuid4

from sqlalchemy import CheckConstraint, ForeignKey, String, func
from sqlalchemy.orm import Mapped, mapped_column

from app.core.db import Base, UTCDateTime, choice

ROLES = ("driver", "mechanic", "admin")


class User(Base):
    """Sign up with email or phone (US-01); at least one is required."""

    __tablename__ = "users"
    __table_args__ = (
        CheckConstraint("email IS NOT NULL OR phone IS NOT NULL", name="email_or_phone"),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    email: Mapped[str | None] = mapped_column(String(254), unique=True)
    phone: Mapped[str | None] = mapped_column(String(20), unique=True)  # E.164, e.g. +233...
    password_hash: Mapped[str] = mapped_column(String(255))
    full_name: Mapped[str] = mapped_column(String(120))
    role: Mapped[str] = mapped_column(choice("user_role", *ROLES), default="driver")
    # True until a sign-up code is entered. Null (older accounts, CLI, invites) = confirmed.
    pending_verification: Mapped[bool | None]
    # Login throttling: wrong passwords in a row, and when sign-in opens again.
    failed_logins: Mapped[int | None]
    locked_until: Mapped[datetime | None] = mapped_column(UTCDateTime)
    session_version: Mapped[str | None] = mapped_column(String(32), default=lambda: uuid4().hex)
    deletion_due_at: Mapped[datetime | None] = mapped_column(UTCDateTime)
    created_at: Mapped[datetime] = mapped_column(UTCDateTime, server_default=func.now())
    # #226: only the latest sign-in, no history, IP or device. Shown to Owners on the Users page.
    last_sign_in_at: Mapped[datetime | None] = mapped_column(UTCDateTime)


class RefreshToken(Base):
    """A long-lived sign-in for one device. Only a SHA-256 hash is stored. Each use revokes it
    and issues the next one in the same `family`; reusing a revoked token revokes the whole
    family, since only a stolen copy would do that."""

    __tablename__ = "refresh_tokens"

    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"))
    token_hash: Mapped[str] = mapped_column(String(64), unique=True)
    family: Mapped[str] = mapped_column(String(32), index=True)
    expires_at: Mapped[datetime] = mapped_column(UTCDateTime)
    revoked_at: Mapped[datetime | None] = mapped_column(UTCDateTime)
    created_at: Mapped[datetime] = mapped_column(UTCDateTime, server_default=func.now())


CODE_PURPOSES = ("verify", "reset")


class VerificationCode(Base):
    """A 6-digit code sent by SMS or email: to confirm a new account (`verify`) or to reset a
    password (`reset`). Only an HMAC of the code is stored. A newer code for the same user and
    purpose replaces this one."""

    __tablename__ = "verification_codes"

    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    purpose: Mapped[str] = mapped_column(choice("code_purpose", *CODE_PURPOSES))
    channel: Mapped[str] = mapped_column(choice("code_channel", "sms", "email"))
    code_hash: Mapped[str] = mapped_column(String(64))
    expires_at: Mapped[datetime] = mapped_column(UTCDateTime)
    attempts: Mapped[int] = mapped_column(default=0)
    used_at: Mapped[datetime | None] = mapped_column(UTCDateTime)
    created_at: Mapped[datetime] = mapped_column(UTCDateTime)
