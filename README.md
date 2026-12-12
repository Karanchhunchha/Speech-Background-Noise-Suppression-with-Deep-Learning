# Speech Background Noise Suppression with Deep Learning

**MathWorks Excellence in Innovation — [Project #193](https://github.com/mathworks/MATLAB-Simulink-Challenge-Project-Hub)**

[![Open in MATLAB Online](https://www.mathworks.com/images/responsive/global/open-in-matlab-online.svg)](https://matlab.mathworks.com/open/github/v1?repo=Karanchhunchha/Speech-Background-Noise-Suppression-with-Deep-Learning)

![MATLAB](https://img.shields.io/badge/MATLAB-verified%20on%20R2026b-orange) ![Deep Learning Toolbox](https://img.shields.io/badge/Toolbox-Deep%20Learning-blue) ![Tests](https://img.shields.io/badge/tests-passing-brightgreen) ![License: MIT](https://img.shields.io/badge/License-MIT-yellow)

Clean speech in, background noise out. This project removes noise from
speech recordings with a **compact CNN** trained in MATLAB, and proves
every number it reports: three classical baselines, an 824-file held-out
test set, four objective metrics, a full test suite, and a one-command
reviewer self-check — [`verify_submission()`](#verify-it-yourself).

## Results at a glance

Full [VoiceBank-DEMAND](https://doi.org/10.7488/ds/2117) test set —
**824 files, two speakers never seen in training**. Higher is better
for SegSNR, STOI and SI-SDR; lower is better for LSD. This table is
generated from `reports/metrics_summary.csv` by
`tools/update_readme_results.m` — it is never typed by hand.



<!-- RESULTS:BEGIN -->
| Method | SegSNR (dB) | LSD (dB) | STOI | SI-SDR (dB) |
|---|---|---|---|---|
| Noisy | 1.52 | 14.50 | 0.920 | 8.45 |
| SpectralSubtraction | 2.08 | 13.60 | 0.921 | 8.87 |
| Wiener | 2.99 | 12.71 | 0.918 | 9.62 |
| LogMMSE | 2.82 | 12.72 | 0.919 | 9.52 |
| CNN | 5.63 | 11.90 | 0.919 | 14.20 |
| EnhanceSpeechPretrained | 0.87 | 10.24 | 0.928 | 5.50 |
<!-- RESULTS:END -->

![Results chart](reports/results_chart.png)

*Generated from the same CSV by `tools/make_results_chart.m` — all
six methods, including LogMMSE and EnhanceSpeechPretrained, are in the chart.
`EnhanceSpeechPretrained` is the Audio Toolbox pretrained
`enhanceSpeech` model included as a reference — not trained by us;
it has the best LSD and STOI in the table but the worst SegSNR
and SI-SDR.
Full report: `reports/EVALUATION.md`. Per-SNR breakdown:
`reports/metrics_by_snr.csv`. The CNN improves segmental SNR by
**+4.12 dB** over the noisy input and SI-SDR by **+5.76 dB**; its
STOI (0.919) sits 0.001 below the noisy input (0.920) — the previous
model's below-noisy STOI gap (−0.009, with the project's own
metrics) is nearly closed, at a small
segmental-SNR cost against that model (5.88 dB). Both models'
numbers are on record: see
[model selection](#how-the-shipped-model-was-chosen).* 

### How to read these metrics

| Metric | What it measures | Better |
|---|---|---|
| **SegSNR** (segmental SNR, dB) | Signal-to-noise ratio averaged over short frames; how much noise energy was removed relative to the clean reference | Higher |
| **LSD** (log-spectral distance, dB) | Distance between the enhanced and clean log-magnitude spectra; spectral distortion introduced | Lower |
| **STOI** (short-time objective intelligibility, 0–1) | Predicted speech intelligibility (Audio Toolbox `stoi`) | Higher |
| **SI-SDR** (scale-invariant signal-to-distortion ratio, dB) | Waveform fidelity to the clean reference, ignoring overall gain (Audio Toolbox `sisnr`) | Higher |
| **MOS** (mean opinion score, 1–5) | Human listeners' average quality rating in the blinded listening test below | Higher |

The CNN predicts an **ideal ratio mask (IRM)**: for each
time–frequency bin, the fraction of the noisy magnitude that is
speech. At inference the mask is **softened** — floored at 0.10
(never fully muting a bin) and raised to exponent 0.7 — an
operating point chosen on held-out validation speakers to trade a
little noise removal for less speech distortion. The enhanced
magnitude is resynthesised with the **noisy phase** (the original
recording's phase), the standard choice for mask-based systems.

## Hear it

| | File |
|---|---|
| Noisy input | [p232_001_noisy.wav](results/demo/p232_001_noisy.wav) |
| CNN output | [p232_001_cnn.wav](results/demo/p232_001_cnn.wav) |
| Wiener output | [p232_001_wiener.wav](results/demo/p232_001_wiener.wav) |

![Spectrogram comparison for sample p232_001](results/demo/p232_001_spectrograms.png)

*Top to bottom: noisy, spectral subtraction, Wiener, CNN. The noise
floor in the first panel is progressively removed — most completely
by the CNN. Regenerate everything with `demo_denoise()`.*

## Contents

- [Why this matters](#why-this-matters)
- [Quick start](#quick-start)
- [How it works](#how-it-works)
- [Toolboxes](#toolboxes)
- [Data — and why not DNS](#data--and-why-not-dns)
- [Evaluation](#evaluation)
- [Real-time behaviour](#real-time-behaviour)
- [How the shipped model was chosen](#how-the-shipped-model-was-chosen)
- [Repository layout](#repository-layout)
- [Literature](#literature)
- [Shipped model card](#shipped-model-card)
- [Reviewer FAQ](#reviewer-faq)
- [Limitations, stated plainly](#limitations-stated-plainly)
- [Verify it yourself](#verify-it-yourself)
- [AI assistance](#ai-assistance)
- [Citation, license, author](#citation-license-author)

## Why this matters

Background noise is the main reason speech fails in hearing aids,
calls and voice assistants. The brief asks for a deep-learning noise
suppressor built with the Deep Learning Toolbox, trained on a real
corpus, and validated with objective **and** subjective methods.
This repository does that — and adds the part most projects skip:
**every claim in it can be re-checked by a stranger in minutes.**

## Quick start

```matlab
% One entry point: tests + demo + evaluation, end to end
main()

% Full reproduction from scratch (download + train + evaluate)
main('Full', true)

% Reviewer self-check: products, tests, metric reproduction, hygiene
verify_submission()
```

Each stage also runs on its own: `run_all_tests()`,
`demo_denoise()`, `demo_realtime()`, `download_data()`,
`train_model()`, `evaluate_models()`.

**What to expect on a fresh clone (no downloads):** `main()` runs
the 48-test suite on the committed 8 sample pairs, regenerates the
demo audio/spectrograms, evaluates those 8 pairs (writing to
`reports/sample/`, never touching the committed 824-file reports),
and ends with `MAIN: pipeline finished (stage: all).` Verified
12 Dec 2026 in MATLAB Online R2026b (fresh clone, commit
`93e1e9d`): 48 passed / 0 failed / 0 incomplete, `main()`
printed `MAIN: pipeline finished`, and `verify_submission()`
reported PASSED WITH SKIPS (1 skipped: metric reproduction, needs dataset) (48 passed). The full 824-file evaluation needs
`download_data()` first and takes roughly half an hour on a
MATLAB Online CPU; `main('Full', true)` additionally retrains
and is the slow path (hours, not minutes).

## How it works

```mermaid
flowchart LR
    A["Noisy speech (.wav)"] --> B["STFT — stftFrames (Signal Processing Toolbox stft)"]
    B --> C["Spectral subtraction (Boll)"]
    B --> D["Wiener filter (Ephraim–Malah)"]
    B --> E["CNN ideal-ratio mask (this project)"]
    C --> F["ISTFT (istftFrames)"]
    D --> F
    E --> F
    F --> G["Enhanced speech"]
    G --> H["SegSNR · LSD · STOI · SI-SDR"]
```

1. **STFT** — 512-point periodic Hann window, hop 256, 16 kHz.
   `src/audio/stftFrames.m` / `istftFrames.m` delegate to the
   Signal Processing Toolbox `stft`/`istft` (the wrappers keep the
   project's framing: pre-padding outside the call, one-sided
   spectrum, WOLA normalisation; they were renamed in Dec 2026 so
   they no longer shadow the toolbox functions). An equivalence
   test verifies the delegation against the legacy hand-written
   implementations to ≤ 1e-6, and a second test cross-checks
   against toolbox `stft` directly — both passed in the final
   verification battery (MATLAB Online, R2026b, 2 Dec 2026).
2. **Baselines** — Boll spectral subtraction and a decision-directed
   Wiener filter (Ephraim–Malah), both driven by a percentile
   noise-floor estimate that needs no noise-only segment.
3. **CNN** — a compact fully convolutional network (~24k parameters)
   maps a standardised log-magnitude segment (257 × 64 frames) to an
   **ideal ratio mask**. The mask is softened at inference
   (floor 0.10, exponent 0.7 — see
   [model selection](#how-the-shipped-model-was-chosen)), applied to
   the noisy magnitude, and resynthesised with the noisy phase.

## Toolboxes

Four toolboxes are required: Deep Learning for the model, Audio
Toolbox for the reported STOI/SI-SDR metrics and the file
listing, Signal Processing Toolbox for the STFT/ISTFT
delegation, and DSP System Toolbox for the streaming buffer in
the real-time demo. A machine-generated product list is in
[`reports/required_products.txt`](reports/required_products.txt);
the item-by-item toolbox record is in
`reports/resubmission/TOOLBOX_USAGE.md`.

| Toolbox | Used for | Where |
|---|---|---|
| [Deep Learning Toolbox](https://www.mathworks.com/help/deeplearning/) | CNN definition, training (default `trainnet` + `dlnetwork`, adopted 12 Dec 2026; legacy `trainNetwork` kept for R1 provenance), mask inference (`predict`) | `src/dl/` |
| [Audio Toolbox](https://www.mathworks.com/help/audio/) | **Reported** STOI and SI-SDR: `stoi(processed, reference, fs)` and `sisnr(processed, reference)` in the evaluation. If these functions are unavailable the evaluation errors loudly — there is no silent fallback. Also the file-listing path: `listPairs` lists the data and evaluation files with `audioDatastore` | `evaluate_models.m`, `tools/evaluate_dns.m`, `src/data/listPairs.m`, `tools/audioToolboxCrossCheck.m` |
| [Signal Processing Toolbox](https://www.mathworks.com/help/signal/) | STFT/ISTFT delegation: `stftFrames`/`istftFrames` call toolbox `stft`/`istft` and `hannPeriodic` calls `hann`. Equivalence to the legacy hand-written implementations is verified to ≤ 1e-6 by `tests/testToolboxEquivalence.m`; `tests/test_ToolboxCrossCheck.m` cross-checks against toolbox `stft` directly. Also `resample` for the 10 kHz step of the STOI cross-check (`stoiScore`; required there, no fallback) | `src/audio/`, `src/metrics/stoiScore.m`, `tests/` |
| [DSP System Toolbox](https://www.mathworks.com/help/dsp/) | Streaming buffer (`dsp.AsyncBuffer`) and frame-by-frame streaming STFT/ISTFT (`dsp.STFT`/`dsp.ISTFT`, adopted 12 Dec 2026) for the real-time demo | `demo_realtime.m`, `src/dl/StreamingDenoiser.m` |
| Base MATLAB | Baselines, SegSNR/LSD, and the STOI/SI-SDR cross-check implementations (`stoiScore`/`sisdrDb`, kept for the tests — not the reported values; `stoiScore`'s 10 kHz resampling uses Signal Processing Toolbox `resample`). `resampleFFT` is a reference-only DFT-domain resampler, not used in the reported or cross-check path | `src/baselines/`, `src/metrics/`, `src/audio/` |

## Data — and why not DNS

**VoiceBank-DEMAND** (Valentini-Botinhao et al., Edinburgh DataShare,
[DOI 10.7488/ds/2117](https://doi.org/10.7488/ds/2117), CC BY 4.0):
clean read speech mixed with DEMAND environmental noise. Training
mixtures at 0/5/10/15 dB SNR; the standard test set (824 pairs) at
2.5/7.5/12.5/17.5 dB. `download_data()` fetches the 16 kHz edition
from a [Hugging Face mirror](https://huggingface.co/datasets/JacobLinCool/VoiceBank-DEMAND-16k),
pinned to one revision and verified by SHA-256. Eight sample pairs
are committed under `data/sample/` so the demo runs with no download.

**Why not the DNS corpus?** The brief suggests Microsoft's DNS data.
Its full corpus is hundreds of gigabytes, which cannot be downloaded
or checked in the environment this project is verified in.
VoiceBank-DEMAND is the standard academic benchmark for this exact
task, small enough for any reviewer to reproduce end to end. The
pipeline itself is corpus-agnostic — only `download_data()` knows
where the files come from. This deviation is deliberate and stated,
not hidden. As a check on the corpus-agnostic claim, the shipped
model was later also run on the DNS synthetic test set — see the
cross-corpus bullet under Evaluation.

## Evaluation

- **Protocol** — the corpus's standard test split. Test speakers
  never appear in training or in model selection.
- **Metrics** — segmental SNR, log-spectral distance, **STOI**
  and **SI-SDR**. The reported STOI/SI-SDR values are computed
  with the Audio Toolbox functions `stoi` and `sisnr`
  (MathWorks review, Dec 2026). The project's own implementations
  (`stoiScore`, cross-validated against
  [pystoi](https://github.com/mpariente/pystoi) — agreement within
  0.0005 — and `sisdrDb`) are kept as cross-checks exercised by
  the test suite; they are not the reported metrics. Note: the
  committed 824-file table is from the Dec 2026 re-evaluation
  with the toolbox metrics (MATLAB Online, R2026b), regenerated
  from that run with `tools/update_readme_results.m`, not edited
  by hand. On 12 Dec 2026 the table was regenerated with the
  committed R1 model (CNN 5.6349 / 11.905 / 0.91894 / 14.203,
  matching the reviewer's independent measurement), `main()`
  finished end to end, the suite passed 48/48 (fresh clone,
  commit `e3d59bd` (re-verified fresh clone)), and `verify_submission()` reported
  PASSED WITH SKIPS (1 skipped: metric reproduction, needs dataset) including
  the README-table-vs-CSV and 8-file reproduction checks.
- **Breakdowns** — per-SNR results in `reports/metrics_by_snr.csv`
  (each file's mixture SNR is measured from its clean reference and
  bucketed to the corpus's nominal levels). A per-noise-type
  breakdown is **not** reported: the distributed files carry no
  noise-type label, and none is inferred.
- **PESQ** — needs a licensed reference implementation that this
  MATLAB environment does not have, so PESQ is computed offline by
  `tools/python_metrics.py` on exported clips, with its sample size
  stated wherever it is reported. Measured on an 8-file subset
  (PESQ-WB, re-run 12 Dec 2026 with the committed R1 model on
  the committed 8-file sample subset — p232_001, 105, 213, 317,
  p257_009, 110, 211, 311; this subset differs from the earlier
  p232_001–010 subset): Noisy 2.180, SpectralSubtraction 2.213,
  Wiener 2.229, LogMMSE 2.225, **CNN 2.298** (N = 8 each) —
  per-file scores in `reports/pesq_results.csv`.
- **Listening** — see the subjective listening test subsection
  below.
- **Cross-corpus check** — the shipped model, unchanged, was also
  evaluated on the Microsoft DNS Challenge synthetic no-reverb test
  set (all 150 pairs, test only — the model never saw DNS data in
  training; mean input SNR 9.07 dB). Results are weaker than on
  VoiceBank-DEMAND, as expected across corpora: the CNN is best on
  LSD (12.39 dB) and SI-SDR (11.09 dB), but Wiener leads on
  segmental SNR (8.13 vs 7.89 dB) and the CNN's STOI (0.912) sits
  slightly below the noisy input (0.915). Per-file scores in
  `reports/dns_metrics_per_file.csv`, summary in
  `reports/dns_metrics_summary.csv`, produced by
  `tools/evaluate_dns.m`. **Re-run 12 Dec 2026** in MATLAB
  Online with the committed R1 model on all 150 pairs:

  | Method | SegSNR (dB) | LSD (dB) | STOI | SI-SDR (dB) |
  |---|---|---|---|---|
  | Noisy | 7.30 | 14.31 | 0.915 | 9.23 |
  | SpectralSubtraction | 7.78 | 14.00 | 0.916 | 9.54 |
  | Wiener | **8.13** | 13.88 | 0.915 | 9.90 |
  | LogMMSE | 8.04 | 13.52 | 0.916 | 9.83 |
  | CNN | 7.89 | **12.39** | 0.912 | **11.09** |

  The CNN is best on LSD and SI-SDR; Wiener leads on SegSNR.
  The DNS audio (`data_dns/clean`, `data_dns/noisy`,
  `data_dns/pairs_manifest.csv`) is not committed to this repo
  (size/licence), so regenerating this table needs that subset
  restored locally.

Full report: [`reports/EVALUATION.md`](reports/EVALUATION.md).

### Subjective listening test

Required by step 5 of the brief; the protocol is prepared and the
collection is organised as follows (full instructions:
`reports/listening_test/README.md`):

- `tools/make_listening_test.m` is run with `'NumPairs', 5`: five
  sample pairs, each enhanced by all five methods (Noisy,
  SpectralSubtraction, Wiener, **LogMMSE**, CNN) — 25 clips,
  blinded and randomised (`clip_01.wav` …), with a private
  `answer_key.csv`.
- Several listeners each fill in `rating_sheet.csv` (columns:
  `Clip`, `Listener`, `Rating_1_to_5`), rating every clip from
  1 (bad) to 5 (excellent) without knowing which method produced
  it.
- `tools/analyze_listening_test.m` summarises the real
  ratings per method (mean opinion score + 95% CI); the
  summary is committed as `reports/listening_test_results.csv`
  with the filled rating sheet and the answer key.

**Status: collected (3 Dec 2026).** Ten listeners each rated
all 25 blinded clips (250 ratings, integers 1–5; collected in
two rounds of five listeners, every rating pooled, none
discarded). Disclosure: the author (Karan) was one of the ten
blinded listeners (round 1; see
`reports/listening_test/listeners.md`). The filled sheet is
`reports/listening_test/rating_sheet_filled.csv` and the
summary is `reports/listening_test_results.csv`:

| Method | MOS (10 listeners) | 95% CI | Ratings |
|---|---|---|---|
| Noisy | 3.80 | [3.50, 4.10] | 50 |
| SpectralSubtraction | 3.76 | [3.51, 4.01] | 50 |
| Wiener | 3.50 | [3.19, 3.81] | 50 |
| LogMMSE | 3.88 | [3.64, 4.12] | 50 |
| CNN | 3.56 | [3.31, 3.81] | 50 |

Reported exactly as collected: the five methods score closely
(3.50–3.88, confidence intervals overlapping) and the CNN does
not top the subjective ranking. The objective metrics above
(824 files) are where the CNN's improvement is measured; this
test is reported for completeness, as the brief requires.

### Live voice test (out of sample)

As a final out-of-sample check, the shipped model and the
classical baselines were run on speech the project never trained
or evaluated on: 15 unseen sentences, each mixed with real
DEMAND noise at 0, 5 and 10 dB SNR (45 mixtures), scored with
the Audio Toolbox `stoi`/`sisnr` and the project's SegSNR/LSD.
Means over the 15 sentences at each SNR:

| SNR | Method | SegSNR (dB) | LSD (dB) | STOI | SI-SDR (dB) |
|---|---|---|---|---|---|
| 0 dB | Noisy | −0.22 | 38.08 | 0.936 | 0.01 |
| 0 dB | SpectralSubtraction | 0.46 | 36.65 | 0.937 | 0.28 |
| 0 dB | Wiener | 1.54 | 35.50 | 0.937 | 0.74 |
| 0 dB | LogMMSE | 1.25 | 36.06 | 0.937 | 0.69 |
| 0 dB | CNN | **5.68** | **34.19** | **0.939** | **8.81** |
| 5 dB | Noisy | 3.12 | 34.72 | 0.965 | 5.01 |
| 5 dB | SpectralSubtraction | 3.83 | 33.27 | 0.965 | 5.27 |
| 5 dB | Wiener | 4.84 | 32.29 | 0.965 | 5.72 |
| 5 dB | LogMMSE | 4.63 | 32.72 | 0.965 | 5.68 |
| 5 dB | CNN | **7.92** | **31.46** | **0.966** | **12.24** |
| 10 dB | Noisy | 7.70 | 32.57 | 0.980 | 10.00 |
| 10 dB | SpectralSubtraction | 8.39 | 31.18 | 0.980 | 10.23 |
| 10 dB | Wiener | 9.23 | 30.42 | 0.980 | 10.63 |
| 10 dB | LogMMSE | 9.03 | 30.78 | 0.980 | 10.59 |
| 10 dB | CNN | **10.37** | **29.82** | 0.979 | **15.37** |

The CNN is best on SegSNR, LSD and SI-SDR at every SNR
(SI-SDR 8.81 / 12.24 / 15.37 dB at 0 / 5 / 10 dB, vs the best
baseline's 0.74 / 5.72 / 10.63 dB); STOI is essentially flat
across methods (CNN 0.939 / 0.966 / 0.979).

*Why LSD here (~30–38 dB) is far above the VoiceBank table
(11.90 dB): both use the same `src/metrics/lsdDb.m`, which
averages the RMS log-power ratio over **all** STFT frames and
bins with only a 1e-12 floor. The live clean voice is synthetic
with about a third of frames near-silent pauses, where residual
noise against a near-zero clean spectrum produces very large
log ratios that dominate the average; VoiceBank clean speech
has no such silent frames. Compare LSD within each table, not
absolute LSD across the two sets.*

Per-file scores for all five methods (225 rows):
`reports/live_voice_test_results.csv`; runner:
`tools/run_live_voice_test.m`. **Re-run 12 Dec 2026** in
MATLAB Online with the committed R1 model; these numbers
supersede the earlier live-voice table (CNN SI-SDR
7.59 / 11.09 / 14.17 dB), which did not match the shipped
model. Means above are computed directly from the 225-row CSV. The live-voice audio set (clean/noisy
folders passed as `testDir`) is not committed to this repo,
so regenerating this table needs that set restored locally.

## Real-time behaviour

`demo_realtime()` streams an utterance through each enhancer
with a `dsp.AsyncBuffer` (DSP System Toolbox) in 4096-sample
chunks — a 256 ms budget per chunk at 16 kHz. Since 12 Dec 2026
the CNN path is frame-by-frame stateful through `dsp.STFT` /
`dsp.ISTFT` objects (`StreamingDenoiser`), replacing zero-padded
per-chunk spectrograms. Streaming path measured 12 Dec 2026
in MATLAB Online (fresh clone, commit `e3d59bd` (re-verified fresh clone), `UsingDsp=1`
confirmed): CNN mean 8.3973 ms, P95 42.254 ms, RTF 0.032802,
against the 256 ms chunk budget. The table below is the earlier
pre-streaming measurement (MATLAB Online CPU), kept as history:

| Method | Mean (ms) | P95 (ms) | Budget (ms) |
|---|---|---|---|
| Spectral subtraction | 4.60 | 19.54 | 256 |
| Wiener | 2.02 | 4.29 | 256 |
| LogMMSE | 8.75 | 14.59 | 256 |
| CNN | 27.72 | 136.17 | 256 |

The table above is the last measured run
(`reports/realtime_results.csv`, re-measured with the
AsyncBuffer streaming loop in the final verification battery,
2 Dec 2026) and includes the LogMMSE row; timings vary with
MATLAB Online load, so the CSV is the record of that run, not a
guarantee for the next one.

Every method measured is far inside the real-time budget
(CNN real-time factor 0.108 in that run; a 12 Dec 2026 re-run of
`demo_realtime()` with the committed R1 model measured CNN mean
36.94 ms, P95 193.16 ms, RTF 0.144 — still inside the 256 ms
budget; MATLAB Online timings vary with load). One honest caveat: the CNN consumes 64-frame
segments, so it carries **≈ 1.02 s of algorithmic look-ahead** —
fast enough for real time, not causal. Details:
`reports/realtime_results.csv`.

## How the shipped model was chosen

Not by taste — by a speaker-disjoint ablation
([`reports/ablation.md`](reports/ablation.md)). The candidate model
**R1** (1,600 utterances, 9,600 patches, 16 epochs, two speakers held
out) was ranked against the previous model on 145 held-out files.
R1 won on every configuration and every metric, and at the chosen
operating point (mask floor 0.10, exponent 0.7) its STOI rises
**above the noisy reference** (0.8123 vs 0.8118 on validation; the
old model stayed below noisy at every setting) at a cost of only
0.09 dB segmental SNR against the grid maximum. The previous model's numbers are
frozen in `reports/baseline_v1.csv` for the before/after record.

## Repository layout

| Path | Contents |
|---|---|
| `main.m` | Single entry point (`'Full'` adds download + training) |
| `verify_submission.m` | One-command reviewer self-check |
| `download_data.m` | Pinned, hash-verified dataset download |
| `prepare_training_data.m` / `train_model.m` | Patch building and CNN training |
| `evaluate_models.m` / `merge_evaluation.m` | Objective evaluation (chunkable; merge refuses overlaps) |
| `demo_denoise.m` / `demo_realtime.m` | Listening demo and streaming real-time benchmark (`dsp.AsyncBuffer`) |
| `src/audio/` | STFT/ISTFT wrappers (`stftFrames`/`istftFrames`, delegating to Signal Processing Toolbox `stft`/`istft`); `resampleFFT` reference-only (not used in the reported path) |
| `src/metrics/` | SegSNR, LSD, and the STOI/SI-SDR cross-check implementations (reported STOI/SI-SDR come from Audio Toolbox `stoi`/`sisnr`) |
| `src/baselines/` | Spectral subtraction, decision-directed Wiener |
| `src/dl/` | IRM target, network, model loader, inference |
| `tests/` | Unit + integration tests (48 test methods), incl. the toolbox equivalence and cross-check tests |
| `tools/` | Ablation, listening-test and reporting utilities |
| `reports/` | Generated metrics, evaluation report, ablation log |

Submission hygiene follows the hub's
[Submission Instructions & Project Repository Guidelines](https://github.com/mathworks/MATLAB-Simulink-Challenge-Project-Hub/wiki/Submission-Instructions-&-Project-Repository-Guidelines);
the item-by-item state is in
[`SUBMISSION_CHECKLIST.md`](SUBMISSION_CHECKLIST.md).

## Literature

The brief's suggested readings, and what each one contributed here:

1. **The DNS Challenge** — Reddy et al., Interspeech 2020.
   The modern benchmark protocol: large corpora, held-out tests,
   subjective scoring. This project follows it at academic scale.
   [arXiv:2005.13981](https://arxiv.org/abs/2005.13981)
2. **RNNoise** — Valin, 2018. Proof that a small network plus
   classical DSP suppresses noise in real time. The design point
   this project aims at.
   [arXiv:1709.08243](https://arxiv.org/abs/1709.08243)
3. **FullSubNet** — Hao et al., ICASSP 2021. Full-band + sub-band
   fusion; the quality ceiling of the mask family.
   [arXiv:2010.15508](https://arxiv.org/abs/2010.15508)
4. **DTLN** — Westhausen & Meyer, Interspeech 2020. Real-time
   LSTM enhancement with a learned second transform.
   [arXiv:2005.07551](https://arxiv.org/abs/2005.07551)
5. **Phase-aware Single-stage Speech Denoising and
   Dereverberation with U-Net** — Choi et al., Interspeech 2020.
   Phase-aware enhancement; the road not taken here (see
   Limitations). [arXiv:2006.00687](https://arxiv.org/abs/2006.00687)
6. **PoCoNet** — Isik et al., Interspeech 2020. Perceptually
   biased loss — the stated next step for this project.
   [arXiv:2008.04470](https://arxiv.org/abs/2008.04470)
7. **Noisy2Noisy mapping** — Alamdari et al., 2021. Enhancement
   trained from noisy pairs alone, no clean targets.
   [arXiv:1904.12069](https://arxiv.org/abs/1904.12069)
8. **A WaveNet for Speech Denoising** — Rethage et al.,
   ICASSP 2018. End-to-end waveform-domain denoising.
   [arXiv:1706.07162](https://arxiv.org/abs/1706.07162)

Classical roots: Boll (1979) on spectral subtraction; Ephraim &
Malah (1984) on MMSE spectral estimation; Taal et al. (2011) for
STOI; Valentini-Botinhao et al. (2016) for the corpus.

## Shipped model card

| Item | Value |
|---|---|
| File | `models/denoiseNet.mat` (model **R1**) |
| SHA-256 | `c35c5343b22ca04e079b0547513cf06bf6e80b64321ffc16c760f6e9e41db010` |
| Architecture | 5-layer fully convolutional CNN, ~24k parameters, 257 × 64 log-magnitude input, IRM output |
| Training | 1,600 utterances / 9,600 patches, 16 epochs, validation speakers p236 + p254 excluded |
| Inference | Mask floor 0.10, exponent 0.7, noisy-phase resynthesis |
| Headline result | SegSNR 5.63 / LSD 11.90 / STOI 0.919 / SI-SDR 14.20 (824 files) |
| Retraining | `train_model()` defaults match this configuration and save to `models/denoiseNet_retrained.mat` — a retrain never silently replaces the shipped file |

An earlier model (v1) produced different numbers; the correction
record is in `RELEASENOTES.md`. Every CNN number in this README
comes from the R1 file above.

## Reviewer FAQ

- **Does `main()` work on a fresh clone?** Yes — sample data is
  committed, no download needed, and it ends with
  `MAIN: pipeline finished`. Sample/subset evaluations write to
  `reports/sample/` / `reports/subset/` and cannot overwrite the
  committed 824-file reports.
- **Why is CNN STOI (0.919) below noisy (0.920)?** Masking trades
  a little intelligibility for large SegSNR/SI-SDR gains; the
  operating point was chosen on held-out speakers to minimise
  that gap (0.001). It is reported, not hidden.
- **Why doesn't the CNN win the listening test?** Ten listeners
  rated all methods closely (MOS 3.50–3.88, overlapping CIs);
  LogMMSE scored highest. Ratings are reported exactly as
  collected.
- **Why VoiceBank-DEMAND, not DNS?** See
  [Data](#data--and-why-not-dns) — reproducibility at reviewer
  scale, plus a DNS cross-corpus check.
- **Which results can't be regenerated from a fresh clone?**
  Live-voice and DNS tables were re-run 12 Dec 2026 with the
  committed R1 model, but their audio is not committed, so
  regenerating them needs those sets restored locally. The
  PESQ subset was also re-run 12 Dec 2026 with the committed
  R1 model on the committed 8-file sample subset. Everything else
  regenerates from committed code + `download_data()`.

## Limitations, stated plainly

- **Small model, modest data.** ~24k parameters trained on 1,600
  utterances, so the full pipeline reproduces on a CPU in about two
  hours. A larger model on the full corpus would score higher;
  every training knob is a name-value option.
- **Noisy phase is reused.** Standard for mask systems; phase-aware
  estimation (reading 5) is future work.
- **STOI is a trade-off, managed openly.** Aggressive masking buys
  segmental SNR at a small intelligibility cost. The shipped
  operating point was chosen on held-out validation data, where it
  lifted STOI above the noisy reference; on the full test set the
  remaining STOI gap is 0.001 (0.919 vs 0.920, Audio Toolbox
  metrics), down from the previous model's 0.009 — bought with
  0.25 dB of segmental SNR
  against that model. The full before/after is in the ablation log,
  not hidden.
- **One environment verified.** All numbers come from MATLAB
  R2026b (Online). Other releases are expected to work but are not
  claimed as verified.

## Verify it yourself

```matlab
verify_submission()
```

It checks the required products, runs the whole test suite,
re-evaluates 8 test files and compares them against the committed
`reports/metrics_per_file.csv`, confirms this README's results table
matches the CSV, scans for absolute paths, and loads the shipped
model. A few minutes, no edits, PASS/FAIL printed for each check.

Note (MathWorks review, Dec 2026): the 8-file metric-reproduction
step runs **only after `download_data()`** has fetched the full
test set; on a fresh clone (sample data only) that step is
**skipped**, and the other checks still run. A sample-only
`evaluate_models()` run writes its outputs to `reports/sample/`
and never overwrites the committed 824-file reports. Likewise a
subset run such as `evaluate_models('MaxFiles', 8)` writes to
`reports/subset/`; only a full run writes to `reports/`.

## AI assistance

Developed with AI assistance (code drafting and documentation)
under the author's direction, per the hub's Generative AI
Guidelines. Nothing AI-produced was accepted unverified: the test
suite, the reference cross-checks and the evaluation protocol above
are the verification — a process that caught real bugs, including a
STOI implementation error that inflated scores before it was fixed
(see `FINAL_SUBMISSION_REPORT.md`).

## Citation, license, author

- **Cite:** [`CITATION.cff`](CITATION.cff)
- **License:** [MIT](LICENSE). Sample audio is CC BY 4.0
  (VoiceBank-DEMAND; see `data/sample/SOURCE.md`); the full corpus
  stays under its Edinburgh DataShare terms.
- **Author:** Karan Chhunchha — HNGU Patan, Department of Computer
  Science. GitHub: [Karanchhunchha](https://github.com/Karanchhunchha) ·
  Web: [karanchhunchha.in](https://karanchhunchha.in)
