# Reviewer guide

Thank you for reviewing this submission for **Project #193 (Speech
Background Noise Suppression with Deep Learning)**. This page is the
fastest path to verifying the work.

## The 5-minute path

```matlab
main()                   % single entry point: tests → demo → evaluation
```

or stage by stage:

```matlab
ok = run_all_tests()     % the test suite (48 test methods), sample data only, no downloads
demo_denoise()           % before/after .wav files + spectrograms in results/demo/
```

Then read `reports/EVALUATION.md` for the verified objective results
(full 824-file test set) and the README's results table.

## The full path (reproduce everything)

```matlab
download_data()          % VoiceBank-DEMAND: 824 test pairs + 800 training pairs
download_data('ExtraTrainShards', 1)   % extra shard: the R1 training speakers
train_model()            % R1 config (see below); saves models/denoiseNet_retrained.mat
                         % — it NEVER overwrites the shipped models/denoiseNet.mat
summary = evaluate_models()   % rewrites reports/metrics_*.csv and reports/EVALUATION.md
% (For very long evaluations, EVALUATE_MODELS accepts 'StartIndex'/'MaxFiles'
%  chunks; MERGE_EVALUATION combines the chunk outputs into the final reports.)
```

## Where the evidence lives

| Claim | Evidence |
|---|---|
| The pipeline runs end to end | `run_all_tests()` — 48 test methods incl. an end-to-end chain on a real sample pair. The suite stood at 30 tests for the pre-Section-6 verification (2 Dec 2026) and has since grown (45 earlier on 12 Dec 2026); latest verification 12 Dec 2026 (MATLAB Online R2026b, fresh clone, commit `e3d59bd` (re-verified fresh clone)): 48 passed / 0 failed, `main()` pipeline finished, `verify_submission()` PASSED WITH SKIPS (1 skipped: metric reproduction, needs dataset) |
| The CNN beats the classical baselines on segmental SNR, LSD and SI-SDR; its STOI gap to the noisy input is 0.001 (0.919 vs 0.920 — see the README) | `reports/EVALUATION.md`, `reports/metrics_summary.csv` (means over the full test set), `reports/metrics_per_file.csv` (every file, auditable) |
| The metrics are trustworthy | The **reported** STOI and SI-SDR come from the Audio Toolbox functions `stoi` / `sisnr` (`evaluate_models.m`, `tools/evaluate_dns.m`); evaluation errors loudly if they are unavailable. The project's own implementations are kept as cross-checks: `tests/test_Metrics.m` (STOI(x, x) = 1, STOI falls as noise rises, LSD(x, x) = 0, segmental SNR of a perfect estimate = clip maximum) and a cross-validation of `stoiScore` against the reference algorithm (pystoi): agreement within 0.0005 on all 8 sample pairs — see the `stoiScore` header for the window-length bug this caught |
| No test-set leakage | Training pairs come only from the corpus's 28-speaker training set; the test set's two speakers (p232, p257) never appear in training. `download_data.m` keeps the splits in separate folders and `prepare_training_data.m` reads only the training folders |
| The demo is real | `demo_denoise()` regenerates every demo .wav from the committed sample inputs with the committed model |

## Design decisions worth knowing

- **Toolboxes, as the brief requires.** The network uses the Deep
  Learning Toolbox, and the reported STOI/SI-SDR use the Audio
  Toolbox (`stoi`/`sisnr`). The STFT/ISTFT frames functions were
  renamed `stftFrames`/`istftFrames` (Dec 2026) so they no longer
  shadow the Signal Processing Toolbox functions of the same
  name, and their bodies now delegate to the toolbox
  `stft`/`istft`; the delegation is verified equivalent to the
  legacy hand-written implementations to ≤ 1e-6
  (`tests/testToolboxEquivalence.m`, 5/5 in the final battery),
  and the project's STOI/SI-SDR implementations remain in
  `src/metrics/` as test cross-checks only. The STOI cross-check
  (`stoiScore`) resamples to 10 kHz with Signal Processing Toolbox
  `resample` (required there, no fallback); `resampleFFT` is
  reference-only. Training's default stays `trainNetwork` for
  shipped-model provenance — R1 is the exact reviewed
  `trainNetwork` artifact (SHA-256 `c35c5343…010`, checked by
  `verify_submission`), and a `trainnet` default would be a
  different model needing full revalidation; `train_model_trainnet.m`
  is the alternative for a future retraining.
- **Percentile noise floor.** Both classical baselines estimate noise
  from the 10th percentile of each frequency bin over time, because
  VoiceBank-DEMAND mixtures do not guarantee a noise-only head segment.
- **Small network on purpose.** ~24k parameters. The shipped
  model **R1** was trained on 1,600 utterances (9,600 patches,
  16 epochs) with speakers **p236 and p254 excluded** from
  training (they are the validation speakers), using the default
  training set plus `download_data('ExtraTrainShards', 1)`.
  `train_model()` defaults now match this R1 configuration
  exactly, and save to `models/denoiseNet_retrained.mat`.
- **Honest reporting.** The evaluation script writes per-file metrics,
  not just means, and the README states the limitations (noisy phase,
  compact model, the 0.001 STOI gap) next to the results. A
  sample-only evaluation run writes to `reports/sample/` and
  never overwrites the committed 824-file reports.
