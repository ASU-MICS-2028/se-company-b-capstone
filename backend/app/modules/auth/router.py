"""Auth routes (#49): register, confirm by code, login, refresh, logout, password reset, me."""

from fastapi import APIRouter, BackgroundTasks, Response, status

from app.core.clock import Now
from app.core.db import DbSession
from app.core.errors import ERRORS
from app.modules.auth import deletion, service
from app.modules.auth.deps import CurrentUser, SignedInUser
from app.modules.auth.schemas import (
    CodeIn,
    CodeSentOut,
    DeleteAccountOut,
    DeleteAccountRequest,
    ForgotIn,
    LoginRequest,
    RefreshIn,
    RegisterRequest,
    ResetIn,
    TokenOut,
    UserOut,
)
from app.modules.staff import rbac

router = APIRouter(prefix="/auth", tags=["auth"], responses=ERRORS)


@router.post("/register", status_code=status.HTTP_201_CREATED)
def register(
    body: RegisterRequest, db: DbSession, now: Now, background: BackgroundTasks
) -> TokenOut:
    """US-01. Creates a **driver** and logs them in. With verification on, it also sends a
    6-digit code by SMS (or email if there's no phone), and `user.verified` stays false
    until `POST /auth/verify`; other routes answer 403 `verification_required` until then.
    If the code can't be sent here, the account is created already confirmed. 409
    `account_exists` if the email or phone is taken ("An account with this email exists")."""
    return service.register(db, body, verify_with=(now, background))


@router.post("/login")
def login(body: LoginRequest, db: DbSession, now: Now) -> TokenOut:
    """`login` is an email or a phone number. 401 `invalid_credentials`, with the same message
    for an unknown login and a wrong password. 429 `too_many_attempts` for 5 minutes after 5
    wrong passwords in a row. Unconfirmed accounts still sign in (`user.verified: false`)."""
    return service.login(db, body, now)


@router.post("/verify/send", status_code=status.HTTP_202_ACCEPTED)
def send_code(
    user: SignedInUser, db: DbSession, now: Now, background: BackgroundTasks
) -> CodeSentOut:
    """A new sign-up code ("Resend code"). 60 s between codes and 5 an hour: 429
    `too_many_codes` with `details.retry_after`. 409 `already_verified`."""
    return service.send_code(db, user, now, background)


@router.post("/verify")
def verify(
    body: CodeIn, user: SignedInUser, db: DbSession, now: Now, background: BackgroundTasks
) -> UserOut:
    """Confirm the account with the code. 400 `invalid_code` (`details.tries_left`), 410
    `code_expired` (10 minutes, 5 wrong tries, or replaced by a newer code), 409
    `already_verified`."""
    return service.confirm(db, user, body.code, now, background)


@router.post("/password/forgot", status_code=status.HTTP_202_ACCEPTED)
def forgot_password(
    body: ForgotIn, db: DbSession, now: Now, background: BackgroundTasks
) -> Response:
    """Sends a reset code by SMS or email if the account exists. Always 202 with no body, so
    it can't reveal who has an account."""
    service.forgot_password(db, body.login, now, background)
    return Response(status_code=status.HTTP_202_ACCEPTED)


@router.post("/password/reset")
def reset_password(body: ResetIn, db: DbSession, now: Now, background: BackgroundTasks) -> TokenOut:
    """New password with the reset code. Signs out every other device and logs this one in.
    400 `invalid_code`, 410 `code_expired`, 422 (password under 8)."""
    return service.reset_password(db, body, now, background)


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
def me(user: SignedInUser, db: DbSession) -> UserOut:
    out = UserOut.model_validate(user, from_attributes=True)
    out.staff_role = rbac.staff_role_of(db, user)
    return out


@router.delete("/me")
def delete_me(body: DeleteAccountRequest, user: CurrentUser, db: DbSession) -> DeleteAccountOut:
    """Permanently delete the signed-in driver's account or schedule it for deletion."""
    return deletion.request_deletion(db, user, body)
