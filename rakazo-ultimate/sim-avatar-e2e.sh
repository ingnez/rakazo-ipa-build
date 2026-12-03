#!/usr/bin/env bash
# The chat avatar on a real iOS simulator: sim-v37-ui-e2e.sh's harness (local scripted-model API,
# fixture users only, never 主人), running the thread section once (regression: the stage above
# the fixture chat) and the avatar section in light and in dark appearance, each filmed with
# simctl recordVideo. Output: rakazo-ultimate/sim-avatar/ (screens/, video/, RESULTS.txt).
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export SCREEN_DIR="$HERE/sim-avatar"
export AVATAR_E2E=1
export E2E_RECORD=1
export E2E_SECTIONS="thread@light avatar@light avatar@dark"
# Every state in both appearances. A4/A7 (done, held ~1.4 s) and A11 (call) are best effort:
# the flow takes them whatever shows, and they are reviewed by eye and in the films.
need=(01-thread)
for a in light dark; do
  for n in A1-idle A2-listening A3-thinking A5-idle-after-done A6-speaking A8-error A9-collapsed A10-reopened; do
    need+=("shots-avatar-$a/*$n")
  done
done
export E2E_NEED="${need[*]}"
exec bash "$HERE/sim-v37-ui-e2e.sh"
