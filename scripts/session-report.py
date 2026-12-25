#!/usr/bin/env python3
"""Counts a real agent session (OpenCode or similar) from Strata's own log, the way this repo does.

  python3 session-report.py ENGINE_LOG [--from N] [--to N]

Strata writes one "strata serve: prompt ..." line per request. --from / --to keep only requests N to N (first = 1),
for a log that also holds other work. The script only reads the log and prints numbers: no prompts, no file names.
"""
import argparse, re, statistics as st

ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
ap.add_argument("log"); ap.add_argument("--from", dest="a", type=int, default=1); ap.add_argument("--to", dest="b", type=int)
o = ap.parse_args()
LINE = re.compile(r"strata serve: prompt (\d+) tokens = (\d+) reused \+ (\d+)(?: of \d+)? read in (\d+) ms.*?, (\d+) generated in (\d+) ms")
rows = [tuple(map(int, m.groups())) + ("(cancelled)" in l,) for l in open(o.log, errors="replace") if (m := LINE.search(l))][o.a - 1:o.b]
if not rows:
    raise SystemExit("no 'strata serve: prompt' lines found in this log")
gen = [r for r in rows if r[4] and r[5]]
rep = [r for r in gen if r[4] >= 100]          # short replies say little about speed
pre = [r for r in rows if r[2] >= 3000 and r[3] and not r[6]]   # new text only: reused tokens cost no reading
speed = lambda r: 1000 * r[4] / r[5]
read = lambda r: 1000 * r[2] / r[3]
def line(name, value): print(f"| {name} | {value} |")
print("| Measure | Result |\n|---|---|")
line("Requests (cancelled)", f"{len(rows)} ({sum(r[6] for r in rows)})")
line("Tokens written", f"{sum(r[4] for r in rows):,}")
if gen: line("Reply speed, whole session (all tokens / all writing time)", f"{1000 * sum(r[4] for r in gen) / sum(r[5] for r in gen):.1f} tok/s")
if rep: line(f"Reply speed per request, {len(rep)} replies of 100+ tokens: median (lowest to highest)", f"{st.median(map(speed, rep)):.1f} tok/s ({min(map(speed, rep)):.1f} to {max(map(speed, rep)):.1f})")
if pre: line(f"Prefill, {len(pre)} requests with 3,000+ new tokens: median (lowest to highest)", f"{st.median(map(read, pre)):.0f} tok/s ({min(map(read, pre)):.0f} to {max(map(read, pre)):.0f})")
else: line("Prefill", "no request with 3,000+ new tokens")
line("Largest prompt", f"{max(r[0] for r in rows):,} tokens")
