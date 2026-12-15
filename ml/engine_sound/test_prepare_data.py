"""Offline self-check: python test_prepare_data.py  (or pytest). Synthetic audio only."""
import tempfile
from pathlib import Path

import numpy as np
import soundfile as sf

import prepare_data as p


def test_segment():
    y = np.zeros(int(25.5 * p.SR), dtype=np.float32)  # 10 + 10 + 5.5 s
    assert [len(s) / p.SR for s in p.segment(y)] == [10.0, 10.0, 5.5]
    y = np.zeros(int(10.5 * p.SR), dtype=np.float32)  # 0.5 s tail is dropped
    assert [len(s) / p.SR for s in p.segment(y)] == [10.0]
    assert p.segment(np.zeros(int(0.9 * p.SR), dtype=np.float32)) == []


def test_resample_mono_pcm16():
    with tempfile.TemporaryDirectory() as d:
        src, dst = Path(d) / "in.wav", Path(d) / "out.wav"
        t = np.arange(int(2.0 * 44100)) / 44100
        tone = 0.5 * np.sin(2 * np.pi * 440 * t)
        sf.write(src, np.stack([tone, tone], axis=1), 44100)  # stereo 44.1 kHz
        y = p.load_audio(src)
        assert y.ndim == 1 and abs(len(y) - 2 * p.SR) <= 1
        p.write_wav(dst, y)
        info = sf.info(dst)
        assert (info.samplerate, info.channels, info.subtype) == (16000, 1, "PCM_16")


def test_label_mapping():
    assert p.map_label("hf_engine", "tappet_issue") == "lifter_tick"
    assert p.map_label("kaggle_cardiag", "Dead_Battery") == "starting_problem"
    assert p.map_label("kaggle_cardiag", "no oil_serpentine belt") is None  # multi-fault dropped
    assert p.map_label("esc50", "rain") == "background"
    assert p.map_label("esc50", "engine") is None
    assert p.map_label("aimechanic", "air leak") is None
    taxonomy = {"normal", "misfire", "belt_squeal", "lifter_tick", "low_oil", "power_steering",
                "worn_brakes", "starting_problem", "background"}
    used = {v for m in p.LABEL_MAP.values() for v in m.values() if v}
    assert used <= taxonomy, used - taxonomy
    assert set(p.LABEL_MAP) == set(p.SOURCES) == set(p.LICENSES)
    # neighbouring Kaggle chunks share a group, so they can't straddle train/val
    assert p.kaggle_group("low_oil", "low_oil_1") == p.kaggle_group("low_oil", "low_oil_10")
    assert p.kaggle_group("low_oil", "low_oil_10") != p.kaggle_group("low_oil", "low_oil_11")


if __name__ == "__main__":
    for name, fn in list(globals().items()):
        if name.startswith("test_"):
            fn()
            print("ok", name)
