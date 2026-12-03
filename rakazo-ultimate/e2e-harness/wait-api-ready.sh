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

# Python urllib, not curl. On run 47155213604 Node warm-up had already seen
# /health 200 and a sign-in 401, then curl reported HTTP 000000 for 90s
# (curl -w already prints 000 on failure, and `|| echo 000` doubled it) and
# Maestro never launched. A CI HTTP_PROXY or Darwin curl flag can swallow
# 127.0.0.1; an empty ProxyHandler talks to the loopback directly.
probe() {
  python3 - "$1" "$2" "$3" <<'PY'
import sys, time, urllib.error, urllib.request

url, method, timeout = sys.argv[1], sys.argv[2], float(sys.argv[3])
headers = {"Connection": "close"}
data = None
if method == "POST":
    data = b'{"email":"ios-screenshots-warmup@example.test","password":"warmup-password-0000"}'
    headers["Content-Type"] = "application/json"
    headers["Origin"] = "rakazo://"
req = urllib.request.Request(url, data=data, headers=headers, method=method)
opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
start = time.time()
code = 0
err = "ok"
try:
    try:
        with opener.open(req, timeout=timeout) as resp:
            code = int(resp.getcode() or 0)
            resp.read()
    except urllib.error.HTTPError as exc:
        # 401/503 still count as a completed request.
        code = int(exc.code)
        try:
            exc.read()
        except Exception:
            pass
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
