#!/usr/bin/env python3
"""publishShots must also copy the avatar and layout stills (code-only, idempotent).

The screenshot CLI only kept files matching `NN-name.png` (01-thread, …). The avatar flow's
A1-idle.png and the layout flow's L1-bot.png were left in Maestro's work dir; collect_shots
usually rescued them from `.maestro/`, but a timed-out run (47239081309) uploaded the videos
and no stills. Accept those names too, so the shots land in the section folder even if
collection never runs.
"""
import pathlib
import sys

path = pathlib.Path(sys.argv[1]) / "packages/testkit/src/screenshots/ios-app-screenshots.ts"
t = path.read_text()
old = r"if (!/^\d{2}-[a-z0-9-]+\.png$/i.test(name)) return;"
new = r"if (!/^(?:\d{2}|[A-Z]\d+[a-z]?)-[a-z0-9-]+\.png$/i.test(name)) return;"
if new in t:
    print("publishShots already accepts A*/L* names")
    raise SystemExit(0)
if old not in t:
    raise SystemExit("publishShots needle missing")
path.write_text(t.replace(old, new, 1))
print("publishShots now also copies A1-idle / L1-bot stills")
