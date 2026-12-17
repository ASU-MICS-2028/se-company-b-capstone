"""POST /assistant/messages: one chat turn (text, engine-sound WAV and/or photo), plus the
driver's location when they chose to share it for this message (US-09, NFR-06)."""

import json
import time
from datetime import timedelta
from typing import Annotated

from fastapi import APIRouter, File, Form, Query, UploadFile
from pydantic import TypeAdapter, ValidationError
from sqlalchemy import delete, func, select

from app.core.clock import Now
from app.core.db import DbSession
from app.core.errors import ERRORS, ApiError, ErrorResponse
from app.modules.assistant import service, sound, usage
from app.modules.assistant.models import AssistantUse
from app.modules.assistant.schemas import AssistantReply, AssistantUsage, Turn
from app.modules.auth.deps import CurrentUser
from app.modules.staff.rbac import READ, require_staff

router = APIRouter(
    prefix="/assistant",
    tags=["assistant"],
    responses={
        **ERRORS,
        413: {"model": ErrorResponse},
        429: {"model": ErrorResponse},
        503: {"model": ErrorResponse},
    },
)

admin = APIRouter(
    prefix="/admin/assistant",
    tags=["admin"],
    responses=ERRORS,
    dependencies=[require_staff(*READ)],  # any current staff role (D-016, review of #227)
)

# Each message is a paid model call and sign-up is public (review of #236).
DAILY_LIMIT = 30
DAY = timedelta(hours=24)

MAX_AUDIO = 2 * 1024 * 1024
MAX_IMAGE = 5 * 1024 * 1024
_HISTORY = TypeAdapter(list[Turn])
_MAGIC = {b"\x89PNG\r\n\x1a\n": "image/png", b"\xff\xd8\xff": "image/jpeg"}


def _read(upload: UploadFile, limit: int, what: str) -> bytes:
    data = upload.file.read(limit + 1)
    if len(data) > limit:
        raise ApiError(413, "file_too_large", f"{what} must be {limit // 1024 // 1024} MB or less")
    return data


def _media_type(data: bytes) -> str:
    for magic, media_type in _MAGIC.items():
        if data.startswith(magic):
            return media_type
    raise ApiError(422, "invalid_image", "Photo must be a JPEG or PNG")


@router.post("/messages")
def send_message(
    user: CurrentUser,
    db: DbSession,
    now: Now,
    history: Annotated[str, Form()] = "[]",
    text: Annotated[str | None, Form(max_length=2000)] = None,
    audio: Annotated[UploadFile | None, File()] = None,
    image: Annotated[UploadFile | None, File()] = None,
    lat: Annotated[float | None, Form(ge=-90, le=90)] = None,
    lng: Annotated[float | None, Form(ge=-180, le=180)] = None,
) -> AssistantReply:
    try:
        turns = _HISTORY.validate_python(json.loads(history))
    except (ValueError, ValidationError) as exc:
        raise ApiError(422, "validation_error", "history must be a JSON list of turns") from exc
    text = (text or "").strip() or None
    if not (text or audio or image):
        raise ApiError(422, "validation_error", "Send a message, a recording or a photo")

    if (lat is None) != (lng is None):
        raise ApiError(422, "validation_error", "Send both lat and lng, or neither")
    # Used for this request's mechanic search only: not stored, logged or sent to Anthropic.
    location = (lat, lng) if lat is not None and lng is not None else None

    since = now - DAY
    db.execute(delete(AssistantUse).where(AssistantUse.created_at <= since))
    used = db.scalar(
        select(func.count()).where(AssistantUse.user_id == user.id, AssistantUse.created_at > since)
    )
    if used >= DAILY_LIMIT:
        usage.record(db, now, "limited")
        raise ApiError(
            429,
            "daily_limit",
            f"You've reached today's limit of {DAILY_LIMIT} assistant messages. "
            "Please try again tomorrow.",
        )

    picture = None
    if image:
        data = _read(image, MAX_IMAGE, "Photo")
        picture = (_media_type(data), data)
    sound_result = None
    if audio:
        sound_result = sound.classify(sound.decode_wav(_read(audio, MAX_AUDIO, "Recording")))

    notes = [service.sound_note(audio is not None, sound_result)]
    if location:
        notes.append(service.LOCATION_NOTE)
    note = "\n".join(n for n in notes if n) or None
    messages = service.build_messages(turns, text, picture, note)
    search = service.MechanicSearch(db, now, location)
    kinds = {"has_text": text is not None, "has_photo": image is not None}
    kinds["has_sound"] = audio is not None
    started = time.monotonic()
    try:
        out = service.ask(messages, search)
    except ApiError as exc:
        if exc.status == 503:
            usage.record(db, now, "error", **kinds)
        raise
    out.sound = sound_result
    # Counted once answered, so a failed call doesn't use up the driver's day.
    db.add(AssistantUse(user_id=user.id, created_at=now))
    usage.record(
        db,
        now,
        "ok",
        **kinds,
        searched=search.ran,
        needs_location=out.needs_location,
        urgency=out.urgency,
        topic=out.topic,
        latency_ms=round((time.monotonic() - started) * 1000),
    )
    return out


@admin.get("/usage")
def assistant_usage(
    db: DbSession, now: Now, days: Annotated[int, Query(ge=1, le=30)] = 7
) -> AssistantUsage:
    """What kind of messages the assistant gets over the last `days` days (the page uses 7
    or 30): counts only, no message content."""
    return usage.summary(db, now, days)
