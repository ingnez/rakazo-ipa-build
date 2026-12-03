#!/usr/bin/env bash
# Proves wait-api-ready.sh: a ready server passes, a late server is waited for,
# a dead port fails within the timeout. Does not talk to any real API.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WAIT="$HERE/wait-api-ready.sh"
fail() { echo "::error::wait-api-ready test: $1"; exit 1; }

# A tiny loopback server: $1 = seconds before /health is 200 and POST is fast.
# $2 = port. PID is written to $3. Must not be called inside $() — bash would
# wait for the background server when that subshell exits.
start_server() {
  local delay="$1" port="$2" pidfile="$3"
  python3 - "$delay" "$port" <<'PY' &
import sys, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

ready_at = time.time() + float(sys.argv[1])
port = int(sys.argv[2])

class H(BaseHTTPRequestHandler):
    def log_message(self, *args):
        return
    def do_GET(self):
        if self.path.startswith("/health"):
            if time.time() < ready_at:
                self.send_response(503); self.end_headers(); return
            self.send_response(200); self.end_headers(); self.wfile.write(b"ok"); return
        self.send_response(404); self.end_headers()
    def do_POST(self):
        length = int(self.headers.get("Content-Length") or 0)
        self.rfile.read(length)
        if time.time() < ready_at:
            self.send_response(503); self.end_headers(); return
        self.send_response(401); self.end_headers(); self.wfile.write(b"{}")

ThreadingHTTPServer(("127.0.0.1", port), H).serve_forever()
PY
  echo $! > "$pidfile"
}

free_port() {
  python3 - <<'PY'
import socket
s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1]); s.close()
PY
}

TMP=$(mktemp -d)
trap 'kill $(cat "$TMP"/*.pid 2>/dev/null) 2>/dev/null || true; rm -rf "$TMP"' EXIT

# 1. Already ready.
P=$(free_port)
start_server 0 "$P" "$TMP/s1.pid"
sleep 0.2
WAIT_API_READY_TIMEOUT=10 WAIT_API_READY_INITIAL=1 WAIT_API_READY_BUDGET_MS=2000 \
  "$WAIT" "http://127.0.0.1:$P" >"$TMP/1.log" || fail "ready server was not accepted: $(cat "$TMP/1.log")"
grep -q "API ready" "$TMP/1.log" || fail "ready server log missing"

# 2. Becomes ready after a couple of seconds.
P2=$(free_port)
start_server 2 "$P2" "$TMP/s2.pid"
sleep 0.1
WAIT_API_READY_TIMEOUT=15 WAIT_API_READY_INITIAL=1 WAIT_API_READY_MAX_DELAY=2 WAIT_API_READY_BUDGET_MS=2000 \
  "$WAIT" "http://127.0.0.1:$P2" >"$TMP/2.log" || fail "late server was not waited for: $(cat "$TMP/2.log")"
grep -q "API ready" "$TMP/2.log" || fail "late server log missing"

# 3. Dead high port fails quickly (port 1 can hang on some hosts).
DEAD=$(free_port)
if WAIT_API_READY_TIMEOUT=3 WAIT_API_READY_INITIAL=1 WAIT_API_READY_MAX_DELAY=1 \
  "$WAIT" "http://127.0.0.1:$DEAD" >"$TMP/3.log" 2>"$TMP/3.err"; then
  fail "a dead port was reported ready"
fi
grep -q "not ready" "$TMP/3.err" || fail "dead port error missing: $(cat "$TMP/3.err" "$TMP/3.log")"
echo "wait-api-ready test passed"
