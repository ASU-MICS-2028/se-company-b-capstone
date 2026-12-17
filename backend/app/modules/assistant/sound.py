"""Engine-sound classifier: ``engine_sound.onnx`` + ``labels.txt`` from ENGINE_SOUND_MODEL_DIR.

Model contract: input float32 waveform [1, N] at 16 kHz mono in [-1, 1]; output class
probabilities [1, K] in ``labels.txt`` order. Missing files -> ``classify`` returns None.
"""

import io
import logging
import wave
from functools import lru_cache
from pathlib import Path

import numpy as np

from app.core.config import get_settings
from app.core.errors import ApiError
from app.modules.assistant.schemas import SoundGuess, SoundResult

log = logging.getLogger(__name__)

RATE = 16_000
MAX_SECONDS = 30


def decode_wav(data: bytes) -> np.ndarray:
    """16 kHz mono 16-bit PCM WAV -> float32 samples in [-1, 1]. Anything else -> 422."""
    try:
        with wave.open(io.BytesIO(data)) as w:
            channels, width, rate, frames = (
                w.getnchannels(),
                w.getsampwidth(),
                w.getframerate(),
                w.getnframes(),
            )
            if (channels, width, rate) != (1, 2, RATE):
                raise ApiError(422, "invalid_audio", "Audio must be 16 kHz mono 16-bit WAV")
            if frames > RATE * MAX_SECONDS:
                raise ApiError(422, "invalid_audio", f"Audio must be {MAX_SECONDS} s or shorter")
            raw = w.readframes(frames)
    except (wave.Error, EOFError) as exc:
        raise ApiError(422, "invalid_audio", "Audio is not a valid WAV file") from exc
    samples = np.frombuffer(raw[: len(raw) // 2 * 2], dtype="<i2").astype(np.float32) / 32768.0
    if samples.size == 0:
        raise ApiError(422, "invalid_audio", "Audio is empty")
    return samples


def fit(samples: np.ndarray, n: int | None) -> np.ndarray:
    """Loop or center-crop to n samples, as in training; n=None keeps the whole clip."""
    if n is None or samples.size == n:
        return samples
    if samples.size < n:
        samples = np.resize(samples, n)  # repeats the clip
    start = (samples.size - n) // 2
    return samples[start : start + n]


@lru_cache(maxsize=1)
def _load(model_dir: str):
    model, labels = Path(model_dir) / "engine_sound.onnx", Path(model_dir) / "labels.txt"
    if not (model.is_file() and labels.is_file()):
        log.info("Engine sound model not found in %s; sound classification is off", model_dir)
        return None
    import onnxruntime as ort  # only when a model exists

    session = ort.InferenceSession(str(model), providers=["CPUExecutionProvider"])
    names = [line.strip() for line in labels.read_text().splitlines() if line.strip()]
    dim = session.get_inputs()[0].shape[-1]
    return session, names, dim if isinstance(dim, int) else None


def classify(samples: np.ndarray) -> SoundResult | None:
    loaded = _load(get_settings().engine_sound_model_dir)
    if loaded is None:
        return None
    session, labels, n = loaded
    x = fit(samples, n).astype(np.float32)[np.newaxis, :]
    try:
        probs = np.asarray(session.run(None, {session.get_inputs()[0].name: x})[0]).reshape(-1)
    except Exception:  # a broken model must not break the chat
        log.exception("Engine sound model failed")
        return None
    best = np.argsort(probs)[::-1][: min(3, len(labels))]
    top = [SoundGuess(label=labels[i], confidence=float(np.clip(probs[i], 0, 1))) for i in best]
    return SoundResult(label=top[0].label, confidence=top[0].confidence, top=top)
