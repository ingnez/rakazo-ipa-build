#!/usr/bin/env bash
# Wait until the local screenshot/fake API is actually ready to sign someone in.
# GET /health must be 200, and a POST /api/auth/sign-in/email must return (any
# status, even 401) within a budget. Bounded exponential backoff. Used before
# Maestro flows start, so a cold or overloaded process is not the first thing
# the app's 8s request timeout meets (run 47120938436).
set -euo pipefail
BASE="${1:?usage: wait-api-ready.sh <api-base-url>}"
BASE="${BASE%/}"
TIMEOUT="${WAIT_API_READY_TIMEOUT:-90}"
DELAY="${WAIT_API_READY_INITIAL:-1}"
MAX_DELAY="${WAIT_API_READY_MAX_DELAY:-8}"
BUDGET_MS="${WAIT_API_READY_BUDGET_MS:-3000}"
DEADLINE=$((SECONDS + TIMEOUT))

# Raw TCP to the URL's host:port. Not curl (run 47155213604, HTTP 000000) and
# not urllib (run 47164189334, TimeoutError): both timed out for 90s after
# Node warm-up had already gotten /health 200 and a sign-in 401. A CI
# HTTP_PROXY or macOS system proxy can swallow 127.0.0.1. socket.create_connection
# talks to the address we give it.
probe() {
  python3 - "$1" "$2" "$3" <<'PY'
import socket, sys, time
from urllib.parse import urlparse

url, method, timeout = sys.argv[1], sys.argv[2], float(sys.argv[3])
parsed = urlparse(url)
host = parsed.hostname or "127.0.0.1"
port = parsed.port or (443 if parsed.scheme == "https" else 80)
path = parsed.path or "/"
if parsed.query:
    path += "?" + parsed.query
body = b""
headers = [
    f"{method} {path} HTTP/1.1",
    f"Host: {host}:{port}",
    "Connection: close",
]
if method == "POST":
    body = b'{"email":"ios-screenshots-warmup@example.test","password":"warmup-password-0000"}'
    headers.extend([
        "Content-Type: application/json",
        "Origin: rakazo://",
        f"Content-Length: {len(body)}",
    ])
payload = ("\r\n".join(headers) + "\r\n\r\n").encode() + body
start = time.time()
code = 0
err = "ok"
try:
    with socket.create_connection((host, port), timeout=timeout) as sock:
        sock.settimeout(timeout)
        sock.sendall(payload)
        data = b""
        while True:
            chunk = sock.recv(4096)
            if not chunk:
                break
            data += chunk
    line = data.split(b"\r\n", 1)[0].decode("ascii", "replace")
    parts = line.split()
    code = int(parts[1]) if len(parts) >= 2 and parts[1].isdigit() else 0
    if code == 0:
        err = line[:80] or "empty"
except Exception as exc:
    code = 0
    err = type(exc).__name__
took = int((time.time() - start) * 1000)
print(f"{code} {took} {err}")
PY
}

while [ "$SECONDS" -lt "$DEADLINE" ]; do
  read -r health htook herr < <(probe "$BASE/health" GET 2)
  if [ "${health:-0}" = "200" ]; then
    read -r code took perr < <(probe "$BASE/api/auth/sign-in/email" POST 5)
    if [ "${code:-0}" != "0" ] && [ -n "${took:-}" ] && [ "$took" -le "$BUDGET_MS" ]; then
      echo "API ready at $BASE (sign-in probe HTTP $code in ${took}ms)"
      exit 0
    fi
    echo "API not ready yet: health ok, sign-in probe HTTP ${code:-0} in ${took:-?}ms (budget ${BUDGET_MS}ms)"
  else
    echo "API health not ok at $BASE/health (HTTP ${health:-0}${herr:+: $herr})"
  fi
  sleep "$DELAY"
  DELAY="$(python3 -c "print(min(float('$MAX_DELAY'), float('$DELAY') * 2))")"
done
echo "API not ready at $BASE within ${TIMEOUT}s" >&2
exit 1
