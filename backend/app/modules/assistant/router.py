"""POST /assistant/messages: one chat turn (text, engine-sound WAV and/or photo), plus the
driver's location when they chose to share it for this message (US-09, NFR-06)."""

import json
from datetime import timedelta
from typing import Annotated

from fastapi import APIRouter, File, Form, UploadFile
from pydantic import TypeAdapter, ValidationError
from sqlalchemy import delete, func, select

from app.core.clock import Now
from app.core.db import DbSession
from app.core.errors import ERRORS, ApiError, ErrorResponse
from app.modules.assistant import service, sound
from app.modules.assistant.models import AssistantUse
from app.modules.assistant.schemas import AssistantReply, Turn
from app.modules.auth.deps import CurrentUser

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
    out = service.ask(messages, service.MechanicSearch(db, now, location))
    out.sound = sound_result
    # Counted once answered, so a failed call doesn't use up the driver's day.
    db.add(AssistantUse(user_id=user.id, created_at=now))
    db.commit()
    return out
