"""Role-based access for the admin console (#226).

| Staff role | Can |
|---|---|
| owner    | everything, including staff accounts and the Users page |
| reviewer | read, plus change listings, availability and complaints |
| viewer   | read only: listings, complaints, Overview and Usage |
"""

from fastapi import Depends
from sqlalchemy.orm import Session

from app.core.db import DbSession
from app.core.errors import ApiError
from app.modules.auth.deps import CurrentUser
from app.modules.auth.models import User
from app.modules.staff.models import StaffRole

READ = ("owner", "reviewer", "viewer")
WRITE = ("owner", "reviewer")
OWNER = ("owner",)


def staff_role_of(db: Session, user: User) -> str | None:
    """The user's console role, or None for drivers, mechanics and removed staff."""
    if user.role != "admin":
        return None
    row = db.get(StaffRole, user.id)
    if row is None:
        return "owner"  # admins from before #226
    return None if row.removed_at else row.role


def require_staff(*roles: str):
    """Route dependency: 401 without a token; 403 unless the user's staff role is in `roles`."""

    def check(user: CurrentUser, db: DbSession) -> User:
        if staff_role_of(db, user) not in roles:
            raise ApiError(403, "forbidden", "You don't have access to this")
        return user

    return Depends(check)
