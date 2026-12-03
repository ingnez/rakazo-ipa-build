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

probe() {
  local start end code took
  start="$(python3 -c 'import time; print(int(time.time()*1000))')"
  code="$(curl -sS -o /dev/null -w '%{http_code}' --max-time 5 \
    -H 'content-type: application/json' -H 'origin: rakazo://' \
    -d '{"email":"ios-screenshots-warmup@example.test","password":"warmup-password-0000"}' \
    "$BASE/api/auth/sign-in/email" 2>/dev/null || echo 000)"
  end="$(python3 -c 'import time; print(int(time.time()*1000))')"
  took=$((end - start))
  printf '%s %s\n' "$code" "$took"
}

while [ "$SECONDS" -lt "$DEADLINE" ]; do
  if curl -fsS --max-time 2 "$BASE/health" >/dev/null 2>&1; then
    read -r code took < <(probe)
    if [ "$code" != "000" ] && [ "$took" -le "$BUDGET_MS" ]; then
      echo "API ready at $BASE (sign-in probe HTTP $code in ${took}ms)"
      exit 0
    fi
    echo "API not ready yet: health ok, sign-in probe HTTP ${code:-000} in ${took:-?}ms (budget ${BUDGET_MS}ms)"
  else
    echo "API health not ok at $BASE/health"
  fi
  sleep "$DELAY"
  DELAY="$(python3 -c "print(min(float('$MAX_DELAY'), float('$DELAY') * 2))")"
done
echo "API not ready at $BASE within ${TIMEOUT}s" >&2
exit 1
