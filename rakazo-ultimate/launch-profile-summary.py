#!/usr/bin/env python3
"""Summarize a diagnostic launch (sim-launch-profile.sh): the launch marks in order, then where the
module evaluation time went: the slowest modules by their own time, and the same totals grouped by
package or app folder.

Usage: launch-profile-summary.py <launch-profile.json> <module-ids.json> [top]
"""

import json
import sys
from collections import defaultdict


def group(path: str) -> str:
    parts = path.split("/")
    if "node_modules" in parts:
        i = len(parts) - 1 - parts[::-1].index("node_modules")
        rest = parts[i + 1 :]
        return "/".join(rest[:2]) if rest and rest[0].startswith("@") else (rest[0] if rest else path)
    if parts[:2] == ["apps", "mobile"]:
        return "/".join(parts[:4]) if len(parts) > 4 else "/".join(parts[:3])
    return "/".join(parts[:2])


def main() -> None:
    profile = json.load(open(sys.argv[1]))
    names = json.load(open(sys.argv[2])) if len(sys.argv) > 2 else {}
    top = int(sys.argv[3]) if len(sys.argv) > 3 else 50

    print(f"== launch marks (ms since the bundle started; bundle start {profile.get('wallStart')})")
    previous = 0
    for name, ms in sorted(profile.get("marks", {}).items(), key=lambda item: item[1]):
        print(f"{ms:>8}  +{ms - previous:<6} {name}")
        previous = ms

    modules = profile.get("modules") or {}
    rows = [
        (float(v[0]), float(v[1]), int(v[2]), names.get(str(k), f"#{k}"))
        for k, v in modules.items()
        if isinstance(v, list) and len(v) == 3
    ]
    total_self = sum(r[0] for r in rows)
    print(f"\n== {len(rows)} modules evaluated, {total_self:.0f} ms of their own time in all")
    print(f"\n== top {top} modules by own evaluation time (self ms, incl. children ms, started at ms)")
    for self_ms, total_ms, start, name in sorted(rows, reverse=True)[:top]:
        print(f"{self_ms:>8.1f} {total_ms:>9.1f} {start:>8}  {name}")

    groups = defaultdict(lambda: [0.0, 0])
    for self_ms, _total, _start, name in rows:
        g = groups[group(name)]
        g[0] += self_ms
        g[1] += 1
    print("\n== by package / app folder (self ms, modules)")
    for name, (ms, count) in sorted(groups.items(), key=lambda item: -item[1][0])[:40]:
        print(f"{ms:>8.1f} {count:>6}  {name}")


if __name__ == "__main__":
    main()
