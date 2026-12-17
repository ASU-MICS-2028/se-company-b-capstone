from functools import lru_cache

from pydantic import model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict

DEV_SECRET = "dev-only-insecure-secret"


class Settings(BaseSettings):
    """Read from env vars (or backend/.env). See .env.example."""

    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    app_env: str = "dev"
    database_url: str = "sqlite:///./autocare.db"
    cors_origins: list[str] = ["http://localhost:5173"]
    # Fictional demo mechanics are loaded and served only when true (see .env.example).
    demo_mode: bool = True
    # Signs access tokens. MUST be set (long random string) outside dev/test.
    secret_key: str = DEV_SECRET
    token_ttl_minutes: int = 12 * 60
    # Shared USSD gateway app secret (https://ussd.mesorablocks.online). Empty = USSD off (503).
    ussd_gateway_secret: str = ""
    # Shared class toolkit for SMS and file storage (#204). Unset = SMS skipped, photos off.
    toolkit_url: str = "https://kit.mesorablocks.online"
    toolkit_app_id: str = ""
    toolkit_app_secret: str = ""
    # Firebase service account for push notifications: the JSON itself, or a path to it.
    # Both empty = push off (skipped silently).
    firebase_service_account_json: str = ""
    firebase_service_account_file: str = ""
    # Refresh tokens keep the app signed in; each use replaces it, so 30 days of inactivity
    # signs a device out.
    refresh_ttl_days: int = 30
    # AutoCare assistant (Claude). Empty key = assistant off (503).
    anthropic_api_key: str = ""
    assistant_model: str = "claude-haiku-5-5"
    # engine_sound.onnx + labels.txt; missing files = chat without sound classification.
    engine_sound_model_dir: str = "./models/engine_sound"
    # New accounts confirm their phone (SMS) or email with a one-time code before using the
    # app. Off by default: switch it on per environment once a test code has arrived. A sign-up
    # whose channel can't send here (no toolkit, no SMTP) goes through without a code.
    require_verification: bool = False
    # SMS codes (sign-up and reset) a day, all users together, so codes can't use up the
    # toolkit's 50 texts a day that job requests need too.
    code_sms_daily_limit: int = 20
    # Email for codes, through any SMTP provider. Unset = email sign-ups skip the code.
    smtp_host: str = ""
    smtp_port: int = 587
    smtp_username: str = ""
    smtp_password: str = ""
    smtp_from: str = ""

    @model_validator(mode="after")
    def _real_secret_outside_dev(self):
        if self.app_env not in ("dev", "test") and self.secret_key == DEV_SECRET:
            raise ValueError("SECRET_KEY must be set when APP_ENV is not dev/test")
        return self


@lru_cache
def get_settings() -> Settings:
    return Settings()
