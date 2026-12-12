# Changes — response to the 12 December 2026 re-review

Project: Speech Background Noise Suppression with Deep Learning
(MathWorks MATLAB/Simulink Challenge Project #193).

This file records each item from the review of 12 December 2026,
its status, the files changed, and the test evidence. Numbers
below are from runs of this repository, not copied from the
review. Where a number could not be re-run, it is marked as such;
no result has been fabricated.

Shipped model: `models/denoiseNet.mat`, SHA-256
`c35c5343b22ca04e079b0547513cf06bf6e80b64321ffc16c760f6e9e41db010`
(referred to below as R1).

## Reviewer items

### 1. `main()` fails on a fresh clone (missing rating template) — DONE

- Committed `reports/listening_test/rating_sheet.csv` (header
  `Clip,Listener,Rating_1_to_5`, one row per clip, empty ratings),
  together with the listening-test evidence files
  (`rating_sheet_filled.csv`, `answer_key.csv`, `listeners.md`)
  and `.gitignore` exceptions so they cannot silently drop out
  again. The blank-sheet import in
  `tools/analyze_listening_test.m` was fixed (explicit comma
  delimiter; previously `readtable` misdetected it on the blank
  sheet). Audio reads were hardened (`src/audio/readWavRobust.m`)
  against intermittent MATLAB Online `audioread` failures.
- Evidence: fresh clone of commit `e3d59bd` (re-verified fresh clone) in MATLAB Online
  R2026b, 12 Dec 2026 — `main()` printed
  `MAIN: pipeline finished`, test suite 48 passed / 0 failed /
  0 incomplete, `verify_submission()` PASSED WITH SKIPS (1 skipped: metric reproduction, needs dataset).

### 2. Published CNN results did not come from the committed model — DONE

- All CNN results were regenerated with the shipped R1 model
  (hash above) on the full 824-file test set:
  `evaluate_models()`, README table via
  `tools/update_readme_results.m`, chart via
  `tools/make_results_chart.m`, `reports/EVALUATION.md`,
  `reports/metrics_summary.csv`, `reports/metrics_per_file.csv`,
  `reports/metrics_by_snr.csv`. CNN figures, the STOI-gap text
  (0.001, 0.919 vs 0.920 noisy) and model-selection text were
  updated in `README.md`, `FINAL_SUBMISSION_REPORT.md`,
  `RELEASENOTES.md`, `CHANGELOG.md`, `REVIEWERGUIDE.md` and
  `reports/ablation.md`.
- The recorded model hash was corrected to the R1 hash in
  `reports/resubmission/verify_log.txt`, `reports/reproduction.md`,
  `reports/resubmission/AUDIT_REVIEWER_CHECKLIST.md` and
  `reports/resubmission/baseline_model_sha256.txt`. The earlier
  statement that the CNN row moved (5.63 → 5.25) because of the
  switch to toolbox metrics was removed and replaced with the
  correct explanation: that run used the older v1 model.
  SegSNR and LSD did not change method.
- Evidence: regenerated CNN row (below) matches the reviewer's
  independent measurement; per-file CSV means recompute to the
  summary values; `verify_submission()` checks the shipped
  model SHA-256 against the R1 hash and the README table against
  `metrics_summary.csv`.

### 3. Documentation inconsistencies — DONE

- `FINAL_SUBMISSION_REPORT.md` postscript now matches the
  README: listening ratings were collected (10 listeners,
  250 ratings, 3 Dec 2026; MOS below). The filled sheet
  `reports/listening_test/rating_sheet_filled.csv` contains the
  250 ratings.
- `reports/required_products.txt` now lists Signal Processing
  Toolbox and DSP System Toolbox alongside MATLAB, Deep
  Learning Toolbox and Audio Toolbox, matching the README
  toolbox section and the code (`stft`/`istft`/`hann`,
  `dsp.AsyncBuffer`, `dsp.STFT`/`dsp.ISTFT`).

### 4. Re-run every other CNN-dependent result with the committed model — DONE

All re-run 12 Dec 2026 with R1; tables updated from the
resulting CSVs:

- `tools/run_live_voice_test.m` — 15 sentences × 3 SNRs ×
  5 methods, 225 rows in `reports/live_voice_test_results.csv`.
  Audio is not committed, so regeneration requires that set
  restored locally (stated in the README).
- `tools/evaluate_dns.m` — 150 DNS pairs,
  `reports/dns_metrics_summary.csv`. Audio likewise not
  committed.
- `demo_realtime()` — re-run, including the streaming path
  (item 6); measured figures below.
- PESQ subset — re-run offline (Python `pesq`, wideband) on
  enhanced clips exported from the committed 8-file sample
  subset with R1; `reports/pesq_results.csv`, N = 8 per method.
  This subset differs from the earlier p232_001–010 subset,
  which is stated wherever the numbers appear.

### 5. Suggested: `trainnet` as the default training path — DONE

- `train_model.m` now defaults to
  `trainnet(XTrain, YTrain, dlnetwork(layers), "mse", options)`
  over the `buildDenoiseNet` graph without its regression output
  layer (`'IncludeOutputLayer', false`);
  `train_model_trainnet.m` is a compatibility wrapper. The
  legacy `trainNetwork` path that trained the shipped R1 model
  remains available explicitly (`'Trainer', 'trainNetwork'`)
  for provenance. Inference uses `predict` on the shipped
  artifact, unchanged, so no reported number changes. A retrain
  under the new default would be a different model and would
  need its own evaluation before any number is quoted for it;
  no such retrain is claimed here.
- Evidence: trainnet graph-construction/smoke test in the
  48-test suite, verified on the fresh clone above.

### 6. Suggested: `dsp.STFT`/`dsp.ISTFT` streaming demo — DONE

- `demo_realtime.m` CNN path is frame-by-frame stateful through
  `src/dl/StreamingDenoiser.m` (`dsp.STFT`/`dsp.ISTFT` objects
  keep state between hops), replacing per-chunk zero-padding;
  `dsp.AsyncBuffer` chunk delivery is retained, with a clear
  warning and offline fallback if the DSP System Toolbox
  objects are unavailable.
- Evidence: measured 12 Dec 2026 in MATLAB Online on a fresh
  clone (commit `e3d59bd` (re-verified fresh clone)), streaming confirmed (`UsingDsp=1`):
  CNN mean 8.3973 ms, P95 42.254 ms, RTF 0.032802 against the
  256 ms chunk budget. Earlier pre-streaming timings remain in
  the README, labelled as pre-streaming.

### 7. Suggested: replace `resampleFFT` with `resample` — DONE

- The STOI cross-check (`src/metrics/stoiScore.m`) now resamples
  to 10 kHz with Signal Processing Toolbox `resample` (required
  there; it errors if the toolbox is absent — no silent
  fallback). `src/audio/resampleFFT.m` is kept reference-only
  and is not used in the reported or cross-check path. Reported
  STOI remains Audio Toolbox `stoi`.

### 8. Suggested: label `stoiScore.m`/`sisdrDb.m` as reference-only — DONE

- Both carry a "REFERENCE IMPLEMENTATION ONLY" header; reported
  STOI/SI-SDR come from Audio Toolbox `stoi`/`sisnr`, and
  evaluation errors loudly if those are unavailable.

## Verified numbers

All values from runs of this repository with the shipped R1
model (SHA-256 `c35c5343…010`), 12 Dec 2026 unless stated.

| Result | Value | Source |
|---|---|---|
| 824-file test set, CNN | SegSNR 5.6349 dB, LSD 11.9046 dB, STOI 0.91894, SI-SDR 14.203 dB | `reports/metrics_summary.csv`, `reports/metrics_per_file.csv` |
| 824-file test set, noisy input | SegSNR 1.517 dB, LSD 14.499 dB, STOI 0.92013, SI-SDR 8.446 dB | same |
| STOI gap, CNN vs noisy | 0.001 (0.919 vs 0.920) | same |
| Live voice (15 sentences), CNN SegSNR / SI-SDR | 5.68 / 8.81 dB at 0 dB; 7.92 / 12.24 dB at 5 dB; 10.37 / 15.37 dB at 10 dB; best SegSNR, LSD and SI-SDR at every SNR | `reports/live_voice_test_results.csv` (225 rows) |
| DNS cross-corpus (150 pairs), CNN | SegSNR 7.891 dB, LSD 12.393 dB, STOI 0.91231, SI-SDR 11.092 dB; best LSD and SI-SDR, Wiener ahead on SegSNR (8.128 dB) | `reports/dns_metrics_summary.csv` |
| PESQ-WB subset (N = 8) | Noisy 2.180, SpectralSubtraction 2.213, Wiener 2.229, LogMMSE 2.225, CNN 2.298 | `reports/pesq_results.csv` |
| Listening test (3 Dec 2026) | 10 listeners, 250 ratings; pooled MOS LogMMSE 3.88, Noisy 3.80, SpectralSubtraction 3.76, CNN 3.56, Wiener 3.50 | `reports/listening_test/rating_sheet_filled.csv` |
| Streaming real-time (CNN) | mean 8.3973 ms, P95 42.254 ms, RTF 0.032802, budget 256 ms, `UsingDsp=1` | `demo_realtime()`, fresh clone `e3d59bd` |
| Fresh-clone verification | `main()` pipeline finished; 48 passed / 0 failed / 0 incomplete; `verify_submission()` PASSED WITH SKIPS (1 skipped: metric reproduction, needs dataset) | MATLAB Online R2026b, 12 Dec 2026 |

Known limits, stated plainly: the CNN is not top in the
listening test (MOS 3.56 vs LogMMSE 3.88) and its STOI is
0.001 below the noisy input on the 824-file set. Both are
reported as measured.

## Remaining grep hits and their disposition

Searches run over the repository text files on 12 Dec 2026.

- `7ae5037a` (v1 model hash): remains only in (a) correction
  passages in `FINAL_SUBMISSION_REPORT.md`, `RELEASENOTES.md`
  and `CHANGELOG.md` that identify it as the older model that
  produced the superseded numbers, and (b) dated historical
  records under `reports/resubmission/` (`changes.md`,
  `audit_diary_495f4e5.txt`, `audit_diary_d6596a3.txt`)
  describing the state at the time. It is not presented
  anywhere as the shipped model.
- `5.25` (superseded CNN SegSNR): remains only in the same
  correction passages and historical records
  (`reports/ablation.md`, `reports/resubmission/changes.md`,
  `reports/resubmission/BLOCKERS.md`, `CHANGELOG.md`), each
  labelled as the v1-model result, plus unrelated LSD values
  of 15.25 in `reports/ablation.md`. The current CNN SegSNR
  is 5.6349 dB.
- `PENDING`: no current claim is pending. Remaining hits are
  historical records under `reports/resubmission/` (listener
  panel and toolbox-verification states at the time, since
  resolved), superseded notes in `CHANGELOG.md` /
  `RELEASENOTES.md` that say so explicitly, and a code comment
  in `tools/analyze_listening_test.m` ("depending"). The
  streaming-latency and test-suite re-verification placeholders
  were removed on 12 Dec 2026 after the measured fresh-clone
  run above.

## Pending items

None blocking. No reviewer item is outstanding: both blockers
are fixed and verified, every CNN-dependent result was re-run
with the shipped model, and all four suggested changes are
adopted. The honest limits noted above (listening-test ranking,
STOI gap) are properties of the shipped model as measured, not
open tasks.

## Verdict

READY TO RESUBMIT.
