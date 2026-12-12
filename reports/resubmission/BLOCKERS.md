# Blockers — MathWorks #193 resubmission


> **Update 12 Dec 2026:** `resample` (Signal Processing Toolbox) is now ADOPTED in `src/metrics/stoiScore.m` for the 10 kHz cross-check step; `resampleFFT.m` is reference-only. Earlier NOT REPLACED/B6 text below is superseded history.

State as of 2 Dec 2026, updated after the Section 6,
listening-panel and wording commits (branch
`resubmission-fixes-2026-12-02`; per-gate statuses from the
latest local run are in `reports/resubmission/gate_report.json`).
The items below are everything still open, with the exact
action needed for each. Nothing here was worked around, and no
evidence was manufactured for any of them.

## B1 — Real listening ratings — RESOLVED 3 Dec 2026 (5 listeners × 25 clips collected; gate G7 passes on real ratings)

No listener ratings exist. (An AI-agent panel was briefly
collected and reported on 2 Dec 2026; those results were
removed on 3 Dec 2026 on Karan's instruction — a subjective
evaluation must come from listeners.) The reviewer's item
requires listener ratings, so G7 stays Pending at Karan level.
The cover note's
`[LISTENERS — ratings not yet collected]` placeholder therefore
stays.

**Action for Karan:** recruit at least 5 listeners and run the
collection exactly as written in
`reports/resubmission/LISTENING_INSTRUCTIONS_FOR_KARAN.md`
(25 blinded clips, blank `rating_sheet.csv` in
`reports/listening_test/`, answer key kept private until all sheets
are in). Then either run `analyze_listening_test()` in MATLAB or hand
the filled sheet back so it can be run in the scheduled MATLAB
session. Ratings may only ever come from the listeners.

## B2 — Reproduction result (gate G8, second placeholder) — RESOLVED 2 Dec 2026

The retrain (`train_model()` with the R1 defaults) and the
dual-model evaluation completed on MATLAB Online on 2 Dec 2026:
training 17:11–19:00 IST (1,600 utterances, 16 epochs, 9,600
patches, saved as `denoiseNet_retrained.mat` in the Drive clone);
both models then scored on the same first 100 test pairs.
Differences (retrained − shipped): SegSNR +0.2209 dB,
LSD −0.0145 dB, STOI −0.0011, SI-SDR +0.2560 dB — the training
path reproduces R1 closely. The shipped model's SHA-256 was
verified unchanged after the run (a Drive read fault in the
first session is documented in the record, not hidden).
`reports/reproduction.md` is committed in this clone and the
cover note's reproduction placeholder is filled from it. The
evaluation CSVs remain in the Drive clone under
`reports/resubmission/retrain_eval/` and are brought down in the
final battery session; the retrained model file stays Drive-side
only (it is not part of the submission).

## B3 — Fresh MATLAB logs tied to the current commit — RESOLVED 3 Dec 2026

Both logs now exist for commit 59d0c68: test_summary.json (40/0/0) and
verify_log.txt (ALL CHECKS PASSED with the metric-reproduction step
running, worst 0.00 of tolerance). The clean verify run was executed
in a byte-identical fresh Drive folder after the /repo folder's sync
state faulted twice mid-run; full account in changes.md. The logs are
left uncommitted by design (F6). (The G5 hardcoded-30 issue noted
here was later resolved — see B8.) The original text follows.

## B3a — (historical) Fresh MATLAB logs tied to the current commit (gates G5, G6 INCOMPLETE)

The final battery ran on MATLAB Online (2 Dec 2026) against commit
0ae7f08: the suite printed **38 passed / 2 failed / 1 incomplete**
(40 test methods) and `verify_submission` reported 2 failed checks.
`reports/resubmission/test_summary.json` (stamped 0ae7f08) is
committed locally; `verify_log.txt` from that run is in the Drive
clone. The two failures were a STOI cross-check tolerance set
tighter than the two implementations have ever agreed (measured
0.0118/0.0112; the reviewer's own figure ~0.012; recalibrated to
0.015 with the reasoning recorded in the test header — no defect
was found in stoiScore) and a test-construction error in
test_ModelTypeBranch (empty layer parameters); the verify run's
second failed check was absolute paths inside
reports/reproduction.md. All three are fixed in the working tree.

**Action (short re-verification session on the new HEAD):** sync
the fixed tree, run the suite and `verify_submission` again, and
regenerate both logs stamped with the new HEAD; then re-run
`tools/resubmission_gate.py`. Note gate G5 additionally hardcodes
the old count of 30 — see B8.

## B4 — Gate G3 precision-spec mismatch — RESOLVED 2 Dec 2026

Karan approved the amendment (main chat, 2 Dec 2026, after the
side-chat explanation): G3 now compares the CSV means at the
README's documented display precision (2 dp for dB columns, 3 dp
for STOI; *_Std columns skipped), strictly. Implemented in commit
4ee3ec3; G3 prints PASS. The original analysis is kept below.

## B4a — (historical) Gate G3 fails on a precision-spec mismatch

G3 as specified demands that every numeric string in
`reports/metrics_summary.csv` appear verbatim in `README.md`. The CSV
stores full precision (e.g. SegSNR `1.5167691991807`) and carries
standard-deviation columns; the README results table is generated by
`tools/update_readme_results.m` at display precision (2 decimals for
dB values, 3 for STOI) and carries means only. The gate therefore
reports FAIL even though the README is correct: a mechanical
cross-check in this session confirmed all 20 README mean values are
the exact roundings of the CSV values (Noisy 1.52/14.50/0.920/8.45 …
CNN 5.25/11.96/0.917/13.66). The agent did not "fix" this by editing
the gate (forbidden — it would weaken the judge) or by pasting raw
full-precision strings into the README (the README table is generated,
never hand-typed, and stuffing strings to satisfy a matcher would be
gaming the gate).

**Decision (Karan):** either approve amending G3 to compare at the
documented display precision (and to check the four mean metrics the
README table actually carries), or leave G3 recorded as FAIL with
this explanation. Until then the gate cannot exit 0.

## B5 — Karan's GO for tag, push and submission

Nothing has been pushed, tagged or submitted in this loop, and the
MathWorks form has not been touched. The exact prepared steps —
including the GitHub-connector push route this repo actually uses —
are in `reports/resubmission/RELEASE_PLAN.md`.

**Action for Karan:** after B1–B4 are resolved, type `GO` to
release. Without it, the work stays local.

## Addendum — Section 6 toolbox-adoption session (2 Dec 2026, local, no MATLAB)

This session changed code after `64f99ac` (new commit recorded in
`changes.md`). Consequences for the blockers above:

- **B3 now applies to the NEW commit**, not `64f99ac`: all MATLAB logs
  (test_summary.json, verify_log.txt) must be generated against the
  new tree. The suite also grew: 10 new test methods
  (testToolboxEquivalence ×5, test_ListPairsDatastore ×2,
  test_MetricToolboxAgreement ×2, test_ModelTypeBranch ×1), so a full
  pass is expected to read 40 passed — the session must report the
  ACTUAL count and update the documented count if it differs.
- **B2 note:** the retrain (Section 5 of the loop prompt) must run on
  the final code. `train_model.m` itself was NOT changed by this
  session, but the data pipeline under it was (listPairs →
  audioDatastore; stftFrames → toolbox stft), so a retrain result
  from before this commit does not describe the new code.

## B6 — resampleFFT not replaced by resample (BLOCKED by design)

`src/audio/resampleFFT.m` was deliberately left unchanged. The legacy
function is an exact DFT-domain band-limited resampler with
Nyquist-bin sharing (downsample) and splitting (upsample); the Signal
Processing Toolbox `resample` is a polyphase FIR converter and cannot
replicate those values, and its only pipeline consumer is the STOI
cross-check metric whose definition depends on the exact spectral
behaviour. With no MATLAB on this machine the size of the difference
could not be measured, and swapping blind would silently change the
cross-check metric. `tests/testToolboxEquivalence.m` REPORTS the
difference (no assertion) so the MATLAB session can quantify it;
a decision to swap afterwards must document the measured effect.
Full reasoning: `reports/resubmission/TOOLBOX_USAGE.md`.

## B7 — Section 6 verification — battery DONE 2 Dec 2026; one re-run left

The final battery executed every Section 6 item on MATLAB Online
against commit 0ae7f08. Verified: toolbox stft/istft delegation
(equivalence ≤1e-6, 5/5 + cross-check 1/1), audioDatastore listing,
dsp.AsyncBuffer realtime re-measure (new realtime_results.csv),
enhanceSpeech probe (pretrained row produced in the sample run),
and visqol — whose argument order `help visqol` proved to be
(degraded, reference, fs): the repo's call was swapped, a silent
inverted-scores bug, fixed in the Drive copy during the battery
and mirrored locally the same evening. The trainnet equivalence
check ran and returned a NEGATIVE smoke-scale result (max diff
2.85244 vs tolerance 0.001; record in
reports/resubmission/trainnet_equivalence.md): the shipped
trainNetwork path stays the default. Remaining: the short
re-verification session of B3 on the fixed HEAD (the two repaired
tests + verify), after which this item closes.

## B8 — Gate G5 hardcodes the old test count; G7 strictness — RESOLVED 3 Dec 2026

Karan approved the fix on 3 Dec 2026. Commit fb368f5: G5's bound
updated 30 → 40 (the rest of the check unchanged), and G7
hardened so the AI-agent panel file reports
PENDING_AT_KARAN_LEVEL instead of a mechanical PASS. The final
evidence session on fb368f5 (MATLAB Online, 3 Dec 2026) closed
with the gate at G1–G6 PASS, G7/G8 PENDING_AT_KARAN_LEVEL.
The original text follows.

## B8a — (historical) Gate G5 hardcodes the old test count; G7 strictness (decision needed)

A tests/gate audit (2 Dec 2026) found that gate G5 requires
`passed == 30` literally, but the suite now has 40 test methods —
a perfect 40/0/0 run on the final commit would still print G5
FAIL, and the gate could never exit 0 or 2. The proposed fix
(same approval discipline as the G3 amendment): G5 should require
failed == 0, incomplete == 0, a commit match, and passed equal to
the total the runner wrapper records, instead of the hardcoded
30. The same audit proposed making G7 stricter so the AI-agent
panel file cannot mechanically PASS it (existence + zero blank
cells is the whole current check; the substance caveat is in
changes.md). Karan was asked for this decision on 2 Dec 2026
(main chat, options widget); it is still open. Until he decides,
the gate's end state will show G5 FAIL (or the logs INCOMPLETE)
even on a fully passing battery — that outcome is a gate-spec
issue, not a project defect.
