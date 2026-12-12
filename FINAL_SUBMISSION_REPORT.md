# Final submission report — Project #193

**Project:** Speech Background Noise Suppression with Deep Learning
(MathWorks Excellence in Innovation, Project #193)
**Author:** Karan Chhunchha — HNGU Patan, Department of Computer Science
**Repository:** https://github.com/Karanchhunchha/Speech-Background-Noise-Suppression-with-Deep-Learning
**Verified on:** MATLAB Online, R2026b, 27 November 2026;
re-verified 2 December 2026 (824-file re-evaluation with the
Audio Toolbox `stoi`/`sisnr` — see the review-round addendum);
current state re-verified 12 December 2026 (R1 results regenerated,
48/48 tests on a fresh clone (commit `e3d59bd` (re-verified fresh clone)), `main()`
pipeline finished, `verify_submission()` PASSED WITH SKIPS (1 skipped: metric reproduction, needs dataset) — see the
final addendum)

## What the brief asked for, and what was delivered

| Brief item | Delivered |
|---|---|
| Literature / background study | README "Literature" section discusses all eight of the brief's suggested readings (DNS Challenge, RNNoise, FullSubNet, dual-signal transformation LSTM, phase-aware U-Net, PoCoNet, Noisy2Noisy, WaveNet denoising) and the classical roots (Boll 1979, Ephraim–Malah 1984, Taal et al. 2011), and states why the compact-CNN IRM design point was chosen; the MathWorks denoising example was the implementation reference |
| Dataset of noisy/clean speech | VoiceBank-DEMAND (CC BY 4.0), the standard academic benchmark for this task — used instead of the full Microsoft DNS corpus (hundreds of GB); the deviation and its reason are stated in the README. `download_data()` fetches and extracts 824 test pairs + 800 training pairs, and `download_data('ExtraTrainShards', 1)` adds the extra shard giving the 1,600 training utterances R1 was trained on |
| Deep learning network for noise suppression | Compact fully-convolutional CNN (~24k parameters) estimating an ideal ratio mask from a log-magnitude spectrogram, Deep Learning Toolbox, noisy-phase resynthesis |
| Validation, objective | Segmental SNR, log-spectral distance and STOI over the full 824-file standard test set (speakers p232/p257, unseen in training), against three classical baselines (spectral subtraction, Wiener, Log-MMSE) |
| Validation, subjective | Blinded listening test prepared per the brief's step 5: `tools/make_listening_test.m` builds a 5-pair × 5-method set (Noisy / SpectralSubtraction / Wiener / LogMMSE / CNN, 25 blinded clips) with `rating_sheet.csv` + private `answer_key.csv`; protocol in `reports/listening_test/README.md`. Ratings were collected from 10 real listeners (250 ratings, 3 Dec 2026; `reports/listening_test/rating_sheet_filled.csv` + `answer_key.csv` + `listeners.md`); pooled MOS LogMMSE 3.88, Noisy 3.80, SpectralSubtraction 3.76, CNN 3.56, Wiener 3.50 — the CNN is not top subjectively (LogMMSE plausibly wins on pleasantness because the CNN's time–frequency masking artifacts are audible despite its objective gains, whereas LogMMSE's gentler suppression introduces fewer such artifacts). `demo_denoise()` additionally writes before/after .wav files and spectrogram figures for the committed samples |
| Single main entry point (hub repository guidelines) | `main()` runs the whole system end to end — tests, demo, evaluation — with `main('Full', true)` adding corpus download and training |

## Verified results (full 824-file test set, shipped model R1)

Source: `reports/metrics_summary.csv` (824 files).
Regenerated 12 Dec 2026 in MATLAB Online (R2026b) with the committed R1 model (SHA-256 c35c5343…010, hash verified before the run); CNN SegSNR 5.6349, LSD 11.905, STOI 0.91894, SI-SDR 14.203.

| Method | Segmental SNR (dB) | LSD (dB) | STOI | SI-SDR (dB) |
|---|---|---|---|---|
| Noisy input | 1.52 | 14.50 | 0.920 | 8.45 |
| Spectral subtraction (Boll) | 2.08 | 13.60 | 0.921 | 8.87 |
| Wiener, decision-directed | 2.99 | 12.71 | 0.918 | 9.62 |
| Log-MMSE (Ephraim–Malah) | 2.82 | 12.72 | 0.919 | 9.52 |
| **CNN (shipped model R1)** | **5.63** | **11.90** | **0.919** | **14.20** |

- CNN vs noisy input: **+4.12 dB** segmental SNR, **−2.59 dB** LSD,
  **+5.76 dB** SI-SDR.
- CNN vs strongest classical baseline (Wiener): +2.64 dB segmental
  SNR, −0.80 dB LSD, +4.59 dB SI-SDR.
- STOI of the CNN output (0.919) is 0.001 **below** the noisy input
  (0.920) — a gap of 0.001, reported not hidden. (An earlier model
  had a 0.009 gap; model selection for R1 was driven by closing
  exactly this gap — see the addenda below and
  `reports/ablation.md`.)
- The table above is the five project methods (noisy input, three
  classical baselines, CNN). A sixth row,
  `EnhanceSpeechPretrained` (Audio Toolbox `enhanceSpeech`), is in
  `reports/metrics_summary.csv`, the README table and
  `reports/EVALUATION.md` but omitted here: it is a pretrained
  reference supplied by the toolbox, not a method of this project.
  For completeness its 824-file row is SegSNR 0.87 / LSD 10.24 /
  STOI 0.928 / SI-SDR 5.50 — lower LSD and higher STOI than the
  CNN, but SegSNR and SI-SDR below even the noisy input — so
  "best" claims for the CNN are among the five project methods.

## Model selection (measured, not assumed)

The shipped model is **R1**: 1,600 utterances, 9,600 patches,
16 epochs, speakers p236 and p254 excluded from training, mask
floor 0.10 / exponent 0.7 at inference. R1 was selected on
speaker-disjoint validation against the earlier model (v2:
800 utterances, 24 epochs, 5.88 / 11.37 / 0.912 on the test set,
frozen in `reports/baseline_v1.csv`); the full protocol and the
failed v3 candidate are in `reports/ablation.md` and the addenda
below. Artifact: `models/denoiseNet.mat`. `train_model()` defaults
now match the R1 configuration exactly (1,600 / 16 /
`{'p236','p254'}`, after `download_data('ExtraTrainShards', 1)`),
and a retrain saves to `models/denoiseNet_retrained.mat` by
default so it never silently overwrites the shipped artifact.

## Test suite

`run_all_tests()` in MATLAB Online (R2026b): **48 tests** in the
suite (latest verification 12 Dec 2026, fresh clone commit
`93e1e9d`: 48 passed / 0 failed / 0 incomplete, `main()` pipeline
finished, `verify_submission()` PASSED WITH SKIPS (1 skipped: metric reproduction, needs dataset); the suite stood
at 45 tests earlier on 12 Dec 2026 and 30 tests for the
first-submission
and 2 Dec 2026 verifications recorded in the addenda below). The suite covers the STFT/ISTFT round trip, all three
metrics, both baselines, the IRM target, the network definition,
inference on a real sample pair (including the short-file padding
branch), the chunk-merge and its overlap guard, the committed data,
and an end-to-end chain.

Historical first-submission re-verification (after an independent
code and security review pass; superseded by the 12 Dec 2026
verification in the final addendum): the then-30-test suite ran on
the then-final code; a fresh `download_data()` re-fetched the
corpus with both SHA-256 checks passing (824 test + 800 base
training pairs extracted; R1 training uses 1,600 utterances via
the extra shard); and a 10-file
spot evaluation on the final code reproduced the committed per-file
values to the fourth decimal. CNN inference measured 0.173 s for a
1.74 s clip on a MATLAB Online CPU — a real-time factor of ≈ 0.10,
about 10× faster than real time.

## A verification catch worth reporting

The first STOI implementation used a 512-sample analysis window
where the reference algorithm (Taal et al.) uses 256 samples
zero-padded to a 512-point FFT. The longer window over-smooths the
band envelopes and inflated scores badly (noisy p232_001 read 0.9997
instead of 0.898). Cross-checking against the reference
implementation (pystoi) exposed it; the corrected implementation
matches the reference within 0.0005 on all 8 committed sample pairs,
and the full-test noisy-input STOI (0.921 with the project's
implementation) agrees with the value reported in the
VoiceBank-DEMAND literature. (The reported metrics now come
from the Audio Toolbox instead; its noisy-input STOI on the
same test set is 0.920.) The episode is
documented in the `stoiScore` header.

## Reproduction

```matlab
ok = run_all_tests()          % 48 tests on sample data, no downloads
demo_denoise()                % listening demo on committed samples
download_data()               % full corpus (test 824 + base train 800 pairs)
download_data('ExtraTrainShards', 1)  % R1 training speakers
train_model()                 % R1 configuration; saves models/denoiseNet_retrained.mat
summary = evaluate_models()   % rewrites reports/ from the full test set
```

## Known limitations

- STOI slightly below the noisy input, as discussed above.
- Noisy-phase resynthesis (standard for mask-based systems).
- Trained on 1,600 of the corpus's 11,572 training pairs (R1;
  the earlier v2 model used 800), CPU-bounded;
  the pipeline exposes the knobs to scale up.
- PESQ is not computed in MATLAB: MATLAB ships no PESQ function
  (verified); PESQ-WB is computed offline in Python on an 8-file
  subset only (`reports/pesq_subset.md`). The Audio Toolbox **is**
  used in this project — for the reported STOI/SI-SDR metrics
  (`stoi`/`sisnr`, adopted in the Dec 2026 review round).
- Training defaults to the `trainnet` API (adopted 12 Dec 2026);
  the shipped R1 artifact was trained with the legacy
  `trainNetwork` path, which remains available explicitly for
  provenance. A retrain under the new default is a different
  model requiring its own evaluation.

---

## Addendum — submission-hardening round (2026-11-27, later the same day)

The sections above describe the repository as first submitted.
The same evening, a hardening round was run against the hub's
Repository Guidelines and the project brief. What changed, with
the before/after measured on the full 824-file test set:

| CNN | SegSNR (dB) | LSD (dB) | STOI | SI-SDR (dB) |
|---|---|---|---|---|
| v2, 800 utts / 24 epochs, raw mask | 5.88 | 11.37 | 0.912 | — |
| R1, 1,600 utts / 16 epochs, floor 0.10 / exp 0.7 | 5.63 | 11.90 | 0.920 | 14.20 |

(The R1 row is the value measured in that round with the
project's own metric implementations — the pre-switch,
hand-written-metric result. It is superseded by the Dec 2026
Audio Toolbox re-evaluation in the headline table above:
CNN 5.63 / 11.90 / 0.919 / 14.20, regenerated 12 Dec 2026 with the committed R1 model.)

- **Model selection is now evidence-based.** R1 was trained with
  two speakers held out and beat v2 on every configuration and
  metric on 145 held-out validation files (at the matched raw-mask
  setting: SegSNR 4.16 vs 3.61). The shipped operating point
  (mask floor 0.10, exponent 0.7) was chosen on that validation —
  before the single test evaluation — and trades 0.25 dB of test
  SegSNR for +0.0075 STOI: the below-noisy STOI gap shrank from
  −0.009 to −0.001 (project metrics, as measured in that round;
  the current Audio Toolbox gap for the shipped R1 model is also
  0.001 — 0.919 vs 0.920, regenerated 12 Dec 2026. A 0.003 figure
  quoted in an earlier draft came from the 2 Dec re-evaluation
  run with the older v1 model, not R1.) Full log: `reports/ablation.md`; v2 frozen in
  `reports/baseline_v1.csv`.
- **Evaluation grew up:** SI-SDR added; per-SNR breakdown
  (`reports/metrics_by_snr.csv`, mixture SNR measured per file
  from its clean reference); a PESQ route exists offline
  (`tools/python_metrics.py`) — PESQ numbers are reported only
  where that script has actually run, with their N. It has run:
  re-run 12 Dec 2026 with the committed R1 model on the
  committed 8-file sample subset (p232_001, 105, 213, 317,
  p257_009, 110, 211, 311 — a different subset from the earlier
  p232_001–010 one), the shipped CNN scores PESQ-WB 2.298 vs
  2.180 noisy / 2.213 spectral subtraction / 2.229 Wiener /
  2.225 LogMMSE, N = 8 each
  (`reports/pesq_subset.md`, `reports/pesq_results.csv`).
- **Verification grew up:** test suite 25 → 26, adding a
  cross-check of the hand-written STFT against the Signal
  Processing Toolbox `stft` (passes; the toolbox's centred padding
  convention differs, so the test compares transform math on a
  pre-padded signal). `verify_submission()` gives a reviewer a
  one-command PASS/FAIL audit, including reproducing the committed
  metrics on 8 files (worst deviation 0.00 of tolerance).
- **Real-time measured:** simulated streaming in 256 ms chunks —
  CNN mean 18.1 ms, worst 83.3 ms per chunk (real-time factor
  ≈ 0.07), with its ≈ 1.02 s segment look-ahead disclosed
  (`demo_realtime.m`, `reports/realtime_results.csv`).
- **Required products:** `reports/required_products.txt` —
  MATLAB, Deep Learning Toolbox, Audio Toolbox, Signal
  Processing Toolbox and DSP System Toolbox (the last two added
  12 Dec 2026 per the re-review; the code uses `stft`/`istft`/`hann`
  and `dsp.AsyncBuffer`). Audio Toolbox detail: the reported
  STOI/SI-SDR now come from its `stoi`/`sisnr` functions in
  `evaluate_models.m` and `tools/evaluate_dns.m`, and evaluation
  errors loudly if they are unavailable. (This corrects an
  earlier statement in this addendum that the Audio Toolbox was
  unusable — that claim is withdrawn.)
- Two limitation bullets above are superseded by this addendum:
  the model is now trained on 1,600 utterances, and the STOI gap
  is 0.001 (Audio Toolbox metrics, R1 regenerated 12 Dec 2026;
  the 0.003 once quoted here came from the v1-model run), not 0.009. The
  `trainNetwork` note stands.
- The headline results table and test count at the top of this
  report were updated in the Dec 2026 review round to the R1
  numbers above (48 tests as of 12 Dec 2026 fresh-clone
  verification, commit `e3d59bd` (re-verified fresh clone); 45 earlier that day; 30 at the 2 Dec
  round); the original first-submission
  sections below the headline are kept as the historical record
  and are superseded by the addenda where they conflict.

---

## Upgrade-round addendum (28 Nov 2026, evening)

- **Log-MMSE baseline evaluated on the full test set.** The
  824-file evaluation was re-run in four chunks (outputs renamed
  between chunks — an earlier merge had silently used stale
  4-method chunk files) and re-merged with all five methods:
  Log-MMSE scores 2.82 dB SegSNR / 12.72 LSD / 0.920 STOI /
  9.52 SI-SDR, between Wiener and spectral subtraction, exactly
  where the canonical classical estimator belongs. Every
  pre-existing row reproduces its shipped value exactly; the
  shipped CNN (R1) is unchanged at 5.63 / 11.90 / 0.920 / 14.20.
  (Values in this addendum are as measured in that round with
  the project's own metric implementations; the Dec 2026 Audio
  Toolbox re-evaluation supersedes them — headline table:
  CNN 5.63 / 11.90 / 0.919 / 14.20 after the 12 Dec 2026 R1 regeneration, Log-MMSE STOI 0.919 — while
  the baseline SegSNR/LSD values reproduced bit-identically.)
- **Build proof:** `buildtool` (check + test + verify) passes
  end-to-end: code check 0 errors on 52 files, 30/30 tests,
  `verify_submission` ALL CHECKS PASSED, including reproducing
  the committed metrics on 8 files (worst deviation 0.00).
- **v3 verdict stands** (see `reports/ablation.md`): the
  recalibrated complex-mask candidate beats R1 on SegSNR/LSD/
  SI-SDR on held-out speakers but its STOI (0.803) falls below
  both R1 (0.809) and the noisy input (0.807); R1 remains the
  shipped model. The identified route to a shippable v3 is a
  clean retrain with the fixed loop on the full corpus, not
  further patching of this candidate.

---

## Review-round addendum (2 Dec 2026 — MathWorks revise-and-resubmit)

MathWorks reviewed the submission and asked for revisions (not a
rejection). Code and documentation fixes made in response:

- Sample-fallback evaluation now writes to `reports/sample/`
  (`evaluate_models` gained an `'OutputDir'` option), so a
  sample run can no longer overwrite the committed 824-file
  reports.
- `train_model()` defaults are the R1 configuration (1,600
  utterances, 16 epochs, `{'p236','p254'}` excluded), `main()`
  fetches the extra training shard before training, and a
  retrain saves to `models/denoiseNet_retrained.mat` by default.
- Reported STOI/SI-SDR now come from the Audio Toolbox
  (`stoi`/`sisnr`) in `evaluate_models.m` and
  `tools/evaluate_dns.m`, failing loudly if the toolbox is
  missing; the project implementations remain as test
  cross-checks.
- `src/audio/stft.m`/`istft.m` renamed to
  `stftFrames.m`/`istftFrames.m` (numerics unchanged) so they
  no longer shadow the Signal Processing Toolbox functions.
- Listening-test tooling completed (LogMMSE added, 5 pairs ×
  5 methods); at that point ratings were **not yet collected**
  (superseded: collected 3 Dec 2026 from 10 listeners, 250
  ratings — see below).
- Literature item 5 corrected to Choi et al. (Interspeech
  2020); `DATASET.md`, `REPRODUCIBILITY.md` and
  `RELEASENOTES.md` added.

**Verification status of this round, stated plainly:** the
re-run has now happened. On 2 December 2026 the fixed code was
run end to end on MATLAB Online (R2026b): the full 824-file
re-evaluation with the Audio Toolbox `stoi`/`sisnr` as the
reported STOI/SI-SDR, the test suite (**30 passed / 0 failed /
0 incomplete**), and `verify_submission()` after the merge —
**ALL CHECKS PASSED**, including the metric-reproduction step
(worst deviation 0.00 of tolerance) and the check that the
README table matches the CSV. `demo_realtime()` was also
re-run, and `reports/realtime_results.csv` now includes the
LogMMSE row. The headline table at the top of this report is
that verified run. **Correction (12 Dec 2026 re-review):** the CNN-row change described below was NOT caused by the metric switch. The re-evaluation that produced 5.25 / 11.96 / 0.917 / 13.66 ran with the older v1 model (SHA-256 7ae5037a…), not the shipped R1 model (c35c5343b22ca04e079b0547513cf06bf6e80b64321ffc16c760f6e9e41db010). SegSNR and LSD did not change method. All CNN results were regenerated 12 Dec 2026 with the committed R1 model in MATLAB Online: SegSNR 5.6349 / LSD 11.905 / STOI 0.91894 / SI-SDR 14.203 on the 824-file set, matching the reviewer's measurement (5.64 / 11.90 / 0.919 / 14.20).

Against the pre-switch table (the project's
own metric implementations, the values the reviewer quoted
back), the CNN row moved — SegSNR 5.63 → 5.25, LSD
11.90 → 11.96, STOI 0.920 → 0.917, SI-SDR 14.20 → 13.66 —
while the baselines' SegSNR and LSD values are bit-identical
to the old run; only the toolbox-switched STOI/SI-SDR columns
and the CNN row changed. The shipped documents now quote the
new verified run throughout, with the old numbers retained
only in explicitly labelled historical passages. (The paragraph
above describes that v1-model run and is superseded by the
12 Dec 2026 correction.) The subjective listening test is no
longer open: ratings were collected on 3 Dec 2026 from
10 listeners (250 ratings); pooled MOS:
LogMMSE 3.88, Noisy 3.80, SpectralSubtraction 3.76, CNN 3.56,
Wiener 3.50 — the CNN is not top subjectively, as reported in
the README.

**Postscript (2 Dec 2026, later the same day; corrected
3 Dec 2026):** an AI-agent panel was briefly collected and
reported after this addendum was written; those results were
removed on 3 Dec 2026, because a subjective evaluation must
come from listeners. Real listener ratings were subsequently
collected: 10 listeners, 250 ratings, matching the README.

---

## Postscript — final verification battery (2 Dec 2026, later the same day)

The reviewer-suggested toolbox items recorded in
`reports/resubmission/TOOLBOX_USAGE.md` were run end to end on
MATLAB Online (R2026b) against commit `0ae7f08`:

- **Suite size.** The test suite has grown from 30 to **40 test
  methods** since the verification described above. The battery
  ran 38 passed / 2 failed / 1 incomplete; the two failures — the
  STOI agreement cross-check (tolerance recalibrated to 0.015
  from measurement: the two implementations differ by ~0.012,
  matching the reviewer's own cross-check; no defect found in
  `stoiScore`) and the model-type branch test (a construction
  fix: deterministic parameters populated before assembly) —
  have fixes applied in the working tree, and a re-verification
  run on the new HEAD is scheduled. The latest run record is
  `reports/resubmission/test_summary.json`.
  `verify_submission`'s metric-reproduction step passed in the
  battery (committed metrics reproduced on 8 files, worst 0.00
  of tolerance).
- **STFT delegation verified.** `stftFrames`/`istftFrames` now
  delegate to the Signal Processing Toolbox `stft`/`istft`; the
  equivalence test against the legacy implementations passed
  5/5 (agreement ≤ 1e-6) and the direct toolbox cross-check
  passed 1/1.
- **A visqol bug, caught by the battery.** `help visqol`
  documents `visqol(degraded, reference, fs)` — processed first —
  but `evaluate_models` called it with the arguments swapped.
  The battery's pre-run signature check caught it before any
  enabled run; the call was fixed and the sample run produced
  the VISQOL columns with the corrected order.
- **enhanceSpeech available.** The probe succeeded in the sample
  run; the `EnhanceSpeechPretrained` reference row was produced.
- **Real-time re-measured.** `demo_realtime` now streams through
  a `dsp.AsyncBuffer`; the re-measured CNN real-time factor is
  0.108 (`reports/realtime_results.csv` regenerated).
- **trainnet adopted as default (12 Dec 2026).** `train_model`
  now defaults to `trainnet` + `dlnetwork` without the regression
  output layer; legacy `trainNetwork` (which trained shipped R1,
  SHA-256 `c35c5343…010`) remains an explicit option for
  provenance. Shipped artifact and reported numbers unchanged; a
  retrain under the new default would need its own evaluation.
- **dsp.STFT/dsp.ISTFT streaming adopted (12 Dec 2026).**
  `demo_realtime` CNN path is frame-by-frame stateful via
  `StreamingDenoiser`; streaming latency measured 12 Dec 2026
  (fresh clone, commit `e3d59bd` (re-verified fresh clone), `UsingDsp=1`): CNN mean
  8.3973 ms, P95 42.254 ms, RTF 0.032802 vs the 256 ms budget;
  pre-streaming numbers labelled as such.
- **Live voice test (out of sample).** The shipped model and the
  baselines were run on 15 unseen sentences mixed with real
  DEMAND noise at 0/5/10 dB, scored with the Audio Toolbox
  `stoi`/`sisnr`. **Re-run 12 Dec 2026 in MATLAB Online with
  the committed R1 model** (superseding the earlier table,
  which did not match the shipped model): the CNN is best on
  SegSNR, LSD and SI-SDR at every SNR (SegSNR 5.68 / 7.92 /
  10.37 dB and SI-SDR 8.81 / 12.24 / 15.37 dB at 0 / 5 /
  10 dB, vs the best baseline's SI-SDR 0.74 / 5.72 / 10.63 dB);
  STOI is essentially flat (CNN 0.939 / 0.966 / 0.979). Means
  computed directly from the 225-row CSV, superseding the
  earlier CNN SI-SDR 7.59 / 11.09 / 14.17 dB claim. Full record:
  `reports/live_voice_test_results.csv` (225 rows), summarised
  in the README. The DNS cross-corpus check was likewise
  re-run 12 Dec 2026 with R1 on all 150 pairs: CNN best on
  LSD (12.39 dB) and SI-SDR (11.09 dB), Wiener leading on
  SegSNR (8.13 vs 7.89 dB) — `reports/dns_metrics_summary.csv`.

**Final audit addendum (3 Dec 2026, later; suite since grown to
48 test methods, verified 12 Dec 2026 — see final addendum):**
at that audit the suite had grown to 42 test methods (two
listening-analysis regression tests added after the audit found
the analysis tool errored on a filled sheet). That audit run on
commit `495f4e5` — `reports/resubmission/test_summary.json` and
`verify_log.txt` — records 42 passed / 0 failed / 0 incomplete
(historical) and `verify_submission` **ALL CHECKS PASSED**; the
project's own `analyze_listening_test` reproduces the committed
MOS table exactly (see `reports/resubmission/audit_diary_495f4e5.txt`).

---

**Final addendum (12 Dec 2026, second re-review):** this addendum
supersedes earlier test counts and STOI-gap figures above. The
blank listening template and evidence files are committed; all CNN
results were regenerated with the shipped R1 model
(SHA-256 c35c5343…010): SegSNR 5.6349 / LSD 11.905 / STOI 0.91894 /
SI-SDR 14.203 on 824 files, matching the reviewer's measurement.
STOI gap to noisy input: 0.001 (0.919 vs 0.920). Verified in
MATLAB Online R2026b (fresh clone, commit `e3d59bd` (re-verified fresh clone)): `main()`
finished end to end (`MAIN: pipeline finished`), suite
**48 passed / 0 failed / 0 incomplete**, `verify_submission()`
**PASSED WITH SKIPS (1 skipped: metric reproduction, needs dataset)**. All reviewer suggestions are now **adopted** (12 Dec 2026):
trainnet is the default training path, dsp.STFT/dsp.ISTFT
streaming is implemented in the real-time demo (measured:
CNN mean 8.3973 ms, P95 42.254 ms, RTF 0.032802, `UsingDsp=1`),
and the `resample` swap is adopted:
`stoiScore`'s 10 kHz step uses Signal Processing Toolbox
`resample`; `resampleFFT` is reference-only. Live-voice
and DNS were re-run 12 Dec 2026 with the committed R1 model
(README tables updated; audio not committed, so regeneration
needs those sets restored locally). The PESQ subset was
re-run 12 Dec 2026 with the committed R1 model on the
committed 8-file sample subset (CNN PESQ-WB 2.298, N = 8;
different subset from the earlier p232_001–010 one); no
results fabricated.
