import re
from datetime import datetime
from typing import Literal

from pydantic import BaseModel, EmailStr, Field, computed_field, field_validator, model_validator

PHONE = re.compile(r"^\+\d{8,15}$")  # E.164


# Country picker codes the backend can turn a local number into E.164 for (Elise, #68).
# Other countries must send the number with its + prefix.
DIAL_CODES = {"GH": "233"}


def normalise_phone(value: str, country: str = "GH") -> str:
    """To E.164. Separators are ignored; Ghana leading 0 (local or after +233) is dropped.

    '+233 20 000-0001' -> '+233200000001' · '024 123 4567' (GH) -> '+233241234567'
    '+2330241234567' -> '+233241234567'
    """
    v = re.sub(r"[\s\-.()]", "", value)
    if v.startswith("00"):
        v = "+" + v[2:]
    elif v.startswith("0") and country in DIAL_CODES:
        return f"+{DIAL_CODES[country]}{v[1:]}"
    if v.startswith("+2330"):
        return "+233" + v[5:]
    return v


class RegisterRequest(BaseModel):
    full_name: str = Field(min_length=1, max_length=120, examples=["Ama Mensah"])
    email: EmailStr | None = Field(None, examples=["ama@example.com"])
    phone: str | None = Field(
        None,
        examples=["024 123 4567"],
        description="E.164 (+233...) or a local number with a leading 0 for `phone_country`",
    )
    phone_country: str = Field("GH", description="ISO country from the sign-up picker")
    password: str = Field(min_length=8, max_length=128)

    @field_validator("full_name")
    @classmethod
    def _strip_name(cls, v: str) -> str:
        if not v.strip():
            raise ValueError("full_name is blank")
        return v.strip()

    @field_validator("email")
    @classmethod
    def _lower_email(cls, v: str | None) -> str | None:
        return v.lower() if v else v

    @field_validator("phone")
    @classmethod
    def _e164(cls, v: str | None) -> str | None:
        if not v:
            return None
        return v  # normalised with phone_country in _email_or_phone

    @model_validator(mode="after")
    def _email_or_phone(self):
        if self.phone:
            self.phone = normalise_phone(self.phone, self.phone_country)
            if not PHONE.match(self.phone):
                raise ValueError("phone: use +233... or a local number starting with 0")
        if not (self.email or self.phone):
            raise ValueError("email or phone is required")
        return self


class LoginRequest(BaseModel):
    login: str = Field(min_length=1, description="Email or phone", examples=["ama@example.com"])
    password: str
    restore_account: bool = False


class DeleteAccountRequest(BaseModel):
    password: str = Field(min_length=1, max_length=128)
    mode: Literal["immediate", "grace_period"]


class DeleteAccountOut(BaseModel):
    status: Literal["deleted", "scheduled"]
    deletion_due_at: datetime | None = None


class UserOut(BaseModel):
    id: int
    full_name: str
    email: EmailStr | None
    phone: str | None
    role: str = Field(examples=["driver"])
    staff_role: str | None = Field(
        None, description="Console role for admins: owner, reviewer or viewer (#226)"
    )
    pending_verification: bool | None = Field(None, exclude=True)

    @computed_field(description="False until the sign-up code is entered")
    @property
    def verified(self) -> bool:
        return not self.pending_verification


class TokenOut(BaseModel):
    access_token: str
    token_type: str = "bearer"
    expires_in: int = Field(description="Seconds until the token expires")
    refresh_token: str = Field(
        description="Exchange at POST /auth/refresh for a new pair; each one works once"
    )
    user: UserOut


class RefreshIn(BaseModel):
    refresh_token: str = Field(min_length=1, max_length=200)


class CodeIn(BaseModel):
    code: str = Field(min_length=4, max_length=10, examples=["123456"])


class CodeSentOut(BaseModel):
    channel: str = Field(examples=["sms"], description="sms or email")
    sent_to: str = Field(examples=["+233 •••• 4567"], description="Masked phone or email")
    resend_after: int = Field(60, description="Seconds before another code can be sent")


class ForgotIn(BaseModel):
    login: str = Field(min_length=1, description="Email or phone", examples=["024 123 4567"])


class ResetIn(ForgotIn):
    code: str = Field(min_length=4, max_length=10)
    password: str = Field(min_length=8, max_length=128)
