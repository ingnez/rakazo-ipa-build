#!/usr/bin/env python3
"""Tell a launch screen from a drawn app screen in a simulator screenshot (BMP from `sips`).

The launch screen is one flat colour with the small mark in the middle: below the status bar,
under 0.5 % of the pixels differ from the background (Build 34 on a phone, 2026-12-16, and the
stuck review screenshots of run 49362872786). Any screen the app draws itself (onboarding,
sign-in, a chat) differs on 10 % or more. A process that is merely alive used to pass the launch
check while it sat on the logo for good, which is how Build 34 reached a phone.

Usage: splash-check.py <screenshot.bmp>   prints the share and exits 1 on a launch screen.
Standard library only: the macOS runner's python3 has no imaging package.
"""

import struct
import sys
from collections import Counter

THRESHOLD = 0.02


def pixels(path):
    data = open(path, "rb").read()
    if data[:2] != b"BM":
        raise SystemExit(f"{path}: not a BMP file")
    offset = struct.unpack_from("<I", data, 10)[0]
    width, height = struct.unpack_from("<ii", data, 18)
    bpp = struct.unpack_from("<H", data, 28)[0]
    if bpp not in (24, 32):
        raise SystemExit(f"{path}: unsupported {bpp}-bit BMP")
    step = bpp // 8
    row = (width * step + 3) & ~3
    bottom_up = height > 0
    height = abs(height)

    def at(x, y):
        r = (height - 1 - y) if bottom_up else y
        i = offset + r * row + x * step
        return data[i + 2], data[i + 1], data[i]

    return width, height, at


def share(path):
    width, height, at = pixels(path)
    # The status bar (clock, battery) is drawn by the system on every screen; leave it out.
    samples = [at(x, y) for y in range(int(height * 0.08), height, 4) for x in range(0, width, 4)]
    bg = Counter(samples).most_common(1)[0][0]
    differ = sum(1 for c in samples if abs(c[0] - bg[0]) + abs(c[1] - bg[1]) + abs(c[2] - bg[2]) > 30)
    return differ / len(samples)


if __name__ == "__main__":
    value = share(sys.argv[1])
    stuck = value < THRESHOLD
    print(f"{sys.argv[1]}: {value:.4f} of pixels differ from the background -> "
          f"{'LAUNCH SCREEN' if stuck else 'app screen'}")
    sys.exit(1 if stuck else 0)
