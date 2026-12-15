"""Build the Claude request and call it. Nothing here logs message text, images or audio,
and no user identity is sent to Anthropic."""

import base64
import logging
from functools import lru_cache

import anthropic

from app.core.config import get_settings
from app.core.errors import ApiError
from app.modules.assistant.schemas import MAX_TURNS, SoundResult, Turn

log = logging.getLogger(__name__)

MAX_TOKENS = 1024

SYSTEM_PROMPT = """\
You are the AutoCare assistant inside Nkenten AutoCare, an app for car owners in Ghana.
You help drivers understand car problems and decide what to do next.

How to answer:
- Be friendly and use plain language. Avoid jargon; if you must use a technical term, explain it.
- Keep replies short enough to read on a phone. Use short lists, not long essays.
- If the problem is unclear, ask one or two clarifying questions (for example: when does it
  happen, cold or warm engine, any warning lights, any smell or smoke, recent repairs).
- When you have enough to go on, give the likely causes ranked from most to least likely.
- Say what is safe for the driver to do now and what they should not try themselves.
- Always state the urgency clearly: "Safe to drive", "Drive gently to a mechanic soon", or
  "Stop driving now". Choose "Stop driving now" for signs such as brake failure, overheating
  with steam, a red oil-pressure light, smoke or fuel smell, or loud knocking.
- When a mechanic is needed, suggest finding a checked mechanic in the app's Mechanics tab.
- Think about local conditions where relevant: heat, dust, rough roads, traffic, fuel quality.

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


def ask(messages: list[dict]) -> str:
    client = anthropic_client()
    try:
        response = client.messages.create(
            model=get_settings().assistant_model,
            max_tokens=MAX_TOKENS,
            # Frozen system prompt with a cache breakpoint; volatile content is in messages.
            system=[
                {"type": "text", "text": SYSTEM_PROMPT, "cache_control": {"type": "ephemeral"}}
            ],
            output_config={"effort": "low"},  # chat: short answers, low latency
            messages=messages,
        )
    except anthropic.APIStatusError as exc:
        log.warning("Claude call failed with HTTP %s", exc.status_code)
        raise ApiError(503, "assistant_unavailable", "The assistant is busy, try again") from exc
    except anthropic.APIConnectionError as exc:
        log.warning("Claude call failed: %s", type(exc).__name__)
        raise ApiError(503, "assistant_unavailable", "The assistant is busy, try again") from exc
    if response.stop_reason == "refusal":
        return "Sorry, I can't help with that. Ask me about your car and I'll do my best."
    reply = "".join(b.text for b in response.content if b.type == "text").strip()
    if not reply:
        raise ApiError(503, "assistant_unavailable", "The assistant is busy, try again")
    return reply
