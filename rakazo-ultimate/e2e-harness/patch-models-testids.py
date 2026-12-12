#!/usr/bin/env python3
"""Stable testIDs on the Models page (code-only, idempotent).

The page title/section names are locale-dependent (the fork hard-codes 日常帮助 / 场景模型
next to lingui English), so Maestro must not match their text. Wrapping a child in a plain
View keeps the content container's child count, so the 28pt gap between groups is unchanged.
"""
import pathlib
import re
import sys

src = pathlib.Path(sys.argv[1])
page = src / "apps/mobile/app/(settings)/models.tsx"
t = page.read_text()
needed = (
    'testID="settings-models-screen"',
    'testID="settings-models-error"',
    'testID="settings-models-main"',
    'testID="settings-models-scenarios"',
)
if all(marker in t for marker in needed):
    print("models testIDs already present")
    raise SystemExit(0)

def swap(text: str, old: str, new: str, what: str) -> str:
    if old not in text:
        raise SystemExit(f"models.tsx needle missing: {what}")
    return text.replace(old, new, 1)

def wrap_block(text: str, rx: re.Pattern[str], test_id: str, what: str) -> str:
    if f'testID="{test_id}"' in text:
        return text
    matches = list(rx.finditer(text))
    if len(matches) != 1:
        raise SystemExit(f"models.tsx needle missing or ambiguous ({len(matches)}): {what}")
    m = matches[0]
    indent = m.group("indent")
    inner = "\n".join("  " + line if line else line for line in m.group(0).splitlines())
    wrapped = f'{indent}<View testID="{test_id}">\n{inner}\n{indent}</View>'
    return text[:m.start()] + wrapped + text[m.end():]

if ", View } from \"react-native\"" not in t:
    t = swap(
        t,
        'import { ActivityIndicator, ScrollView, StyleSheet, Text } from "react-native";',
        'import { ActivityIndicator, ScrollView, StyleSheet, Text, View } from "react-native";',
        "react-native import",
    )
if 'testID="settings-models-screen"' not in t:
    t = swap(
        t,
        "      <ScrollView\n        style={sideInsets}\n        contentContainerStyle={styles.content}",
        '      <ScrollView\n        testID="settings-models-screen"\n        style={sideInsets}\n        contentContainerStyle={styles.content}',
        "ScrollView",
    )
if 'testID="settings-models-error"' not in t:
    t = swap(
        t,
        '<Text accessibilityRole="alert" style={styles.error}>',
        '<Text accessibilityRole="alert" testID="settings-models-error" style={styles.error}>',
        "error text",
    )

main_rx = re.compile(
    r'^(?P<indent>[ \t]*)<ModelRoleSettings\n(?:(?!(?P=indent)/>).*\n)*?(?P=indent)  modelRole="main"\n(?:(?!(?P=indent)/>).*\n)*?(?P=indent)/>',
    re.MULTILINE,
)
scen_rx = re.compile(
    r'^(?P<indent>[ \t]*)<ScenarioModelSlots\n(?:(?!(?P=indent)/>).*\n)*?(?P=indent)/>',
    re.MULTILINE,
)
t = wrap_block(t, main_rx, "settings-models-main", "ModelRoleSettings main")
t = wrap_block(t, scen_rx, "settings-models-scenarios", "ScenarioModelSlots")
page.write_text(t)
print("patched models.tsx testIDs")
