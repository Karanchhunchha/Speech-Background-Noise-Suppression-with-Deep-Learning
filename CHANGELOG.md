# Changelog

All notable changes to this project are recorded here. Versions
follow the submission history; dates are IST.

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

### Addendum (2 Dec 2026, later) — Section 6 toolbox adoption + AI-agent panel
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
- A first listening panel — five AI-agent raters, 125 ratings —
  was collected and committed
  (`reports/listening_test_results.csv`; CNN MOS 4.04),
  labelled as an AI-agent panel wherever reported. §A's "not
  yet collected" is superseded for that panel only: no listener
  ratings exist, no listener MOS is claimed, and the listener
  panel is Pending at Karan level.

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
