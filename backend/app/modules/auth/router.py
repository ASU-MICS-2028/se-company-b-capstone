"""Auth routes (#49): register, login, refresh, logout, me."""

from fastapi import APIRouter, Response, status

from app.core.db import DbSession
from app.core.errors import ERRORS
from app.modules.auth import deletion, service
from app.modules.auth.deps import CurrentUser
from app.modules.auth.schemas import (
    DeleteAccountOut,
    DeleteAccountRequest,
    LoginRequest,
    RefreshIn,
    RegisterRequest,
    TokenOut,
    UserOut,
)

router = APIRouter(prefix="/auth", tags=["auth"], responses=ERRORS)


@router.post("/register", status_code=status.HTTP_201_CREATED)
def register(body: RegisterRequest, db: DbSession) -> TokenOut:
    """US-01. Creates a **driver** and logs them in. 409 `account_exists` if the email or
    phone is taken ("An account with this email exists")."""
    return service.register(db, body)


@router.post("/login")
def login(body: LoginRequest, db: DbSession) -> TokenOut:
    """`login` is an email or a phone number. 401 `invalid_credentials`, with the same message
    for an unknown login and a wrong password."""
    return service.login(db, body)


@router.post("/refresh")
def refresh(body: RefreshIn, db: DbSession) -> TokenOut:
    """Keeps the app signed in: swap the refresh token for a new access token and a new
    refresh token. Each refresh token works once and lasts `REFRESH_TTL_DAYS` (30). 401
    `invalid_refresh_token` if it's unknown, expired, revoked or reused; the app then asks
    the user to sign in."""
    return service.refresh(db, body.refresh_token)


@router.post("/logout", status_code=status.HTTP_204_NO_CONTENT)
def logout(body: RefreshIn, db: DbSession) -> Response:
    """Sign this device out: revokes its refresh token. Always 204."""
    service.logout(db, body.refresh_token)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.get("/me")
def me(user: CurrentUser) -> UserOut:
    return UserOut.model_validate(user, from_attributes=True)


@router.delete("/me")
def delete_me(body: DeleteAccountRequest, user: CurrentUser, db: DbSession) -> DeleteAccountOut:
    """Permanently delete the signed-in driver's account or schedule it for deletion."""
    return deletion.request_deletion(db, user, body)
