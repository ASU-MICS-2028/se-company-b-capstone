# Engine sound classifier (engine_sound.onnx)

Classifies 5 s of car/engine audio for the AutoCare chatbot; top labels are passed to an LLM.

## Interface

- Input `waveform`: float32 [1, 80000] raw waveform, 16000 Hz mono, values in [-1, 1] (5 s; loop shorter recordings, center-crop longer ones).
- Output `probs`: float32 [1, 9] softmax probabilities, order = labels.txt.
- All preprocessing (STFT, log-mel) is inside the graph.
- Size 15.4 MB; CPU latency ~13 ms (onnxruntime, measured on the training machine).

## Model

PANNs MobileNetV2 (AudioSet-pretrained, Kong et al. 2020, CC BY 4.0 weights) fine-tuned end to end with a new softmax head. Log-mel 64 bins, 32 ms window / 10 ms hop. Training: random 5 s crops, balanced sampling, label smoothing 0.1, gain / noise / +-10% speed augmentation, early stopping on val macro-F1 (best epoch 24 of 30).

## Data

Split grouped by `orig_file` (no segment of one recording in two splits), stratified by label.

| source | license | clips |
|---|---|---|
| aimechanic | Apache-2.0 | 48 |
| esc50 | CC BY-NC 3.0 | 266 |
| hf_engine | unspecified (HF dataset card states none) - research/education use only | 309 |
| kaggle_cardiag | Unknown (Kaggle); clips sourced from YouTube/Pond5 - do not redistribute | 772 |

| label | train | val | test |
|---|---|---|---|
| background | 211 | 37 | 52 |
| belt_squeal | 131 | 7 | 37 |
| lifter_tick | 51 | 10 | 13 |
| low_oil | 77 | 20 | 10 |
| misfire | 84 | 16 | 15 |
| normal | 212 | 48 | 40 |
| power_steering | 99 | 20 | 10 |
| starting_problem | 82 | 17 | 20 |
| worn_brakes | 40 | 36 | 0 |

## Test metrics (held-out grouped split)

Macro-F1: **0.713**  Accuracy: 0.807

| label | precision | recall | F1 | support |
|---|---|---|---|---|
| background | 0.803 | 0.942 | 0.867 | 52 |
| belt_squeal | 1.000 | 0.946 | 0.972 | 37 |
| lifter_tick | 0.857 | 0.923 | 0.889 | 13 |
| low_oil | 0.538 | 0.700 | 0.609 | 10 |
| misfire | 0.824 | 0.933 | 0.875 | 15 |
| normal | 0.750 | 0.525 | 0.618 | 40 |
| power_steering | 0.818 | 0.900 | 0.857 | 10 |
| starting_problem | 0.923 | 0.600 | 0.727 | 20 |
| worn_brakes | 0.000 | 0.000 | 0.000 | 0 |

Confusion matrix (rows = true, cols = predicted):

| true \ pred | background | belt_squeal | lifter_tick | low_oil | misfire | normal | power_steering | starting_problem | worn_brakes |
|---|---|---|---|---|---|---|---|---|---|
| background | 49 | 0 | 0 | 0 | 0 | 2 | 0 | 1 | 0 |
| belt_squeal | 0 | 35 | 0 | 0 | 0 | 2 | 0 | 0 | 0 |
| lifter_tick | 0 | 0 | 12 | 0 | 1 | 0 | 0 | 0 | 0 |
| low_oil | 0 | 0 | 2 | 7 | 0 | 1 | 0 | 0 | 0 |
| misfire | 0 | 0 | 0 | 0 | 14 | 1 | 0 | 0 | 0 |
| normal | 9 | 0 | 0 | 3 | 2 | 21 | 1 | 0 | 4 |
| power_steering | 0 | 0 | 0 | 0 | 0 | 0 | 9 | 0 | 1 |
| starting_problem | 3 | 0 | 0 | 3 | 0 | 1 | 1 | 12 | 0 |
| worn_brakes | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

## Known limits

- Trained on small public datasets; recordings differ from real phone captures (mic, distance, cabin vs. engine bay, wind). Expect lower accuracy in the field than the test numbers above.
- Closed-set classifier: it always picks one of the labels above, even for audio that is not an engine. Treat low top-1 probability as 'uncertain' and let the LLM say so.
- Sees only the central 5 s of a recording; intermittent noises outside that window are missed.
- Labels with few source recordings have unreliable per-class metrics (see support column).
- Not a diagnostic tool: outputs are hints for the chatbot, not a mechanic's verdict.
