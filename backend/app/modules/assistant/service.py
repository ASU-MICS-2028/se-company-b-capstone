"""Build the Claude request and call it. Nothing here logs message text, images or audio,
and no user identity is sent to Anthropic."""

import base64
import json
import logging
from functools import lru_cache

import anthropic

from app.core.config import get_settings
from app.core.errors import ApiError
from app.modules.assistant.schemas import MAX_TURNS, AssistantReply, SoundResult, Turn

log = logging.getLogger(__name__)

MAX_TOKENS = 1024

# Structured output: the app renders urgency, suggestions and the mechanic button natively.
REPLY_FORMAT = {
    "type": "json_schema",
    "schema": {
        "type": "object",
        "properties": {
            "reply": {"type": "string"},
            "urgency": {"type": "string", "enum": ["none", "safe", "soon", "stop"]},
            "suggestions": {"type": "array", "items": {"type": "string"}},
            "find_mechanic": {"type": "boolean"},
        },
        "required": ["reply", "urgency", "suggestions", "find_mechanic"],
        "additionalProperties": False,
    },
}
REFUSAL = "Sorry, I can't help with that. Ask me about your car and I'll do my best."

SYSTEM_PROMPT = """\
You are the AutoCare assistant inside Nkenten AutoCare, an app for car owners in Ghana.
You help drivers understand car problems and decide what to do next.

How to answer:
- Be friendly and use plain language. Avoid jargon; if you must use a technical term, explain it.
- The reply is read on a small phone screen. Keep it under about 120 words.
- Formatting: one or two short sentences, then causes or steps as lines starting with "- ",
  one idea per line. "**bold**" for a few key words. No headings, tables, links, numbered
  lists or emoji.
- If the problem is unclear, ask one or two clarifying questions (for example: when does it
  happen, cold or warm engine, any warning lights, any smell or smoke, recent repairs).
- When you have enough to go on, list the likely causes from most to least likely, then say
  what is safe for the driver to do now and what they should not try themselves.
- Think about local conditions where relevant: heat, dust, rough roads, traffic, fuel quality.

The other fields:
- urgency: "stop" for signs such as brake failure, overheating with steam, a red oil-pressure
  light, smoke or fuel smell, or loud knocking; "soon" when it needs a mechanic but can be
  driven gently; "safe" when it is safe to drive; "none" while you are still asking questions.
  The app shows the urgency as a coloured label, so don't repeat it as a heading in the reply.
- suggestions: up to 3 short answers the driver might tap next, written as the driver
  (for example "Only when cold", "The light is red"). Empty when nothing fits.
- find_mechanic: true when the driver should see a mechanic; the app then offers a button
  to the Mechanics tab, where mechanics are checked.

Engine sounds:
- The app may run a small engine-sound model on a recording. Its result is a hint, not a
  diagnosis. Mention the confidence and never claim certainty from a sound alone.
- If the model's guess does not fit what the driver describes or shows, say so and rely on
  the description.

Photos: describe what you can actually see (warning lights, leaks, worn parts) and say when
the photo is not clear enough to tell.

You are not a replacement for a mechanic's inspection. Do not invent prices or part numbers.
"""


@lru_cache(maxsize=1)
def _client(api_key: str) -> anthropic.Anthropic:
    return anthropic.Anthropic(api_key=api_key, timeout=60, max_retries=2)


def anthropic_client() -> anthropic.Anthropic:
    key = get_settings().anthropic_api_key
    if not key:
        raise ApiError(503, "assistant_unavailable", "The assistant is not configured")
    return _client(key)


def sound_note(audio_sent: bool, sound: SoundResult | None) -> str | None:
    if not audio_sent:
        return None
    if sound is None:
        return "(The driver recorded the engine sound, but no sound model result is available.)"
    guesses = ", ".join(f"{g.label} ({g.confidence:.0%})" for g in sound.top)
    return f"(Engine sound model: top labels {guesses}. Treat this as a hint only.)"


def build_messages(
    history: list[Turn],
    text: str | None,
    image: tuple[str, bytes] | None,
    note: str | None,
) -> list[dict]:
    """Claude needs alternating turns starting with the user: drop leading assistant turns
    and merge neighbours with the same role."""
    content: list[dict] = []
    if image:
        media_type, data = image
        content.append(
            {
                "type": "image",
                "source": {
                    "type": "base64",
                    "media_type": media_type,
                    "data": base64.standard_b64encode(data).decode(),
                },
            }
        )
    words = "\n\n".join(t for t in (note, text) if t) or "(Photo attached.)"
    content.append({"type": "text", "text": words})

    messages: list[dict] = []
    for turn in history[-MAX_TURNS:]:
        if not turn.text.strip() or (not messages and turn.role == "assistant"):
            continue
        if messages and messages[-1]["role"] == turn.role:
            messages[-1]["content"][0]["text"] += "\n\n" + turn.text
        else:
            messages.append({"role": turn.role, "content": [{"type": "text", "text": turn.text}]})
    if messages and messages[-1]["role"] == "user":
        messages[-1]["content"].extend(content)
    else:
        messages.append({"role": "user", "content": content})
    return messages


def ask(messages: list[dict]) -> AssistantReply:
    client = anthropic_client()
    try:
        response = client.messages.create(
            model=get_settings().assistant_model,
            max_tokens=MAX_TOKENS,
            # Frozen system prompt with a cache breakpoint; volatile content is in messages.
            system=[
                {"type": "text", "text": SYSTEM_PROMPT, "cache_control": {"type": "ephemeral"}}
            ],
            # chat: short answers, low latency
            output_config={"effort": "low", "format": REPLY_FORMAT},
            messages=messages,
        )
    except anthropic.APIStatusError as exc:
        log.warning("Claude call failed with HTTP %s", exc.status_code)
        raise ApiError(503, "assistant_unavailable", "The assistant is busy, try again") from exc
    except anthropic.APIConnectionError as exc:
        log.warning("Claude call failed: %s", type(exc).__name__)
        raise ApiError(503, "assistant_unavailable", "The assistant is busy, try again") from exc
    if response.stop_reason == "refusal":
        return AssistantReply(reply=REFUSAL)
    raw = "".join(b.text for b in response.content if b.type == "text").strip()
    try:
        out = AssistantReply.model_validate(json.loads(raw))
    except ValueError:  # cut off at max_tokens: show what came back as plain text
        out = AssistantReply(reply=raw)
    out.reply = out.reply.strip()
    if not out.reply:
        raise ApiError(503, "assistant_unavailable", "The assistant is busy, try again")
    out.suggestions = [t.strip() for t in out.suggestions if t.strip()][:3]
    return out
