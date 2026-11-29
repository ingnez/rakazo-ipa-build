#!/usr/bin/env python3
"""Gate: a block of UI-thread code (gesture callbacks, frame callbacks) calls only worklets.

v34's real-device recording: the image viewer's swipe worklet called a plain JS function
(ImageViewerIndex.clamp) and the app died on the first swipe (Reanimated aborts on a synchronous
call to a non-worklet on the UI thread). This reads the block between two markers and fails on any
bare call that is not a known UI-thread API or a helper proved to carry the "worklet" directive.
JS functions may appear only as arguments (scheduleOnRN(go, i)), never be called.

usage: check-worklet-calls.py FILE START_MARKER END_MARKER --api a,b,c --worklet name=path ...
"""
import re, sys

KEYWORDS = {"if", "for", "while", "switch", "return", "typeof", "catch", "function"}
RECEIVERS = {"Gesture", "Math", "manager"}  # Gesture.Pan(), Math.max(), manager.activate()

def worklet_defined(name: str, path: str) -> bool:
    text = open(path, encoding="utf-8").read()
    pats = [
        rf"function\s+{re.escape(name)}\s*(<[^>]*>)?\s*\([^)]*\)[^{{]*\{{\s*\"worklet\";",
        rf"const\s+{re.escape(name)}\s*=\s*\([^)]*\)\s*(:[^=]*)?=>\s*\{{\s*\"worklet\";",
    ]
    return any(re.search(p, text, re.S) for p in pats)

def main() -> int:
    path, start, end = sys.argv[1:4]
    api, helpers = set(), {}
    args = sys.argv[4:]
    while args:
        flag, value = args[0], args[1]
        args = args[2:]
        if flag == "--api":
            api |= {a for a in value.split(",") if a}
        elif flag == "--worklet":
            name, where = value.split("=", 1)
            helpers[name] = where
    text = open(path, encoding="utf-8").read()
    a = text.find(start)
    if a < 0:
        print(f"WORKLET_GATE_FAIL {path}: start marker missing: {start!r}"); return 1
    b = text.find(end, a + len(start))
    if b < 0:
        print(f"WORKLET_GATE_FAIL {path}: end marker missing: {end!r}"); return 1
    block = re.sub(r"//[^\n]*", "", text[a:b])  # comments may name anything
    bad = []
    for m in re.finditer(r"(?<![\w$.])([A-Za-z_$][\w$]*)\s*\(", block):
        name = m.group(1)
        if name in KEYWORDS or name in api or name in helpers:
            continue
        bad.append(f"calls {name}()")
    for m in re.finditer(r"(?<![\w$.])([A-Za-z_$][\w$]*)\.[A-Za-z_$][\w$]*\s*\(", block):
        if m.group(1) not in RECEIVERS:
            bad.append(f"calls a method on {m.group(1)}")
    for name, where in helpers.items():
        if not worklet_defined(name, where):
            bad.append(f'{name} in {where} has no "worklet" directive')
    if bad:
        print(f"WORKLET_GATE_FAIL {path} [{start[:40]}...]: " + "; ".join(sorted(set(bad))))
        return 1
    print(f"WORKLET_GATE_OK {path} [{start[:40]}...]")
    return 0

sys.exit(main())
