"""AutoCare assistant API. Claude and the sound model are faked: no network, no model files."""

import io
import json
import wave
from datetime import UTC, datetime, timedelta
from types import SimpleNamespace

import numpy as np
import pytest

from app.core import clock
from app.core.config import get_settings
from app.core.db import get_db
from app.main import app
from app.modules.assistant import router, service, sound
from app.modules.assistant.schemas import SoundGuess, SoundResult
from app.seed import DEFAULT_DIR, load

V = "/api/v1"
URL = f"{V}/assistant/messages"


REPLY = {
    "reply": "Likely a **worn belt**.",
    "urgency": "soon",
    "topic": "engine",
    "suggestions": ["Only when cold"],
    "find_mechanic": True,
    "needs_location": False,
}


class FakeClaude:
    def __init__(self):
        self.calls = []
        self.messages = self
        self.text = json.dumps(REPLY)
        self.stop_reason = "end_turn"
        self.tool_calls = []  # inputs for find_mechanics, one per round, before the answer

    def create(self, **kwargs):
        # Copy: the service appends to the same list after the call.
        self.calls.append({**kwargs, "messages": list(kwargs["messages"])})
        if self.tool_calls:
            block = SimpleNamespace(
                type="tool_use",
                id=f"toolu_{len(self.calls)}",
                name="find_mechanics",
                input=self.tool_calls.pop(0),
            )
            return SimpleNamespace(stop_reason="tool_use", content=[block])
        return SimpleNamespace(
            stop_reason=self.stop_reason, content=[SimpleNamespace(type="text", text=self.text)]
        )


def wav(rate=16_000, channels=1, width=2, seconds=1.0):
    buf = io.BytesIO()
    with wave.open(buf, "wb") as w:
        w.setnchannels(channels)
        w.setsampwidth(width)
        w.setframerate(rate)
        w.writeframes(b"\x00" * int(rate * seconds) * channels * width)
    return buf.getvalue()


@pytest.fixture
def headers(client):
    res = client.post(
        f"{V}/auth/register",
        json={"full_name": "Ama", "email": "ama@example.com", "password": "Demo-pass-2026"},
    )
    assert res.status_code == 201, res.text
    return {"Authorization": f"Bearer {res.json()['access_token']}"}


@pytest.fixture
def claude(monkeypatch):
    fake = FakeClaude()
    monkeypatch.setattr(get_settings(), "anthropic_api_key", "test-key")
    monkeypatch.setattr(service, "_client", lambda key: fake)
    return fake


def test_text_only(client, headers, claude):
    history = [
        {"role": "assistant", "text": "Hi! How can I help?"},
        {"role": "user", "text": "My car squeals"},
        {"role": "assistant", "text": "When does it squeal?"},
    ]
    res = client.post(
        URL, headers=headers, data={"history": json.dumps(history), "text": "On cold starts"}
    )
    assert res.status_code == 200, res.text
    expected = {k: v for k, v in REPLY.items() if k != "topic"}  # admin statistics only
    assert res.json() == {**expected, "mechanics": [], "sound": None}
    sent = claude.calls[0]
    assert [m["role"] for m in sent["messages"]] == ["user", "assistant", "user"]
    assert sent["messages"][-1]["content"][-1]["text"] == "On cold starts"
    assert sent["system"][0]["cache_control"] == {"type": "ephemeral"}
    assert sent["output_config"]["format"] == service.REPLY_FORMAT
    assert "ama@example.com" not in json.dumps(sent)


def test_cut_off_reply_comes_back_as_plain_text(client, headers, claude):
    claude.text = '{"reply": "Likely a worn'
    res = client.post(URL, headers=headers, data={"text": "Squeal"})
    assert res.json()["reply"] == claude.text
    assert res.json()["urgency"] == "none" and res.json()["suggestions"] == []


def test_refusal_gets_the_fixed_reply(client, headers, claude):
    claude.stop_reason, claude.text = "refusal", ""
    res = client.post(URL, headers=headers, data={"text": "Squeal"})
    assert res.status_code == 200, res.text
    assert res.json() == {
        "reply": service.REFUSAL,
        "urgency": "none",
        "suggestions": [],
        "find_mechanic": False,
        "needs_location": False,
        "mechanics": [],
        "sound": None,
    }


@pytest.mark.parametrize("text", ["", json.dumps({**REPLY, "reply": "  "})])
def test_empty_reply_is_unavailable(client, headers, claude, text):
    claude.text = text
    res = client.post(URL, headers=headers, data={"text": "Squeal"})
    assert res.status_code == 503
    assert res.json()["error"]["code"] == "assistant_unavailable"


def test_suggestions_trimmed_to_three(client, headers, claude):
    claude.text = json.dumps({**REPLY, "suggestions": ["a", " ", "b", "c", "d"]})
    res = client.post(URL, headers=headers, data={"text": "Squeal"})
    assert res.json()["suggestions"] == ["a", "b", "c"]


def test_nothing_sent(client, headers, claude):
    res = client.post(URL, headers=headers, data={"history": "[]", "text": "  "})
    assert res.status_code == 422
    assert res.json()["error"]["code"] == "validation_error"


def test_malformed_history(client, headers, claude):
    res = client.post(URL, headers=headers, data={"history": '[{"role": "bot"}]', "text": "hi"})
    assert res.status_code == 422


def test_oversize_image(client, headers, claude):
    big = b"\xff\xd8\xff" + b"\x00" * (5 * 1024 * 1024)
    res = client.post(URL, headers=headers, files={"image": ("a.jpg", big, "image/jpeg")})
    assert res.status_code == 413
    assert res.json()["error"]["code"] == "file_too_large"


def test_image_sent_as_vision_input(client, headers, claude):
    png = b"\x89PNG\r\n\x1a\n" + b"\x00" * 10
    res = client.post(URL, headers=headers, files={"image": ("a.png", png, "image/png")})
    assert res.status_code == 200, res.text
    block = claude.calls[0]["messages"][-1]["content"][0]
    assert block["type"] == "image" and block["source"]["media_type"] == "image/png"


@pytest.mark.parametrize("bad", [wav(rate=44_100), wav(channels=2), b"not a wav"])
def test_bad_wav(client, headers, claude, bad):
    res = client.post(URL, headers=headers, files={"audio": ("a.wav", bad, "audio/wav")})
    assert res.status_code == 422
    assert res.json()["error"]["code"] == "invalid_audio"


def test_audio_with_classifier(client, headers, claude, monkeypatch):
    top = [
        SoundGuess(label="belt_squeal", confidence=0.8),
        SoundGuess(label="knock", confidence=0.1),
    ]
    monkeypatch.setattr(
        sound, "classify", lambda samples: SoundResult(label="belt_squeal", confidence=0.8, top=top)
    )
    res = client.post(URL, headers=headers, files={"audio": ("a.wav", wav(), "audio/wav")})
    assert res.status_code == 200, res.text
    assert res.json()["sound"]["label"] == "belt_squeal"
    assert len(res.json()["sound"]["top"]) == 2
    prompt = claude.calls[0]["messages"][-1]["content"][-1]["text"]
    assert "belt_squeal (80%)" in prompt and "knock (10%)" in prompt


def test_audio_without_model(client, headers, claude, monkeypatch, tmp_path):
    monkeypatch.setattr(get_settings(), "engine_sound_model_dir", str(tmp_path))
    res = client.post(URL, headers=headers, files={"audio": ("a.wav", wav(), "audio/wav")})
    assert res.status_code == 200, res.text
    assert res.json()["sound"] is None
    assert "no sound model result" in claude.calls[0]["messages"][-1]["content"][-1]["text"]


def test_missing_api_key(client, headers, monkeypatch):
    monkeypatch.setattr(get_settings(), "anthropic_api_key", "")
    res = client.post(URL, headers=headers, data={"text": "hi"})
    assert res.status_code == 503
    assert res.json()["error"]["code"] == "assistant_unavailable"


def test_unauthenticated(client, claude):
    assert client.post(URL, data={"text": "hi"}).status_code == 401


# --- find_mechanics -------------------------------------------------------------------


@pytest.fixture
def seeded(client):
    """The real seed at its reference time, as in test_mechanics.py."""
    session = next(app.dependency_overrides[get_db]())
    load(DEFAULT_DIR, session.get_bind(), demo=True)
    app.dependency_overrides[clock.now] = lambda: datetime(2026, 11, 23, 8, 0, tzinfo=UTC)
    yield
    session.close()


def tool_results(call):
    return [b for b in call["messages"][-1]["content"] if b.get("type") == "tool_result"]


def test_tool_round_trip_by_neighbourhood(client, headers, claude, seeded):
    claude.tool_calls = [
        {"service": "brake_service", "neighbourhood": "Osu", "use_device_location": False}
    ]
    res = client.post(
        URL, headers=headers, data={"text": "Find me a mechanic for my brakes in Osu"}
    )
    assert res.status_code == 200, res.text
    body = res.json()
    assert [m["id"] for m in body["mechanics"]] == ["M01", "M02"]  # checked first, as in search
    assert body["mechanics"][0] == {
        "id": "M01",
        "name": body["mechanics"][0]["name"],
        "neighbourhood": "Osu",
        "distance_km": 0.0,
        "availability": "available",
        "service": "Brake inspection and repair",
        "assessed_for_service": True,
        "is_demo": True,
    }
    assert body["needs_location"] is False
    first, second = claude.calls
    tool = first["tools"][0]
    assert tool["name"] == "find_mechanics" and tool["strict"] is True
    assert "brake_service" in tool["input_schema"]["properties"]["service"]["enum"]
    assert "ev_high_voltage" not in tool["input_schema"]["properties"]["service"]["enum"]
    [result] = tool_results(second)
    assert result["tool_use_id"] == "toolu_1" and result["is_error"] is False
    assert "Brake inspection" in result["content"]
    assert second["messages"][-2]["role"] == "assistant"  # the tool_use turn is kept


def test_near_me_without_location_needs_location(client, headers, claude, seeded):
    claude.tool_calls = [{"service": "brake_service", "use_device_location": True}]
    res = client.post(URL, headers=headers, data={"text": "Find a mechanic near me"})
    assert res.status_code == 200, res.text
    assert res.json()["needs_location"] is True and res.json()["mechanics"] == []
    [result] = tool_results(claude.calls[1])
    assert result["is_error"] is True and "no_device_location" in result["content"]


def test_model_can_ask_for_location_without_calling_the_tool(client, headers, claude, seeded):
    claude.text = json.dumps({**REPLY, "needs_location": True})
    res = client.post(URL, headers=headers, data={"text": "Mechanic in my area?"})
    assert res.json()["needs_location"] is True


def test_location_supplied_searches_by_device(client, headers, claude, seeded, caplog):
    claude.tool_calls = [{"service": "brake_service", "use_device_location": True}]
    claude.text = json.dumps({**REPLY, "needs_location": True})  # ignored: location was shared
    res = client.post(
        URL,
        headers=headers,
        data={"text": "Find a mechanic near me", "lat": "5.556", "lng": "-0.182"},
    )
    assert res.status_code == 200, res.text
    body = res.json()
    assert [m["id"] for m in body["mechanics"]] == ["M01", "M02"]
    assert body["needs_location"] is False
    sent = json.dumps(claude.calls, default=str)
    assert "5.556" not in sent and "-0.182" not in sent  # coordinates never go to Anthropic
    assert service.LOCATION_NOTE in claude.calls[0]["messages"][-1]["content"][-1]["text"]
    assert "5.556" not in caplog.text


def test_half_a_location_is_rejected(client, headers, claude):
    res = client.post(URL, headers=headers, data={"text": "near me", "lat": "5.5"})
    assert res.status_code == 422


def test_no_results(client, headers, claude, seeded):
    claude.tool_calls = [
        {"service": "suspension_steering", "neighbourhood": "Osu", "use_device_location": False}
    ]
    res = client.post(URL, headers=headers, data={"text": "Steering mechanic in Osu"})
    assert res.status_code == 200, res.text
    assert res.json()["mechanics"] == []
    [result] = tool_results(claude.calls[1])
    assert json.loads(result["content"])["mechanics"] == []
    assert "unavailable" in json.loads(result["content"])["message"]


def test_unknown_neighbourhood_goes_back_to_the_model(client, headers, claude, seeded):
    claude.tool_calls = [
        {"service": "brake_service", "neighbourhood": "Osuu", "use_device_location": False}
    ]
    client.post(URL, headers=headers, data={"text": "Brakes, Osuu"})
    [result] = tool_results(claude.calls[1])
    assert result["is_error"] is True
    assert json.loads(result["content"])["error"] == "unknown_neighbourhood"
    assert "Osu" in json.loads(result["content"])["suggestions"]


def test_tool_loop_is_capped(client, headers, claude, seeded):
    call = {"service": "brake_service", "neighbourhood": "Osu", "use_device_location": False}
    claude.tool_calls = [call] * service.MAX_TOOL_ROUNDS
    res = client.post(URL, headers=headers, data={"text": "Brakes in Osu"})
    assert res.status_code == 200, res.text
    assert len(claude.calls) == service.MAX_TOOL_ROUNDS + 1
    assert [c["tool_choice"]["type"] for c in claude.calls] == ["auto"] * 3 + ["none"]
    assert len(res.json()["mechanics"]) == 2


def test_fit_loops_and_center_crops():
    x = np.arange(6, dtype=np.float32)
    assert sound.fit(x, 4).tolist() == [1, 2, 3, 4]
    assert sound.fit(x, 8).tolist() == [0, 1, 2, 3, 4, 5, 0, 1]
    assert sound.fit(x, None) is x


def test_no_safe_to_drive_verdict():
    # R-12: the model can't call a car safe to drive (review of #236).
    assert service.REPLY_FORMAT["schema"]["properties"]["urgency"]["enum"] == [
        "none",
        "soon",
        "stop",
    ]


def test_daily_cap_per_driver(client, headers, claude):
    start = datetime(2026, 12, 17, 8, 0, tzinfo=UTC)
    app.dependency_overrides[clock.now] = lambda: start
    for _ in range(router.DAILY_LIMIT):
        assert client.post(URL, headers=headers, data={"text": "Squeal"}).status_code == 200
    calls = len(claude.calls)

    res = client.post(URL, headers=headers, data={"text": "Squeal"})
    assert res.status_code == 429
    assert res.json()["error"]["code"] == "daily_limit"
    assert "tomorrow" in res.json()["error"]["message"]
    assert len(claude.calls) == calls  # no model call once capped

    # Another driver still has their own 30.
    other = client.post(
        f"{V}/auth/register",
        json={"full_name": "Kofi", "email": "kofi@example.com", "password": "Demo-pass-2026"},
    ).json()["access_token"]
    other_headers = {"Authorization": f"Bearer {other}"}
    assert client.post(URL, headers=other_headers, data={"text": "Hi"}).status_code == 200

    # 24 hours after the first message, the window has moved on.
    app.dependency_overrides[clock.now] = lambda: start + router.DAY + timedelta(seconds=1)
    assert client.post(URL, headers=headers, data={"text": "Squeal"}).status_code == 200


def test_failed_calls_do_not_count(client, headers, claude):
    claude.text = ""  # 503 assistant_unavailable
    for _ in range(router.DAILY_LIMIT + 1):
        assert client.post(URL, headers=headers, data={"text": "Squeal"}).status_code == 503
    claude.text = json.dumps(REPLY)
    assert client.post(URL, headers=headers, data={"text": "Squeal"}).status_code == 200
