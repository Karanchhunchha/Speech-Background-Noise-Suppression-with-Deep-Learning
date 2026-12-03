# Dataset

## VoiceBank-DEMAND

This project uses the **VoiceBank-DEMAND** corpus (Valentini-Botinhao
et al., Edinburgh DataShare, DOI
[10.7488/ds/2117](https://doi.org/10.7488/ds/2117), CC BY 4.0):
clean read speech mixed with DEMAND environmental noise.

- Training mixtures at 0 / 5 / 10 / 15 dB SNR.
- Standard test set: **824 clean/noisy pairs** from two speakers
  (p232, p257) who never appear in training or model selection,
  at 2.5 / 7.5 / 12.5 / 17.5 dB SNR.
- The shipped model **R1** was trained on 1,600 training utterances
  with speakers **p236 and p254 excluded** (validation speakers).

## How to get it

```matlab
download_data()                        % test set (824 pairs) + first 800 training pairs
download_data('ExtraTrainShards', 1)   % extra training shard used for R1
```

`download_data()` fetches the 16 kHz edition from a pinned
Hugging Face mirror of the Edinburgh DataShare release and
verifies every shard by SHA-256 before extracting it to:

```
data/voicebank/clean_test    data/voicebank/noisy_test
data/voicebank/clean_train   data/voicebank/noisy_train
```

The full corpus is **not** committed to this repository. Eight
sample pairs are committed under `data/sample/` (see
`data/sample/SOURCE.md`) so the demo and the test suite run on a
fresh clone with no download.

## Why not the brief's DNS corpus

The brief suggests Microsoft's DNS Challenge data. Its full corpus
is hundreds of gigabytes, which cannot be downloaded or checked in
the environment this project is verified in. VoiceBank-DEMAND is
the standard academic benchmark for this exact task and is small
enough for any reviewer to reproduce end to end. The pipeline is
corpus-agnostic — only `download_data()` knows where files come
from — and the shipped model was additionally evaluated,
unchanged, on the DNS synthetic no-reverb test subset
(`tools/evaluate_dns.m`, results in
`reports/dns_metrics_summary.csv`).
