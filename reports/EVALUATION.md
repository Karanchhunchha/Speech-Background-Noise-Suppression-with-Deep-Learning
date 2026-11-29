# Objective evaluation

Data: VoiceBank-DEMAND standard test set (data/voicebank). Files evaluated: 824 (combined from 4 chunked runs). Metrics are means over files (segmental SNR and STOI: higher is better; LSD: lower is better).

| Method | Segmental SNR (dB) | LSD (dB) | STOI | SI-SDR (dB) |
|---|---|---|---|---|
| Noisy | 1.52 | 14.50 | 0.921 | 8.45 |
| SpectralSubtraction | 2.08 | 13.60 | 0.922 | 8.87 |
| Wiener | 2.99 | 12.71 | 0.919 | 9.62 |
| LogMMSE | 2.82 | 12.72 | 0.920 | 9.52 |
| CNN | 5.63 | 11.90 | 0.920 | 14.20 |

Per-SNR breakdown: `metrics_by_snr.csv`. Per-noise-type breakdown is not reported: the distributed corpus files carry no per-file noise-type label, and none is inferred.

Segmental-SNR improvement of the CNN over the noisy input: 4.12 dB.

## Cross-corpus check — Microsoft DNS (test only)

Data: Microsoft DNS Challenge (Interspeech 2020) synthetic no-reverb test set — all 150 clean/noisy pairs (16 kHz, 10 s each), taken from the official source and SHA-256-verified against the dataset's own object hashes. The shipped model was trained on VoiceBank-DEMAND only; DNS was used for testing only. Mean input SNR of the set: 9.07 dB. Produced by `tools/evaluate_dns.m` (which calls only the repository's own enhancement and metric functions); per-file scores in `dns_metrics_per_file.csv`.

| Method | Segmental SNR (dB) | LSD (dB) | STOI | SI-SDR (dB) |
|---|---|---|---|---|
| Noisy | 7.30 | 14.31 | 0.915 | 9.23 |
| SpectralSubtraction | 7.78 | 14.00 | 0.916 | 9.54 |
| Wiener | 8.13 | 13.88 | 0.915 | 9.90 |
| LogMMSE | 8.04 | 13.52 | 0.916 | 9.83 |
| CNN | 7.89 | 12.39 | 0.912 | 11.09 |

Read plainly: on an unseen corpus the CNN keeps the best spectral fidelity (LSD) and the best SI-SDR, but it does not beat the Wiener filter on segmental SNR, and its STOI is 0.003 below the noisy input. Cross-corpus generalisation is partial. This table is reported as measured — it is not rounded into a win.

