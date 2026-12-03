#!/usr/bin/env bash
# Proves collect-shots.sh under the exact shell options of the E2E script, in the three situations
# that matter: the v37 sections (a "shots" folder), the avatar run (no such folder, one folder per
# appearance), and a run that is missing a needed shot (must report it, not abort).
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
fail() { echo "::error::collect-shots test: $1"; exit 1; }
png() { mkdir -p "$(dirname "$1")"; printf 'x' > "$1"; }
run() { # run <E2E_NEED> in a subshell with the E2E script's options; prints MISSING
  ( set -euo pipefail; export OUT="$1" E2E_NEED="$2"; source "$HERE/collect-shots.sh"; collect_shots >/dev/null; echo "$MISSING" )
}

# 1. v37 layout: shots/<section>/NN-name.png and compose.
A="$TMP/a"; mkdir -p "$A"
png "$A/shots/thread/01-thread.png"; png "$A/shots/persist/P2-after-kill-1.png"; png "$A/shots-compose/compose/11-new-bot-zh.png"
[ "$(run "$A" "01-thread P2-after-kill-1 11-new-bot-zh")" = 0 ] || fail "v37 layout reported a shot missing"
[ -f "$A/screens/01-thread.png" ] || fail "v37 shot not collected"

# 2. avatar layout: no "shots" folder at all.
B="$TMP/b"; mkdir -p "$B"
for a in light dark; do png "$B/shots-avatar-$a/avatar/A1-idle.png"; png "$B/shots-avatar-$a/avatar/A6-speaking.png"; done
[ "$(run "$B" "shots-avatar-light/*A1-idle shots-avatar-dark/*A6-speaking")" = 0 ] || fail "avatar layout (no shots folder) failed"
[ -f "$B/screens/avatar-dark-A1-idle.png" ] && [ -f "$B/screens/avatar-light-A6-speaking.png" ] || fail "avatar shots not collected per appearance"

# 3. a needed shot is missing: reported, not an abort.
[ "$(run "$B" "shots-avatar-light/*A8-error")" = 1 ] || fail "a missing shot was not reported"

# 4. nothing written at all: reported, not an abort.
C="$TMP/c"; mkdir -p "$C"
[ "$(run "$C" "01-thread")" = 1 ] || fail "an empty run was not reported"
echo "collect-shots test passed"
