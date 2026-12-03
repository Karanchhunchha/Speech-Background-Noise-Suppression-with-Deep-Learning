# Release plan — MathWorks #193 resubmission (PREPARED, NOT RUN)

Nothing in this file has been executed beyond the local commit.
**No push, no tag, no submission** happens until Karan types `GO`
and every precondition below is met.

## State

- Local branch: `resubmission-fixes-2026-12-02`
- Fix-state commits (all local, in order):
  `64f99ac8300d4caa700c5d70ff635ebba2ea3fbc` — review fixes
  ("Resubmission fixes for MathWorks review (2 Dec 2026): toolbox
  metrics, sample-output isolation, R1 training defaults, doc
  reconciliation"; 71 files), followed by
  `79926104492ab2b40ad6a093069e09a4e1e97010` — Section 6 toolbox
  adoption (local implementation, MATLAB verification pending), and
  a multi-agent-review cleanup commit on top of it. The shipped
  model `models/denoiseNet.mat` is byte-identical across all of
  them — gate G1 PASS, baseline in `baseline_model_sha256.txt`.
- The release uses the branch's final HEAD at GO time, whichever
  commit that is — the steps below are written against "the exact
  commit to be released", not against any single hash above.
- This loop's own documents (`BLOCKERS.md`,
  `LISTENING_INSTRUCTIONS_FOR_KARAN.md`, this file) live in
  `reports/resubmission/` and travel with the release commit flow
  in Step 1 when the release is made.

## Preconditions before any release step

1. Gate re-run on the exact commit to be released:
   `python3 tools/resubmission_gate.py` must exit `0`
   (all gates PASS — see the prompt's Section 8 checklist).
   As of this writing G5/G6 are INCOMPLETE (fresh MATLAB logs for the
   new commit pending), G7/G8 are Pending at Karan level (real listening
   ratings; reproduction result), and G3 is FAIL (gate-spec mismatch —
   see `BLOCKERS.md`). The release steps below stay un-run until
   these clear or Karan decides otherwise in writing.
2. `reports/listening_test_results.csv` exists, produced by
   `analyze_listening_test()` from real ratings (≥5 listeners).
3. `reports/reproduction.md` exists, produced from the retrain
   evaluation output; the cover note's placeholders are replaced with
   those real figures.
4. Karan types `GO`.

## Step 1 — Commit (DONE locally; commands shown for the record)

```bash
git checkout -b resubmission-fixes-2026-12-02
git add -u
git add <new source/doc/tool files from the fix pass and this loop>
git commit -m "Resubmission fixes for MathWorks review (2 Dec 2026): toolbox metrics, sample-output isolation, R1 training defaults, doc reconciliation"
```

## Step 2 — Tag (PREPARED, NOT RUN)

```bash
git tag v-resubmission-1
```

Run only on the commit that passed the gate in precondition 1.

## Step 3 — Push (PREPARED, NOT RUN) — the route this repo actually uses

Plain `git push` is **not** how this repository has ever been
published (see `~/workspace/mathworks-193/repo.muse-github-snapshot-sync.json`,
23 recorded pushes). The proven route is:

1. **Text files** (`.m`, `.md`, `.csv`, `.gitignore`, …) are pushed
   with the GitHub connector's `push-files`, directly to branch
   `main` of `Karanchhunchha/Speech-Background-Noise-Suppression-with-Deep-Learning`,
   in batched file sets. Remote commit SHAs differ from local SHAs.
   After each push, append a record
   `{owner, repo, branch, source_dir, commit_sha, paths}` to
   `repo.muse-github-snapshot-sync.json`.
2. **Binary files** (`models/denoiseNet.mat`, sample `.wav` files)
   are NOT sent via push-files; they go through the GitHub web
   upload as granted files. (The shipped model is unchanged in this
   resubmission, so no model upload is expected.)
3. For reference only, the plain-git equivalent of the whole release
   would be:

   ```bash
   git push origin resubmission-fixes-2026-12-02
   git push origin v-resubmission-1
   ```

   Do not substitute this for the connector route without Karan's
   say-so — it is not the route the sync record shows.

## Step 4 — Submit (PREPARED, NOT RUN)

After the push is verified on GitHub (remote file list matches the
local tree), submit via the MathWorks hub form with the finalised
cover note (`~/workspace/mathworks-193/COVER_NOTE_DRAFT.md`, with the
listener and reproduction placeholders replaced by real figures and
every number checked against `reports/metrics_summary.csv`).
