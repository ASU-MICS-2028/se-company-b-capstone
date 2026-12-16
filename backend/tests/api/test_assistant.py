"""AutoCare assistant API. Claude and the sound model are faked: no network, no model files."""

import io
import json
import wave
from types import SimpleNamespace

import numpy as np
import pytest

from app.core.config import get_settings
from app.modules.assistant import service, sound
from app.modules.assistant.schemas import SoundGuess, SoundResult

V = "/api/v1"
URL = f"{V}/assistant/messages"


REPLY = {
    "reply": "Likely a **worn belt**.",
    "urgency": "safe",
    "suggestions": ["Only when cold"],
    "find_mechanic": True,
}


class FakeClaude:
    def __init__(self):
        self.calls = []
        self.messages = self
        self.text = json.dumps(REPLY)

        self.stop_reason = "end_turn"

    def create(self, **kwargs):
        self.calls.append(kwargs)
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
    assert res.json() == {**REPLY, "sound": None}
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


def test_fit_loops_and_center_crops():
    x = np.arange(6, dtype=np.float32)
    assert sound.fit(x, 4).tolist() == [1, 2, 3, 4]
    assert sound.fit(x, 8).tolist() == [0, 1, 2, 3, 4, 5, 0, 1]
    assert sound.fit(x, None) is x
