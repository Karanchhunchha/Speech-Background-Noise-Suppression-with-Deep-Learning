# Reproduction check - Project #193
Speech Background Noise Suppression - retrain vs shipped R1 model.
Date: 2026-12-02. Retrain 17:11:02-19:00:11 IST; evaluation 19:27-20:13 IST.
Goal: prove the corrected training path reproduces the shipped R1 model closely, without touching the shipped model or any committed report.
## Training configuration (defaults of train_model.m)
- NumUtterances: 1600
- Epochs: 16
- ExcludeSpeakers: {'p236', 'p254'}
- ModelFile: models/denoiseNet_retrained.mat
- Extra training shard: download_data('ExtraTrainShards', 1) before training.
  Downloaded extra training shard 2 of 5 (about 420 MB); SHA-256 verified for
  the clone's data/downloads/train1.parquet; extracted 2315 pairs.
- Training output (verbatim):
  - 'Excluded speakers p236, p254: 2584 pairs remain.'
  - 'Prepared 9600 patches from 1600 utterances (mu=0.1597, sigma=0.3042).'
  - 'Training on 9600 patches for 16 epochs...'
  - 'Saved model to .../models/denoiseNet_retrained.mat'
- Training wall time: 6549.0 s (1 h 49 m 09 s), 02-Dec-2026 17:11:02-19:00:11 IST.
## Model integrity
- Shipped model models/denoiseNet.mat: 297,335 bytes.
  SHA-256: 7ae5037afa4ad2282786d19d7a277b14153816e00ee4728b4ececa8b839546e4
- Retrained model models/denoiseNet_retrained.mat: 297,873 bytes.
  SHA-256: b212575d4731cea69c7fe4d39fcc5983d0bc3071d6fa730294550a8a89dc05a3
- The shipped model file was byte-unchanged after the run: its SHA-256 in a fresh session matched the pre-training snapshot (denoiseNet_before_check.mat, kept at the Drive root during the run) exactly.
- NOTE - Drive read fault in the first session: after training, the shipped file temporarily read as empty (strcmp of the file contents returned 0; fread 0 bytes; whos -file / load failed) although its directory metadata stayed intact (297,335 bytes, dated 02-Dec-2026 08:49:23, before the session) and the snapshot copy still read fully. A clean Exit MATLAB and fresh reopen of MATLAB Online resolved it; the hash check above then proved the shipped file byte-identical to the snapshot. No restore from the snapshot was needed. The snapshot file was deleted after the hash evidence was recorded here.
## Evaluation
- Subset: first 100 VoiceBank-DEMAND test pairs (files 1..100 of the 824 in data/voicebank/noisy_test), the same 100 files in the same order for both models (file lists verified identical).
- Shipped model: evaluate_models('MaxFiles', 100, 'OutputDir', 'reports/resubmission/retrain_eval/shipped') - 200.7 s.
- Retrained model: REPRO_EVAL.m (repo root) - 5.8 s; it reads the shipped run's file list and loops the same pairs with denoiseWithNet + the repo's segSnrDb / lsdDb and Audio Toolbox stoi() / sisnr(). Output: reports/resubmission/retrain_eval/retrained/metrics_per_file_cnn.csv.
- Metrics: SegSNR and LSD from the repo's metric code; STOI from Audio Toolbox stoi(); SI-SDR from Audio Toolbox sisnr(). Means over 100 files.
- The committed reports reports/metrics_summary.csv, reports/metrics_per_file.csv, reports/metrics_by_snr.csv and reports/EVALUATION.md were not touched (all still dated 02-Dec-2026 09:13, before this run).
## Results - mean over the 100-file subset
| Metric | R1 shipped (CNN) | Retrained (defaults) | Difference |
| SegSNR (dB) | 6.0940 | 6.3149 | +0.2209 |
| LSD (dB) | 12.2678 | 12.2534 | -0.0145 |
| STOI | 0.9200 | 0.9189 | -0.0011 |
| SI-SDR (dB) | 14.2294 | 14.4854 | +0.2560 |
## All methods (shipped run, same 100 files)
| Noisy | 2.1509 | 14.9595 | 0.9196 | 8.5063 |
| SpectralSubtraction | 2.6880 | 13.9912 | 0.9201 | 8.7614 |
| Wiener | 3.5720 | 13.1001 | 0.9171 | 9.4783 |
| LogMMSE | 3.3924 | 13.1427 | 0.9177 | 9.3895 |
| CNN (R1 shipped) | 6.0940 | 12.2678 | 0.9200 | 14.2294 |
| CNN (retrained) | 6.3149 | 12.2534 | 0.9189 | 14.4854 |
## Conclusion
The retrained model reproduces the shipped R1 model closely on the same 100 test files: SegSNR +0.22 dB, SI-SDR +0.26 dB, LSD -0.01 dB, STOI -0.0011 - all small against the per-file spreads (CNN SegSNR std 3.92 dB, SI-SDR std 4.41 dB).
