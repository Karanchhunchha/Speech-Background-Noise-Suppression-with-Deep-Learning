# Subjective listening test — protocol (collected 3 Dec 2026: 10 listeners, 250 ratings)

This folder documents exactly how the subjective (listening)
evaluation required by step 5 of the project brief is run.
**Collection status: collected on 3 Dec 2026.** Ten listeners
each rated all 25 blinded clips (250 ratings, integers 1–5;
two rounds of five listeners, every rating pooled, none
discarded). The filled sheet is `rating_sheet_filled.csv`; the
summary is `reports/listening_test_results.csv` (LogMMSE 3.88,
Noisy 3.80, SpectralSubtraction 3.76, CNN 3.56, Wiener 3.50 —
reported exactly as collected; the methods score closely and
the CNN does not top the subjective panel). (An AI-agent panel
was briefly reported here on 2 Dec 2026; those results were
removed on 3 Dec 2026 — a subjective evaluation must come from
listeners.)

## Protocol

1. **Build the blinded set** (MATLAB, repository root):

   ```matlab
   make_listening_test('NumPairs', 5)
   ```

   This takes the first 5 pairs of the committed sample
   (`data/sample`), enhances each noisy file with every method —
   **Noisy, SpectralSubtraction, Wiener, LogMMSE, CNN** (5 methods,
   LogMMSE included) — shuffles the resulting 25 clips under blind
   names (`clip_01.wav` … `clip_25.wav`) and writes, into
   `listening_test/`:

   - the blinded clips,
   - `answer_key.csv` — clip → source file + method. **Private**
     until all ratings are in; listeners never see it,
   - `rating_sheet.csv` — the sheet listeners fill in.

2. **Collect ratings.** Several listeners (target: at least 3;
   the actual number will be stated with the results) each listen
   to all 25 clips in the sheet's order and fill in one row per
   clip. `rating_sheet.csv` columns:

   | Column | Filled by | Meaning |
   |---|---|---|
   | `Clip` | the tool | blinded clip file name (`clip_01.wav`, …) |
   | `Listener` | the listener | listener name / ID |
   | `Rating_1_to_5` | the listener | 1 = bad, 2 = poor, 3 = fair, 4 = good, 5 = excellent (overall quality / intelligibility, listener's judgement) |

   Ratings are entered **only** by the listeners. No script
   pre-fills them, and no scores are estimated or invented.

3. **Analyse** (after collection):

   ```matlab
   results = analyze_listening_test()
   ```

   This joins the filled sheet to the answer key and reports, per
   method, the number of ratings, the mean opinion score (MOS)
   and an approximate 95% confidence interval. It also writes
   the summary table to `reports/listening_test_results.csv`.

4. **Commit the evidence.** Once collected, the following are
   committed to this repository:

   - the filled `rating_sheet.csv`,
   - the `answer_key.csv`,
   - the summary table `reports/listening_test_results.csv`
     (written by `analyze_listening_test()`),
   - the mean-opinion scores, the number of listeners and the
     method, added to the README Evaluation section.

## Status

- [x] Tooling ready: `tools/make_listening_test.m` (NumPairs 5,
      LogMMSE included), `tools/analyze_listening_test.m`
- [x] Blinded set generated for the collection round
      (25 clips, answer key private)
- [x] Ratings collected — 10 listeners × 25 clips (3 Dec 2026),
      committed as `rating_sheet_filled.csv`; summary in
      `reports/listening_test_results.csv`.
