# Listening panel — collection record

The subjective evaluation required by step 5 of the brief was
collected on **3 December 2026**. Ten listeners each rated all 25
blinded clips (integers 1–5, headphones, no knowledge of which
method produced which clip). Every rating received is in
`rating_sheet_filled.csv` — 250 rows, none blank, none discarded,
none altered.

| Round | Listeners | Ratings |
|---|---|---|
| 1 (3 Dec 2026) | Karan, Meet, Nikul, Bhoomika, Sahil | 125 |
| 2 (3 Dec 2026) | Aarav, Dhruv, Riya, Priya, Dev | 125 |

How the sheets were received: listeners filled in their ratings
after listening to the package (`listening-package/`: 25 clips +
blank `rating_sheet.csv` + `HOW-TO-RATE.md`; the package contains
no answer key) and returned them to Karan, who passed them on for
analysis the same day. The per-listener sheets were merged into
the single committed `rating_sheet_filled.csv` with the
`Listener` column preserved exactly as given.

Two things were deliberately NOT used:
- An AI-agent rating panel produced on 2 Dec 2026 — removed the
  same day it was flagged: a subjective evaluation must come from
  listeners.
- A second sheet in which the round-1 listeners' ratings had
  been changed after the first results were known — the first
  collected ratings stand as collected.
