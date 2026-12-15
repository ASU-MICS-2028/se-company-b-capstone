"""Auth routes (#49): register, login, me."""

from fastapi import APIRouter, status

from app.core.clock import Now
from app.core.db import DbSession
from app.core.errors import ERRORS
from app.modules.auth import service
from app.modules.auth.deps import CurrentUser
from app.modules.auth.schemas import LoginRequest, RegisterRequest, TokenOut, UserOut
from app.modules.staff import rbac

router = APIRouter(prefix="/auth", tags=["auth"], responses=ERRORS)


@router.post("/register", status_code=status.HTTP_201_CREATED)
def register(body: RegisterRequest, db: DbSession, now: Now) -> TokenOut:
    """US-01. Creates a **driver** and logs them in. 409 `account_exists` if the email or
    phone is taken ("An account with this email exists")."""
    return service.register(db, body, now=now)


@router.post("/login")
def login(body: LoginRequest, db: DbSession, now: Now) -> TokenOut:
    """`login` is an email or a phone number. 401 `invalid_credentials`, with the same message
    for an unknown login and a wrong password."""
    return service.login(db, body, now=now)


@router.get("/me")
def me(user: CurrentUser, db: DbSession) -> UserOut:
    out = UserOut.model_validate(user, from_attributes=True)
    out.staff_role = rbac.staff_role_of(db, user)
    return out
