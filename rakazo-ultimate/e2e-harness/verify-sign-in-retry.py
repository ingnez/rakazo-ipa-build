#!/usr/bin/env python3
"""The Maestro sign-in subflow may only pass on a positive signed-in screen.

Run 47120938436: a 'Request timed out' on sign-in was treated as progress, then
`notVisible: Request timed out` completed the retry while the form still showed
the timeout. Light never reached the thread. A timeout is only a reason to back
off and submit again. Success is Account, the signup survey, or the inbox.
"""
from __future__ import annotations

import pathlib
import re
import sys
import tempfile

SIGNED_IN_TEXT = r"(?:Account|Settings|Personal|Screenshot User|How did you hear about us|Message \.\*|发消息)"
SIGNED_IN = rf'visible:\s*(?:"[^"]*{SIGNED_IN_TEXT}[^"]*"|\n\s+id:\s*"(?:chat-header-pill|chat-composer)")'
TIMEOUT_VISIBLE = r'visible: ".*Request timed out.*"'
TIMEOUT_IN_OR = re.compile(r"Request timed out")
NOT_VISIBLE_TIMEOUT = re.compile(r'notVisible:\s*(?:"[^"]*Request timed out|\n\s+text:\s*"[^"]*Request timed out)')
POSITIVE = re.compile(SIGNED_IN)


def retry_block(text: str) -> str:
    """The body of the first top-level `- retry:` list, by indent."""
    lines = text.splitlines()
    start = None
    for i, line in enumerate(lines):
        if re.match(r"- retry:\s*$", line):
            start = i
            break
    if start is None:
        raise SystemExit("sign-in flow has no retry block")
    # commands: is nested; collect lines more indented than `- retry:`
    body = []
    base = len(lines[start]) - len(lines[start].lstrip(" "))
    for line in lines[start + 1 :]:
        if line.strip() == "":
            body.append(line)
            continue
        indent = len(line) - len(line.lstrip(" "))
        if indent <= base and not line.startswith(" "):
            break
        if indent <= base and line.lstrip().startswith("- "):
            break
        body.append(line)
    if not body:
        raise SystemExit("retry block is empty")
    return "\n".join(body)


def last_extended_wait(block: str) -> str:
    lines = block.splitlines()
    waits: list[str] = []
    i = 0
    while i < len(lines):
        raw = lines[i]
        if re.search(r"- extendedWaitUntil:\s*$", raw):
            indent = len(raw) - len(raw.lstrip(" "))
            chunk = [raw]
            i += 1
            while i < len(lines):
                nxt = lines[i]
                if nxt.strip() == "":
                    i += 1
                    continue
                nindent = len(nxt) - len(nxt.lstrip(" "))
                if nindent <= indent:
                    break
                chunk.append(nxt)
                i += 1
            waits.append("\n".join(chunk))
            continue
        i += 1
    if not waits:
        raise SystemExit("retry/flow has no extendedWaitUntil")
    return waits[-1]


def after_retry(text: str) -> str:
    lines = text.splitlines()
    base_i = None
    base = None
    for i, line in enumerate(lines):
        if re.match(r"- retry:\s*$", line):
            base_i = i
            base = len(line) - len(line.lstrip(" "))
            break
    if base_i is None:
        raise SystemExit("sign-in flow has no retry block")
    end = len(lines)
    for j, line in enumerate(lines[base_i + 1 :], start=base_i + 1):
        if line.strip() == "":
            continue
        indent = len(line) - len(line.lstrip(" "))
        if indent <= base and line.lstrip().startswith("- "):
            end = j
            break
    return "\n".join(lines[end:])


def check(text: str, label: str) -> None:
    if "---" not in text or "tapOn: \"Sign in\"" not in text:
        raise SystemExit(f"{label}: does not look like the sign-in subflow")
    if NOT_VISIBLE_TIMEOUT.search(text):
        raise SystemExit(
            f"{label}: retry must not pass on 'Request timed out' not being visible "
            "(run 47120938436: that completed while the form still showed the timeout)"
        )
    block = retry_block(text)
    last = last_extended_wait(block)
    if TIMEOUT_IN_OR.search(last):
        raise SystemExit(
            f"{label}: the retry's passing wait includes 'Request timed out' as success:\n{last}"
        )
    if not POSITIVE.search(last):
        raise SystemExit(
            f"{label}: the retry block must end on a positive signed-in wait "
            f"(Account / Settings / How did you hear / Personal / Screenshot User / thread); got:\n{last}"
        )
    if not re.search(r"when:\n\s+visible: \".*Request timed out", block):
        raise SystemExit(f"{label}: a visible timeout must trigger a retry path")
    if "waitForAnimationToEnd:" not in block:
        raise SystemExit(f"{label}: the timeout retry path has no backoff wait")
    if not re.search(r'tapOn: "Sign in"', block):
        raise SystemExit(f"{label}: the timeout retry path must submit Sign in again")
    tail = after_retry(text)
    final = last_extended_wait(tail)
    if TIMEOUT_IN_OR.search(final):
        raise SystemExit(f"{label}: the flow's final wait includes 'Request timed out' as success:\n{final}")
    if not POSITIVE.search(final):
        raise SystemExit(f"{label}: the flow's final wait is not a positive signed-in assert:\n{final}")
    print(f"sign-in retry check passed: {label}")


def self_test() -> None:
    good = pathlib.Path(__file__).resolve().parent / "overlays/ios-screenshots/subflows/sign-in.yaml"
    check(good.read_text(), str(good))

    def fails(text: str, reason: str) -> None:
        try:
            check(text, "fixture")
        except SystemExit as e:
            if reason.lower() not in str(e).lower():
                raise SystemExit(f"self-test: expected {reason!r} in {e}") from e
            return
        raise SystemExit(f"self-test: fixture should have failed ({reason})")

    base = good.read_text()
    bad_not_visible = base.replace(
        '          timeout: 5000\n',
        '          timeout: 5000\n      - extendedWaitUntil:\n          notVisible: ".*Request timed out.*"\n          timeout: 1000\n',
        1,
    )
    # If we append notVisible as the last wait inside retry, last_extended_wait changes.
    # Rebuild a clearer bad fixture: last wait is notVisible timeout.
    head, sep, _ = base.partition("      # The only way this retry block passes")
    if not sep:
        raise SystemExit("self-test: could not split overlay for fixtures")
    signed_in_wait = 'visible: "(Account|Settings|Personal|Screenshot User|.*How did you hear about us.*|Message .*|.*发消息.*)"'
    bad_last = head + (
        "      - extendedWaitUntil:\n"
        '          notVisible: ".*Request timed out.*"\n'
        "          timeout: 5000\n"
        "- tapOn:\n    text: \"Not Now\"\n    optional: true\n"
        "- extendedWaitUntil:\n"
        f"    {signed_in_wait}\n"
        "    timeout: 90000\n"
    )
    fails(bad_last, "not being visible")

    bad_timeout_success = head + (
        "      - extendedWaitUntil:\n"
        '          visible: "(Account|Settings|Personal|Screenshot User|.*How did you hear about us.*|.*Request timed out.*|Message .*|.*发消息.*)"\n'
        "          timeout: 5000\n"
        "- extendedWaitUntil:\n"
        f"    {signed_in_wait}\n"
        "    timeout: 90000\n"
    )
    fails(bad_timeout_success, "includes 'Request timed out'")

    bad_unrelated_last = head + (
        "      - extendedWaitUntil:\n"
        '          visible: "Sign in"\n'
        "          timeout: 5000\n"
        "- extendedWaitUntil:\n"
        f"    {signed_in_wait}\n"
        "    timeout: 90000\n"
    )
    fails(bad_unrelated_last, "positive signed-in wait")

    idx = base.rfind('visible: "')
    if idx < 0:
        raise SystemExit("self-test: missing final visible wait")
    line_end = base.find("\n", idx)
    bad_final = (
        base[:idx]
        + 'visible: "(Account|Settings|Personal|Screenshot User|.*How did you hear about us.*|.*Request timed out.*|Message .*|.*发消息.*)"'
        + (base[line_end:] if line_end >= 0 else "")
    )
    fails(bad_final, "final wait")

    good_pill = head + (
        "      - extendedWaitUntil:\n"
        "          visible:\n"
        '            id: "chat-header-pill"\n'
        "          timeout: 5000\n"
        "- extendedWaitUntil:\n"
        "    visible:\n"
        '      id: "chat-composer"\n'
        "    timeout: 90000\n"
    )
    check(good_pill, "fixture-thread-ids")
    print("sign-in retry self-test passed")


def main() -> None:
    args = [a for a in sys.argv[1:] if a != "--self-test"]
    if "--self-test" in sys.argv[1:]:
        self_test()
        return
    if not args:
        default = pathlib.Path(__file__).resolve().parent / "overlays/ios-screenshots/subflows/sign-in.yaml"
        args = [str(default)]
    for a in args:
        check(pathlib.Path(a).read_text(), a)


if __name__ == "__main__":
    main()
