# Engine / car-noise sound datasets

Survey for the AutoCare engine-sound classifier. A car owner records the engine; the model suggests a likely
fault for the chatbot. Every link below was checked on 2026-12-15 (HTTP 200, or the API answered). Clip counts
come from the hosts' file listings, not from the papers.

## Bottom line

There's no big, clean, permissively licensed public dataset of real car fault sounds. The usable data is
three small fault sets, all scraped from phone recordings or YouTube: a Hugging Face set, a Kaggle set and a
tiny Edge Impulse export. On top of those we can add generic "not an engine" audio from ESC-50 and
UrbanSound8K. That's enough for a prototype covering about 8 fault classes. A production model would need our
own recordings (see the Ghana plan below).

## Ranked datasets

| # | Dataset | Native classes (files) | Size / format | License | Download / login | Use |
|---|---------|------------------------|---------------|---------|------------------|-----|
| 1 | **Car Diagnostics Dataset** (Kaggle, Malak Ragaie) <https://www.kaggle.com/datasets/malakragaie/car-diagnostics-dataset> | braking: normal_brakes 77, worn_out_brakes 76; idle: normal_engine_idle 264, low_oil 107, power_steering 129, serpentine_belt 116, 4 "combined" multi-fault folders (437); startup: normal_engine_startup 61, bad_ignition 62, dead_battery 57. 1,386 files | 186 MB zip, WAV | **Unknown**. The description says the clips come from YouTube and Pond5 | Kaggle API. Anonymous download currently works (302 to a signed GCS URL). `KAGGLE_USERNAME`/`KAGGLE_KEY` are the fallback | **Core**: most classes and most clips |
| 2 | **RashmiKarunarathne/MyDataSet** (Hugging Face) <https://huggingface.co/datasets/RashmiKarunarathne/MyDataSet> | healthy 83, misfire 111, tappet_issue 68, belt_issue 59 (321 WAV) | 5-10 s phone recordings (Allion, Vios, Axio, Sunny, Alto...), ~100 MB | **None stated** | No login, direct `resolve/` URLs (pinned to revision `07bb22b`) | **Core**: the only real misfire and tappet data |
| 3 | **AI Mechanic** (Kaggle, eoinedge; FOSDEM 2022) <https://www.kaggle.com/datasets/eoinedge/ai-mechanic-engine-condition-audio-fault-finding> | idling, normal engine inside cabin, air leak, oil cap off, background noise (39 WAV) | 38 MB, Edge Impulse export | **Apache-2.0** | Kaggle, anonymous OK | Small top-up for normal and background. One BMW M54 engine with simulated faults, so the fault clips are dropped |
| 4 | **ESC-50** <https://github.com/karolpiczak/ESC-50> | 50 environmental classes × 40 clips (incl. `engine`, `car_horn`, `siren`) | 2,000 × 5 s, 44.1 kHz WAV, 600 MB | **CC BY-NC 3.0** | No login: GitHub raw, per file | **Background** class (45 non-engine-like classes) |
| 5 | **UrbanSound8K** <https://zenodo.org/records/1203745> | 10 urban classes incl. `engine_idling` (1,000 slices), `car_horn`, `siren`... 8,732 slices ≤ 4 s | 6 GB tar.gz | **CC BY-NC 4.0** | No login (Zenodo) | Optional (`--sources ...,urbansound8k`): more normal idle (street vehicles) and background. The download is heavy |
| 6 | **Google AudioSet** (strong + weak labels) <https://research.google.com/audioset/download_strong.html> | Ontology: Engine, Engine knocking, Engine starting, Idling, Accelerating/revving, Car, Vehicle... | 10 s YouTube clips | Labels CC BY 4.0. Audio is YouTube (copyright stays with the uploaders) | Labels open, audio needs `yt-dlp` (not in Colab by default), and some videos are gone | The **only real source of knocking**: ~338 strong-labelled clips (per the kwerimoto build, 322 still downloadable). Not scripted, see gaps |
| 7 | **MIMII** <https://zenodo.org/records/3384388> | fan / pump / slider / valve, normal vs abnormal | ~100 GB, 16 kHz 8-ch WAV, 10 s | **CC BY-SA 4.0** | No login (Zenodo) | Pretraining / anomaly-detection only: industrial machines, not cars |
| 8 | **ToyADMOS** <https://zenodo.org/records/3351307> (also re-hosted as `aegean-ai/engine-anomaly-detection-dataset` on HF) | toy car / toy conveyor / toy train, normal vs anomalous | tens of GB | NTT licence, **non-commercial** | No login | Pretraining only. Toy motors, not combustion engines |
| 9 | **OtoMobile** (Northwestern, DCASE 2019) <https://interactiveaudiolab.github.io/resources/datasets/otomobile.html>, Zenodo <https://zenodo.org/record/3382945> | 65 recordings, 12 failing-component diagnoses | tiny | Zenodo access is **restricted** (on request) | Request needed | Good labels but too small. Worth requesting for evaluation |
| 10 | **Activa 6G BS-VI engine audio** (IEEE DataPort) <https://ieee-dataport.org/documents/activa-6g-bs-vi-engine-audio-dataset-healthy-and-defective-samples> | 21 healthy, 6 defective, 30 s, 22.05 kHz | tiny | IEEE DataPort terms | IEEE account | Motor-scooter engine. Skip |

Checked and **rejected**:
- `HHoofs/car-noise` on HF has only 9 unlabelled clips.
- `joakes90/Auto_Engine_Classification` on HF (CC BY-SA 4.0) is YouTube IDs labelled by engine layout, not fault.
- `trungdev/procedural-engine-sounds` on HF (CC BY-NC 4.0) is synthetic.
- IDMT-ISA-ELECTRIC-ENGINE is electric motors.
- `ivanj0/audiodata` on Kaggle is a 3 GB general SFX set.
- The *kwerimoto-dataset* builder (<https://github.com/SUUNARAYMOND/kwerimoto-dataset>) merges #2, AudioSet knocking and a "Revix" set. Its own README says Revix `car_knocking` clips are synthetic, and the Revix data has no public URL.
- The "Sound-Based Vehicle Diagnostics" repo (amrrashed, MDPI *Machines* 13(4):258, 2025) lists 26 fault types but publishes no counts and no licence. Its sources are YouTube and Instagram links.

## Prior work (short)

- **OtoMechanic** (Morrison et al., DCASE 2019) does query-by-example: it matches a user recording to labelled failing-part sounds rather than training a classifier. That's a sensible UX fallback when the classifier isn't confident.
- **Fine-grained engine fault SED** (ACV Auctions, arXiv 2403.11037) uses 2,643 audio+vibration samples from 232 vehicle models with 10 fault event types, pretrained on a large weakly-labelled set. The data isn't released.
- **Engine fault detection by sound + ELM** (MDPI *Appl. Sci.* 14(15):6532, 2024) has 280 phone recordings in 6 classes and reaches about 92% accuracy with MFCC features. Data is available on request only.
- **AI Mechanic** (arXiv 2205.09667) uses a cascading CNN to predict vehicle attributes (fuel type, cylinders, ...) from engine audio.
- **Transfer learning is standard** for datasets this small. Freeze YAMNet (AudioSet, 16 kHz, 0.96 s frames, 1024-d embeddings) or PANNs CNN14 and train a small head; fine-tuning AST/BEATs is the heavier option. YAMNet's input format (16 kHz mono) is why this pipeline outputs 16 kHz.

## Proposed taxonomy (what the data supports)

Expected counts with the default sources (`hf_engine,kaggle_cardiag,aimechanic,esc50`), counted as **source
files** before segmenting into ≤ 10 s pieces. Every file is ≤ 10 s, so segments = files. Kaggle files are
1.5 s chunks of a few videos (see the caveat below), so labels that come only from Kaggle (`low_oil`,
`power_steering`, `worn_brakes`, `starting_problem`) have far fewer independent recordings than the count
shows: about count/10 groups.

| Label | From (native) | Recordings | Chatbot meaning |
|-------|---------------|-----------:|-----------------|
| `normal` | HF healthy 83, Kaggle normal_engine_idle 264 + normal_engine_startup 61 + normal_brakes 77, AI Mechanic idling/normal ~15 | ~500 | nothing abnormal heard |
| `misfire` | HF misfire 111 | 111 | rough/uneven idle, ignition or fuel |
| `belt_squeal` | HF belt_issue 59, Kaggle serpentine_belt 116 | 175 | serpentine/accessory belt or tensioner |
| `lifter_tick` | HF tappet_issue 68 | 68 | valve train / tappet tick |
| `low_oil` | Kaggle low_oil 107 | 107 | low oil level or pressure noise |
| `power_steering` | Kaggle power_steering 129 | 129 | power-steering pump whine |
| `worn_brakes` | Kaggle worn_out_brakes 76 | 76 | brake squeal/grind |
| `starting_problem` | Kaggle bad_ignition 62 + dead_battery 57 | 119 | crank/no-start (battery, starter, ignition) |
| `background` | ESC-50 45 non-engine classes ×40, AI Mechanic background noise | ~1,800 (cap it) | not an engine recording, ask to re-record |

Merged or dropped:
- `bad_ignition` and `dead_battery` are merged: about 60 clips each from a single source, and the user advice
  overlaps. Split them again once local data exists.
- Kaggle "combined" multi-fault folders are dropped because they're multi-label.
- AI Mechanic air leak / oil cap off are dropped: about 10 clips each from one engine.
- ESC-50 engine / train / airplane / helicopter / chainsaw / hand_saw are left out of `background`, so the
  model isn't taught that an engine is "not an engine".

**Not supported (gaps):**
- **Knocking** has no real public clips we can script. The options are AudioSet via `yt-dlp` (~320 clips) or
  local recordings.
- **Exhaust leak, bearing/pulley noise, CV joint clicking** have zero public clips.
- **Starter grind** isn't separable from the `starting_problem` data.

**Kaggle Car Diagnostics caveat (checked by downloading it):**
- Every clip is a fixed **1.5 s** (braking/idle) or **1.7 s** (startup) chunk, numbered in order
  (`low_oil_1`, `low_oil_2`, ...). The 107-264 "files" per class were therefore cut from a few longer videos,
  so the real number of independent recordings is far lower than the file count.
- The "combined" folders have exactly the same counts as the single-fault folders. They look like synthetic
  mixes, which is another reason to drop them.
- `prepare_data.py` groups blocks of 10 consecutive chunks into one `orig_file` to limit leakage, but that's a
  guess.
- The HF clips are 5-10 s and the Kaggle ones are 1.5 s. The trainer must crop or pad everything to the same
  window (e.g. 1.5 s crops, or YAMNet 0.96 s frames). Otherwise clip length leaks the label.

Every fault label except `normal` and `background` comes from **one or two scraped sources**, so expect
inflated validation scores (channel/recording-device shortcuts). Always split by `orig_file`, and if you can,
evaluate per source (train on one source, test on the other) for `normal` and `belt_squeal`, the two labels
that span both. Use `--max-per-label` (e.g. 300) to keep `background` and `normal` from swamping the rest.

## Licensing

For a non-commercial student project, *training* on all of the default sources is reasonable. **Redistributing**
the audio isn't OK:
- Kaggle Car Diagnostics has no licence and is sourced from YouTube/Pond5.
- The HF set states no licence.
- ESC-50 and UrbanSound8K are NC.

So never commit audio or publish the prepared folder. The manifest records the licence per clip. If the
product goes commercial, retrain on our own recordings plus Apache/CC-BY data only.

## Plan: local Ghanaian recordings

1. Partner with 3-5 fitting shops (Suame/Kumasi, Abossey Okai/Accra). The mechanic's diagnosis is the label,
   confirmed after the repair where possible.
2. Record with the same app the users will use (phone mic, 16 kHz+): 10-30 s at idle, plus a rev, plus a cold
   start if relevant. Note the make/model/year, where the phone was (bonnet open, 30 cm from the engine bay, or
   in the cabin) and the background noise.
3. Priority labels are the gaps and the common local faults: knocking, exhaust leak, bearing/pulley, CV joint,
   starter, belt, misfire, normal. Target ≥ 50 recordings per label from ≥ 20 different vehicles.
4. Store recordings as `OUT_DIR/<label>/local__<id>.wav` with `orig_file = vehicle id`, so splits stay
   vehicle-disjoint. Add a `local` source to `prepare_data.py` that reads a folder + CSV.
5. Get written consent (recordings can capture voices). Strip speech or mute non-engine sections before
   sharing.
