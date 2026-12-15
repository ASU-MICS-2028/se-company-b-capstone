# Engine sound data prep

Builds the training set for the AutoCare engine-sound classifier. The dataset survey, the taxonomy and the gaps are in
[docs/ml/engine-sound-datasets.md](../../docs/ml/engine-sound-datasets.md).

```bash
pip install -r requirements.txt          # already present in Colab
python prepare_data.py /content/engine_data --max-per-label 300
python test_prepare_data.py              # offline self-check, synthetic audio
```

Output: `OUT_DIR/<label>/<source>__<id>.wav` files (16 kHz mono PCM16, 1-10 s each) and `OUT_DIR/manifest.csv`
with the columns `path,label,source,orig_file,license`. Split train/val by `orig_file` (e.g.
`GroupShuffleSplit`), because segments cut from one recording share it. Downloads are cached in
`OUT_DIR/_downloads`.

Labels: `normal, misfire, belt_squeal, lifter_tick, low_oil, power_steering, worn_brakes, starting_problem, background`.
To change them, edit `LABEL_MAP` in `prepare_data.py`.

| `--sources` name | Dataset | License | Login |
|---|---|---|---|
| `hf_engine` (default) | huggingface.co/datasets/RashmiKarunarathne/MyDataSet | none stated | no |
| `kaggle_cardiag` (default) | kaggle.com/datasets/malakragaie/car-diagnostics-dataset | Unknown (YouTube/Pond5 clips) | no; falls back to `KAGGLE_USERNAME`/`KAGGLE_KEY`, skipped if both fail |
| `aimechanic` (default) | kaggle.com/datasets/eoinedge/ai-mechanic-engine-condition-audio-fault-finding | Apache-2.0 | same as above |
| `esc50` (default) | ESC-50 (karolpiczak/ESC-50 on GitHub) | CC BY-NC 3.0 | no |
| `urbansound8k` (opt-in, 6 GB) | zenodo.org/records/1203745 | CC BY-NC 4.0 | no |

The licences allow non-commercial training only. Never commit the audio or redistribute the prepared folder.
