#!/usr/bin/env bash
# Where a cold start's time goes, measured on a real iOS simulator (stage 49).
#
# Every build from 5 to 33 took 5–6 s from the native launch to the app's first request on the
# phone. This reuses the simulator build sim-crashcheck.sh made, rebuilds only the JS bundle with
# EXPO_PUBLIC_LAUNCH_PROFILE=1 (launch-profile-polyfill.js times every module's first evaluation),
# compiles it to Hermes bytecode like the shipped bundle, and launches it cold twice. The app writes
# Documents/launch-profile.json once the launch has settled; launch-profile-summary.py turns it into
# the launch marks and the slowest modules by their own evaluation time. The shipped .ipa is built
# without the flag. Diagnostic only: it never fails the check that calls it.
set -uxo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="${SCREEN_DIR:-$HERE/sim-launch-profile}/launch-profile"
rm -rf "$OUT" && mkdir -p "$OUT"
cd "$HERE/src/apps/mobile"

ORIG_APP="$PWD/ios/build-sim/Build/Products/Release-iphonesimulator/Rakazo.app"
[ -d "$ORIG_APP" ] || { echo "::warning::no simulator build to profile"; exit 0; }

clear_transform_cache() {
  rm -rf "${TMPDIR:-/tmp}"/metro-* "${TMPDIR:-/tmp}"/haste-map-* node_modules/.cache .expo || true
}
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"; clear_transform_cache' EXIT
APP="$WORK/Rakazo.app"
cp -R "$ORIG_APP" "$APP"

# The production transform cache has no flag in it: drop it so the flag is read.
clear_transform_cache
export EXPO_PUBLIC_LAUNCH_PROFILE=1
export RAKAZO_LAUNCH_PROFILE_MAP="$OUT/module-ids.json"
pnpm exec expo export:embed --platform ios --dev false --entry-file index.ts \
  --bundle-output "$WORK/main.js" --assets-dest "$APP" > "$OUT/bundle.log" 2>&1 ||
  { tail -40 "$OUT/bundle.log"; echo "::warning::launch profile bundle failed"; exit 0; }
unset EXPO_PUBLIC_LAUNCH_PROFILE RAKAZO_LAUNCH_PROFILE_MAP

# Bytecode, like the bundle the .ipa ships: a text bundle would add Hermes' parse time to every
# module and make the numbers lie.
HERMESC="$(find "$HERE/src/node_modules/.pnpm" -path '*hermes-compiler*/osx-bin/hermesc' -type f 2>/dev/null | head -1)"
if [ -n "$HERMESC" ] && "$HERMESC" -emit-binary -O -max-diagnostic-width=80 \
  -out "$APP/main.jsbundle" "$WORK/main.js" > "$OUT/hermesc.log" 2>&1; then
  echo "bytecode" > "$OUT/bundle-kind.txt"
else
  cp "$WORK/main.js" "$APP/main.jsbundle"
  echo "text (no hermesc: module times include parsing)" > "$OUT/bundle-kind.txt"
fi
ls -la "$APP/main.jsbundle"

UDID="$(xcrun simctl list devices available -j | python3 -c '
import json, sys
devs = [d for r, ds in json.load(sys.stdin)["devices"].items() if "iOS" in r for d in ds]
phones = [d for d in devs if d["name"].startswith("iPhone")]
pro = [d for d in phones if "Pro" in d["name"] and "Max" not in d["name"]]
print((pro or phones)[-1]["udid"])')"
xcrun simctl boot "$UDID" || true
xcrun simctl bootstatus "$UDID" -b
BID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP/Info.plist")"
xcrun simctl terminate "$UDID" "$BID" 2>/dev/null || true
xcrun simctl uninstall "$UDID" "$BID" 2>/dev/null || true
xcrun simctl install "$UDID" "$APP"

for run in first second; do
  DATA="$(xcrun simctl get_app_container "$UDID" "$BID" data 2>/dev/null || true)"
  [ -n "$DATA" ] && rm -f "$DATA/Documents/launch-profile.json"
  xcrun simctl terminate "$UDID" "$BID" 2>/dev/null || true
  sleep 2
  xcrun simctl launch "$UDID" "$BID"
  # The marks are written 4 s after the logo leaves; a launch that never leaves it writes nothing.
  for _ in $(seq 1 45); do
    DATA="$(xcrun simctl get_app_container "$UDID" "$BID" data 2>/dev/null || true)"
    [ -n "$DATA" ] && [ -s "$DATA/Documents/launch-profile.json" ] && break
    sleep 1
  done
  if [ -n "$DATA" ] && [ -s "$DATA/Documents/launch-profile.json" ]; then
    cp "$DATA/Documents/launch-profile.json" "$OUT/launch-profile-$run.json"
  else
    echo "::warning::$run launch wrote no profile (did it leave the launch screen?)"
  fi
  xcrun simctl io "$UDID" screenshot "$OUT/launch-$run.png" || true
done
xcrun simctl terminate "$UDID" "$BID" 2>/dev/null || true

for run in first second; do
  [ -f "$OUT/launch-profile-$run.json" ] || continue
  python3 "$HERE/launch-profile-summary.py" "$OUT/launch-profile-$run.json" "$OUT/module-ids.json" \
    | tee "$OUT/summary-$run.txt"
done
exit 0
