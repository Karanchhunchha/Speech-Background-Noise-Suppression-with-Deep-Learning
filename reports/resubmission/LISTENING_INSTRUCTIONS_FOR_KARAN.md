# Listening test — instructions for Karan (manual step, cannot be automated)

The MathWorks review (item A) requires a subjective listening test with
**real listeners**. The tooling is ready and tested; only the listener
ratings are missing. No listener scores exist yet, and none may be
estimated or filled in by anyone except the listeners themselves.

## What you need

- **At least 5 listeners** (classmates, friends, lab members — anyone
  with normal hearing and headphones). The protocol's bare minimum is
  3; 5 or more is the target. The real number of listeners will be
  stated with the results, so an honest smaller number beats an
  inflated claim.
- The blinded clip set: 25 short clips (`clip_01.wav` … `clip_25.wav`)
  — 5 noisy speech samples, each in 5 versions (noisy original plus
  four enhancement methods), shuffled under blind names.
- One blank rating sheet per listener.

## Where things live

- Protocol and paperwork: `reports/listening_test/`
  - `README.md` — the protocol (also the file reviewers see).
  - `rating_sheet.csv` — the blank sheet (columns: `Clip`,
    `Listener`, `Rating_1_to_5`).
  - `answer_key.csv` — which clip is which method. **Private. Never
    show it to a listener before or while they rate.**
- If the 25 `.wav` clips are not at hand, regenerate the set once in
  MATLAB from the repository root:

  ```matlab
  make_listening_test('NumPairs', 5)
  ```

  This rebuilds the clips, the answer key and the blank sheet together
  (into `listening_test/`). Regenerating creates a *new* shuffle and a
  new answer key, so do it **once, before** handing anything out —
  never in the middle of a collection round.

## How to run the collection

1. Give each listener the 25 clips and a copy of the blank
   `rating_sheet.csv` (a spreadsheet copy or a printout is fine).
   Do **not** tell them which clip is which method, and do not give
   them the answer key.
2. Each listener, wearing headphones, listens to all 25 clips and
   fills in **one row per clip**: their name/ID in `Listener`, and a
   whole-number score in `Rating_1_to_5`:
   1 = bad, 2 = poor, 3 = fair, 4 = good, 5 = excellent
   (overall quality / intelligibility, their own judgement).
3. Collect the filled sheets and merge them into a single
   `rating_sheet.csv`: 25 rows per listener, every row with the
   listener's name and a score — no blank ratings.
4. Only **after** all sheets are in may the answer key be opened.

## The single follow-up step

With the merged filled sheet saved as `rating_sheet.csv` next to
`answer_key.csv` in the test folder, run one command in MATLAB from
the repository root:

```matlab
results = analyze_listening_test()
```

It joins the ratings to the answer key, reports the mean opinion score
(MOS) and an approximate 95% confidence interval per method, and
writes the summary to `reports/listening_test_results.csv`. After
that, the filled sheet, the answer key, the results table and the MOS
numbers (with the real listener count) get committed and added to the
README Evaluation section — that part can be done for you; just hand
over the filled sheet.

## Rules that keep this valid

- Ratings come only from the listeners. Never pre-fill, estimate,
  round-trip or "tidy up" a score.
- A listener who could not finish all 25 clips: either have them
  finish, or drop their rows entirely and say so — never mix partial
  sheets silently.
- If fewer than 5 listeners take part, report the true number in the
  README and the cover note.
