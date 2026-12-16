#!/usr/bin/env python3
"""Harness: verify procedure logging; InsetRow a11y; account testIDs.

Maestro flow YAML is owned by apply-e2e-flow-overlays.py — not this script.
"""
import pathlib
import sys

src = pathlib.Path(sys.argv[1])  # .../rakazo-ultimate/src

# ---------------------------------------------------------------------------
# 1) The pinned upstream resolves registered procedures before logging. Keep the route
# template for unmatched requests, and never log a response body from the harness.
rt = (src / "apps/api/src/http/rpc-route.ts").read_text()
if 'enrichLogContext({ "rpc.procedure": procedure })' not in rt or 'isProcedure(getRouter(' not in rt:
    raise SystemExit("registered RPC procedure logging is missing")
print("upstream already enriches registered RPC procedures")

# 2) InsetRow a11y: hide decorative leading; stable accessibilityLabel
#    Real VoiceOver issue: SF Symbol / icon names leak into the row label.
# ---------------------------------------------------------------------------
inset = src / "apps/mobile/components/sand/inset-group.tsx"
it = inset.read_text()
if (
    "Decorative glyphs must not join the row" in it
    or "const spoken =" in it
):
    print("InsetRow leading a11y already patched")
else:
    old_lead = "      {leading}\n      <View style={styles.titleColumn}>"
    new_lead = (
        "      {leading ? (\n"
        "        // Decorative glyphs must not join the row's spoken / Maestro label\n"
        "        // (SF Symbol names otherwise become \"key Vault\", etc.).\n"
        '        <View accessibilityElementsHidden importantForAccessibility="no-hide-descendants">\n'
        "          {leading}\n"
        "        </View>\n"
        "      ) : null}\n"
        "      <View style={styles.titleColumn}>"
    )
    if old_lead not in it:
        raise SystemExit("InsetRow leading needle missing")
    it = it.replace(old_lead, new_lead, 1)

    # Pressable path: set an explicit accessibilityLabel from title (+ detail).
    old_press = '''  return (
    <Pressable
      {...props}
      android_ripple={androidRipple()}
      style={({ pressed }) => [
        styles.row,
        stacked && styles.compactRow,
        pressed && Platform.OS !== "android" && styles.pressed,
        dimmed && styles.dimmed,
      ]}
    >
      {content}
    </Pressable>
  );
}'''
    new_press = '''  const spoken =
    props.accessibilityLabel ??
    [title, detail].filter((part): part is string => Boolean(part && String(part).trim())).join(", ");
  return (
    <Pressable
      {...props}
      accessibilityLabel={spoken}
      android_ripple={androidRipple()}
      style={({ pressed }) => [
        styles.row,
        stacked && styles.compactRow,
        pressed && Platform.OS !== "android" && styles.pressed,
        dimmed && styles.dimmed,
      ]}
    >
      {content}
    </Pressable>
  );
}'''
    if old_press not in it:
        raise SystemExit("InsetRow Pressable needle missing")
    it = it.replace(old_press, new_press, 1)
    # Non-pressable View path: same spoken label when none provided.
    old_view = '''      <View
        accessible={props.accessible}
        accessibilityActions={props.accessibilityActions}
        accessibilityHint={props.accessibilityHint}
        accessibilityLabel={props.accessibilityLabel}
        accessibilityRole={props.accessibilityRole}
        accessibilityState={props.accessibilityState}
        accessibilityValue={props.accessibilityValue}
        onAccessibilityAction={props.onAccessibilityAction}
        style={[styles.row, stacked && styles.compactRow, dimmed && styles.dimmed]}
      >'''
    new_view = '''      <View
        accessible={props.accessible}
        accessibilityActions={props.accessibilityActions}
        accessibilityHint={props.accessibilityHint}
        accessibilityLabel={
          props.accessibilityLabel ??
          [title, detail]
            .filter((part): part is string => Boolean(part && String(part).trim()))
            .join(", ")
        }
        accessibilityRole={props.accessibilityRole}
        accessibilityState={props.accessibilityState}
        accessibilityValue={props.accessibilityValue}
        onAccessibilityAction={props.onAccessibilityAction}
        style={[styles.row, stacked && styles.compactRow, dimmed && styles.dimmed]}
      >'''
    if old_view not in it:
        raise SystemExit("InsetRow View a11y needle missing")
    it = it.replace(old_view, new_view, 1)
    inset.write_text(it)
    print("patched InsetRow leading a11y + accessibilityLabel")

# SettingsRow leading a11y: hide decorative glyphs so row labels match exact titles cleanly
sg = src / "apps/mobile/components/settings/settings-group.tsx"
sgt = sg.read_text()
sg_old = "      {leading}\n      <View style={styles.titleColumn}>"
sg_new = (
    "      {leading ? (\n"
    '        <View accessibilityElementsHidden importantForAccessibility="no-hide-descendants">\n'
    "          {leading}\n"
    "        </View>\n"
    "      ) : null}\n"
    "      <View style={styles.titleColumn}>"
)
if 'importantForAccessibility="no-hide-descendants">\n          {leading}' in sgt:
    print("SettingsRow leading a11y already patched")
elif sg_old in sgt:
    sg.write_text(sgt.replace(sg_old, sg_new, 1))
    print("patched SettingsRow leading a11y")
else:
    raise SystemExit("SettingsRow leading needle missing")

# ---------------------------------------------------------------------------
# 3) Account hub testIDs for Maestro
# ---------------------------------------------------------------------------
account = src / "apps/mobile/app/(settings)/account.tsx"
ac = account.read_text()
account_changed = False

if 'testID="settings-account-hub"' not in ac:
    old_sv = '''      <ScrollView
        style={sideInsets}
        contentContainerStyle={[styles.content, stacked && styles.compactContent]}
        contentInsetAdjustmentBehavior="automatic"
      >'''
    new_sv = '''      <ScrollView
        testID="settings-account-hub"
        style={sideInsets}
        contentContainerStyle={[styles.content, stacked && styles.compactContent]}
        contentInsetAdjustmentBehavior="automatic"
      >'''
    if old_sv not in ac:
        raise SystemExit("account ScrollView needle missing")
    ac = ac.replace(old_sv, new_sv, 1)
    account_changed = True

if 'testID="settings-row-profile"' not in ac:
    old_profile = '''                <SettingsRow
                  key="profile"
                  accessibilityRole="button"'''
    new_profile = '''                <SettingsRow
                  key="profile"
                  testID="settings-row-profile"
                  accessibilityRole="button"'''
    if old_profile not in ac:
        raise SystemExit("account profile SettingsRow needle missing")
    ac = ac.replace(old_profile, new_profile, 1)
    account_changed = True

if 'testID="settings-row-integrations"' not in ac:
    old_integrations = '''              <SettingsRow
                key="integrations"
                accessibilityRole="button"'''
    new_integrations = '''              <SettingsRow
                key="integrations"
                testID="settings-row-integrations"
                accessibilityRole="button"'''
    if old_integrations not in ac:
        raise SystemExit("account integrations SettingsRow needle missing")
    ac = ac.replace(old_integrations, new_integrations, 1)
    account_changed = True

if "settings-row-${" not in ac:
    # settingsLink helper — add testID from href when string
    old_link = '''  const settingsLink = ({ title, href, icon: glyph }: SettingsLink) => (
    <SettingsRow
      key={typeof href === "string" ? href : href.pathname}
      accessibilityRole="button"
      chevron="right"
      disabled={signingOut}
      leading={icon(glyph)}'''
    new_link = '''  const settingsLink = ({ title, href, icon: glyph }: SettingsLink) => (
    <SettingsRow
      key={typeof href === "string" ? href : href.pathname}
      testID={
        typeof href === "string"
          ? `settings-row-${href.replace(/^\\//, "").replace(/\\//g, "-")}`
          : undefined
      }
      accessibilityRole="button"
      chevron="right"
      disabled={signingOut}
      leading={icon(glyph)}'''
    if old_link not in ac:
        raise SystemExit("account settingsLink needle missing")
    ac = ac.replace(old_link, new_link, 1)
    account_changed = True

if account_changed:
    account.write_text(ac)
    print("patched account.tsx testIDs")
else:
    print("account testIDs already present")

# Maestro flow YAML (settings/thread/sign-in) is owned by
# apply-e2e-flow-overlays.py — never needle-rewrite those files from this script.
print("patch-rpc-log-a11y-scroll done (code only; flows via overlays)")
