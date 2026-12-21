#!/usr/bin/env python3
"""Fail if line coverage in an lcov file is below the agreed thresholds.

Usage:
    python3 tools/check_coverage.py coverage/lcov.info --core-min 80 --total-min 80

`core` is everything under lib/core/. Generated localization code under
lib/l10n/ is left out of the totals. Prints a table of files below 100%.
"""
import argparse
import sys


def read(path):
    files, cur = {}, None
    for line in open(path, encoding="utf-8"):
        line = line.strip()
        if line.startswith("SF:"):
            cur = files.setdefault(line[3:], [0, 0])
        elif line.startswith("DA:") and cur is not None:
            hits = int(line[3:].split(",")[1])
            cur[1] += 1
            cur[0] += hits > 0
    return files


def percent(pairs):
    hit = sum(h for h, _ in pairs)
    total = sum(t for _, t in pairs)
    return 100.0 * hit / total if total else 100.0


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("lcov")
    ap.add_argument("--core-min", type=float, required=True)
    ap.add_argument("--total-min", type=float, required=True)
    args = ap.parse_args()

    files = {f: v for f, v in read(args.lcov).items() if not f.startswith("lib/l10n/")}
    if not files:
        print("No coverage data found.")
        return 1
    for f, (h, t) in sorted(files.items()):
        if h < t:
            print(f"{100.0 * h / t:5.1f}%  {h}/{t}  {f}")

    core = percent([v for f, v in files.items() if f.startswith("lib/core/")])
    total = percent(files.values())
    print(f"\nlib/core: {core:.1f}% (minimum {args.core_min:.0f}%)")
    print(f"all lib:  {total:.1f}% (minimum {args.total_min:.0f}%)")
    ok = core >= args.core_min and total >= args.total_min
    if not ok:
        print("Coverage is below the minimum.")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
