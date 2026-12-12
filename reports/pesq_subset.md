# PESQ (offline, subset)

PESQ (ITU-T P.862, wideband) cannot run inside this project's
MATLAB environment, so it was computed offline with
`tools/python_metrics.py` (the `pesq` Python package) on enhanced
clips exported by
`evaluate_models('MaxFiles', 8, 'SaveEnhancedDir', ...)`.

**Sample: N = 8 files** — the committed 8-file sample subset
(p232_001, 105, 213, 317, p257_009, 110, 211, 311), enhanced by the
shipped R1 model at its shipped defaults. Re-run 12 Dec 2026 with
the committed R1 model; this subset differs from the earlier
p232_001–010 subset, so these numbers supersede the earlier ones. This is a subset result;
the full-set metrics (SegSNR / LSD / STOI / SI-SDR, N = 824) are in
`metrics_summary.csv`.

| Method | PESQ-WB (mean, N = 8) |
|---|---|
| Noisy | 2.180 |
| SpectralSubtraction | 2.213 |
| Wiener | 2.229 |
| LogMMSE | 2.225 |
| CNN (shipped) | **2.298** |

Per-file scores: `reports/pesq_results.csv` (40 scores).
The CNN ranks first on PESQ as it does on the full-set metrics.
