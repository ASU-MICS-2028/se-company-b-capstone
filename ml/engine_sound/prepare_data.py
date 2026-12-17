"""Download public car-sound datasets and turn them into one labelled WAV set.

    python prepare_data.py OUT_DIR [--sources a,b,...] [--max-per-label N]

Writes OUT_DIR/<label>/<source>__<id>.wav (16 kHz, mono, 16-bit PCM, 1-10 s)
and OUT_DIR/manifest.csv with columns path,label,source,orig_file,license.
`orig_file` groups segments cut from the same recording: split train/val on it.
Downloads are cached in OUT_DIR/_downloads. See docs/ml/engine-sound-datasets.md.
"""
import argparse
import csv
import os
import random
import re
import shutil
import sys
import tarfile
import zipfile
from collections import Counter
from pathlib import Path

import numpy as np

SR = 16000
MAX_SEC = 10.0
MIN_SEC = 1.0

HF_REPO = "RashmiKarunarathne/MyDataSet"
HF_REV = "07bb22b36e86762d9b06e3652ea00194b1b89cec"  # pinned so counts stay reproducible
ESC50_RAW = "https://raw.githubusercontent.com/karolpiczak/ESC-50/master/"
KAGGLE_DL = "https://www.kaggle.com/api/v1/datasets/download/"

# Native label -> taxonomy label. None (or missing) = drop the clip.
# Keys are lower-cased native labels.
ESC50_NOT_BACKGROUND = {"engine", "train", "airplane", "helicopter", "chainsaw", "hand_saw"}  # engine-like, ambiguous
ESC50_CLASSES = [
    "dog", "rooster", "pig", "cow", "frog", "cat", "hen", "insects", "sheep", "crow",
    "rain", "sea_waves", "crackling_fire", "crickets", "chirping_birds", "water_drops", "wind",
    "pouring_water", "toilet_flush", "thunderstorm", "crying_baby", "sneezing", "clapping",
    "breathing", "coughing", "footsteps", "laughing", "brushing_teeth", "snoring",
    "drinking_sipping", "door_wood_knock", "mouse_click", "keyboard_typing",
    "door_wood_creaks", "can_opening", "washing_machine", "vacuum_cleaner", "clock_alarm",
    "clock_tick", "glass_breaking", "church_bells", "car_horn", "siren", "fireworks",
    "engine", "train", "airplane", "helicopter", "chainsaw", "hand_saw",
]
LABEL_MAP = {
    "hf_engine": {
        "healthy": "normal",
        "misfire": "misfire",
        "tappet_issue": "lifter_tick",
        "belt_issue": "belt_squeal",
    },
    "kaggle_cardiag": {
        "normal_engine_idle": "normal",
        "normal_engine_startup": "normal",
        "normal_brakes": "normal",
        "serpentine_belt": "belt_squeal",
        "low_oil": "low_oil",
        "power_steering": "power_steering",
        "worn_out_brakes": "worn_brakes",
        "bad_ignition": "starting_problem",
        "dead_battery": "starting_problem",
        # the "combined/*" multi-fault folders are not listed -> dropped
    },
    "aimechanic": {
        "idling": "normal",
        "normal engine inside cabin": "normal",
        "background noise": "background",
        # "air leak", "oil cap off ..." : one engine, a handful of clips -> dropped
    },
    "esc50": {c: (None if c in ESC50_NOT_BACKGROUND else "background") for c in ESC50_CLASSES},
    "urbansound8k": {
        "engine_idling": "normal",
        "children_playing": "background", "dog_bark": "background", "street_music": "background",
        "siren": "background", "car_horn": "background", "gun_shot": "background",
        # air_conditioner, drilling, jackhammer: steady machine noise, too close to engines -> dropped
    },
}
LICENSES = {
    "hf_engine": "unspecified (HF dataset card states none) - research/education use only",
    "kaggle_cardiag": "Unknown (Kaggle); clips sourced from YouTube/Pond5 - do not redistribute",
    "aimechanic": "Apache-2.0",
    "esc50": "CC BY-NC 3.0",
    "urbansound8k": "CC BY-NC 4.0",
}
DEFAULT_SOURCES = "hf_engine,kaggle_cardiag,aimechanic,esc50"


def map_label(source, native):
    return LABEL_MAP[source].get(native.strip().lower())


def segment(y, sr=SR, max_sec=MAX_SEC, min_sec=MIN_SEC):
    """Cut into consecutive windows of max_sec; drop pieces shorter than min_sec."""
    step = int(max_sec * sr)
    return [y[i:i + step] for i in range(0, len(y), step) if len(y[i:i + step]) >= int(min_sec * sr)]


def load_audio(path, sr=SR):
    import librosa
    y, _ = librosa.load(str(path), sr=sr, mono=True)
    return y


def write_wav(path, y, sr=SR):
    import soundfile as sf
    sf.write(str(path), np.clip(y, -1.0, 1.0), sr, subtype="PCM_16")


def safe_id(s):
    return re.sub(r"[^A-Za-z0-9_-]+", "-", s).strip("-")[:80]


# ---------------------------------------------------------------- downloads

def download(url, dest, auth=None):
    import requests
    dest = Path(dest)
    if dest.exists():
        return dest
    dest.parent.mkdir(parents=True, exist_ok=True)
    with requests.get(url, stream=True, timeout=120, auth=auth) as r:
        r.raise_for_status()
        tmp = dest.with_suffix(dest.suffix + ".part")
        with open(tmp, "wb") as f:
            for chunk in r.iter_content(1 << 20):
                f.write(chunk)
    tmp.rename(dest)
    return dest


def extract(archive, dest):
    """Extract an untrusted archive into its own fresh directory, refusing path escapes."""
    dest = Path(dest)
    if dest.exists():
        return dest
    tmp = dest.with_name(dest.name + ".part")
    shutil.rmtree(tmp, ignore_errors=True)
    tmp.mkdir(parents=True)
    root = tmp.resolve()
    if zipfile.is_zipfile(archive):
        with zipfile.ZipFile(archive) as z:
            for m in z.namelist():
                if not (tmp / m).resolve().is_relative_to(root):
                    raise RuntimeError(f"unsafe path in {archive}: {m}")
            z.extractall(tmp)
    else:
        with tarfile.open(archive) as t:
            try:
                t.extractall(tmp, filter="data")
            except TypeError:  # python without tar filters
                for m in t.getmembers():
                    if not m.isfile() and not m.isdir() or not (tmp / m.name).resolve().is_relative_to(root):
                        raise RuntimeError(f"unsafe member in {archive}: {m.name}")
                t.extractall(tmp)
    tmp.rename(dest)
    return dest


def pick(items, cap, key):
    """Shuffle (seeded) and keep at most `cap` items per mapped label."""
    items = sorted(items)
    random.Random(0).shuffle(items)
    if not cap:
        return items
    seen, out = Counter(), []
    for it in items:
        lab = key(it)
        if lab and seen[lab] < cap:
            seen[lab] += 1
            out.append(it)
    return out


# ---------------------------------------------------------------- sources
# Each returns a list of (native_label, local_audio_path, orig_file_id).

def src_hf_engine(dl, cap):
    import requests
    api = f"https://huggingface.co/api/datasets/{HF_REPO}/tree/{HF_REV}/MyDataSet"
    names = [f["path"] for f in requests.get(api, timeout=60).json() if f["path"].endswith(".wav")]
    items = [(re.sub(r"_\d+$", "", Path(n).stem), n) for n in names]
    items = pick(items, cap, lambda it: map_label("hf_engine", it[0]))
    out = []
    for native, n in items:
        url = f"https://huggingface.co/datasets/{HF_REPO}/resolve/{HF_REV}/{n}"
        out.append((native, download(url, dl / "hf_engine" / Path(n).name), Path(n).stem))
    return out


def kaggle_zip(slug, dl):
    """Kaggle currently serves public datasets anonymously; fall back to API creds."""
    dest = dl / (slug.replace("/", "__") + ".zip")
    try:
        return download(KAGGLE_DL + slug, dest)
    except Exception as e:
        user, key = os.environ.get("KAGGLE_USERNAME"), os.environ.get("KAGGLE_KEY")
        if not (user and key):
            raise SkipSource(f"anonymous Kaggle download failed ({e}); set KAGGLE_USERNAME and KAGGLE_KEY to enable")
        return download(KAGGLE_DL + slug, dest, auth=(user, key))


def src_kaggle_cardiag(dl, cap):
    root = extract(kaggle_zip("malakragaie/car-diagnostics-dataset", dl), dl / "kaggle_cardiag")
    items = [(p.parent.name, p) for p in root.rglob("*") if p.suffix.lower() in (".wav", ".mp3", ".flac", ".ogg")]
    items = pick(items, cap, lambda it: map_label("kaggle_cardiag", it[0]))
    return [(native, p, kaggle_group(native, p.stem)) for native, p in items]


def kaggle_group(native, stem):
    """Every clip is a fixed 1.5/1.7 s chunk numbered in order (low_oil_1, low_oil_2, ...), i.e. cut
    from a few longer videos. Group consecutive numbers so neighbouring chunks share a split."""
    # ponytail: blocks of 10 guess the video boundaries; replace with real per-video ids if the author publishes them
    n = int(re.search(r"(\d+)$", stem).group(1)) if re.search(r"\d+$", stem) else 0
    return f"{native}/block{(n - 1) // 10:03d}"


def src_aimechanic(dl, cap):
    root = extract(kaggle_zip("eoinedge/ai-mechanic-engine-condition-audio-fault-finding", dl), dl / "aimechanic")
    items = [(p.name.split(".")[0].lower(), p) for p in root.rglob("*.wav")]
    items = pick(items, cap, lambda it: map_label("aimechanic", it[0]))
    return [(native, p, p.name.split(".ingestion")[0]) for native, p in items]


def src_esc50(dl, cap):
    import pandas as pd
    meta = pd.read_csv(download(ESC50_RAW + "meta/esc50.csv", dl / "esc50" / "esc50.csv"))
    items = list(zip(meta["category"], meta["filename"], meta["src_file"].astype(str)))
    items = pick(items, cap, lambda it: map_label("esc50", it[0]))
    # src_file = the Freesound clip several ESC-50 excerpts were cut from -> group key
    return [(cat, download(ESC50_RAW + "audio/" + fn, dl / "esc50" / fn), src) for cat, fn, src in items]


def src_urbansound8k(dl, cap):
    """6 GB download - opt-in only."""
    import pandas as pd
    tgz = download("https://zenodo.org/records/1203745/files/UrbanSound8K.tar.gz?download=1", dl / "UrbanSound8K.tar.gz")
    root = extract(tgz, dl / "urbansound8k") / "UrbanSound8K"
    meta = pd.read_csv(root / "metadata" / "UrbanSound8K.csv")
    items = [(c, str(root / "audio" / f"fold{fo}" / fn), str(fs)) for c, fo, fn, fs in
             zip(meta["class"], meta["fold"], meta["slice_file_name"], meta["fsID"])]
    items = pick(items, cap, lambda it: map_label("urbansound8k", it[0]))
    return [(c, Path(p), fs) for c, p, fs in items]


SOURCES = {
    "hf_engine": src_hf_engine,
    "kaggle_cardiag": src_kaggle_cardiag,
    "aimechanic": src_aimechanic,
    "esc50": src_esc50,
    "urbansound8k": src_urbansound8k,
}


class SkipSource(Exception):
    pass


# ---------------------------------------------------------------- main

def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("out_dir")
    ap.add_argument("--sources", default=DEFAULT_SOURCES, help=f"comma list from {','.join(SOURCES)}")
    ap.add_argument("--max-per-label", type=int, default=0,
                    help="max output segments per label (0 = no cap); also limits downloads")
    a = ap.parse_args(argv)

    out = Path(a.out_dir)
    dl = out / "_downloads"
    names = [s.strip() for s in a.sources.split(",") if s.strip()]
    for name in names:
        if name not in SOURCES:
            sys.exit(f"unknown source {name!r}; choose from {', '.join(SOURCES)}")
    jobs = []
    for name in names:
        print(f"[{name}] fetching ...", flush=True)
        try:
            items = SOURCES[name](dl, a.max_per_label)
        except SkipSource as e:
            print(f"[{name}] SKIPPED: {e}")
            continue
        jobs += [(name, native, path, orig) for native, path, orig in items if map_label(name, native)]
        print(f"[{name}] {len(items)} recordings")

    # Global seeded shuffle so a per-label cap draws from every source, not just the first one.
    random.Random(1).shuffle(jobs)
    rows, seg_count = [], Counter()
    for name, native, path, orig in jobs:
        label = map_label(name, native)
        if a.max_per_label and seg_count[label] >= a.max_per_label:
            continue
        try:
            y = load_audio(path)
        except Exception as e:
            print(f"[{name}] unreadable {path}: {e}")
            continue
        (out / label).mkdir(parents=True, exist_ok=True)
        for k, seg in enumerate(segment(y)):
            if a.max_per_label and seg_count[label] >= a.max_per_label:
                break
            rel = f"{label}/{name}__{safe_id(Path(path).stem)}_s{k}.wav"  # file stem: unique, orig_file may be shared
            write_wav(out / rel, seg)
            rows.append((rel, label, name, f"{name}/{orig}", LICENSES[name]))
            seg_count[label] += 1

    dupes = len(rows) - len({r[0] for r in rows})
    if dupes:
        sys.exit(f"{dupes} output paths collided; fix the file id scheme")
    with open(out / "manifest.csv", "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["path", "label", "source", "orig_file", "license"])
        w.writerows(rows)

    seg = Counter(r[1] for r in rows)
    rec = Counter(lab for lab, _ in {(r[1], r[3]) for r in rows})
    print(f"\n{'label':<18}{'segments':>9}{'recordings':>12}")
    for lab in sorted(seg):
        print(f"{lab:<18}{seg[lab]:>9}{rec[lab]:>12}")
    print(f"{'TOTAL':<18}{sum(seg.values()):>9}{sum(rec.values()):>12}\nmanifest: {out / 'manifest.csv'}")


if __name__ == "__main__":
    main()
