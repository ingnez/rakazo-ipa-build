#!/usr/bin/env python3
"""Copy final Maestro flow overlays onto the prepared src tree.

Do not stack needle-based YAML rewrites across patch scripts: the overlays are
the source of truth for settings / thread / sign-in. This script is idempotent
and asserts the final markers after copy.
"""
from __future__ import annotations

import pathlib
import sys

SRC = pathlib.Path(sys.argv[1])  # .../rakazo-ultimate/src
OVER = pathlib.Path(__file__).resolve().parent / "overlays" / "ios-screenshots"
DEST = SRC / "apps" / "mobile" / "e2e" / "ios-screenshots"

OVERLAYS = (
    "flows/settings.yaml",
    "flows/thread.yaml",
    "flows/compose.yaml",
    "flows/persist.yaml",
    "flows/avatar.yaml",
    "flows/layout-bot.yaml",
    "flows/layout-keyboard.yaml",
    "flows/layout-long-name.yaml",
    "flows/layout-group.yaml",
    "subflows/persist-sign-out.yaml",
    "subflows/sign-in.yaml",
    "subflows/open-thread.yaml",
    "subflows/bot-connectors.yaml",
)

MARKERS = {
    "flows/settings.yaml": (
        'id: "settings-account-hub"',
        'id: "settings-row-profile"',
        'id: "settings-row-vault"',
        'id: "settings-row-integrations"',
        "General|通用",
        ".*(Connected|已连接).*",
        'visible: ".*Screenshot User.*"',
        'id: "settings-row-profile"\n      - waitForAnimationToEnd',
        'id: "settings-models-screen"',
        'id: "settings-models-main"',
        'id: "settings-models-scenarios"',
        'id: "settings-models-error"',
        'id: "bot-settings-permissions"',
        'id: "bot-settings-delete"',
        'id: "bot-profile-edit"',
        *(f"CATEGORY: {category}" for category in ("files", "mail", "calendar", "team", "payments", "credentials")),
        ".*(will be|are) deleted too.*",
    ),
    "flows/thread.yaml": (
        "runFlow: ../subflows/open-thread.yaml",
        'id: "channel-quick-drawer"',
        'id: "chat-header-ledger"',
        'id: "composer-attach"',
        'tapOn: ".*Turn on .*Swarm mode.*"',
        'visible: ".*Keep on.*"',
        'tapOn: ".*Turn off .*Swarm mode.*"',
        'assertNotVisible: ".*Keep on.*"',
        'longPressOn:\n    id: "chat-header-actions"',
        "direction: UP\n    timeout: 90000\n    visibilityPercentage: 75\n    speed: 35",
        'element: ".*The fixture workspace is ready.*"\n    direction: UP',
        'visible: ".*The fixture workspace is ready.*"',
        "takeScreenshot: 01-thread",
        "takeScreenshot: 04b-image-stack",
        "takeScreenshot: 04c-image-viewer-paged",
    ),
    "flows/compose.yaml": (
        "Give your Bot a name",
        "为 Bot 取个名字",
        "takeScreenshot: 11-new-bot-zh",
        'id: "bot-look-shape-leaf"',
        'id: "bot-look-tint-sky"',
        "takeScreenshot: 12-new-bot-picked-zh",
        ".*(Colour|Emblem).*",
    ),
    "flows/persist.yaml": (
        "- stopApp\n- launchApp:\n    stopApp: false",
        "takeScreenshot: P2-after-kill-1",
        "takeScreenshot: P3-after-kill-2",
        'Message .*|.*发消息.*',
        'assertNotVisible: "(开始使用|Get started|Sign up for (Rakazo|Pig Bot)|Sign in to (Rakazo|Pig Bot))"',
        "onFlowComplete:\n  - runFlow: ../subflows/persist-sign-out.yaml",
        "- runFlow: ../subflows/persist-sign-out.yaml\n- takeScreenshot: P4-signed-out",
    ),
    "flows/avatar.yaml": (
        "runFlow: ../subflows/open-thread.yaml",
        'id: "avatar-stage-idle"',
        'id: "avatar-stage-listening"',
        'id: "avatar-stage-thinking"',
        'id: "avatar-stage-speaking"',
        'id: "avatar-stage-done"',
        'id: "avatar-stage-error"',
        'id: "avatar-stage-closed"',
        "talk slowly for",
        "takeScreenshot: A6-speaking",
        'id: "avatar-stage-handle"',
        'id: "chat-header-pill"',
        "takeScreenshot: A9-header-at-rest",
    ),
    "flows/layout-bot.yaml": (
        "file: ../subflows/sign-in.yaml",
        "name=Writer",
        'visible: "Message Writer"',
        'inputText: "Hello layout check"',
        "takeScreenshot: L1-bot",
    ),
    "flows/layout-keyboard.yaml": (
        'tapOn: "Message Writer"',
        "takeScreenshot: L2-keyboard",
    ),
    "flows/layout-long-name.yaml": (
        "RAKAZO_SCREENSHOT_LONGNAME_BOT_ID",
        "Message Professor.*",
        'inputText: "Hello layout check"',
        "takeScreenshot: L3-long-name",
    ),
    "flows/layout-group.yaml": (
        "group-thread?groupId=${RAKAZO_SCREENSHOT_GROUP_ID}",
        'id: "avatar-stage-group"',
        "takeScreenshot: L4-group",
    ),
    "subflows/persist-sign-out.yaml": (
        "Sign up for (Rakazo|Pig Bot)|Sign in to (Rakazo|Pig Bot)",
        'tapOn: "Sign out"',
        "Sign out anyway",
    ),
    "subflows/sign-in.yaml": (
        "Sign up for (Rakazo|Pig Bot)",
        "Sign in to (Rakazo|Pig Bot)",
        "Could not save your sign-in",
        ".*Request timed out.*",
        'visible: "(Account|Settings|Personal|Screenshot User|.*How did you hear about us.*|Message .*|.*发消息.*)"',
        "waitForAnimationToEnd:",
    ),
    "subflows/bot-connectors.yaml": (
        'id: "bot-access-${CATEGORY}"',
        'id: "bot-connector-close"',
        'takeScreenshot: 13-connectors-${CATEGORY}',
    ),
    "subflows/open-thread.yaml": (
        'visible: "(Message Researcher|给 Researcher 发消息)"',
        ".*Could not reach the server.*",
    ),
}


def parse_ok(path: pathlib.Path, text: str) -> None:
    """Maestro YAML is multi-doc (---); require it to parse if PyYAML is present."""
    try:
        import yaml as _yaml
    except ImportError:
        # No PyYAML in the runner image is fine; marker asserts still run.
        if "---" not in text or "appId:" not in text:
            raise SystemExit(f"{path}: missing appId/--- (does not look like a Maestro flow)")
        return
    try:
        docs = list(_yaml.safe_load_all(text))
    except Exception as e:
        raise SystemExit(f"{path}: YAML parse failed: {e}") from e
    if not docs:
        raise SystemExit(f"{path}: empty YAML")
    # First doc is metadata; rest are command lists (or a single list after ---).
    print(f"parsed {path.relative_to(DEST)} docs={len(docs)}")


def main() -> None:
    if not OVER.is_dir():
        raise SystemExit(f"overlays missing: {OVER}")
    if not DEST.is_dir():
        raise SystemExit(f"screenshot flows missing: {DEST}")

    for rel in OVERLAYS:
        src = OVER / rel
        dst = DEST / rel
        if not src.is_file():
            raise SystemExit(f"overlay file missing: {src}")
        dst.parent.mkdir(parents=True, exist_ok=True)
        text = src.read_text()
        dst.write_text(text)
        print(f"overlay → {dst.relative_to(SRC)}")
        parse_ok(dst, text)
        missing = [m for m in MARKERS[rel] if m not in text]
        if missing:
            raise SystemExit(f"{rel}: missing final markers: {missing}")
        print(f"asserted markers in {rel}")

    # The persist section runs first (sections run in catalog order): it needs a store that still
    # persists, and its closing sign-out makes the store memory-only for the sections after it.
    import json
    cat_path = DEST / "catalog.json"
    catalog = [e for e in json.loads(cat_path.read_text()) if e.get("id") != "persist"]
    catalog.insert(0, {
        "id": "persist",
        "title": "Session survives app kill",
        "flow": "flows/persist.yaml",
        "screens": ["index", "sign-in"],
    })
    # The chat avatar's states; run on its own by sim-avatar-e2e.sh (not in the v37 section list).
    catalog = [e for e in catalog if e.get("id") != "avatar"]
    catalog.append({
        "id": "avatar",
        "title": "Chat avatar",
        "flow": "flows/avatar.yaml",
        "screens": ["thread"],
    })
    # The header's frames (avatar and pill against the first message): four flows run in one
    # session by patch-layout-section.py and checked by check-header-layout.py.
    catalog = [e for e in catalog if e.get("id") != "avatar-layout"]
    catalog.append({
        "id": "avatar-layout",
        "title": "Chat header layout",
        "flow": "flows/layout-bot.yaml",
        "screens": ["thread", "group-thread"],
    })
    cat_path.write_text(json.dumps(catalog, indent=2) + "\n")
    print("catalog: persist section first")

    print("apply-e2e-flow-overlays: ok")


if __name__ == "__main__":
    main()
