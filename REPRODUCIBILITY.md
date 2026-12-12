# Reproducibility

Exact steps to reproduce this repository's results. Everything runs
from the repository root in MATLAB (verified on R2026b).

## Requirements

- MATLAB
- Deep Learning Toolbox (CNN definition, training, inference)
- Audio Toolbox — the **reported** STOI and SI-SDR are computed
  with its `stoi(processed, reference, fs)` and
  `sisnr(processed, reference)` functions. `evaluate_models()` and
  `tools/evaluate_dns.m` error loudly if these are unavailable;
  there is no silent fallback. The project's own `stoiScore` /
  `sisdrDb` implementations remain in `src/metrics/` only as
  cross-checks exercised by the test suite.
- Signal Processing Toolbox (required): `stftFrames` /
  `istftFrames` delegate to its `stft` / `istft` (and `hann`),
  so the baselines, inference and metrics all need it.
- DSP System Toolbox (required): `demo_realtime()` streams
  through `dsp.AsyncBuffer`.

## 1. Quick check (fresh clone, no downloads)

```matlab
ok = run_all_tests()     % full test suite (45 methods) on the committed sample pairs
demo_denoise()           % before/after audio + spectrograms
verify_submission()      % one-command reviewer self-check
```

Note: `verify_submission()`'s 8-file metric-reproduction step runs
only after `download_data()` (step 2) and is **skipped on a fresh
clone**; the other checks still run.

## 2. Full data

```matlab
download_data()                        % 824 test pairs + 800 training pairs, SHA-256 verified
download_data('ExtraTrainShards', 1)   % extra training shard (R1 training speakers)
```

## 3. Evaluation (824-file test set)

```matlab
summary = evaluate_models()            % writes reports/metrics_per_file.csv,
                                       % reports/metrics_summary.csv,
                                       % reports/metrics_by_snr.csv, reports/EVALUATION.md
update_readme_results()                % regenerates the README results table from the CSV
make_results_chart()                   % regenerates reports/results_chart.png from the CSV
demo_realtime()                        % regenerates reports/realtime_results.csv
```

Sample safety: if the full test set has not been downloaded,
`evaluate_models()` falls back to the 8 committed sample pairs and
writes **all** outputs to `reports/sample/` — it never overwrites
the canonical 824-file reports. A subset run
(`evaluate_models('MaxFiles', 8)`, or any `StartIndex`/`MaxFiles`
combination covering fewer than all pairs) likewise writes to
`reports/subset/`; only a full run writes to `reports/`. An
explicit output folder can be chosen with `evaluate_models('OutputDir', ...)`.

## 4. Retraining the shipped model (R1)

```matlab
train_model()   % defaults ARE the R1 configuration:
                %   NumUtterances 1600, Epochs 16,
                %   ExcludeSpeakers {'p236','p254'}
```

A retrain saves to **`models/denoiseNet_retrained.mat`** by
default. It never silently overwrites the shipped
`models/denoiseNet.mat`; replacing the shipped artifact requires
passing `'ModelFile', 'denoiseNet.mat'` explicitly.

`main('Full', true)` performs steps 2–4 (download, extra shard,
train, evaluate) in one call.

## 5. Subjective listening test

```matlab
make_listening_test('NumPairs', 5)     % 5 pairs x 5 methods (incl. LogMMSE), blinded
% ... listeners fill in listening_test/rating_sheet.csv ...
results = analyze_listening_test()     % per-method mean opinion scores
```

See `reports/listening_test/README.md` for the full protocol.
Ratings have been collected (10 listeners, 250 ratings,
3 Dec 2026; pooled MOS in the README); the blank template
`rating_sheet.csv` stays blank for re-runs.
