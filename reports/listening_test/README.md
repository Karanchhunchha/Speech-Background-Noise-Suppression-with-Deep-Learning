# Subjective listening test — protocol (AI-agent panel collected; listener panel — Pending at Karan level)

This folder documents exactly how the subjective (listening)
evaluation required by step 5 of the project brief is run.
**Collection status:** a first panel — five independent
**AI-agent raters** — has been collected and is reported in the
README and in `reports/listening_test_results.csv`, labelled as
an AI-agent panel wherever it appears. **No listener ratings
have been collected yet**; the listener panel is **Pending at
Karan level**, and no listener mean-opinion scores are reported
anywhere in this repository until listeners have filled in the
rating sheet.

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
- [x] Ratings collected — first panel: five independent
      **AI-agent raters**, 125 ratings, committed as
      `rating_sheet_filled.csv`; summary in
      `reports/listening_test_results.csv` (CNN MOS 4.04 highest).
      This panel is labelled as an AI-agent panel wherever
      reported.
- [ ] Listener panel — Pending at Karan level; its filled sheet
      will be added alongside the AI-agent panel's.
