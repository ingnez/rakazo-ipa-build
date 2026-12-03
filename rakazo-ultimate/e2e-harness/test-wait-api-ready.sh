#!/usr/bin/env bash
# Proves wait-api-ready.sh: a ready server passes, a late server is waited for,
# a dead port fails within the timeout. Does not talk to any real API.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WAIT="$HERE/wait-api-ready.sh"
fail() { echo "::error::wait-api-ready test: $1"; exit 1; }

# A loopback server that answers with Content-Length and Connection: close.
# (Python's BaseHTTPRequestHandler 503 with no body left Darwin curl hanging
# until --max-time on run 47152557310, so the late-server case never saw 200.)
# $1 = seconds before /health is 200 and POST is fast.
# $2 = port. $3 = pidfile. $4 = listen-flag file, written after bind.
# Must not be called inside $() — bash would wait for the background server
# when that subshell exits.
start_server() {
  local delay="$1" port="$2" pidfile="$3" listenfile="$4"
  python3 -u - "$delay" "$port" "$listenfile" <<'PY' &
import socket, sys, threading, time

ready_at = time.time() + float(sys.argv[1])
port = int(sys.argv[2])
listenfile = sys.argv[3]

def handle(conn):
    try:
        data = b""
        conn.settimeout(2)
        try:
            while True:
                chunk = conn.recv(4096)
                if not chunk:
                    break
                data += chunk
                if b"\r\n\r\n" in data:
                    break
        except socket.timeout:
            pass
        ready = time.time() >= ready_at
        first = data.split(b"\r\n", 1)[0] if data else b""
        if first.startswith(b"GET /health"):
            body, status = (b"ok", b"200 OK") if ready else (b"no", b"503 Service Unavailable")
        elif first.startswith(b"POST "):
            body, status = (b"{}", b"401 Unauthorized") if ready else (b"no", b"503 Service Unavailable")
        else:
            body, status = (b"", b"404 Not Found")
        conn.sendall(
            b"HTTP/1.1 " + status + b"\r\n"
            b"Content-Type: text/plain\r\n"
            b"Content-Length: " + str(len(body)).encode() + b"\r\n"
            b"Connection: close\r\n\r\n" + body
        )
    finally:
        try:
            conn.shutdown(socket.SHUT_RDWR)
        except OSError:
            pass
        conn.close()

sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
sock.bind(("127.0.0.1", port))
sock.listen(16)
with open(listenfile, "w") as f:
    f.write("ok\n")
while True:
    conn, _ = sock.accept()
    threading.Thread(target=handle, args=(conn,), daemon=True).start()
PY
  echo $! > "$pidfile"
  local i
  for i in $(seq 1 50); do
    if [ -f "$listenfile" ]; then
      return 0
    fi
    sleep 0.1
  done
  fail "test server on port $port never started listening"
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
start_server 0 "$P" "$TMP/s1.pid" "$TMP/s1.listen"
WAIT_API_READY_TIMEOUT=10 WAIT_API_READY_INITIAL=1 WAIT_API_READY_BUDGET_MS=2000 \
  "$WAIT" "http://127.0.0.1:$P" >"$TMP/1.log" 2>&1 || fail "ready server was not accepted: $(cat "$TMP/1.log")"
grep -q "API ready" "$TMP/1.log" || fail "ready server log missing: $(cat "$TMP/1.log")"

# 2. Becomes ready after a couple of seconds. The script must wait, not pass early.
P2=$(free_port)
start_server 2 "$P2" "$TMP/s2.pid" "$TMP/s2.listen"
# Prove it is not ready yet (health is 503), then wait-api-ready must still succeed.
NOTYET="$(curl -sS -o /dev/null -w '%{http_code}' --noproxy '*' --connect-timeout 2 --max-time 2 \
  -H 'Connection: close' "http://127.0.0.1:$P2/health" || echo 000)"
[ "$NOTYET" != "200" ] || fail "late server was already ready before the wait (HTTP $NOTYET)"
WAIT_API_READY_TIMEOUT=15 WAIT_API_READY_INITIAL=1 WAIT_API_READY_MAX_DELAY=2 WAIT_API_READY_BUDGET_MS=2000 \
  "$WAIT" "http://127.0.0.1:$P2" >"$TMP/2.log" 2>&1 || fail "late server was not waited for: $(cat "$TMP/2.log")"
grep -q "API ready" "$TMP/2.log" || fail "late server log missing: $(cat "$TMP/2.log")"
grep -q "health not ok" "$TMP/2.log" || fail "late server was not observed as unready first: $(cat "$TMP/2.log")"

# 3. Dead high port fails quickly (port 1 can hang on some hosts).
DEAD=$(free_port)
if WAIT_API_READY_TIMEOUT=3 WAIT_API_READY_INITIAL=1 WAIT_API_READY_MAX_DELAY=1 \
  "$WAIT" "http://127.0.0.1:$DEAD" >"$TMP/3.log" 2>"$TMP/3.err"; then
  fail "a dead port was reported ready"
fi
grep -q "not ready" "$TMP/3.err" || fail "dead port error missing: $(cat "$TMP/3.err" "$TMP/3.log")"

# 4. A dead HTTP_PROXY must not hide a ready loopback server (run 47155213604).
P4=$(free_port)
start_server 0 "$P4" "$TMP/s4.pid" "$TMP/s4.listen"
HTTP_PROXY="http://127.0.0.1:1" HTTPS_PROXY="http://127.0.0.1:1" ALL_PROXY="http://127.0.0.1:1" http_proxy="http://127.0.0.1:1" https_proxy="http://127.0.0.1:1" all_proxy="http://127.0.0.1:1" WAIT_API_READY_TIMEOUT=10 WAIT_API_READY_INITIAL=1 WAIT_API_READY_BUDGET_MS=2000   "$WAIT" "http://127.0.0.1:$P4" >"$TMP/4.log" 2>&1 || fail "ready server was hidden by HTTP_PROXY: $(cat "$TMP/4.log")"
grep -q "API ready" "$TMP/4.log" || fail "proxy-bypass log missing: $(cat "$TMP/4.log")"

echo "wait-api-ready test passed"
