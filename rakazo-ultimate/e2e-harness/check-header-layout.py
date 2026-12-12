#!/usr/bin/env python3
"""Frame check of the chat header from `maestro hierarchy` dumps (the screen a flow ended on).

The chat header is one small avatar centred at the top with the name pill over its bottom edge; the
first message rests below both, and there is no collapse chevron. Maestro cannot compare frames, so
the layout flows end at a rest state and the harness dumps the hierarchy (with bounds) after each:

  check-header-layout.py --dir <shots dir> [--tag light]   check the four scenarios' dumps
  check-header-layout.py --self-test                       run the checker against synthetic dumps

Per dump: the avatar and the pill exist once, sit centred, are the right size, the pill overlaps the
avatar's bottom edge and stays out of the back / menu buttons, no text on screen intersects either
except what the header's frosted band covers (the thread scrolls under the header, and the frost,
being the header's own background, hides it), the first message is fully visible below the pill, and
the old stage / chevron ids are gone. Across the dumps of one device the avatar and the pill keep
the same frame (keyboard open, long name and group move nothing). Exit 1 on any failure.
"""
from __future__ import annotations

import json
import pathlib
import re
import sys

AVATAR = 64
PILL_HEIGHT = 28
PILL_OVERLAP = 10
PILL_MAX = 220
BUTTON_LANE = 72
CAPSULE_BUTTON_LANE = 116
CUTOUT_SAFE_TOP = 44
FIRST_TEXT = "Hello layout check"
GROUP_FIRST_TEXT = "The fixture launch plan is ready"
AVATAR_ID = re.compile(r"^avatar-stage-(idle|listening|thinking|speaking|done|error|group|pending)$")
GONE_IDS = re.compile(r"^avatar-stage(-handle|-closed|-backing)?$")
GONE_TEXT = re.compile(r"^(Hide|Show) .*'s avatar$|^(收起|展开).*的头像$")
TOL = 2.0

# (file, kind, label, keyboard)  - the first message each shows is FIRST_TEXT, or the group's fixture reply
SCENARIOS = (
    ("hierarchy-layout-bot.json", "bot", "Writer", False),
    ("hierarchy-layout-keyboard.json", "bot", "Writer", True),
    ("hierarchy-layout-long-name.json", "bot", "LONG", False),
    ("hierarchy-layout-group.json", "group", "Launch team", False),
)
LONG_NAME_PREFIX = "Professor Maximilian"

Frame = tuple[float, float, float, float]  # x1, y1, x2, y2


def parse_bounds(raw: str) -> Frame | None:
    m = re.fullmatch(r"\[(-?\d+),(-?\d+)\]\[(-?\d+),(-?\d+)\]", raw or "")
    return tuple(float(g) for g in m.groups()) if m else None  # type: ignore[return-value]


def walk(node: dict, out: list[dict]) -> None:
    a = node.get("attributes", {})
    frame = parse_bounds(a.get("bounds", ""))
    out.append(
        {
            "id": a.get("resource-id", "") or "",
            "text": next((a[k] for k in ("accessibilityText", "text", "title", "value") if a.get(k)), ""),
            "frame": frame,
        }
    )
    for child in node.get("children", []):
        walk(child, out)


def intersects(a: Frame, b: Frame) -> bool:
    return min(a[2], b[2]) - max(a[0], b[0]) > 0.5 and min(a[3], b[3]) - max(a[1], b[1]) > 0.5


def inside(a: Frame, b: Frame) -> bool:
    return a[0] >= b[0] - 0.5 and a[1] >= b[1] - 0.5 and a[2] <= b[2] + 0.5 and a[3] <= b[3] + 0.5


def near(a: float, b: float, tol: float = TOL) -> bool:
    return abs(a - b) <= tol


def in_header_frost(f: Frame, frost: Frame | None, W: float, H: float) -> bool:
    """True when the frame lies wholly under the chat header's frosted backing layer.

    The frost is the header's own background (apps/mobile/components/chat-header-frost.tsx): full
    width, anchored at the top, as tall as the header, and translucent enough that what scrolls
    under it reads as a blur, not as text. So a frame the frost covers completely is hidden behind
    the header instead of stacked on the avatar or the pill. A frame that pokes out below the band
    is only partly covered and stays a failure, and a band that is not a header band (not full
    width, not at the top, or most of the screen) excuses nothing.
    """
    if frost is None:
        return False
    if frost[0] > 1 or frost[1] > 1 or frost[2] < W - 1:
        return False
    if frost[3] > H * 0.35:
        return False
    return inside(f, frost)


def screen_of(nodes: list[dict]) -> tuple[float, float]:
    """The app window: the first element anchored at the origin (scroll bars can lie past the edge)."""
    for n in nodes:
        f = n["frame"]
        if f and f[0] == 0 and f[1] == 0 and f[2] > 0 and f[3] > 0:
            return f[2], f[3]
    frames = [n["frame"] for n in nodes if n["frame"] and n["frame"][2] > 0]
    return max(f[2] for f in frames), max(f[3] for f in frames)


def check_dump(tree: dict, kind: str, label: str, keyboard: bool) -> tuple[list[str], dict]:
    """Failures for one dump, and the avatar / pill frames for the cross-dump comparison."""
    nodes: list[dict] = []
    walk(tree, nodes)
    bad: list[str] = []
    W, H = screen_of(nodes)

    def one(pred, what):
        found = [n for n in nodes if n["frame"] and pred(n)]
        if len(found) != 1:
            bad.append(f"expected exactly one {what}, found {len(found)}")
            return None
        return found[0]["frame"]

    avatar = one(lambda n: AVATAR_ID.match(n["id"]), "avatar (avatar-stage-<state>)")
    pill = one(lambda n: n["id"] == "chat-header-pill", "name pill (chat-header-pill)")
    for n in nodes:
        if GONE_IDS.match(n["id"]) or GONE_TEXT.match(n["text"]):
            bad.append(f"the old stage is still there: {n['id'] or n['text']!r}")
    if kind == "bot" and avatar and not any(n["id"].startswith("avatar-stage-") and n["id"] != "avatar-stage-group" for n in nodes):
        bad.append("a bot chat shows no bot avatar")
    if kind == "group" and avatar and not any(n["id"] == "avatar-stage-group" for n in nodes):
        bad.append("a group chat shows no group avatar")

    back_node = next((n for n in nodes if n["id"] in ("BackButton", "chat-header-drawer") and n["frame"]), None)
    back = back_node["frame"] if back_node else None
    drawer_header = bool(back_node and back_node["id"] == "chat-header-drawer")
    menu_frames = [
        n["frame"]
        for n in nodes
        if n["frame"]
        and n["frame"][0] > W / 2
        and (
            n["id"] in ("chat-header-actions", "chat-header-ledger")
            or n["text"] in ("Chat actions", "Group settings")
        )
    ]
    menu = menu_frames[0] if menu_frames else None
    uses_capsule = drawer_header or any(
        n["id"] in ("chat-header-actions", "chat-header-ledger") for n in nodes if n["frame"]
    )
    # Named separately: the two fail for different reasons (a group whose bar lost the gear is not
    # the same bug as a bot chat that lost Back), and one message for both hid which one it was.
    if not back:
        bad.append("the native back button is not in the dump")
    if not menu:
        bad.append("the native menu button is not in the dump")
    frost = next((n["frame"] for n in nodes if n["id"] == "chat-header-frost" and n["frame"]), None)
    composer = next((n["frame"] for n in nodes if n["id"] == "chat-composer" and n["frame"]), None)
    if not composer:
        bad.append("the composer is not in the dump")
    else:
        # The keyboard scenario exists to show the header does not move when the keyboard comes up,
        # so there the composer must ride above it. The other scenarios do not depend on the
        # keyboard: nothing in the thread lowers it on a tap (only a drag toward older messages
        # does, lib/thread/scroll/keyboard-scroll-back.ts) and Send keeps the field focused
        # (blurOnSubmit={false}), so requiring it down failed runs on a flaky hideKeyboard
        # (47239081309) for a state the header's frames do not depend on.
        up = composer[3] < H - 200
        if keyboard and not up:
            bad.append("the keyboard is down, the keyboard scenario needs it up")

    if avatar and pill:
        aw, ah = avatar[2] - avatar[0], avatar[3] - avatar[1]
        if not (near(aw, AVATAR) and near(ah, AVATAR)):
            bad.append(f"the avatar is {aw:g}x{ah:g}, not {AVATAR}x{AVATAR}")
        if not near((avatar[0] + avatar[2]) / 2, W / 2):
            bad.append(f"the avatar is not centred (centre {(avatar[0] + avatar[2]) / 2:g} of {W:g})")
        if not near((pill[0] + pill[2]) / 2, W / 2):
            bad.append(f"the pill is not centred (centre {(pill[0] + pill[2]) / 2:g} of {W:g})")
        if not near(pill[3] - pill[1], PILL_HEIGHT):
            bad.append(f"the pill is {pill[3] - pill[1]:g} high, not {PILL_HEIGHT}")
        if not near(avatar[3] - pill[1], PILL_OVERLAP):
            bad.append(
                f"the pill does not lie {PILL_OVERLAP} pt over the avatar's bottom edge "
                f"(overlap {avatar[3] - pill[1]:g})"
            )
        button_lane = CAPSULE_BUTTON_LANE if uses_capsule else BUTTON_LANE
        pill_max = max(min(PILL_MAX, W - 2 * button_lane), AVATAR)
        if pill[2] - pill[0] > pill_max + TOL:
            bad.append(f"the pill is {pill[2] - pill[0]:g} wide, over its {pill_max:g} maximum")
        if back:
            safe_top = back[1]
            want_top = (
                safe_top - 6
                if drawer_header
                else (safe_top - 10 if safe_top >= CUTOUT_SAFE_TOP else safe_top + 2)
            )
            if not near(avatar[1], want_top):
                bad.append(f"the avatar starts at {avatar[1]:g}, the layout says {want_top:g}")
        if avatar[1] < 0:
            bad.append("the avatar starts above the screen")
        for name, button in [("back", back)] + [("menu", b) for b in menu_frames]:
            if button:
                for what, frame in (("avatar", avatar), ("pill", pill)):
                    if intersects(frame, button):
                        bad.append(f"the {what} intersects the {name} button")
        if label == "LONG":
            # A long name fills the pill and ends in an ellipsis (the pill is one accessible button, so
            # its text is the button label, not the name).
            if pill[2] - pill[0] < pill_max - 8:
                bad.append(f"a long name does not fill the pill ({pill[2] - pill[0]:g} of {pill_max:g})")

        # Nothing intersects the avatar or the pill, except what belongs to them and the bar's own
        # full-width container: at rest no message is scrolled under the header.
        for n in nodes:
            f = n["frame"]
            if not f or not n["text"] or AVATAR_ID.match(n["id"]) or n["id"] == "chat-header-pill":
                continue
            if "scroll bar" in n["text"]:
                continue
            if f[0] <= 1 and f[2] >= W - 1:  # a full-width container (the app, the bar)
                continue
            if (f[2] - f[0]) * (f[3] - f[1]) > 0.5 * W * H:
                continue
            if inside(f, pill) and (n["text"] == label or n["text"].startswith(LONG_NAME_PREFIX)):
                continue  # the pill's own name
            if inside(f, pill) and n["text"] in ("进行中", "Group settings", "Profile"):
                continue
            # The native bar draws its own title in the button row (same y as Back), and it is
            # exactly what sat on the avatar in run 47239081309: "Writer" (176,73,225,94) over the
            # 64 pt face. The name belongs in the pill only, so a route name here is the bug, not
            # a message that happens to share the bar's row (title: "" keeps it away).
            if back and f[1] >= back[1] - 1 and f[3] <= back[3] + 1:
                # Centred is the title's place; the back button's label sits at the far left in the
                # same row and must not be mistaken for it.
                centred = abs((f[0] + f[2]) / 2 - W / 2) <= 8
                if centred and (n["text"] == label or n["text"].startswith(LONG_NAME_PREFIX)):
                    bad.append(
                        f"the native bar still draws its title {n['text'][:40]!r} "
                        f"{tuple(map(int, f))} in the button row, over the avatar"
                    )
                    continue
            # On a short screen with the keyboard up the thread scrolls under the header: on the SE
            # (375x667) the date separator sat at (20,85,355,103), wholly inside the 108 pt frost
            # band, and the still's pixels show no text there (run 47285842242). That is the header
            # hiding it, not a message lying on the avatar, so the frost's own band excuses it.
            # This sits after the native-title check above: a title in the button row is inside the
            # band too, and it must keep failing.
            if in_header_frost(f, frost, W, H):
                continue
            for what, frame in (("avatar", avatar), ("pill", pill)):
                if intersects(f, frame):
                    bad.append(f"{n['text'][:40]!r} {tuple(map(int, f))} intersects the {what}")

        # The first message: fully visible, below the pill.
        want = GROUP_FIRST_TEXT if kind == "group" else FIRST_TEXT
        first = [n for n in nodes if n["frame"] and n["text"] and want in n["text"]]
        if not first:
            bad.append(f"the first message {want!r} is not on screen")
        else:
            f = min((n["frame"] for n in first), key=lambda fr: fr[1])
            if f[1] < pill[3]:
                bad.append(f"the first message starts at {f[1]:g}, above the pill's bottom {pill[3]:g}")
            if f[0] < 0 or f[2] > W:
                bad.append("the first message is cut off at the side")
            if composer and f[3] > composer[1] + 0.5:
                bad.append("the first message is under the composer")
    return bad, {"avatar": avatar, "pill": pill}


def check_dir(folder: pathlib.Path, tag: str) -> int:
    failed = 0
    seen: dict[str, dict] = {}
    print(f"== header layout ({tag}) in {folder} ==")
    for file, kind, label, keyboard in SCENARIOS:
        path = folder / file
        if not path.is_file():
            print(f"FAIL {file}: no hierarchy dump (the flow did not reach its rest state)")
            failed += 1
            continue
        try:
            tree = json.loads(path.read_text())
        except Exception as error:  # noqa: BLE001
            print(f"FAIL {file}: not JSON ({error})")
            failed += 1
            continue
        bad, frames = check_dump(tree, kind, label, keyboard)
        seen[file] = frames
        nodes: list[dict] = []
        walk(tree, nodes)
        print(f"     {file}: screen {'%gx%g' % screen_of(nodes)}")
        for line in bad:
            print(f"FAIL {file}: {line}")
        print(f"{'ok  ' if not bad else 'FAIL'} {file}: {kind} chat, {'keyboard open, ' if keyboard else ''}{label}")
        failed += len(bad)
    # Keyboard open, a long name and a group move nothing: same frames as the plain bot chat.
    ref = seen.get("hierarchy-layout-bot.json")
    for file, frames in seen.items():
        if not ref or file == "hierarchy-layout-bot.json":
            continue
        for part in ("avatar", "pill"):
            a, b = ref.get(part), frames.get(part)
            if a and b and (not near(a[1], b[1]) or not near(a[3], b[3])):
                print(f"FAIL {file}: the {part} moved ({a[1]:g}-{a[3]:g} -> {b[1]:g}-{b[3]:g})")
                failed += 1
    print("HEADER_LAYOUT=PASS" if not failed else f"HEADER_LAYOUT=FAIL ({failed})")
    return 1 if failed else 0


# ---- self-test ---------------------------------------------------------------------------------

def _node(text="", rid="", frame=(0, 0, 0, 0), children=None) -> dict:
    return {
        "attributes": {"accessibilityText": text, "resource-id": rid, "bounds": "[%d,%d][%d,%d]" % frame},
        "children": children or [],
    }


def synthetic(
    W=402,
    H=874,
    safe_top=62,
    kind="bot",
    label="Writer",
    first_top=None,
    chevron=False,
    avatar_state="idle",
    pill_w=None,
    keyboard=False,
    pill_over_button=False,
    frost=False,
    frost_bottom=None,
    under_frost: list | None = None,
    capsule=False,
) -> dict:
    a_top = safe_top - 10 if safe_top >= CUTOUT_SAFE_TOP else safe_top + 2
    a_bot = a_top + AVATAR
    p_top = a_bot - PILL_OVERLAP
    p_bot = p_top + PILL_HEIGHT
    button_lane = CAPSULE_BUTTON_LANE if capsule else BUTTON_LANE
    pill_max = max(min(PILL_MAX, W - 2 * button_lane), AVATAR)
    pw = pill_w if pill_w is not None else (pill_max if label == "LONG" else 90)
    shown = LONG_NAME_PREFIX + " Alexander von Hohenzollern" if label == "LONG" else label
    cx = W / 2
    if pill_over_button:
        pw = W  # a pill as wide as the screen runs into both buttons
    if capsule:
        buttons_top = a_top + 6
        controls = [
            _node("频道与任务抽屉", "chat-header-drawer", (16, buttons_top, 64, buttons_top + 48)),
            _node("插件", "chat-header-ledger", (W - 112, buttons_top, W - 64, buttons_top + 48)),
            _node("设置", "chat-header-actions", (W - 64, buttons_top, W - 16, buttons_top + 48)),
        ]
    else:
        controls = [
            _node("", "BackButton", (16, safe_top, 60, safe_top + 44)),
            _node("Chat actions", "", (W - 56, safe_top + 4, W - 20, safe_top + 40)),
        ]
    kids = controls + [
        _node("", "avatar-stage-group" if kind == "group" else f"avatar-stage-{avatar_state}", (int(cx - 32), a_top, int(cx + 32), a_bot)),
        _node("进行中", "chat-header-pill", (int(cx - pw / 2), p_top, int(cx + pw / 2), p_bot), [_node(shown, "", (int(cx - pw / 2) + 12, p_top + 5, int(cx + pw / 2) - 12, p_bot - 5))]),
        _node("Message", "chat-composer", (68, H - 90 - (330 if keyboard else 0), 292, H - 68 - (330 if keyboard else 0))),
        _node("7:36 PM", "", (62, 21, 101, 43)),
    ]
    top = first_top if first_top is not None else p_bot + 10
    kids.append(_node(GROUP_FIRST_TEXT + "." if kind == "group" else FIRST_TEXT, "", (20, top, 200, top + 40)))
    kids.append(_node("done.", "", (20, top + 52, 92, top + 95)))
    if frost or frost_bottom is not None:
        # The header's own background: full width from the top, a few points past the header.
        kids.append(_node("", "chat-header-frost", (0, 0, W, frost_bottom if frost_bottom is not None else p_bot + 4)))
    for frame, text in under_frost or []:
        kids.append(_node(text, "", frame))
    if chevron:
        kids.append(_node("", "avatar-stage-handle", (180, p_bot, 222, p_bot + 22)))
    return _node("Bot", "", (0, 0, W, H), [_node("", "", (0, 0, W, H), kids), _node(shown, "", (0, safe_top, W, safe_top + 54))])


def self_test() -> int:
    ok = True

    def expect(name: str, tree: dict, kind="bot", label="Writer", keyboard=False, want_fail: str | None = None):
        nonlocal ok
        bad, _ = check_dump(tree, kind, label, keyboard)
        passed = (not bad) if want_fail is None else any(want_fail in b for b in bad)
        print(("ok   " if passed else "FAIL ") + name + ("" if passed else f" -> {bad}"))
        ok &= passed

    for dev, (W, H, st) in {"iPhone 17 Pro": (402, 874, 62), "Pro Max": (440, 956, 62), "SE": (375, 667, 20), "mini": (375, 812, 50)}.items():
        expect(f"{dev}: a correct header passes", synthetic(W, H, st))
        expect(f"{dev}: keyboard open passes", synthetic(W, H, st, keyboard=True), keyboard=True)
        expect(f"{dev}: a long name fills the pill", synthetic(W, H, st, label="LONG"), label="LONG")
        expect(f"{dev}: a group passes", synthetic(W, H, st, kind="group", label="Launch team"), kind="group", label="Launch team")
        expect(f"{dev}: a message under the pill fails", synthetic(W, H, st, first_top=62 + 40), want_fail="above the pill")
        expect(f"{dev}: a chevron fails", synthetic(W, H, st, chevron=True), want_fail="old stage")
        expect(f"{dev} (capsule): header passes", synthetic(W, H, st, capsule=True))
        expect(f"{dev} (capsule): keyboard passes", synthetic(W, H, st, keyboard=True, capsule=True), keyboard=True)
        expect(f"{dev} (capsule): long name fills lane", synthetic(W, H, st, label="LONG", capsule=True), label="LONG")
        expect(f"{dev} (capsule): group passes", synthetic(W, H, st, kind="group", label="Launch team", capsule=True), kind="group", label="Launch team")
    expect("a pill as wide as the screen fails", synthetic(pill_over_button=True), want_fail="over its")
    expect("a message across the avatar fails", synthetic(first_top=80), want_fail="intersects the avatar")
    expect("a long name that does not fill the pill fails", synthetic(label="LONG", pill_w=100), label="LONG", want_fail="does not fill")
    # 217 of 220 (run 7): a few points of padding, the name is already truncated.
    expect("a 217 pt long-name pill still fills it", synthetic(label="LONG", pill_w=217), label="LONG")
    # Group bubbles put the sender in front of the fixture text.
    g = synthetic(kind="group", label="Launch team")
    # rewrite the first-message node text
    def _retarget(node):
        a = node["attributes"]
        if a.get("accessibilityText","").startswith("The fixture launch plan is ready"):
            a["accessibilityText"] = "Writer, The fixture launch plan is ready."
        for ch in node.get("children") or []:
            _retarget(ch)
    _retarget(g)
    expect("a group bubble with a sender prefix passes", g, kind="group", label="Launch team")
    # The frost is the header's own background: the thread scrolling under it is hidden, not stacked
    # on the avatar (run 47285842242: the SE's date separator at (20,85,355,103) inside a 108 pt
    # band). Draw it as the dump shows it on the SE, keyboard up.
    expect(
        "an SE date row hidden by the frost passes",
        synthetic(375, 667, 20, keyboard=True, frost_bottom=108, under_frost=[((20, 85, 355, 103), "Today 10:36 AM")]),
        keyboard=True,
    )
    # Only what the band covers is excused: a row poking out below it is still visible.
    expect(
        "a date row that pokes out below the frost fails",
        synthetic(375, 667, 20, keyboard=True, frost_bottom=100, under_frost=[((20, 85, 355, 103), "Today 10:36 AM")]),
        keyboard=True,
        want_fail="intersects the avatar",
    )
    # ... and the band must be a header band, not the whole screen.
    expect(
        "a frost band over the whole screen excuses nothing",
        synthetic(375, 667, 20, keyboard=True, frost_bottom=660, under_frost=[((20, 85, 355, 103), "Today 10:36 AM")]),
        keyboard=True,
        want_fail="intersects the avatar",
    )
    # The band must not swallow the run-47239081309 bug: the title sits in the button row, inside
    # the frost too, and is checked before the band excuses anything.
    titled_frost = synthetic(402, 874, 62, frost_bottom=138)
    titled_frost["children"][0]["children"].append(
        {"attributes": {"accessibilityText": "Writer", "resource-id": "", "bounds": "[176,73][225,94]"}, "children": []}
    )
    expect("a native title inside the frost band still fails", titled_frost, want_fail="the native bar still draws its title")
    # A real overlap that the band does not cover, with the frost in place, still fails.
    expect(
        "a message across the avatar below the frost still fails",
        synthetic(375, 667, 20, keyboard=True, frost_bottom=108, first_top=80),
        keyboard=True,
        want_fail="intersects the avatar",
    )
    # A dump with no frost node at all excused nothing before this change and still does not.
    expect(
        "a date row with no frost band fails",
        synthetic(375, 667, 20, keyboard=True, frost=False, under_frost=[((20, 85, 355, 103), "Today 10:36 AM")]),
        keyboard=True,
        want_fail="intersects the avatar",
    )
    # A native title left in the button row is the run-47239081309 bug and must fail.
    titled = synthetic()
    titled["children"][0]["children"].append(
        {"attributes": {"accessibilityText": "Writer", "resource-id": "", "bounds": "[176,73][225,94]"}, "children": []}
    )
    expect("a native title in the button row fails", titled, want_fail="the native bar still draws its title")
    # The back button's label sits in the same row at the far left; it is not the title.
    backlabel = synthetic()
    backlabel["children"][0]["children"].append(
        {"attributes": {"accessibilityText": "Writer", "resource-id": "", "bounds": "[24,73][72,94]"}, "children": []}
    )
    expect("a back button labelled with the name passes", backlabel)
    # The keyboard: only the keyboard scenario requires it up; a bot dump with it up still passes.
    expect("a bot dump with the keyboard up passes", synthetic(keyboard=True))
    expect("the keyboard scenario with the keyboard down fails", synthetic(), keyboard=True, want_fail="the keyboard is down")
    # Missing menu button & drawer button & capsule overlap checks.
    no_menu = synthetic()
    no_menu["children"][0]["children"] = [
        n for n in no_menu["children"][0]["children"] if n["attributes"].get("accessibilityText") != "Chat actions"
    ]
    expect("a missing menu button names the menu", no_menu, want_fail="the native menu button is not in the dump")

    no_drawer = synthetic(capsule=True)
    no_drawer["children"][0]["children"] = [
        n for n in no_drawer["children"][0]["children"] if n["attributes"].get("resource-id") != "chat-header-drawer"
    ]
    expect("capsule: missing drawer button names back/drawer", no_drawer, want_fail="the native back button is not in the dump")

    no_capsule = synthetic(capsule=True)
    no_capsule["children"][0]["children"] = [
        n for n in no_capsule["children"][0]["children"] if n["attributes"].get("resource-id") not in ("chat-header-actions", "chat-header-ledger")
    ]
    expect("capsule: missing right capsule names menu", no_capsule, want_fail="the native menu button is not in the dump")

    ledger_only = synthetic(capsule=True)
    ledger_only["children"][0]["children"] = [
        n for n in ledger_only["children"][0]["children"] if n["attributes"].get("resource-id") != "chat-header-actions"
    ]
    expect("capsule: ledger segment alone passes as right capsule", ledger_only)

    expect("capsule: oversized pill into 116pt lane fails", synthetic(capsule=True, pill_w=200), want_fail="over its")
    shifted_drawer = synthetic(capsule=True)
    shifted_drawer["children"][0]["children"][0] = _node("频道与任务抽屉", "chat-header-drawer", (16, 70, 64, 118))
    expect("capsule: misaligned drawer top fails", shifted_drawer, want_fail="the avatar starts at")
    titled_capsule = synthetic(capsule=True)
    titled_capsule["children"][0]["children"].append(
        {"attributes": {"accessibilityText": "Writer", "resource-id": "", "bounds": "[176,73][225,94]"}, "children": []}
    )
    expect("capsule: a native title in the button row fails", titled_capsule, want_fail="the native bar still draws its title")
    # A message with the same words below the header still fails if it intersects the avatar.
    msg = synthetic(first_top=80)
    expect("a message across the avatar still fails", msg, want_fail="intersects the avatar")
    # The old design (run 6): the expanded stage, the chevron handle's ids, a 96 pt avatar.
    old = synthetic()
    old["children"][0]["children"][2] = _node("", "avatar-stage-idle", (153, 110, 249, 206))
    expect("a 96 pt avatar fails", old, want_fail="not 64x64")
    # The directory mode: four dumps pass; a header that moves with the keyboard fails.
    import contextlib
    import io
    import tempfile

    def run_dir(trees: dict) -> int:
        with tempfile.TemporaryDirectory() as tmp:
            for name, tree in trees.items():
                (pathlib.Path(tmp) / name).write_text(json.dumps(tree))
            with contextlib.redirect_stdout(io.StringIO()):
                return check_dir(pathlib.Path(tmp), "self-test")

    good = {
        "hierarchy-layout-bot.json": synthetic(),
        "hierarchy-layout-keyboard.json": synthetic(keyboard=True),
        "hierarchy-layout-long-name.json": synthetic(label="LONG"),
        "hierarchy-layout-group.json": synthetic(kind="group", label="Launch team"),
    }
    for name, passed in (("four good dumps pass", run_dir(good) == 0),):
        print(("ok   " if passed else "FAIL ") + name)
        ok &= passed
    moved = dict(good)
    moved["hierarchy-layout-keyboard.json"] = synthetic(keyboard=True, safe_top=80)
    passed = run_dir(moved) != 0
    print(("ok   " if passed else "FAIL ") + "a header that moved with the keyboard fails")
    ok &= passed
    good_capsule = {
        "hierarchy-layout-bot.json": synthetic(capsule=True),
        "hierarchy-layout-keyboard.json": synthetic(keyboard=True, capsule=True),
        "hierarchy-layout-long-name.json": synthetic(label="LONG", capsule=True),
        "hierarchy-layout-group.json": synthetic(kind="group", label="Launch team", capsule=True),
    }
    for name, passed in (("capsule: four good dumps pass", run_dir(good_capsule) == 0),):
        print(("ok   " if passed else "FAIL ") + name)
        ok &= passed
    moved_capsule = dict(good_capsule)
    moved_capsule["hierarchy-layout-keyboard.json"] = synthetic(keyboard=True, safe_top=80, capsule=True)
    passed = run_dir(moved_capsule) != 0
    print(("ok   " if passed else "FAIL ") + "capsule: a header that moved with the keyboard fails")
    ok &= passed
    passed = run_dir({k: v for k, v in good.items() if k != "hierarchy-layout-group.json"}) != 0
    print(("ok   " if passed else "FAIL ") + "a missing dump fails")
    ok &= passed
    print("SELF_TEST_OK" if ok else "SELF_TEST_FAIL")
    return 0 if ok else 1


def main() -> int:
    args = sys.argv[1:]
    if "--self-test" in args:
        return self_test()
    if "--dir" in args:
        folder = pathlib.Path(args[args.index("--dir") + 1])
        tag = args[args.index("--tag") + 1] if "--tag" in args else ""
        return check_dir(folder, tag)
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main())
