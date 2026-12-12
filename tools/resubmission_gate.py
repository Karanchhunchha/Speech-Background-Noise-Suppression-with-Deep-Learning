#!/usr/bin/env python3
"""Resubmission gate for MathWorks #193. Automatic judge. Do not edit to pass."""
import csv, hashlib, json, pathlib, re, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT = ROOT / "reports" / "resubmission"
OUT.mkdir(parents=True, exist_ok=True)
rows_out = []  # (gate, status, detail)

def add(gate, status, detail):
    rows_out.append((gate, status, detail))

def head():
    return subprocess.run(["git", "rev-parse", "HEAD"], cwd=ROOT,
                          capture_output=True, text=True).stdout.strip()

def git_bytes(rel):
    return subprocess.run(["git", "show", f"HEAD:{rel}"], cwd=ROOT,
                          capture_output=True).stdout

def sha_bytes(b):
    return hashlib.sha256(b).hexdigest()

def read(rel):
    p = ROOT / rel
    return p.read_text(errors="replace") if p.exists() else None

# G1 shipped model unchanged vs HEAD
model = ROOT / "models" / "denoiseNet.mat"
if model.exists():
    ok = sha_bytes(model.read_bytes()) == sha_bytes(git_bytes("models/denoiseNet.mat"))
    add("G1", "PASS" if ok else "FAIL", "shipped model hash vs HEAD")
else:
    add("G1", "FAIL", "models/denoiseNet.mat missing")

# G2 canonical reports unchanged vs HEAD (a deliberate full run must be documented in changes.md)
canon = ["reports/metrics_per_file.csv", "reports/metrics_summary.csv",
         "reports/metrics_by_snr.csv", "reports/EVALUATION.md"]
changed = [f for f in canon if (ROOT / f).exists() and
           (ROOT / f).read_bytes() != git_bytes(f)]
documented = read("reports/resubmission/changes.md") or ""
unexplained = [f for f in changed if f not in documented]
add("G2", "PASS" if not unexplained else "FAIL",
    "canonical reports changed without explanation: " + ", ".join(unexplained)
    if unexplained else "canonical reports unchanged or explained")

# G3 README table values match metrics_summary.csv means at display precision
# (amended 2 Dec 2026 with Karan's approval: the README prints means rounded to
# 2 dp for dB columns and 3 dp for STOI, so compare the display-formatted value,
# not the raw CSV string. *_Std columns are not printed in the README table and
# are skipped. The check stays strict: every mean must appear, exactly.)
summary = ROOT / "reports" / "metrics_summary.csv"
readme = read("README.md") or ""
if summary.exists():
    missing = []
    with summary.open() as f:
        for r in csv.DictReader(f):
            for key, val in r.items():
                if not key or key.endswith("_Std"):
                    continue
                if re.fullmatch(r"-?\d+(\.\d+)?", (val or "").strip()):
                    v = val.strip()
                    dp = 3 if key == "STOI" else 2
                    expected = f"{round(float(v), dp):.{dp}f}"
                    if expected not in readme:
                        missing.append(f"{r.get('Method', '?')}:{key}={expected}")
    add("G3", "PASS" if not missing else "FAIL",
        "README missing CSV values: " + "; ".join(missing[:10]) if missing
        else "README contains every CSV mean at display precision")
else:
    add("G3", "FAIL", "reports/metrics_summary.csv missing")

# G4 placeholders / stale wording in shipped docs
pat = re.compile(r"\bTBD\b|\bTODO\b|coming soon|\[LISTENERS|\[REPRODUCTION|\[paste|PLACEHOLDER")
hits = []
for md in ROOT.rglob("*.md"):
    if any(p in md.parts for p in (".git", "node_modules", "reports")):
        continue
    for i, line in enumerate(md.read_text(errors="replace").splitlines(), 1):
        if pat.search(line):
            hits.append(f"{md.relative_to(ROOT)}:{i}")
add("G4", "PASS" if not hits else "FAIL",
    "placeholder/stale text at " + ", ".join(hits[:20]) if hits else "no placeholders found")

# G5 test summary written by the runner wrapper for the CURRENT commit
ts = OUT / "test_summary.json"
if ts.exists():
    d = json.loads(ts.read_text())
    # Suite size is 45 since the 12 Dec 2026 re-review additions
    # (was 30, then 40 after the Section 6 toolbox tests, then 42
    # at the 3 Dec 2026 audit). Karan approved updating this bound
    # on 2026-12-03; the check itself (all pass, none incomplete,
    # log written for the current commit) is unchanged. Note: the
    # committed test_summary.json still records the historical
    # 42-test run, so G5 fails until a 45-test summary for the
    # current commit is generated in MATLAB.
    ok = (d.get("passed") == 45 and d.get("failed") == 0 and
          d.get("incomplete") == 0 and d.get("commit") == head())
    add("G5", "PASS" if ok else "FAIL",
        f"passed={d.get('passed')} failed={d.get('failed')} "
        f"incomplete={d.get('incomplete')} commit_match={d.get('commit') == head()}")
else:
    add("G5", "INCOMPLETE", "test_summary.json missing: run the suite")

# G6 verify_submission log for the CURRENT commit
vl = read("reports/resubmission/verify_log.txt") or ""
if "ALL CHECKS PASSED" in vl and head() in vl:
    add("G6", "PASS", "verify_submission passed on current commit")
elif vl:
    add("G6", "FAIL", "verify log lacks ALL CHECKS PASSED or current commit hash")
else:
    add("G6", "INCOMPLETE", "verify_log.txt missing: run verify_submission")

# G7 listening test (listener-panel gated)
# Hardened 2026-12-03 (Karan approved): the mere presence of a
# results file is NOT a pass. The committed file currently holds
# the AI-agent panel; G7 passes only when the results file is a
# listener panel (no AI-agent labelling) with no blank cells.
lr = ROOT / "reports" / "listening_test_results.csv"
if not lr.exists():
    add("G7", "PENDING_AT_KARAN_LEVEL", "no real listening ratings yet (Karan must recruit listeners)")
else:
    rows = list(csv.reader(lr.open()))
    flat = " ".join(c for r in rows for c in r).lower()
    blanks = sum(1 for r in rows for c in r if c.strip() == "")
    if "ai-agent" in flat or "ai agent" in flat:
        add("G7", "PENDING_AT_KARAN_LEVEL",
            "only the AI-agent panel is committed; listener ratings pending")
    else:
        add("G7", "PASS" if blanks == 0 else "FAIL", f"blank rating cells={blanks}")

# G8 cover note ready
cn = ROOT.parent / "COVER_NOTE_DRAFT.md"
cover = cn.read_text() if cn.exists() else (read("COVER_NOTE_DRAFT.md") or "")
left = re.findall(r"\[(?:LISTENERS|REPRODUCTION)[^\]]*\]", cover)
if not cover:
    add("G8", "FAIL", "cover note not found")
elif left:
    status = "PENDING_AT_KARAN_LEVEL" if any("LISTENERS" in x for x in left) else "FAIL"
    add("G8", status, "placeholders remain: " + "; ".join(left))
else:
    add("G8", "PASS", "cover note has no placeholders")

# Report
print(f"{'GATE':6} {'STATUS':14} DETAIL  (commit {head()[:10]})")
for g, s, d in rows_out:
    print(f"{g:6} {s:14} {d}")
(OUT / "gate_report.json").write_text(json.dumps(
    {"commit": head(), "gates": [{"gate": g, "status": s, "detail": d}
                                  for g, s, d in rows_out]}, indent=2))
statuses = {s for _, s, _ in rows_out}
if statuses <= {"PASS"}:
    sys.exit(0)
if statuses <= {"PASS", "PENDING_AT_KARAN_LEVEL"}:
    sys.exit(2)
sys.exit(1)
