# Release notes

## R1 — shipped model (current)

- **Model R1**: compact CNN (~24k parameters) predicting an ideal
  ratio mask on log-magnitude spectrograms. Trained on 1,600
  utterances (9,600 patches, 16 epochs) with speakers p236 and
  p254 excluded from training; inference operating point mask
  floor 0.10 / exponent 0.7, chosen on speaker-disjoint
  validation (see `reports/ablation.md`).
- **Full 824-file VoiceBank-DEMAND test set** (speakers never seen
  in training): CNN SegSNR 5.63 dB, LSD 11.90 dB, STOI 0.919,
  SI-SDR 14.20 dB — best of the five methods on SegSNR, LSD and
  SI-SDR; STOI 0.001 below the noisy input (0.920).
  (Regenerated 12 Dec 2026 in MATLAB Online with the committed
  R1 model, hash c35c5343…010 verified, Audio Toolbox
  `stoi`/`sisnr`: 5.6349 / 11.905 / 0.91894 / 14.203.)
  Full table: `reports/metrics_summary.csv`.
- **Live-voice and DNS re-run 12 Dec 2026** (MATLAB Online,
  committed R1 model): live voice (15 unseen sentences at
  0/5/10 dB, 225 rows; means computed from
  `reports/live_voice_test_results.csv`) CNN best on
  SegSNR/LSD/SI-SDR at every SNR (SegSNR 5.68/7.92/10.37 dB,
  LSD 34.19/31.46/29.82 dB, SI-SDR 8.81/12.24/15.37 dB;
  STOI 0.939/0.966/0.979, essentially flat) — superseding
  the earlier live-voice table (CNN SI-SDR
  7.59/11.09/14.17 dB), which did not match the shipped model.
  DNS cross-corpus (150 pairs): CNN best on LSD (12.39 dB)
  and SI-SDR (11.09 dB), Wiener leading on SegSNR
  (8.13 vs 7.89 dB). Tables in README;
  `reports/live_voice_test_results.csv`,
  `reports/dns_metrics_summary.csv`. PESQ subset re-run
  12 Dec 2026 with the committed R1 model on the committed
  8-file sample subset (different from the earlier
  p232_001–010 subset), offline Python PESQ-WB: Noisy 2.180,
  SpectralSubtraction 2.213, Wiener 2.229, LogMMSE 2.225,
  CNN 2.298 (N = 8 each; `reports/pesq_results.csv`).
- Five evaluated methods: Noisy, SpectralSubtraction, Wiener,
  LogMMSE, CNN.
- Test suite: the suite stood at 30 tests for the pre-Section-6
  verification (2 Dec 2026); it has since grown to 40 test
  methods — the latest run record is
  `reports/resubmission/test_summary.json`. Reviewer self-check:
  `verify_submission()`.

## Dec 2026 — MathWorks review round (revise-and-resubmit fixes)

- Sample evaluation runs now write to `reports/sample/` and can
  no longer overwrite the committed 824-file reports
  (`evaluate_models` gained an `'OutputDir'` option).
- `train_model()` defaults now reproduce R1 exactly (1,600
  utterances, 16 epochs, p236/p254 excluded) and save to
  `models/denoiseNet_retrained.mat` by default — the shipped
  `models/denoiseNet.mat` is never silently overwritten.
  `main('Full', true)` fetches `download_data('ExtraTrainShards', 1)`
  before training.
- Reported STOI / SI-SDR now come from the Audio Toolbox
  functions `stoi` / `sisnr`; the project implementations remain
  as test cross-checks. Evaluation errors loudly if the Audio
  Toolbox functions are unavailable.
- `src/audio/stft.m` / `istft.m` renamed to `stftFrames.m` /
  `istftFrames.m` (pure rename, numerics unchanged) so they no
  longer shadow the Signal Processing Toolbox functions. (The
  bodies have since been changed to delegate to the toolbox
  `stft` / `istft` — see the status section below.)
- Listening test: LogMMSE added to `make_listening_test`
  (5 pairs × 5 methods); protocol documented in
  `reports/listening_test/README.md`. Listener ratings
  collection is pending — no listener scores are claimed. (An
  AI-agent panel briefly reported on 2 Dec 2026 was removed on
  3 Dec 2026.)
- Documentation aligned with the shipped R1 model: README,
  `REVIEWERGUIDE.md`, `FINAL_SUBMISSION_REPORT.md`,
  `docs/ARCHITECTURE.md`; added `DATASET.md`,
  `REPRODUCIBILITY.md` and this file.
- **Verification run completed (2 Dec 2026, MATLAB Online,
  R2026b):** full 824-file re-evaluation with the Audio Toolbox
  metrics above; test suite 30 passed / 0 failed / 0 incomplete
  (the suite stood at 30 tests for that pre-Section-6
  verification; it has since grown to 40 test methods — the
  latest run record is `reports/resubmission/test_summary.json`);
  `verify_submission()` ALL CHECKS PASSED after the merge
  (metric reproduction worst deviation 0.00 of tolerance; the
  README table matches the CSV); `demo_realtime()` re-run —
  `reports/realtime_results.csv` now includes the LogMMSE row.
  **Correction (12 Dec 2026 re-review):** the CNN-row change described below was NOT caused by the metric switch. The re-evaluation that produced 5.25 / 11.96 / 0.917 / 13.66 ran with the older v1 model (SHA-256 7ae5037a…), not the shipped R1 model (c35c5343b22ca04e079b0547513cf06bf6e80b64321ffc16c760f6e9e41db010). SegSNR and LSD did not change method. All CNN results were regenerated 12 Dec 2026 with the committed R1 model: SegSNR 5.6349 / LSD 11.905 / STOI 0.91894 / SI-SDR 14.203 on the 824-file set, matching the reviewer's measurement.

Against the pre-switch table the CNN row moved (SegSNR
  5.63 → 5.25, STOI 0.920 → 0.917, SI-SDR 14.20 → 13.66) while
  the baselines' SegSNR/LSD reproduced bit-identically.

## Reviewer-suggested toolbox items — status (updated 2 Dec 2026, final battery)

The review's optional toolbox suggestions were implemented in the
resubmission branch after the review-round fixes above (local
implementation, 2 Dec 2026) and checked in the final verification
battery (MATLAB Online, R2026b, 2 Dec 2026, against commit
`0ae7f08`). The battery ran the full suite at 38 passed / 2 failed
/ 1 incomplete of 40 test methods; the two failures (the STOI
agreement cross-check and the model-type branch test) have fixes
applied in the working tree, with a re-verification run on the new
HEAD scheduled. The item-by-item record is in
`reports/resubmission/TOOLBOX_USAGE.md`.

- `stftFrames` / `istftFrames` delegate to the Signal Processing
  Toolbox `stft` / `istft` (the rename in the review-round section
  above is what made this possible without shadowing).
  **Verified equivalent** to the legacy implementations:
  `tests/testToolboxEquivalence.m` passed 5/5 (agreement ≤ 1e-6)
  and `tests/test_ToolboxCrossCheck.m` passed 1/1 in the battery.
- `audioDatastore` is the file-listing method in `listPairs`
  (data and evaluation path) — **verified** in the battery's runs.
- `visqol` hook in `evaluate_models` (optional extra per-file
  column, computed on a stated subset), alongside the offline
  Python PESQ subset. **Verified after a fix:** `help visqol`
  documents `visqol(degraded, reference, fs)` — processed first —
  and the original call had the arguments swapped; the battery's
  pre-run signature check caught it, the call was fixed, and the
  sample run produced the VISQOL columns with the corrected order.
- `enhanceSpeech` (Audio Toolbox) hook in `evaluate_models` as a
  labelled pretrained reference row (probe-and-log if the support
  package is absent). **Verified available:** the probe succeeded
  in the battery's sample run and the `EnhanceSpeechPretrained`
  row was produced.
- `dsp.AsyncBuffer`-based streaming loop in `demo_realtime` —
  **verified**: the real-time table was re-measured with the
  buffer loop in the battery and `reports/realtime_results.csv`
  regenerated (CNN real-time factor 0.108).
- `trainnet` path added as `train_model_trainnet.m` (`dlnetwork` +
  `trainnet`); the equivalence check **ran** in the battery and
  the two paths are **not** equivalent at smoke scale (max
  prediction difference 2.85244 against the 0.001 tolerance;
  record: `reports/resubmission/trainnet_equivalence.md`).
  `train_model` therefore still trains R1 with `trainNetwork`;
  the `trainnet` path remains an alternative, not a replacement.
- `resampleFFT` was deliberately NOT replaced by `resample`
  (exact DFT-domain resampler; see
  `reports/resubmission/BLOCKERS.md`, item B6).
- `dsp.STFT`/`dsp.ISTFT` streaming (reviewer suggestion, 12 Dec
  2026) was deliberately NOT adopted in this revision:
  `demo_realtime` keeps the verified `dsp.AsyncBuffer` loop with
  the toolbox `stft`/`istft` wrappers, whose latency/RTF numbers
  are the measured ones reported here. Swapping the streaming
  objects changes frame state handling and would invalidate those
  measurements until re-benchmarked; it is recorded as a
  post-acceptance improvement, not an omission.

## Earlier

- v2 (superseded model): 800 utterances, 24 epochs; test
  5.88 / 11.37 / 0.912 (SegSNR / LSD / STOI), frozen in
  `reports/baseline_v1.csv`.
- v3 complex-mask candidate: not shipped — its STOI fell below
  both R1 and the noisy input on held-out speakers
  (`reports/ablation.md`).
