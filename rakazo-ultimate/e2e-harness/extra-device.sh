# Sourced by sim-v37-ui-e2e.sh: run a section on other simulator sizes (a small phone, a Pro Max).
#   resolve_device "<name>|<alternative name>" <main udid>   prints the udid of the first name that
#       exists as an available iOS simulator (newest runtime), else creates one on the main
#       simulator's runtime; prints nothing when no such device type exists. Created ids go to
#       $CREATED_DEVICES_FILE so the run can delete exactly those.
#   prepare_device <udid>   boots it, sets the same language and deep-link approval, installs $APP.
# Needs: APP, BID, OUT. Never fails the run: a missing device is reported by the caller.

resolve_device() {
  python3 - "$1" "$2" "${CREATED_DEVICES_FILE:-/dev/null}" <<'PY'
import json, subprocess, sys

names = [n.strip() for n in sys.argv[1].split("|") if n.strip()]
main, created = sys.argv[2], sys.argv[3]


def simctl(*args):
    return json.loads(subprocess.run(["xcrun", "simctl", *args, "-j"], capture_output=True, text=True, check=True).stdout)


devices = simctl("list", "devices", "available")["devices"]
main_runtime = next((rt for rt, ds in devices.items() if any(d["udid"] == main for d in ds)), None)
for name in names:
    best = None
    for rt, ds in sorted(devices.items()):
        if "iOS" not in rt:
            continue
        for d in ds:
            if d["name"] == name:
                best = d["udid"]  # sorted runtimes: the last (newest) wins
    if best:
        print(best)
        raise SystemExit(0)
types = simctl("list", "devicetypes")["devicetypes"]
for name in names:
    kind = next((t for t in types if t["name"] == name), None)
    if kind and main_runtime:
        made = subprocess.run(
            ["xcrun", "simctl", "create", f"{name} (header layout e2e)", kind["identifier"], main_runtime],
            capture_output=True, text=True,
        )
        udid = made.stdout.strip()
        if made.returncode == 0 and udid:
            with open(created, "a") as handle:
                handle.write(udid + "\n")
            print(udid)
            raise SystemExit(0)
PY
}

prepare_device() {
  local udid="$1"
  xcrun simctl boot "$udid" 2>/dev/null || true
  xcrun simctl bootstatus "$udid" -b >/dev/null 2>&1 || return 1
  xcrun simctl spawn "$udid" defaults write -g AppleLanguages -array en 2>/dev/null || true
  xcrun simctl spawn "$udid" defaults write -g AppleLocale -string en_US 2>/dev/null || true
  local approval="$HOME/Library/Developer/CoreSimulator/Devices/$udid/data/Library/Preferences/com.apple.launchservices.schemeapproval.plist"
  mkdir -p "$(dirname "$approval")"
  python3 - "$approval" <<'PY'
import pathlib, plistlib, sys
p = pathlib.Path(sys.argv[1])
try:
    data = plistlib.loads(p.read_bytes()) if p.exists() else {}
except Exception:
    data = {}
for key in ("com.apple.CoreSimulator.CoreSimulatorBridge-->rakazo", "com.apple.CoreSimulator.CoreSimulatorBridge-->Rakazo"):
    data[key] = "com.ingnez.pigduet"
p.write_bytes(plistlib.dumps(data, fmt=plistlib.FMT_XML))
PY
  xcrun simctl privacy "$udid" grant microphone "$BID" 2>/dev/null || true
  # The main device turns its unified log off before Maestro because diagnosticd was the runner's
  # top CPU user (sim-v37-ui-e2e.sh); the extra sizes need the same, or their sections crawl
  # (47239081309: 24-34 min per device and appearance). Nothing after this reads their log.
  xcrun simctl spawn "$udid" log config --mode "level:off" >/dev/null 2>&1 || true
  xcrun simctl uninstall "$udid" "$BID" 2>/dev/null || true
  xcrun simctl install "$udid" "$APP" || return 1
}
