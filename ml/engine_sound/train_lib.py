"""Engine-sound classifier: data split, training, evaluation and ONNX export.

Model: PANNs MobileNetV2 (AudioSet-pretrained, Kong et al. 2020) fine-tuned with a new
softmax head. The log-mel front-end is a conv1d STFT + mel matmul, so the whole pipeline
(raw 16 kHz waveform -> class probabilities) lives inside one ONNX graph.

PANNs was trained at 32 kHz with n_fft=1024 / hop=320 (32 ms / 10 ms). At 16 kHz we use
n_fft=512 / hop=160: same window/hop duration and the same 31.25 Hz bin spacing, so the
pretrained mel filterbank is simply its first 257 rows (0-8 kHz). The DFT of a 2x shorter
frame is 2x smaller, hence the +6.02 dB offset that keeps log-mel levels on the pretrained
scale. No resampling inside the graph.
"""
import copy
import csv
import os
import time
import urllib.request
import wave

import numpy as np
import torch
import torch.nn as nn
import torch.nn.functional as F

SR = 16000
CLIP_SECONDS = 5
N_SAMPLES = SR * CLIP_SECONDS  # 80000, the ONNX input length
N_FFT, HOP, N_MELS, FMIN, FMAX = 512, 160, 64, 50, 14000  # PANNs mel params (fmax for the 32 kHz bank)
PANNS_URL = "https://zenodo.org/record/3987831/files/MobileNetV2_mAP%3D0.383.pth?download=1"


# ----------------------------------------------------------------------------- data

def read_manifest(data_dir):
    """Rows of manifest.csv with `path` resolved to an absolute path."""
    with open(os.path.join(data_dir, "manifest.csv"), newline="") as f:
        rows = list(csv.DictReader(f))
    for r in rows:
        if not os.path.isabs(r["path"]):
            r["path"] = os.path.join(data_dir, r["path"])
    return rows


def read_wav(path):
    """16 kHz mono 16-bit PCM wav -> float32 in [-1, 1]."""
    with wave.open(path, "rb") as w:
        if w.getframerate() != SR or w.getnchannels() != 1 or w.getsampwidth() != 2:
            raise ValueError(f"{path}: expected 16 kHz mono 16-bit, got "
                             f"{w.getframerate()} Hz, {w.getnchannels()} ch, {8 * w.getsampwidth()} bit")
        return np.frombuffer(w.readframes(w.getnframes()), dtype="<i2").astype(np.float32) / 32768.0


def grouped_split(labels, groups, val_frac=0.15, test_frac=0.15, seed=0):
    """Train/val/test index arrays; no orig_file appears in two splits, label-stratified where possible."""
    from sklearn.model_selection import StratifiedGroupKFold

    labels, groups = np.asarray(labels), np.asarray(groups)

    def take(sub, frac):
        k = min(max(2, round(1 / frac)), len(set(groups[sub])))
        sgkf = StratifiedGroupKFold(n_splits=k, shuffle=True, random_state=seed)
        keep, held = next(sgkf.split(sub, labels[sub], groups[sub]))
        return sub[keep], sub[held]

    trainval, test = take(np.arange(len(labels)), test_frac)
    train, val = take(trainval, val_frac / (1 - test_frac))
    return train, val, test


def fix_length(x, n=N_SAMPLES, rng=None):
    """Crop to n samples (centered when rng is None, random otherwise).

    Shorter clips are looped to n first, not zero-padded: the Kaggle clips are
    1.5 s, and padding would let the model learn "mostly silence" as the label.
    """
    if len(x) < n:
        x = np.resize(x, n)  # repeats x cyclically
    start = (len(x) - n) // 2 if rng is None else rng.integers(0, len(x) - n + 1)
    return x[start:start + n]


def augment(x, rng):
    """Light waveform augmentation: speed/pitch perturb, gain, background noise."""
    if rng.random() < 0.5:  # +-10% speed (resample => pitch and tempo shift together, like rpm change)
        f = rng.uniform(0.9, 1.1)
        x = np.interp(np.arange(0, len(x) - 1, f), np.arange(len(x)), x).astype(np.float32)
    x = x * 10 ** (rng.uniform(-6, 6) / 20)
    if rng.random() < 0.5:  # white or brown noise at 10-30 dB SNR
        noise = rng.standard_normal(len(x)).astype(np.float32)
        if rng.random() < 0.5:
            noise = np.cumsum(noise)
            noise -= noise.mean()
        p_sig = np.mean(x ** 2) + 1e-10
        x = x + noise * np.sqrt(p_sig / (np.mean(noise ** 2) + 1e-10) / 10 ** (rng.uniform(10, 30) / 10))
    return np.clip(x, -1, 1).astype(np.float32)


class ClipDataset(torch.utils.data.Dataset):
    def __init__(self, waves, y, train):
        self.waves, self.y, self.train = waves, y, train

    def __len__(self):
        return len(self.y)

    def __getitem__(self, i):
        x = self.waves[i]
        if self.train:  # torch RNG is seeded per worker/epoch, so augmentations differ across workers
            rng = np.random.default_rng(torch.randint(0, 2 ** 31, (1,)).item())
            x = fix_length(augment(x, rng), rng=rng)
        else:
            x = fix_length(x)
        return torch.from_numpy(np.ascontiguousarray(x, dtype=np.float32)), int(self.y[i])


# ----------------------------------------------------------------------------- model

class LogMel(nn.Module):
    """[B, N] waveform -> [B, 1, frames, 64] log-mel, PANNs/torchlibrosa compatible, ONNX-friendly."""

    def __init__(self):
        super().__init__()
        import librosa

        n = np.arange(N_FFT)
        k = np.arange(N_FFT // 2 + 1)[:, None]
        win = np.hanning(N_FFT + 1)[:-1]  # periodic hann, as scipy/librosa 'hann'
        ang = 2 * np.pi * k * n / N_FFT
        self.register_buffer("w_real", torch.tensor(np.cos(ang) * win, dtype=torch.float32)[:, None, :])
        self.register_buffer("w_imag", torch.tensor(-np.sin(ang) * win, dtype=torch.float32)[:, None, :])
        mel = librosa.filters.mel(sr=2 * SR, n_fft=2 * N_FFT, n_mels=N_MELS, fmin=FMIN, fmax=FMAX)
        self.register_buffer("mel", torch.tensor(mel[:, :N_FFT // 2 + 1].T, dtype=torch.float32))

    def forward(self, x):
        x = F.pad(x[:, None, :], (N_FFT // 2, N_FFT // 2), mode="reflect")
        re = F.conv1d(x, self.w_real, stride=HOP)
        im = F.conv1d(x, self.w_imag, stride=HOP)
        power = (re ** 2 + im ** 2).transpose(1, 2)  # [B, frames, 257]
        mel = torch.matmul(power, self.mel)
        return (10 * torch.log10(torch.clamp(mel, min=1e-10)) + 6.0206)[:, None]  # +6 dB: 32k->16k DFT scale


class InvertedResidual(nn.Module):
    """PANNs MobileNetV2 block (AvgPool instead of strided conv); layer indices match the checkpoint."""

    def __init__(self, inp, oup, stride, t):
        super().__init__()
        h = inp * t
        self.use_res = stride == 1 and inp == oup
        layers = [] if t == 1 else [nn.Conv2d(inp, h, 1, bias=False), nn.BatchNorm2d(h), nn.ReLU6(inplace=True)]
        layers += [nn.Conv2d(h, h, 3, 1, 1, groups=h, bias=False), nn.AvgPool2d(stride), nn.BatchNorm2d(h),
                   nn.ReLU6(inplace=True), nn.Conv2d(h, oup, 1, bias=False), nn.BatchNorm2d(oup)]
        self.conv = nn.Sequential(*layers)

    def forward(self, x):
        return x + self.conv(x) if self.use_res else self.conv(x)


class EngineSoundNet(nn.Module):
    """Waveform -> logits. Parameter names bn0/features/fc1 match the PANNs MobileNetV2 checkpoint."""

    def __init__(self, n_classes):
        super().__init__()
        self.frontend = LogMel()
        self.bn0 = nn.BatchNorm2d(N_MELS)
        feats = [nn.Sequential(nn.Conv2d(1, 32, 3, 1, 1, bias=False), nn.AvgPool2d(2),
                               nn.BatchNorm2d(32), nn.ReLU6(inplace=True))]
        c_in = 32
        for t, c, n, s in [[1, 16, 1, 1], [6, 24, 2, 2], [6, 32, 3, 2], [6, 64, 4, 2],
                           [6, 96, 3, 2], [6, 160, 3, 1], [6, 320, 1, 1]]:
            for i in range(n):
                feats.append(InvertedResidual(c_in, c, s if i == 0 else 1, t))
                c_in = c
        feats.append(nn.Sequential(nn.Conv2d(c_in, 1280, 1, bias=False), nn.BatchNorm2d(1280), nn.ReLU6(inplace=True)))
        self.features = nn.Sequential(*feats)
        self.fc1 = nn.Linear(1280, 1024)
        self.dropout = nn.Dropout(0.5)
        self.head = nn.Linear(1024, n_classes)

    def forward(self, wav):
        x = self.frontend(wav)                                   # [B, 1, T, 64]
        x = self.bn0(x.transpose(1, 3)).transpose(1, 3)
        x = self.features(x).mean(dim=3)                         # [B, 1280, T']
        x = x.max(dim=2).values + x.mean(dim=2)
        x = F.relu(self.fc1(x))
        return self.head(self.dropout(x))

    def load_panns(self, ckpt_path):
        sd = torch.load(ckpt_path, map_location="cpu", weights_only=False)["model"]
        ours = self.state_dict()
        sd = {k: v for k, v in sd.items() if k.split(".")[0] in ("bn0", "features", "fc1")}
        missing = [k for k in ours if k.split(".")[0] in ("bn0", "features", "fc1") and k not in sd]
        bad = [k for k, v in sd.items() if k not in ours or ours[k].shape != v.shape]
        if missing or bad:
            raise RuntimeError(f"PANNs checkpoint mismatch: missing={missing[:5]} bad={bad[:5]}")
        self.load_state_dict(sd, strict=False)
        return self


def build_model(n_classes, pretrained=True, cache_dir="."):
    """pretrained=False gives a randomly initialised backbone (offline tests)."""
    model = EngineSoundNet(n_classes)
    if pretrained:
        path = os.path.join(cache_dir, "panns_MobileNetV2.pth")
        if not os.path.exists(path):
            urllib.request.urlretrieve(PANNS_URL, path)
        model.load_panns(path)
    return model


class WithSoftmax(nn.Module):
    def __init__(self, model):
        super().__init__()
        self.model = model

    def forward(self, wav):
        return torch.softmax(self.model(wav), dim=-1)


# ----------------------------------------------------------------------------- train / eval

def train(model, train_ds, val_ds, epochs=30, batch_size=32, lr=1e-3, backbone_lr=1e-4,
          patience=8, device="cpu", num_workers=2, log=print):
    """Balanced-sampler fine-tuning; returns the model with the best val macro-F1 weights and a history."""
    y = np.asarray(train_ds.y)
    w = 1.0 / np.bincount(y, minlength=y.max() + 1)[y]
    sampler = torch.utils.data.WeightedRandomSampler(torch.tensor(w, dtype=torch.double), len(y), replacement=True)
    dl = torch.utils.data.DataLoader(train_ds, batch_size=batch_size, sampler=sampler,
                                     num_workers=num_workers, drop_last=len(y) > batch_size)
    head = list(model.head.parameters())
    backbone = [p for n, p in model.named_parameters() if not n.startswith("head.")]
    opt = torch.optim.AdamW([{"params": backbone, "lr": backbone_lr}, {"params": head, "lr": lr}], weight_decay=1e-4)
    sched = torch.optim.lr_scheduler.CosineAnnealingLR(opt, T_max=max(1, epochs * len(dl)))
    loss_fn = nn.CrossEntropyLoss(label_smoothing=0.1)
    model.to(device)
    best, best_state, bad_epochs, history = -1.0, None, 0, []
    for ep in range(epochs):
        model.train()
        t0, total = time.time(), 0.0
        for xb, yb in dl:
            xb, yb = xb.to(device), yb.to(device)
            loss = loss_fn(model(xb), yb)
            opt.zero_grad()
            loss.backward()
            opt.step()
            sched.step()
            total += loss.item() * len(yb)
        f1 = macro_f1(val_ds.y, predict(model, val_ds, device).argmax(1))
        history.append({"epoch": ep + 1, "train_loss": total / len(y), "val_macro_f1": f1})
        log(f"epoch {ep + 1}/{epochs} loss {total / len(y):.4f} val macro-F1 {f1:.3f} ({time.time() - t0:.0f}s)")
        if f1 > best:
            best, best_state, bad_epochs = f1, copy.deepcopy(model.state_dict()), 0
        else:
            bad_epochs += 1
            if bad_epochs >= patience:
                log(f"early stop, best val macro-F1 {best:.3f}")
                break
    model.load_state_dict(best_state)
    return model, history


@torch.no_grad()
def predict(model, ds, device="cpu", batch_size=32):
    """Softmax probabilities [n, K] on centered 5 s windows (same as the backend)."""
    model.eval().to(device)
    dl = torch.utils.data.DataLoader(ds, batch_size=batch_size, shuffle=False)
    return torch.cat([torch.softmax(model(xb.to(device)), -1).cpu() for xb, _ in dl]).numpy()


def macro_f1(y_true, y_pred):
    from sklearn.metrics import f1_score
    return float(f1_score(y_true, y_pred, average="macro", zero_division=0))


def metrics(y_true, y_pred, labels):
    from sklearn.metrics import classification_report, confusion_matrix
    idx = list(range(len(labels)))
    return {
        "report": classification_report(y_true, y_pred, labels=idx, target_names=labels, zero_division=0, digits=3),
        "report_dict": classification_report(y_true, y_pred, labels=idx, target_names=labels,
                                             zero_division=0, output_dict=True),
        "confusion": confusion_matrix(y_true, y_pred, labels=idx),
        "macro_f1": macro_f1(y_true, y_pred),
    }


# ----------------------------------------------------------------------------- export

def export_onnx(model, labels, out_dir, opset=17):
    """Writes engine_sound.onnx ([1, 80000] float32 waveform -> [1, K] probabilities) and labels.txt."""
    os.makedirs(out_dir, exist_ok=True)
    path = os.path.join(out_dir, "engine_sound.onnx")
    wrapped = WithSoftmax(copy.deepcopy(model).cpu().eval())
    dummy = torch.zeros(1, N_SAMPLES)
    kw = dict(input_names=["waveform"], output_names=["probs"], opset_version=opset)
    try:  # legacy TorchScript exporter: single file, stable for conv/matmul graphs
        torch.onnx.export(wrapped, (dummy,), path, dynamo=False, **kw)
    except TypeError:  # very old torch without the dynamo kwarg
        torch.onnx.export(wrapped, (dummy,), path, **kw)
    with open(os.path.join(out_dir, "labels.txt"), "w") as f:
        f.write("\n".join(labels) + "\n")
    return path


def verify_onnx(onnx_path, model, clips, n_labels, atol=1e-3, runs=10):
    # atol 1e-3: torch on a GPU (TF32/cuDNN) vs onnxruntime on CPU differ by ~5e-4 in probability.
    """Asserts ONNX == PyTorch on the given waveforms, fixed [1, 80000] input, probs sum to 1. Returns stats."""
    import onnx
    import onnxruntime as ort

    onnx.checker.check_model(onnx_path)
    sess = ort.InferenceSession(onnx_path, providers=["CPUExecutionProvider"])
    inp, out = sess.get_inputs()[0], sess.get_outputs()[0]
    assert list(inp.shape) == [1, N_SAMPLES], inp.shape
    model = copy.deepcopy(model).cpu().eval()
    max_diff = 0.0
    for c in clips:
        x = fix_length(np.asarray(c, dtype=np.float32))[None]
        p_onnx = sess.run(None, {inp.name: x})[0]
        with torch.no_grad():
            p_torch = torch.softmax(model(torch.from_numpy(x)), -1).numpy()
        assert p_onnx.shape == (1, n_labels), p_onnx.shape
        assert abs(p_onnx.sum() - 1) < 1e-4, p_onnx.sum()
        max_diff = max(max_diff, float(np.abs(p_onnx - p_torch).max()))
    assert max_diff < atol, f"ONNX/PyTorch max abs diff {max_diff} >= {atol}"
    x = np.zeros((1, N_SAMPLES), np.float32)
    sess.run(None, {inp.name: x})  # warm-up
    t0 = time.perf_counter()
    for _ in range(runs):
        sess.run(None, {inp.name: x})
    return {"input": inp.name, "output": out.name, "max_abs_diff": max_diff,
            "ms_per_inference": (time.perf_counter() - t0) / runs * 1000,
            "size_mb": os.path.getsize(onnx_path) / 1e6}


def write_model_card(path, labels, rows, splits, test_metrics, onnx_stats, history):
    """splits: {"train": idx, "val": idx, "test": idx} into rows."""
    lines = ["# Engine sound classifier (engine_sound.onnx)", "",
             "Classifies 5 s of car/engine audio for the AutoCare chatbot; top labels are passed to an LLM.", "",
             "## Interface", "",
             f"- Input `{onnx_stats['input']}`: float32 [1, {N_SAMPLES}] raw waveform, {SR} Hz mono, values in [-1, 1] "
             f"({CLIP_SECONDS} s; loop shorter recordings, center-crop longer ones).",
             f"- Output `{onnx_stats['output']}`: float32 [1, {len(labels)}] softmax probabilities, order = labels.txt.",
             "- All preprocessing (STFT, log-mel) is inside the graph.",
             f"- Size {onnx_stats['size_mb']:.1f} MB; CPU latency ~{onnx_stats['ms_per_inference']:.0f} ms "
             "(onnxruntime, measured on the training machine).", "",
             "## Model", "",
             "PANNs MobileNetV2 (AudioSet-pretrained, Kong et al. 2020, CC BY 4.0 weights) fine-tuned end to end with a "
             "new softmax head. Log-mel 64 bins, 32 ms window / 10 ms hop. Training: random 5 s crops, balanced "
             "sampling, label smoothing 0.1, gain / noise / +-10% speed augmentation, early stopping on val macro-F1 "
             f"(best epoch {max(history, key=lambda h: h['val_macro_f1'])['epoch']} of {len(history)}).", "",
             "## Data", "",
             "Split grouped by `orig_file` (no segment of one recording in two splits), stratified by label.", "",
             "| source | license | clips |", "|---|---|---|"]
    src = {}
    for r in rows:
        src.setdefault((r["source"], r["license"]), 0)
        src[(r["source"], r["license"])] += 1
    lines += [f"| {s} | {lic} | {n} |" for (s, lic), n in sorted(src.items())]
    lines += ["", "| label | train | val | test |", "|---|---|---|---|"]
    for lab in labels:
        cnt = [sum(rows[i]["label"] == lab for i in splits[s]) for s in ("train", "val", "test")]
        lines.append(f"| {lab} | {cnt[0]} | {cnt[1]} | {cnt[2]} |")
    rep = test_metrics["report_dict"]
    lines += ["", "## Test metrics (held-out grouped split)", "",
              f"Macro-F1: **{test_metrics['macro_f1']:.3f}**  Accuracy: {rep['accuracy']:.3f}", "",
              "| label | precision | recall | F1 | support |", "|---|---|---|---|---|"]
    for lab in labels:
        m = rep[lab]
        lines.append(f"| {lab} | {m['precision']:.3f} | {m['recall']:.3f} | {m['f1-score']:.3f} | {int(m['support'])} |")
    cm = test_metrics["confusion"]
    lines += ["", "Confusion matrix (rows = true, cols = predicted):", "",
              "| true \\ pred | " + " | ".join(labels) + " |", "|---" * (len(labels) + 1) + "|"]
    lines += [f"| {lab} | " + " | ".join(str(v) for v in cm[i]) + " |" for i, lab in enumerate(labels)]
    lines += ["", "## Known limits", "",
              "- Trained on small public datasets; recordings differ from real phone captures (mic, distance, cabin "
              "vs. engine bay, wind). Expect lower accuracy in the field than the test numbers above.",
              "- Closed-set classifier: it always picks one of the labels above, even for audio that is not an engine. "
              "Treat low top-1 probability as 'uncertain' and let the LLM say so.",
              "- Sees only the central 5 s of a recording; intermittent noises outside that window are missed.",
              "- Labels with few source recordings have unreliable per-class metrics (see support column).",
              "- Not a diagnostic tool: outputs are hints for the chatbot, not a mechanic's verdict.", ""]
    with open(path, "w") as f:
        f.write("\n".join(lines))
    return path
