#!/usr/bin/env python3
"""Harness-only load fixes for the in-process screenshot API (code-only, idempotent).

1. DB_KEY_POOL_MAX: the space-key pool is hard-coded to 2 connections; default stays 2, the
   harness sets more so a burst of first-use key reads does not queue behind two sockets.
2. IOS_SCREENSHOT_LOG_LEVEL: the backend pins LOG_LEVEL=warn, so a slow sign-in leaves no
   duration in the log. Let the harness ask for info (request durations).
3. Warm the API (auth + RPC module graph) before the first Maestro flow, so the first real
   sign-in does not pay the lazy-import / cold-path cost on a busy 3-core runner.
4. waitUntilApiReady: poll /health and a sign-in-like POST with backoff until a probe
   returns within budget (or exec WAIT_API_READY). A 200 on /health alone is not enough
   (run 47120938436 still outran the app 8s timeout).
"""
import pathlib
import sys

src = pathlib.Path(sys.argv[1])

# 1) key pool size
client = src / "packages/db/src/client.ts"
t = client.read_text()
old = "    max: 2,\n    connectionTimeoutMillis: CHECKOUT_TIMEOUT_MS,\n    idleTimeoutMillis: 30_000,"
new = (
    "    max: Number.parseInt(process.env.DB_KEY_POOL_MAX ?? \"\", 10) || 2,\n"
    "    connectionTimeoutMillis: CHECKOUT_TIMEOUT_MS,\n    idleTimeoutMillis: 30_000,"
)
if "DB_KEY_POOL_MAX" in t:
    print("key pool already configurable")
elif old in t:
    client.write_text(t.replace(old, new, 1))
    print("key pool configurable via DB_KEY_POOL_MAX (default 2)")
else:
    raise SystemExit("db client key pool needle missing")

# 2) log level
backend = src / "packages/testkit/src/cli/ios-screenshot-backend.ts"
t = backend.read_text()
old = '    LOG_LEVEL: "warn",\n'
new = '    LOG_LEVEL: process.env.IOS_SCREENSHOT_LOG_LEVEL || "warn",\n'
if "IOS_SCREENSHOT_LOG_LEVEL" in t:
    print("log level already configurable")
elif old in t:
    backend.write_text(t.replace(old, new, 1))
    print("log level configurable")
else:
    raise SystemExit("backend LOG_LEVEL needle missing")

# 3) warm-up
cli = src / "packages/testkit/src/cli/ios-app-screenshots.ts"
t = cli.read_text()
needle = "  const { apiUrl, databaseUrl } = backend;\n"
call = needle + "  await warmBackend(apiUrl);\n"
fn = '''
/**
 * First requests pay for lazy imports and cold auth/RPC paths. On a shared runner that took
 * seconds (a 401 `me` answered in 6.7s), longer than the app's 8s request timeout once sign-in
 * is added. Pay it here, before a person-facing flow starts.
 */
async function warmBackend(apiUrl: string) {
  const started = Date.now();
  const post = (route: string, body?: unknown) =>
    fetch(`${apiUrl}${route}`, {
      method: "POST",
      headers: { "content-type": "application/json", origin: "rakazo://" },
      body: JSON.stringify(body ?? {}),
    })
      .then((response) => response.status)
      .catch(() => 0);
  for (let round = 0; round < 2; round += 1) {
    await post("/api/auth/sign-in/email", {
      email: "ios-screenshots-warmup@example.test",
      password: "warmup-password-0000",
    });
    for (const route of ["me", "spaces/list", "models/scenarios", "threads/get", "usage/summary"])
      await post(`/rpc/${route}`);
  }
  console.log(`API warm-up took ${Date.now() - started}ms`);
}
'''
if "warmBackend" in t:
    print("warm-up already present")
elif needle in t:
    t = t.replace(needle, call, 1)
    marker = "\nasync function captureSections("
    if marker not in t:
        raise SystemExit("captureSections marker missing")
    t = t.replace(marker, fn + marker, 1)
    cli.write_text(t)
    print("warm-up added")
else:
    raise SystemExit("cli backend destructure needle missing")

# 4) wait until the API is actually ready (health + a timely sign-in probe)
t = cli.read_text()
ready_call = "  await waitUntilApiReady(apiUrl);\n"
if "waitUntilApiReady" in t:
    print("waitUntilApiReady already present")
else:
    inserted = False
    for needle in (
        "  await warmBackend(apiUrl);\n",
        "  const { apiUrl, databaseUrl } = backend;\n",
    ):
        if needle in t:
            t = t.replace(needle, needle + ready_call, 1)
            inserted = True
            break
    if not inserted:
        raise SystemExit("cli has no insertion point for waitUntilApiReady")
    fn = """
/**
 * /health can be up while the process is still too slow for the app's 8s sign-in
 * timeout (run 47120938436). Wait until a sign-in-like POST returns in time, with
 * bounded backoff. If WAIT_API_READY points at wait-api-ready.sh, that script is
 * the source of truth and this is just the caller.
 */
async function waitUntilApiReady(apiUrl: string) {
  const script = process.env.WAIT_API_READY;
  if (script) {
    const { spawnSync } = await import("node:child_process");
    const result = spawnSync("bash", [script, apiUrl], { encoding: "utf8", stdio: "inherit" });
    if (result.status !== 0)
      throw new Error(`API was not ready at ${apiUrl} (wait-api-ready exited ${result.status})`);
    return;
  }
  const deadline = Date.now() + Number(process.env.WAIT_API_READY_TIMEOUT ?? 90) * 1000;
  const budget = Number(process.env.WAIT_API_READY_BUDGET_MS ?? 3000);
  let delay = Number(process.env.WAIT_API_READY_INITIAL ?? 1) * 1000;
  const maxDelay = Number(process.env.WAIT_API_READY_MAX_DELAY ?? 8) * 1000;
  while (Date.now() < deadline) {
    const healthy = await fetch(`${apiUrl}/health`).then((r) => r.ok, () => false);
    if (healthy) {
      const started = Date.now();
      const status = await fetch(`${apiUrl}/api/auth/sign-in/email`, {
        method: "POST",
        headers: { "content-type": "application/json", origin: "rakazo://" },
        body: JSON.stringify({
          email: "ios-screenshots-warmup@example.test",
          password: "warmup-password-0000",
        }),
      }).then((r) => r.status, () => 0);
      const took = Date.now() - started;
      if (status !== 0 && took <= budget) {
        console.log(`API ready at ${apiUrl} (sign-in probe HTTP ${status} in ${took}ms)`);
        return;
      }
      console.log(`API not ready yet: health ok, sign-in probe HTTP ${status} in ${took}ms (budget ${budget}ms)`);
    } else {
      console.log(`API health not ok at ${apiUrl}/health`);
    }
    await new Promise((resolve) => setTimeout(resolve, delay));
    delay = Math.min(maxDelay, delay * 2);
  }
  throw new Error(`API was not ready at ${apiUrl} within the timeout`);
}
"""
    marker = "\nasync function captureSections("
    if "async function waitUntilApiReady" not in t:
        if marker not in t:
            raise SystemExit("captureSections marker missing for waitUntilApiReady")
        t = t.replace(marker, fn + marker, 1)
    cli.write_text(t)
    print("waitUntilApiReady added")
