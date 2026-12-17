"""Self-check on a synthetic dataset: grouped split, 1-epoch CPU train, ONNX export + onnxruntime parity.

    python test_train_lib.py            # random-init backbone, no download
    PANNS_PRETRAINED=1 python test_train_lib.py   # also checks the real PANNs checkpoint loads
Needs: torch numpy scikit-learn librosa onnx onnxruntime.
"""
import csv
import os
import sys
import tempfile
import wave

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import train_lib as tl  # noqa: E402


def make_dataset(root, rng):
    t_max = 6 * tl.SR
    gens = {
        "hum": lambda t: 0.5 * np.sin(2 * np.pi * rng.uniform(80, 120) * t),
        "hiss": lambda t: 0.3 * rng.standard_normal(len(t)),
        "knock": lambda t: 0.6 * np.sin(2 * np.pi * 900 * t) * (np.sin(2 * np.pi * rng.uniform(4, 8) * t) > 0.9),
    }
    rows = []
    for label, gen in gens.items():
        os.makedirs(os.path.join(root, label))
        for f in range(8):
            for seg in range(2):  # 2 segments per original file -> leakage would show up in the split
                n = int(rng.integers(tl.SR, t_max))
                x = np.clip(gen(np.arange(n) / tl.SR), -1, 1)
                rel = f"{label}/{label}_{f}_{seg}.wav"
                with wave.open(os.path.join(root, rel), "wb") as w:
                    w.setnchannels(1), w.setsampwidth(2), w.setframerate(tl.SR)
                    w.writeframes((x * 32767).astype("<i2").tobytes())
                rows.append({"path": rel, "label": label, "source": "synthetic",
                             "orig_file": f"{label}_{f}.wav", "license": "CC0"})
    with open(os.path.join(root, "manifest.csv"), "w", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=["path", "label", "source", "orig_file", "license"])
        w.writeheader()
        w.writerows(rows)


def test_end_to_end():
    import torch
    torch.manual_seed(0)
    rng = np.random.default_rng(0)
    with tempfile.TemporaryDirectory() as d:
        data = os.path.join(d, "data")
        make_dataset(data, rng)
        rows = tl.read_manifest(data)
        labels = sorted({r["label"] for r in rows})
        y = np.array([labels.index(r["label"]) for r in rows])
        groups = [r["orig_file"] for r in rows]
        tr, va, te = tl.grouped_split(y, groups, seed=0)
        sets = [{groups[i] for i in s} for s in (tr, va, te)]
        assert not (sets[0] & sets[1] or sets[0] & sets[2] or sets[1] & sets[2]), "group leakage"
        assert len(tr) + len(va) + len(te) == len(rows)
        print(f"split train/val/test = {len(tr)}/{len(va)}/{len(te)}")

        waves = [tl.read_wav(r["path"]) for r in rows]
        ds = lambda idx, train: tl.ClipDataset([waves[i] for i in idx], y[idx], train)  # noqa: E731
        model = tl.build_model(len(labels), pretrained=bool(os.environ.get("PANNS_PRETRAINED")), cache_dir=d)
        model, hist = tl.train(model, ds(tr, True), ds(va, False), epochs=1, batch_size=8, num_workers=0)
        m = tl.metrics(y[te], tl.predict(model, ds(te, False)).argmax(1), labels)
        print(m["report"])

        out = os.path.join(d, "out")
        path = tl.export_onnx(model, labels, out)
        stats = tl.verify_onnx(path, model, [waves[i] for i in te[:4]], len(labels))
        print(stats)
        assert open(os.path.join(out, "labels.txt")).read().split() == labels
        card = tl.write_model_card(os.path.join(out, "model_card.md"), labels, rows,
                                   {"train": tr, "val": va, "test": te}, m, stats, hist)
        assert "Macro-F1" in open(card).read()


if __name__ == "__main__":
    test_end_to_end()
    print("OK")
