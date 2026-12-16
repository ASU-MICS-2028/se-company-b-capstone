"""POST /assistant/messages: one chat turn (text, engine-sound WAV and/or photo)."""

import json
from typing import Annotated

from fastapi import APIRouter, File, Form, UploadFile
from pydantic import TypeAdapter, ValidationError

from app.core.errors import ERRORS, ApiError, ErrorResponse
from app.modules.assistant import service, sound
from app.modules.assistant.schemas import AssistantReply, Turn
from app.modules.auth.deps import CurrentUser

router = APIRouter(
    prefix="/assistant",
    tags=["assistant"],
    responses={**ERRORS, 413: {"model": ErrorResponse}, 503: {"model": ErrorResponse}},
)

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
    _: CurrentUser,
    history: Annotated[str, Form()] = "[]",
    text: Annotated[str | None, Form(max_length=2000)] = None,
    audio: Annotated[UploadFile | None, File()] = None,
    image: Annotated[UploadFile | None, File()] = None,
) -> AssistantReply:
    try:
        turns = _HISTORY.validate_python(json.loads(history))
    except (ValueError, ValidationError) as exc:
        raise ApiError(422, "validation_error", "history must be a JSON list of turns") from exc
    text = (text or "").strip() or None
    if not (text or audio or image):
        raise ApiError(422, "validation_error", "Send a message, a recording or a photo")

    picture = None
    if image:
        data = _read(image, MAX_IMAGE, "Photo")
        picture = (_media_type(data), data)
    sound_result = None
    if audio:
        sound_result = sound.classify(sound.decode_wav(_read(audio, MAX_AUDIO, "Recording")))

    note = service.sound_note(audio is not None, sound_result)
    messages = service.build_messages(turns, text, picture, note)
    out = service.ask(messages)
    out.sound = sound_result
    return out
