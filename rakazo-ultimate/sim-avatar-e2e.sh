#!/usr/bin/env bash
# The chat header on a real iOS simulator: sim-v37-ui-e2e.sh's harness (local scripted-model API,
# fixture users only, never 主人), running two sections in light and in dark appearance, each filmed
# with simctl recordVideo:
#   avatar         the animated face in every state (idle, listening, thinking, speaking, done, error)
#   avatar-layout  the header's frames: avatar and pill against the first message (no intersection),
#                  keyboard open, a long name, a group; no chevron. check-header-layout.py reads the
#                  UI hierarchy each flow ends on. Also run on a Pro Max and a small phone.
# Output: rakazo-ultimate/sim-avatar/ (screens/, video/, header-layout.txt, RESULTS.txt).
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export SCREEN_DIR="$HERE/sim-avatar"
export AVATAR_E2E=1
export E2E_RECORD=1
# The test API streams scripted replies as live progress (patch-scripted-slow-reply.py).
export E2E_STREAM_SCRIPTED=1
export E2E_SECTIONS="avatar@light avatar@dark avatar-layout@light avatar-layout@dark"
# A bot with a name far longer than the pill, for the long-name flow (patch-layout-section.py).
export E2E_LAYOUT_FIXTURES=1
# Other device sizes for avatar-layout: ";" between sizes, "|" between alternative names of one size.
# The iPhone 17 Pro the runner picks is 402 x 874 with a Dynamic Island. A size the runner does not
# have is reported as NOT RUN in header-layout.txt, not skipped quietly.
export E2E_EXTRA_DEVICES="${E2E_EXTRA_DEVICES-iPhone 17 Pro Max;iPhone SE (3rd generation)|iPhone 16e}"
# Every state in both appearances, and the four layout screens. A4/A7 (done, held ~1.4 s) and A11
# (call) are best effort: the flow takes them whatever shows, and they are reviewed by eye and in
# the films.
need=()
for a in light dark; do
  for n in A1-idle A2-listening A3-thinking A5-idle-after-done A6-speaking A8-error A9-header-at-rest; do
    need+=("shots-avatar-$a/*$n")
  done
  for n in L1-bot L2-keyboard L3-long-name L4-group; do
    need+=("shots-avatar-layout-$a/*$n")
  done
done
export E2E_NEED="${need[*]}"
exec bash "$HERE/sim-v37-ui-e2e.sh"
