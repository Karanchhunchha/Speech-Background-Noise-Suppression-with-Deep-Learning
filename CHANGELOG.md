# Changelog

All notable changes to this project are recorded here. Versions
follow the submission history; dates are IST.

## [Re-review] — MathWorks review round (2026-12-12)

Revise-and-resubmit again; two blockers: (1) `main()` failed on a
fresh clone — `reports/listening_test/rating_sheet.csv` was
gitignored; blank template now committed, together with the real
collected evidence (`rating_sheet_filled.csv`, 250 ratings from 10
listeners on 3 Dec 2026, `answer_key.csv`, `listeners.md`), which
the test also needs. (2) Published CNN results came from the older
v1 model (SHA-256 7ae5037a…), not the committed R1 model
(c35c5343…010); the earlier "metric switch" explanation was wrong
(SegSNR/LSD method unchanged) and is corrected in
FINAL_SUBMISSION_REPORT.md and RELEASENOTES.md. CNN results were regenerated 12 Dec 2026 with R1 in MATLAB
Online (hash verified): 5.6349 / 11.905 / 0.91894 / 14.203,
matching the reviewer's 5.64 / 11.90 / 0.919 / 14.20; metrics
CSVs, EVALUATION.md, README table and chart replaced, status
banners removed. demo_realtime re-run OK (CNN 9.003 / 10.987 /
0.92845 / 16.914, RTF 0.1443). Live-voice and DNS re-run
12 Dec 2026 in MATLAB Online with the committed R1 model:
live voice (15 sentences/SNR, 225 rows in
`reports/live_voice_test_results.csv`, means computed from
that CSV) CNN best on SegSNR/LSD/SI-SDR at 0/5/10 dB
(SegSNR 5.68/7.92/10.37, LSD 34.19/31.46/29.82, SI-SDR
8.81/12.24/15.37; STOI 0.939/0.966/0.979) — this supersedes
the earlier
live-voice table (CNN SI-SDR 7.59/11.09/14.17), which did not
match the shipped model. DNS (150 pairs,
`reports/dns_metrics_summary.csv`): CNN best on LSD
(12.39 dB) and SI-SDR (11.09 dB), Wiener leading on SegSNR
(8.13 vs 7.89 dB). Their audio sets are not committed, so
regenerating needs them restored locally. PESQ subset re-run
12 Dec 2026 with the committed R1 model on the committed
8-file sample subset (p232_001, 105, 213, 317, p257_009, 110,
211, 311 — different from the earlier p232_001–010 subset),
offline Python PESQ-WB: Noisy 2.180, SpectralSubtraction
2.213, Wiener 2.229, LogMMSE 2.225, CNN 2.298 (N = 8 each;
`reports/pesq_results.csv`). `required_products.txt` now
lists Signal Processing and DSP System Toolbox too.
`stoiScore`/`sisdrDb` labelled reference-only. Listening ratings
were collected 3 Dec 2026 (supersedes the "pending" notes in the
2 Dec entries below): pooled MOS LogMMSE 3.88, Noisy 3.80,
SpectralSubtraction 3.76, CNN 3.56, Wiener 3.50.
Robust WAV reading added after a MATLAB Online verification run
(12 Dec 2026) failed `main()` in `test_DataSample`: `audioread`
intermittently reported "The file type is not supported" on the
committed sample WAVs, which are valid RIFF PCM 16 kHz files
(headers/sizes verified, git unmodified; the same files passed
16/16 on immediate re-read, 20/20 on repeat, in a session that
also showed a git "Bus error"). All pipeline/test reads now go
through `src/audio/readWavRobust.m`: `audioread` with up to 3
attempts, then a manual RIFF/WAVE parser (PCM 8/16/24/32-bit,
float 32/64-bit) reproducing audioread's scaling (int16/32768
etc.); genuinely unreadable files still rethrow audioread's
error. `tests/test_ReadWavRobust.m` pins the fallback to
audioread bit-exactly on the sample data. The one deliberate
exception is `tools/audioToolboxCrossCheck.m`, whose purpose is
comparing against base `audioread` itself.
Subset-run guard: `evaluate_models('MaxFiles', 8)` was verified
(12 Dec 2026, MATLAB Online) to overwrite the canonical
824-file `reports/metrics_*.csv`/`EVALUATION.md` with 8-file
numbers. Subset runs (`MaxFiles`/`StartIndex` covering fewer
than all available pairs) now write to `reports/subset/`
(gitignored, like `reports/sample/`) with a printed note; only
a full run — or an explicit `'OutputDir'` — writes to
`reports/`. `verify_submission`'s 8-file reproduction now
reads `reports/subset/metrics_per_file.csv` (its old
snapshot/restore of the canonical files is gone), and
`RUN_FULL_EVAL` picks chunk CSVs up from `reports/subset/`.

## [Resubmission] — MathWorks review round (2026-12-02)

Fixes made in response to the MathWorks revise-and-resubmit
review of 2 Dec 2026, mapped to the review items:

### A — Subjective listening test (brief step 5)
- Tooling completed: `tools/make_listening_test.m` now includes
  LogMMSE — 5 pairs × 5 methods = 25 blinded clips, with
  `answer_key.csv`, a blank `rating_sheet.csv` and the protocol
  in `reports/listening_test/`. **Ratings are not yet
  collected** — no MOS is claimed anywhere; collection from
  real listeners is pending.

### B — Sample runs overwrote the canonical reports
- `evaluate_models` gained an `'OutputDir'` option; the sample
  fallback writes only to `reports/sample/` (now also covered
  by `.gitignore`). Verified live: after a sample run the
  committed 824-file reports were byte-unchanged and
  `verify_submission()` still passed.

### C — Training path did not reproduce the shipped R1 model
- `train_model()` defaults are now the R1 configuration (1,600
  utterances, 16 epochs, speakers `{'p236','p254'}` excluded);
  `main('Full', true)` fetches
  `download_data('ExtraTrainShards', 1)` before training; a
  retrain saves to `models/denoiseNet_retrained.mat` by
  default and never silently overwrites the shipped
  `models/denoiseNet.mat`.

### D — Required toolboxes not used for reported metrics
- Reported STOI / SI-SDR now come from the Audio Toolbox
  `stoi` / `sisnr` in `evaluate_models.m` and
  `tools/evaluate_dns.m` (evaluation errors loudly if they are
  unavailable); the project implementations remain as test
  cross-checks. `src/audio/stft.m` / `istft.m` renamed to
  `stftFrames.m` / `istftFrames.m` (numerics unchanged) so
  they no longer shadow the Signal Processing Toolbox
  functions.

### E — Documentation consistency
- README, `REVIEWERGUIDE.md`, `FINAL_SUBMISSION_REPORT.md`
  and `docs/ARCHITECTURE.md` aligned to the verified numbers
  below; literature item 5 corrected to Choi et al.
  (Interspeech 2020, arXiv:2006.00687); results chart and
  real-time table regenerated including LogMMSE;
  `DATASET.md`, `REPRODUCIBILITY.md` and `RELEASENOTES.md`
  added.

### F — Optional suggestions
- Not adopted in this resubmission; recorded as future work
  in `RELEASENOTES.md` (`trainnet` migration, `visqol`,
  `enhanceSpeech` baseline, `audioDatastore`,
  `dsp.AsyncBuffer` streaming).

### Verified (2 Dec 2026, MATLAB Online, R2026b)
- Full 824-file re-evaluation with the Audio Toolbox metrics:
  CNN 5.25 / 11.96 / 0.917 / 13.66 (SegSNR / LSD / STOI /
  SI-SDR); test suite 30 passed / 0 failed / 0 incomplete;
  `verify_submission()` ALL CHECKS PASSED, including the
  metric-reproduction step.

### Addendum (2 Dec 2026, later) — Section 6 toolbox adoption
- The §F items were implemented locally after all (commits
  `79926104`, with the STFT-wrapper argument fix in `3a3c696`):
  `trainnet` path (`train_model_trainnet.m`), `visqol` and
  `enhanceSpeech` hooks, `audioDatastore` listing,
  `dsp.AsyncBuffer` streaming, and `stftFrames`/`istftFrames`
  delegation to the Signal Processing Toolbox `stft`/`istft`.
  All are MATLAB-pending — none is claimed as verified until
  the verification run; the record is in
  `reports/resubmission/TOOLBOX_USAGE.md`. §F's "not adopted"
  is superseded by this entry.
- A listening panel of AI-agent raters was briefly collected
  and reported on 2 Dec 2026; those results were removed on
  3 Dec 2026 (see the 3 Dec entry below). §A's "not yet
  collected" stands: no listener ratings exist, no listener MOS
  is claimed, and the listener panel is Pending at Karan level.

## [Unreleased] — advanced upgrade round (2026-11-28)

### Added
- **Log-MMSE baseline** (`src/baselines/logMmseEnhance.m`) —
  Ephraim–Malah log-spectral amplitude estimator, the canonical
  classical reference, wired into `evaluate_models`,
  `demo_realtime` and the Python metrics tool.
- **`buildfile.m`** — MATLAB build tool plan: `check` (code
  issues), `test` (unit tests), `verify` (full submission
  self-check), `clean`.
- **v3 complex-mask model code** (`src/dl/buildDenoiseNetV3.m`,
  `modelLossCRM.m`, `loadDenoiseModel.m`, `train_model_v3.m`) —
  residual dilated CNN predicting a complex ratio mask, custom
  `dlnetwork` training loop with per-epoch checkpoints.
  Candidate only: it failed held-out validation (see
  `reports/ablation.md`) and is **not** the shipped model.
- `tools/validate_model.m` — speaker-held-out ship-decision
  harness used for every model candidate.
- `tools/recalibrate_bn_v3.m` — recomputes batch-norm trailing
  averages for a trained candidate (repairs the v3 run below).
- `docs/ARCHITECTURE.md` — system architecture and design notes.
- Tests: 30 total (was 26), including a Signal Processing
  Toolbox STFT cross-check and v3 network/loss/smoke tests.
- **DNS cross-corpus evaluation** (2026-11-29) —
  `tools/evaluate_dns.m` plus `reports/dns_metrics_per_file.csv`
  and `reports/dns_metrics_summary.csv`: the shipped model,
  unchanged, run test-only on the Microsoft DNS Challenge
  synthetic no-reverb test set (150 pairs, SHA-256-verified).
  Reported honestly in `reports/EVALUATION.md`: best LSD and
  SI-SDR, behind Wiener on segmental SNR, STOI marginally below
  the noisy input.
- **Optional Audio Toolbox cross-check** (2026-11-29) —
  `tools/audioToolboxCrossCheck.m`: when the toolbox is present,
  verifies `audioDatastore` reads identically to base `audioread`;
  skips cleanly when absent. The core pipeline remains
  toolbox-free.

### Fixed
- **v3 training loop dropped the batch-norm state** returned by
  `forward` inside the loss, so the saved candidate kept the
  initial trailing averages and `predict` exploded at inference
  (validation SegSNR −9.23 dB despite a healthy training loss).
  State is now returned by `modelLossCRM` and assigned in
  `train_model_v3`. Full account in `reports/ablation.md`.
- **`merge_evaluation` hardcoded a 4-method list** and silently
  dropped Log-MMSE rows; it now merges all five methods.
- **Chunked evaluation outputs overwrote each other**: every
  `evaluate_models` chunk writes the same `metrics_per_file.csv`,
  and the chunk files must be renamed to `metrics_partN.csv`
  between chunks. A re-run without the renames had merged stale
  4-method parts; the evaluation was re-run with renames and
  re-merged (824 files, five methods).

### Verified
- **Full 5-method test evaluation (824 files)**: Log-MMSE
  2.82 dB SegSNR / 12.72 LSD / 0.920 STOI / 9.52 SI-SDR, between
  Wiener and spectral subtraction; every pre-existing row
  reproduces its shipped value exactly. CNN unchanged:
  5.63 / 11.90 / 0.920 / 14.20 (pre-switch values, project's own metrics).
- **`buildtool` full pass** (2026-11-28): code check 0 errors on
  52 files, 30/30 tests, `verify_submission` ALL CHECKS PASSED.
  README results table regenerated from the 5-method summary;
  spectrogram comparison figure added
  (`reports/spectrogram_before_after.png`).

## [1.0.0] — 2026-11-28

- Hardened final state merged to `main` (PR #1, `dd26525b`):
  R1 ideal-ratio-mask CNN shipped with mask floor 0.10 /
  exponent 0.7 (validation-selected), full 824-file test
  evaluation, offline PESQ subset, per-SNR breakdown, real-time
  demo, `verify_submission` all-checks-passed, 26/26 tests.

## [0.1.0] — 2026-11-27

- Initial build and hub submission: toolbox-free STFT/ISTFT and
  metrics (STOI verified against the reference implementation),
  spectral-subtraction and Wiener baselines, CNN IRM model,
  VoiceBank-DEMAND data pipeline with pinned revision and
  SHA-256 verification.
