#!/usr/bin/env bash
# v37 UI E2E on a real iOS simulator against the local fake-model screenshot API.
# Requires: build.sh prepared `src/` and (preferably) sim-crashcheck's Release sim app.
#
# Harness: Release + expo export:embed (EXPO_PUBLIC_API_URL → local API), OTA disabled,
# Metro skipped, file-backed SecureStore (no Keychain; persists until the first sign-out, CI only).
# Pre-approves rakazo:// + taps Open for the iOS Open-in-Bot deep-link dialog.
# Fixture users are local ios-screenshots@example.test only — never 主人.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$HERE/src"
OUT="${SCREEN_DIR:-$HERE/sim-v37-ui}"
rm -rf "$OUT" && mkdir -p "$OUT"
export PATH="$HOME/.maestro/bin:/opt/homebrew/opt/postgresql@16/bin:/usr/local/opt/postgresql@16/bin:$PATH"
export WAIT_API_READY="$HERE/e2e-harness/wait-api-ready.sh"
export CI=1
export EXPO_NO_TELEMETRY=1
export COREPACK_ENABLE_DOWNLOAD_PROMPT=0
export IOS_SCREENSHOT_EMBEDDED=1
export MAESTRO_DRIVER_STARTUP_TIMEOUT="${MAESTRO_DRIVER_STARTUP_TIMEOUT:-180000}"

API_URL="http://127.0.0.1:3110"
export EXPO_PUBLIC_API_URL="$API_URL"
# Unsigned Release sims (esp. iOS 27 + CODE_SIGNING_ALLOWED=NO) often cannot write
# Keychain; sign-in then fails with "Could not save your sign-in on this device".
# E2E keeps the session in memory only — flag is set only for this embed, never OTA/IPA.
export EXPO_PUBLIC_E2E_MEMORY_STORE=1
# Screenshot API fan-out (me/usage/billing/thread) saturates the default pool
# (max=4 → db.pool.saturated). Harness-only bump; not a prod change.
export DB_POOL_MAX="${DB_POOL_MAX:-24}"
# Same for the API-keys pool (packages/db hard-codes max=2; sign-in checks keys on every
# request, so with 2 slots the app's 8s request timeout fires under startup load).
# Applied by patch-harness-load.py; production keeps its own value.
export DB_KEY_POOL_MAX="${DB_KEY_POOL_MAX:-12}"
# info instead of the backend's pinned warn: db.pool.saturated / rpc.procedure lines in logs.
export IOS_SCREENSHOT_LOG_LEVEL="${IOS_SCREENSHOT_LOG_LEVEL:-info}"

cleanup_artifact() {
  [ -n "${SAMPLER_PID:-}" ] && kill "$SAMPLER_PID" 2>/dev/null || true
  # Artifact zip failed previously on live pg_wal; always stop DB and drop pgdata before upload.
  pg_ctl -D "${PGDATA:-$OUT/pgdata}" stop -m fast 2>/dev/null || true
  rm -rf "$OUT/pgdata" "$OUT/derived-debug" 2>/dev/null || true
}
trap cleanup_artifact EXIT

test -d "$SRC/apps/mobile" || { echo "::error::src missing; run build.sh first"; exit 1; }
cd "$SRC"

echo "== postgres =="
if ! command -v pg_isready >/dev/null 2>&1; then
  brew install postgresql@16
  brew link --force postgresql@16 || true
fi
export PGDATA="${PGDATA:-$OUT/pgdata}"
if ! pg_isready -h 127.0.0.1 -p 5433 -d postgres -q 2>/dev/null; then
  if [ ! -d "$PGDATA" ]; then
    initdb -D "$PGDATA" --auth-local=trust --auth-host=trust
  fi
  pg_ctl -D "$PGDATA" -l "$OUT/postgres.log" -o "-p 5433 -k $OUT -c max_connections=200 -c fsync=off -c synchronous_commit=off -c full_page_writes=off" start
  for i in $(seq 1 30); do pg_isready -h 127.0.0.1 -p 5433 -d postgres -q && break; sleep 1; done
fi
export DATABASE_URL="postgres://$(whoami)@127.0.0.1:5433/postgres"
createdb -h 127.0.0.1 -p 5433 rakazo_ios_screenshots 2>/dev/null || true
export DATABASE_URL="postgres://$(whoami)@127.0.0.1:5433/rakazo_ios_screenshots"

echo "== maestro =="
if ! command -v maestro >/dev/null 2>&1; then
  curl -fsSL "https://get.maestro.mobile.dev" | bash
  export PATH="$HOME/.maestro/bin:$PATH"
fi
maestro --version | tee "$OUT/maestro-version.txt"

echo "== deps =="
if [ -f "$SRC/node_modules/.modules.yaml" ]; then
  echo "node_modules/.modules.yaml present; skipping pnpm install" | tee "$OUT/pnpm-install.log"
else
  pnpm install --frozen-lockfile 2>&1 | tee "$OUT/pnpm-install.log" | tail -20
fi

echo "== simulator =="
UDID="$(xcrun simctl list devices available -j | python3 -c '
import json,sys
devs=[d for r,ds in json.load(sys.stdin)["devices"].items() if "iOS" in r for d in ds]
phones=[d for d in devs if d["name"].startswith("iPhone")]
pro=[d for d in phones if "Pro" in d["name"] and "Max" not in d["name"]]
print((pro or phones)[-1]["udid"])')"
xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b
export SIM_UDID="$UDID"
echo "UDID=$UDID" | tee "$OUT/udid.txt"

echo "== pre-approve rakazo:// deep links (skip Open in Bot? dialog) =="
APPROVAL="$HOME/Library/Developer/CoreSimulator/Devices/$UDID/data/Library/Preferences/com.apple.launchservices.schemeapproval.plist"
mkdir -p "$(dirname "$APPROVAL")"
# Key form used by CoreSimulatorBridge for custom schemes (Maestro #940 / Expo #43791).
/usr/libexec/PlistBuddy -c "Delete :com.apple.CoreSimulator.CoreSimulatorBridge-->rakazo" "$APPROVAL" 2>/dev/null || true
/usr/libexec/PlistBuddy -c "Add :com.apple.CoreSimulator.CoreSimulatorBridge-->rakazo string com.ingnez.pigduet" "$APPROVAL" 2>/dev/null \
  || /usr/libexec/PlistBuddy -c "Set :com.apple.CoreSimulator.CoreSimulatorBridge-->rakazo com.ingnez.pigduet" "$APPROVAL" 2>/dev/null \
  || echo "::warning::could not write schemeapproval.plist"
# Also try the Bridge without CoreSimulator prefix variants seen in the wild.
/usr/libexec/PlistBuddy -c "Delete :com.apple.CoreSimulator.CoreSimulatorBridge-->rakazo" "$APPROVAL" 2>/dev/null || true
python3 - "$APPROVAL" <<'PY'
import pathlib, plistlib, sys
p = pathlib.Path(sys.argv[1])
data = {}
if p.exists():
    try:
        data = plistlib.loads(p.read_bytes())
    except Exception:
        data = {}
# Several key spellings appear across Xcode versions.
for key in (
    "com.apple.CoreSimulator.CoreSimulatorBridge-->rakazo",
    "com.apple.CoreSimulator.CoreSimulatorBridge-->Rakazo",
):
    data[key] = "com.ingnez.pigduet"
p.write_bytes(plistlib.dumps(data, fmt=plistlib.FMT_XML))
print("wrote", p, "keys", list(data))
PY

# Force English UI so Maestro's upstream first-launch assert (and our broadened one) can match.
xcrun simctl spawn "$UDID" defaults write -g AppleLanguages -array en 2>/dev/null || true
xcrun simctl spawn "$UDID" defaults write -g AppleLocale -string en_US 2>/dev/null || true
xcrun simctl spawn "$UDID" defaults write -g AppleTextDirection 0 2>/dev/null || true

echo "== release app + embed local API bundle =="
echo "== patch E2E code + overlay Maestro flows (idempotent) =="
# Code patches first (no Maestro YAML). Flow YAML comes only from overlays —
# never stack needle rewrites of the same settings/thread/sign-in block.
python3 "$HERE/e2e-harness/patch-thread-mime-and-settings.py" "$SRC"
python3 "$HERE/e2e-harness/patch-rpc-log-a11y-scroll.py" "$SRC"
# Harness API: contract procedures with no handler -> 501 + empty view instead of 500
# (models/scenarios), warm-up before Maestro, keys-pool size, Models page testIDs.
python3 "$HERE/e2e-harness/patch-unimplemented-procedures.py" "$SRC"
python3 "$HERE/e2e-harness/patch-harness-load.py" "$SRC"
python3 "$HERE/e2e-harness/patch-models-testids.py" "$SRC"
python3 "$HERE/e2e-harness/patch-harness-telemetry.py" "$SRC"
python3 "$HERE/e2e-harness/patch-incoming-calls-backoff.py" "$SRC"
python3 "$HERE/e2e-harness/patch-seed-connected-app.py" "$SRC"
python3 "$HERE/e2e-harness/patch-app-testids-and-null-guard.py" "$SRC"
python3 "$HERE/e2e-harness/patch-harness-hierarchy.py" "$SRC"
python3 "$HERE/e2e-harness/patch-publish-shots.py" "$SRC"
python3 "$HERE/e2e-harness/apply-e2e-flow-overlays.py" "$SRC"
# Chat avatar run (sim-avatar-e2e.sh): the scripted model can also stream a reply slowly.
[ -n "${AVATAR_E2E:-}" ] && python3 "$HERE/e2e-harness/patch-scripted-slow-reply.py" "$SRC"
# Static selector check against the FINAL flows (after overlays); needs PyYAML (run 45994571354 lacked it).
# The runner's system Python is "externally managed" (PEP 668), so a plain `pip install --user`
# is refused (run 47101701984 skipped this check): fall back to --break-system-packages, then a venv.
FLOWCHECK_PY=python3
if ! python3 -c "import yaml" 2>/dev/null; then
  { python3 -m pip install --user --quiet pyyaml ||
    python3 -m pip install --user --quiet --break-system-packages pyyaml; } >"$OUT/pyyaml-install.log" 2>&1 || true
  if ! python3 -c "import yaml" 2>/dev/null; then
    if python3 -m venv "$OUT/pyyaml-venv" >>"$OUT/pyyaml-install.log" 2>&1 &&
      "$OUT/pyyaml-venv/bin/python" -m pip install --quiet pyyaml >>"$OUT/pyyaml-install.log" 2>&1; then
      FLOWCHECK_PY="$OUT/pyyaml-venv/bin/python"
    fi
  fi
fi
if "$FLOWCHECK_PY" -c "import yaml" 2>/dev/null; then
  if ! "$FLOWCHECK_PY" "$HERE/e2e-harness/verify-flow-assertions.py" "$SRC" > "$OUT/flow-assertions-static.txt" 2>&1; then
    echo "::error::verify-flow-assertions.py failed"
    cat "$OUT/flow-assertions-static.txt" || true
    exit 1
  fi
  grep -E '^!!' "$OUT/flow-assertions-static.txt" || true
  tail -n 1 "$OUT/flow-assertions-static.txt" || true
else
  echo "::warning::PyYAML unavailable; skipping static flow assertion check" | tee "$OUT/flow-assertions-static.txt"
fi
# Sign-in may only pass on a positive signed-in screen (run 47120938436).
python3 "$HERE/e2e-harness/verify-sign-in-retry.py"   "$SRC/apps/mobile/e2e/ios-screenshots/subflows/sign-in.yaml"   | tee "$OUT/sign-in-retry-check.txt"
python3 "$HERE/e2e-harness/patch-memory-store.py" "$SRC/apps/mobile/index.ts"
python3 "$HERE/e2e-harness/patch-seed-run-as-system.py" \
  "$SRC/packages/testkit/src/screenshots/ios-screenshot-seed.ts"
# The header-layout section (avatar-layout): its flows, hierarchy dumps and long-named bot. After the
# run-as-system patch, which anchors on the seed's final return.
[ -n "${AVATAR_E2E:-}" ] && python3 "$HERE/e2e-harness/patch-layout-section.py" "$SRC"
# Additive Open-in-Bot taps after overlays (idempotent; does not rewrite hub waits).
python3 "$HERE/e2e-harness/patch-open-in-bot.py" \
  "$SRC/apps/mobile/e2e/ios-screenshots"
python3 "$HERE/e2e-harness/patch-expo-secure-store.py" "$SRC/apps/mobile"
cd "$SRC/apps/mobile"

APP="$PWD/ios/build-sim/Build/Products/Release-iphonesimulator/Rakazo.app"
if [ ! -d "$APP" ]; then
  echo "no sim-crashcheck Release app; building one"
  cd ios
  xcodebuild -workspace Rakazo.xcworkspace -scheme Rakazo -configuration Release \
    -destination "platform=iOS Simulator,id=$UDID" -derivedDataPath build-sim \
    ONLY_ACTIVE_ARCH=YES ARCHS=arm64 \
    CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" build \
    > "$OUT/xcodebuild-release.log" 2>&1 || { tail -100 "$OUT/xcodebuild-release.log"; exit 1; }
  cd ..
  APP="$PWD/ios/build-sim/Build/Products/Release-iphonesimulator/Rakazo.app"
fi
test -d "$APP" || { echo "::error::Release simulator app missing at $APP"; exit 1; }

# The fork added ~160 UI strings (file card label "{name}: {detail}", usage rows, link previews, ...)
# without extracting them into the Lingui catalogs. A message missing from the compiled catalog is
# returned raw, so the screen shows literal "{name}" placeholders (run 46025550372 hierarchy:
# accessibilityText "{name}: {detail}"). Extract (no --clean) so the bundle compiles them.
bash "$HERE/lingui-extract.sh" "$SRC" 2>&1 | tee "$OUT/lingui-extract.log"
rm -rf "${TMPDIR:-/tmp}"/metro-* "${TMPDIR:-/tmp}"/haste-map-* node_modules/.cache .expo || true
pnpm exec expo export:embed \
  --platform ios \
  --dev false \
  --entry-file index.ts \
  --bundle-output "$APP/main.jsbundle" \
  --assets-dest "$APP" \
  > "$OUT/bundle-embed.log" 2>&1 || { tail -80 "$OUT/bundle-embed.log"; exit 1; }
ls -la "$APP/main.jsbundle" | tee "$OUT/bundle-embed-ls.txt"
# Prove the local API URL made it into the embed (Hermes may still keep ASCII literals).
if ! strings "$APP/main.jsbundle" | grep -q '127.0.0.1:3110'; then
  echo "::warning::127.0.0.1:3110 not found via strings in main.jsbundle (may still be ok if compressed)"
else
  echo "embed contains 127.0.0.1:3110" | tee -a "$OUT/bundle-embed-ls.txt"
fi

# Disable OTA so production cannot replace the local-API bundle.
for plist in "$APP/Expo.plist" "$APP/Supporting/Expo.plist" "$APP/Info.plist"; do
  [ -f "$plist" ] || continue
  /usr/libexec/PlistBuddy -c 'Delete :EXUpdatesEnabled' "$plist" 2>/dev/null || true
  /usr/libexec/PlistBuddy -c 'Add :EXUpdatesEnabled bool false' "$plist" 2>/dev/null || true
  /usr/libexec/PlistBuddy -c 'Delete :EXUpdatesCheckOnLaunch' "$plist" 2>/dev/null || true
  /usr/libexec/PlistBuddy -c 'Add :EXUpdatesCheckOnLaunch string NEVER' "$plist" 2>/dev/null || true
  echo "updates tweaked in $plist" | tee -a "$OUT/updates-disable.txt"
done

BID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP/Info.plist")"
xcrun simctl terminate "$UDID" "$BID" 2>/dev/null || true
xcrun simctl uninstall "$UDID" "$BID" 2>/dev/null || true
xcrun simctl install "$UDID" "$APP"
echo "installed Release $BID with embedded API $API_URL" | tee "$OUT/install.txt"

echo "== patch screenshot CLI to skip Metro =="
SCREEN_TS="$SRC/packages/testkit/src/screenshots/ios-app-screenshots.ts"
test -f "$SCREEN_TS" || { echo "::error::missing $SCREEN_TS"; exit 1; }
python3 - "$SCREEN_TS" <<'PY'
import pathlib, sys
path = pathlib.Path(sys.argv[1])
text = path.read_text()
needle = """  const metroPort = await freeMetroPort();
  const metro = await startMetro(apiUrl, outDir, metroPort);
  const screenRelay = await startScreenRelay(apiUrl, outDir).catch(async (error: unknown) => {
    metro.stop();
    await backend.stop();
    throw error;
  });
  try {
    await pointAppAtMetro(udid, metroPort);"""
repl = """  const embedded = process.env.IOS_SCREENSHOT_EMBEDDED === "1";
  const metroPort = embedded ? 0 : await freeMetroPort();
  const metro = embedded
    ? { stop() {} }
    : await startMetro(apiUrl, outDir, metroPort);
  const screenRelay = await startScreenRelay(apiUrl, outDir).catch(async (error: unknown) => {
    metro.stop();
    await backend.stop();
    throw error;
  });
  try {
    if (!embedded) await pointAppAtMetro(udid, metroPort);"""
if "IOS_SCREENSHOT_EMBEDDED" in text and needle not in text:
    print("already patched")
elif needle not in text:
    raise SystemExit(f"patch failed: needle not found in {path}")
else:
    path.write_text(text.replace(needle, repl, 1))
    print("patched", path)
PY

echo "== broaden first-launch assert (en + zh) =="
FL="$SRC/apps/mobile/e2e/ios-screenshots/subflows/first-launch.yaml"
python3 - "$FL" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
text = p.read_text()
olds = (
    'visible: "Sign up for Rakazo|Sign in to Rakazo|Account|Settings|.*How did you hear about us.*"',
    'visible: "Sign up for Rakazo|Sign in to Rakazo|Account|.*How did you hear about us.*"',
)
new = 'visible: "Sign up for (Rakazo|Pig Bot)|Sign in to (Rakazo|Pig Bot)|Welcome to (Rakazo|Pig Bot)|注册 (Rakazo|Pig Bot)|登录 (Rakazo|Pig Bot)|Create your (Rakazo|Pig Bot)|Create your account|Welcome back|Email|邮箱|Account|Settings|账户|.*How did you hear.*|开始使用|Get started"'
if "注册 (Rakazo|Pig Bot)" in text or "注册 Rakazo" in text:
    print("already broadened")
else:
    for old in olds:
        if old in text:
            p.write_text(text.replace(old, new, 1))
            print("broadened", p)
            break
    else:
        raise SystemExit(f"could not patch first-launch.yaml:\n{text}")
PY

echo "== dismiss onboarding tour after each launch (sign-in shows TourStage first) =="
python3 - "$SRC/apps/mobile/e2e/ios-screenshots/subflows" <<'PY'
import pathlib, sys
d = pathlib.Path(sys.argv[1])
block = """- extendedWaitUntil:
    visible: "开始使用|Get started|Sign up for (Rakazo|Pig Bot)|Sign in to (Rakazo|Pig Bot)|Welcome to (Rakazo|Pig Bot)|Account|Settings"
    timeout: 120000
- tapOn:
    text: "开始使用|Get started"
    optional: true
"""
for name in ("first-launch.yaml", "launch-app.yaml"):
    p = d / name
    t = p.read_text()
    changed = False
    if name == "launch-app.yaml" and "Sign up for Rakazo|Sign in to Rakazo" in t:
        t = t.replace(
            "Sign up for Rakazo|Sign in to Rakazo",
            "Sign up for (Rakazo|Pig Bot)|Sign in to (Rakazo|Pig Bot)|Welcome to (Rakazo|Pig Bot)",
        )
        changed = True
    if 'text: "开始使用|Get started"' not in t:
        lines = t.split("\n")
        out, i, done = [], 0, False
        while i < len(lines):
            out.append(lines[i])
            if not done and lines[i].startswith("- launchApp:"):
                i += 1
                while i < len(lines) and lines[i].startswith("    "):
                    out.append(lines[i]); i += 1
                out.append(block.rstrip("\n"))
                done = True
                continue
            i += 1
        if not done:
            raise SystemExit("no launchApp in " + name)
        t = "\n".join(out)
        changed = True
    if changed:
        p.write_text(t)
        print("patched", name)
    else:
        print("already", name)
PY

echo "== preflight launch (simctl screenshot) =="
xcrun simctl terminate "$UDID" "$BID" 2>/dev/null || true
xcrun simctl launch "$UDID" "$BID" | tee "$OUT/preflight-launch.txt"
sleep 20
xcrun simctl io "$UDID" screenshot "$OUT/screens/preflight-after-20s.png" 2>/dev/null \
  || { mkdir -p "$OUT/screens"; xcrun simctl io "$UDID" screenshot "$OUT/screens/preflight-after-20s.png"; }
xcrun simctl spawn "$UDID" log show --last 2m --predicate 'process == "Rakazo"' --style compact \
  > "$OUT/preflight-app.log" 2>/dev/null || true
# Soft check: look for redbox / Metro / fatal in preflight log
if grep -qiE 'Could not connect to development server|Metro|RCTFatal|Unhandled JS Exception' "$OUT/preflight-app.log"; then
  echo "::error::preflight still shows Metro/JS fatal — see preflight-app.log"
  tail -40 "$OUT/preflight-app.log"
fi
xcrun simctl terminate "$UDID" "$BID" 2>/dev/null || true
# The simulator's diagnosticd was the runner's top CPU user in both runs of 2026-11-29 (cumulative
# 12k / 20k %CPU-samples vs 3-4k for the app itself; load avg p50 117 / 170, max 508), and the
# settings section then saw every API call take 11-16 s and the Models page time out twice.
# Nothing after preflight reads the simulator's unified log, so turn its levels off.
if xcrun simctl spawn "$UDID" log config --mode "level:off" > "$OUT/sim-log-config.txt" 2>&1; then
  echo "sim unified log: level off" | tee -a "$OUT/sim-log-config.txt"
else
  echo "sim unified log: could not turn off (see sim-log-config.txt)" | tee -a "$OUT/sim-log-config.txt"
fi

# Whole-runner telemetry: run 45966108508 had 6-17s API stalls and minute-long app launches
# with no record of CPU/memory. Sampled every 20s (a slow poller of its own). The sampler runs
# without errexit/pipefail: `vm_stat | head` ends in SIGPIPE, and under the parent's `set -eo
# pipefail` that killed the loop after its first sample (46216351447 kept one sample only).
( set +e +o pipefail
  while true; do
    { date -u +%H:%M:%S; sysctl -n vm.loadavg; vm_stat | head -6;
      ps -Ao pid,pcpu,rss,comm -r 2>/dev/null | head -10; echo; } >> "$OUT/sys-sample.log" 2>&1
    sleep 20
  done ) &
SAMPLER_PID=$!
# Runs 46025550372 / 46039935285 showed load average 100-330 on this runner (API event loop stalled
# 5-9 s, so `me` outran the app's 8 s timeout). Stop Spotlight indexing the build/pnpm trees.
sudo -n mdutil -a -i off >/dev/null 2>&1 || true
# Work on this runner that has nothing to do with the test (46216351447's one sample, load 496:
# the host's Siri AI app, the simulator's Health and Sleep widget extensions, other booted
# simulators). Quit them before each section; they come back on their own when wanted.
quit_unrelated() {
  xcrun simctl list devices booted -j 2>/dev/null | python3 -c '
import json,sys
for ds in json.load(sys.stdin).get("devices",{}).values():
    for d in ds:
        if d.get("state")=="Booted": print(d["udid"])' 2>/dev/null | while read -r other; do
    [ "$other" = "$UDID" ] || xcrun simctl shutdown "$other" 2>/dev/null || true
  done
  pkill -x "Siri AI" 2>/dev/null || true
  pkill -f 'WidgetExtension\.appex/' 2>/dev/null || true
  pkill -f 'RuntimeRoot/Applications/Health\.app/Health$' 2>/dev/null || true
}
# Let the machine settle (1-min load under 25, at most 6 min) before Maestro starts.
settle_load() {
  for i in $(seq 1 72); do
    L="$(sysctl -n vm.loadavg | awk '{print int($2)}')"
    [ "$L" -lt 25 ] && break
    echo "waiting for load to settle: $L"; sleep 5
  done
  echo "load before Maestro ($1): $(sysctl -n vm.loadavg)" | tee -a "$OUT/sys-sample.log"
}
echo "== ios screenshots (persist, settings, thread, compose: one process each) =="
cd "$SRC"
export IOS_SCREENSHOT_OUT="$OUT/shots"
export EXPO_PUBLIC_API_URL="$API_URL"
set +e
# One process per section: each gets its own fresh database, API, Metro and first launch, so a
# section that stalls under runner load cannot leave the next one a half-dead backend. persist
# runs first (catalog order): sign in, kill twice, still on the inbox (主人 2026-11-28). A section
# that fails gets ONE fresh process; a section that fails twice fails the run. Retries are listed
# in RETRIES.txt so a flaky section is never hidden.
RC=0
: > "$OUT/screenshots.log"
: > "$OUT/RETRIES.txt"
# sim-avatar-e2e.sh sets E2E_SECTIONS to entries like "avatar@dark": that section with the
# simulator in that appearance, its shots in shots-<section>-<appearance>, filmed when
# E2E_RECORD=1. Without it, the four v37 sections run exactly as before.
[ -n "${AVATAR_E2E:-}" ] && xcrun simctl privacy "$UDID" grant microphone "$BID" 2>/dev/null || true
record_start() {
  [ -n "${E2E_RECORD:-}" ] || return 0
  # Layout is stills + hierarchy dumps; filming it doubled the run (run 47239081309) without
  # tightening the frame checks. Avatar state sections stay filmed.
  case "$1" in avatar-layout*) return 0 ;; esac
  mkdir -p "$OUT/video"
  xcrun simctl io "$UDID" recordVideo --codec=h264 --force "$OUT/video/$1.mp4" > "$OUT/video/$1.log" 2>&1 &
  REC_PID=$!
  sleep 2
}
record_stop() {
  [ -n "${REC_PID:-}" ] || return 0
  kill -INT "$REC_PID" 2>/dev/null || true
  wait "$REC_PID" 2>/dev/null || true
  REC_PID=""
}
reset_persist_store() {
  [ "$1" = "persist" ] || return 0
  local app_data
  app_data="$(xcrun simctl get_app_container "$UDID" com.ingnez.pigduet data 2>/dev/null || true)"
  if [ -n "$app_data" ] && [ -d "$app_data/Documents" ]; then
    rm -f "$app_data/Documents/e2e-secure-store.ephemeral" "$app_data/Documents/e2e-secure-store.json"
  fi
}
for ENTRY in ${E2E_SECTIONS:-persist settings thread compose}; do
  SECTION="${ENTRY%@*}"
  TAG="$SECTION"
  if [ "$ENTRY" != "$SECTION" ]; then
    APPEAR="${ENTRY#*@}"
    TAG="$SECTION-$APPEAR"
    xcrun simctl ui "$UDID" appearance "$APPEAR" || true
    export IOS_SCREENSHOT_OUT="$OUT/shots-$TAG"
  else
    export IOS_SCREENSHOT_OUT="$OUT/shots"
  fi
  quit_unrelated
  settle_load "$TAG"
  reset_persist_store "$SECTION"
  record_start "$TAG"
  T0="$(date +%s)"
  pnpm ios:screenshots -- --section "$SECTION" > "$OUT/screenshots-$TAG.log" 2>&1
  R=$?
  T1="$(date +%s)"
  echo "$TAG rc=$R $((T1 - T0))s" | tee -a "$OUT/section-timings.txt"
  record_stop
  if [ "$IOS_SCREENSHOT_OUT" != "$OUT/shots" ]; then
    cp "$IOS_SCREENSHOT_OUT/manifest.json" "$OUT/manifest-$TAG.json" 2>/dev/null || true
  fi
  cp "$OUT/shots/manifest.json" "$OUT/manifest-$SECTION.json" 2>/dev/null || true
  if [ "$R" -ne 0 ]; then
    echo "::warning::section $SECTION failed (rc=$R); one fresh retry"
    echo "$SECTION rc=$R first try; see screenshots-$TAG.log" >> "$OUT/RETRIES.txt"
    quit_unrelated
    settle_load "$TAG retry"
    reset_persist_store "$SECTION"
    record_start "$TAG-retry"
    T0="$(date +%s)"
    pnpm ios:screenshots -- --section "$SECTION" > "$OUT/screenshots-$TAG-retry.log" 2>&1
    R=$?
    T1="$(date +%s)"
    echo "$TAG-retry rc=$R $((T1 - T0))s" | tee -a "$OUT/section-timings.txt"
    record_stop
    cp "$OUT/shots/manifest.json" "$OUT/manifest-$SECTION-retry.json" 2>/dev/null || true
    echo "$SECTION rc=$R retry" >> "$OUT/RETRIES.txt"
    # screenshots-$SECTION.log never existed for a tagged entry (avatar@light writes
    # screenshots-avatar-light.log), so the run log carried no Maestro output for exactly the
    # sections that failed (47239081309). Log what was actually written.
    cat "$OUT/screenshots-$TAG.log" "$OUT/screenshots-$TAG-retry.log" >> "$OUT/screenshots.log"
  else
    cat "$OUT/screenshots-$TAG.log" >> "$OUT/screenshots.log"
  fi
  [ "$R" -ne 0 ] && RC=1
done
# The header's frames (avatar and pill against the first message, no chevron): check-header-layout.py
# reads the hierarchy dumps the avatar-layout section saved. A failed check fails the run.
LAYOUT_RC=0
: > "$OUT/header-layout.txt"
check_layout() { # <shots dir> <tag>
  python3 "$HERE/e2e-harness/check-header-layout.py" --dir "$1" --tag "$2" 2>&1 | tee -a "$OUT/header-layout.txt"
  [ "${PIPESTATUS[0]}" -eq 0 ] || LAYOUT_RC=1
}
for ENTRY in ${E2E_SECTIONS:-}; do
  [ "${ENTRY%@*}" = "avatar-layout" ] || continue
  check_layout "$OUT/shots-avatar-layout-${ENTRY#*@}" "${ENTRY#*@}"
done
# The same section on other device sizes (E2E_EXTRA_DEVICES="name|alternative;name"), in both
# appearances. The app is installed on each; the API is the same local one. A size the runner does
# not have is reported as NOT RUN in header-layout.txt (and the run summary), never skipped quietly.
if [ -n "${AVATAR_E2E:-}" ] && [ -n "${E2E_EXTRA_DEVICES:-}" ]; then
  source "$HERE/e2e-harness/extra-device.sh"
  export CREATED_DEVICES_FILE="$OUT/created-devices.txt"
  : > "$CREATED_DEVICES_FILE"
  MAIN_UDID="$UDID"
  IFS=';' read -r -a EXTRA_SIZES <<< "$E2E_EXTRA_DEVICES"
  for SIZE in "${EXTRA_SIZES[@]}"; do
    SLUG="$(echo "${SIZE%%|*}" | tr 'A-Z ' 'a-z-' | tr -cd 'a-z0-9-')"
    XU="$(resolve_device "$SIZE" "$MAIN_UDID" 2>/dev/null || true)"
    if [ -z "$XU" ]; then
      echo "NOT RUN: no simulator for '$SIZE' on this runner" | tee -a "$OUT/header-layout.txt"
      echo "::warning::header layout not checked on '$SIZE': no such simulator"
      continue
    fi
    XNAME="$(xcrun simctl list devices -j | python3 -c '
import json,sys
u=sys.argv[1]
print(next((d["name"] for ds in json.load(sys.stdin)["devices"].values() for d in ds if d["udid"]==u),"?"))' "$XU")"
    echo "== header layout on $XNAME ($SLUG) ==" | tee -a "$OUT/header-layout.txt"
    if ! prepare_device "$XU"; then
      echo "FAIL: could not prepare $XNAME" | tee -a "$OUT/header-layout.txt"
      LAYOUT_RC=1
      continue
    fi
    UDID="$XU"
    export SIM_UDID="$UDID"
    for APPEAR in light dark; do
      TAG="avatar-layout-$SLUG-$APPEAR"
      xcrun simctl ui "$UDID" appearance "$APPEAR" || true
      export IOS_SCREENSHOT_OUT="$OUT/shots-$TAG"
      quit_unrelated
      settle_load "$TAG"
      record_start "$TAG"
      pnpm ios:screenshots -- --section avatar-layout > "$OUT/screenshots-$TAG.log" 2>&1
      R=$?
      echo "$TAG rc=$R" | tee -a "$OUT/section-timings.txt"
      record_stop
      if [ "$R" -ne 0 ]; then
        echo "::warning::$TAG failed (rc=$R); one fresh retry"
        echo "$TAG rc=$R first try; see screenshots-$TAG.log" >> "$OUT/RETRIES.txt"
        quit_unrelated
        settle_load "$TAG retry"
        record_start "$TAG-retry"
        pnpm ios:screenshots -- --section avatar-layout > "$OUT/screenshots-$TAG-retry.log" 2>&1
        R=$?
        echo "$TAG-retry rc=$R" | tee -a "$OUT/section-timings.txt"
        record_stop
        echo "$TAG rc=$R retry" >> "$OUT/RETRIES.txt"
        cat "$OUT/screenshots-$TAG-retry.log" >> "$OUT/screenshots.log"
      fi
      cat "$OUT/screenshots-$TAG.log" >> "$OUT/screenshots.log"
      [ "$R" -ne 0 ] && RC=1
      echo "-- $XNAME, $APPEAR --" | tee -a "$OUT/header-layout.txt"
      check_layout "$IOS_SCREENSHOT_OUT" "$SLUG-$APPEAR"
    done
  done
  # Back on the main simulator; delete only the simulators this run created.
  UDID="$MAIN_UDID"
  export SIM_UDID="$UDID"
  xcrun simctl boot "$UDID" 2>/dev/null || true
  while read -r made; do
    [ -n "$made" ] || continue
    xcrun simctl shutdown "$made" 2>/dev/null || true
    xcrun simctl delete "$made" 2>/dev/null || true
  done < "$CREATED_DEVICES_FILE"
fi
[ "$LAYOUT_RC" -ne 0 ] && RC=1
set -e
tail -120 "$OUT/screenshots.log"
# What the harness store did across launches (key names and value lengths only, never values).
DATA_DIR="$(xcrun simctl get_app_container "$UDID" "$BID" data 2>/dev/null || true)"
if [ -n "$DATA_DIR" ] && [ -f "$DATA_DIR/Documents/e2e-secure-store.log" ]; then
  cp "$DATA_DIR/Documents/e2e-secure-store.log" "$OUT/e2e-secure-store.log"
  echo "== harness store log =="; cat "$OUT/e2e-secure-store.log"
else
  echo "== harness store log: none found (the store never ran, or wrote nowhere) =="
fi
# Final UI hierarchy (the screen the failing flow stopped on), the file the Maestro error tells you to read.
( maestro --udid "$UDID" hierarchy > "$OUT/hierarchy-after.json" 2>"$OUT/hierarchy-after.err" ) & HP=$!
( sleep 60; kill "$HP" 2>/dev/null ) >/dev/null 2>&1 &
wait "$HP" 2>/dev/null || true

mkdir -p "$OUT/screens"
# Always grab a live frame + maestro debug shots for diagnosis
xcrun simctl io "$UDID" screenshot "$OUT/screens/post-run.png" 2>/dev/null || true
# Gathers the sections' shots and checks the needed ones (e2e-harness/collect-shots.sh, tested by
# e2e-harness/test-collect-shots.sh: the old inline version aborted a green avatar run, 47077515649).
source "$HERE/e2e-harness/collect-shots.sh"
collect_shots
if [ "$RC" -ne 0 ] || [ "$MISSING" -ne 0 ]; then
  echo "V37_UI_E2E=FAIL" | tee "$OUT/RESULTS.txt"
  exit 1
fi
echo "V37_UI_E2E=PASS" | tee "$OUT/RESULTS.txt"
