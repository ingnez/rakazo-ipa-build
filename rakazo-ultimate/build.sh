#!/usr/bin/env bash
# Builds the private "Bot" Rakazo iOS app: official upstream at the commit this patch set was made
# against, then the patch set applied on top, then an unsigned .ipa.
#
# Branch feat/sync-upstream-20261205 is the sync of the client to upstream main (2026-12-05).
# Stage 1 (previous commit on this branch) carried only the app's identity and the self-drawn chat
# header. Stage 2 — this script — carries the whole forked client on top of upstream 23e38e36 in one
# patch: identity (icon, splash, typeface, name, update channel, permission sentences), the chat
# header drawn by the chat itself, and every feature of the fork (documents, calls, voice, phone and
# MCP connectors, models and vault, the new-bot picker, the inbox and settings customizations,
# UX/smooth rounds). The tree it applies was type-checked clean (`tsc --noEmit` for lib, components
# and app) before the patch was cut; see SYNC.md.
#
# The workflow only checks this branch out and calls this script, so a change here needs no
# workflow edit: push the branch and re-dispatch the run.
set -euxo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# The upstream tree this patch set was made against.
UPSTREAM="elie222/rakazo"
BASE="23e38e36"

# The server baked into the JS bundle (EXPO_PUBLIC_API_URL); the login screen can still point the
# app at another server at runtime.
export EXPO_PUBLIC_API_URL="${EXPO_PUBLIC_API_URL:-https://rakazo.163ll.com}"
export EXPO_NO_TELEMETRY=1
export CI=1

cd "$HERE"
rm -rf src
git clone --filter=blob:none "https://github.com/${UPSTREAM}.git" src
cd src
git checkout "$BASE"
git log -1 --format='upstream %H %s'

# The whole client: identity, the self-drawn chat header, and every feature of the fork.
git apply -v "$HERE/client-stage2-20261205.patch"

# The app's own identity: the Bot mark and splash, the XVF typeface, the display name, the
# self-hosted update channel, and the permission sentences the interface shows.
test -f apps/mobile/assets/bot-icon.png
test -f apps/mobile/assets/splash-icon.png
test -f apps/mobile/assets/splash-icon-dark.png
test -f apps/mobile/assets/notification-icon.png
test -f apps/mobile/assets/monochrome-icon.png
test -f apps/mobile/assets/fonts/xvf/XVF-Regular.ttf
test -f apps/mobile/assets/fonts/xvf/XVF-Semibold.ttf
node -e '
const p = require("./apps/mobile/app.json").expo;
const font = (p.plugins || []).find((x) => Array.isArray(x) && x[0] === "expo-font");
if (p.version !== "1.0.24") throw new Error("version is not 1.0.24");
if (p.icon !== "./assets/bot-icon.png") throw new Error("app icon is not the Bot mark");
if (!font || !font[1].fonts.some((f) => f.endsWith("XVF-Regular.ttf"))) throw new Error("XVF is not in the build");
if (p.updates.url !== "https://rakazo.163ll.com/ota/manifest") throw new Error("the update channel is not the self-hosted one");
const ip = p.ios.infoPlist;
if (ip.CFBundleDisplayName !== "Bot") throw new Error("display name is not Bot");
if (!ip.CADisableMinimumFrameDurationOnPhone) throw new Error("120 Hz is off");
if (!ip.NSAlarmKitUsageDescription || !ip.NSCalendarsFullAccessUsageDescription) throw new Error("connector permission sentences are gone");
'

# The chat header: the 64 pt avatar and its name pill in a bar the chat draws itself. The chat has
# no native header at all, so no native view can sit over the avatar and swallow its touches.
test -f packages/core/src/threads/chat-header-layout.ts
grep -q 'export const CHAT_HEADER_AVATAR = 64;' packages/core/src/threads/chat-header-layout.ts
grep -q 'export function chatHeaderLayout' packages/core/src/threads/chat-header-layout.ts
test -f apps/mobile/components/thread/header/chat-header-hero.tsx
test -f apps/mobile/components/thread/header/chat-header-bar.tsx
test -f apps/mobile/components/thread/header/chat-header-frost.tsx
test -f apps/mobile/components/thread/header/chat-header-frost.ios.tsx
# The avatar and the pill must both take an intent: a press and a hold.
grep -q 'onLongPress' apps/mobile/components/thread/header/chat-header-hero.tsx
grep -q 'open();' apps/mobile/components/thread/header/chat-header-hero.tsx
grep -q 'testID="chat-header-pill"' apps/mobile/components/thread/header/chat-header-hero.tsx
# The fix for the touches the native bar swallowed: the chat route has no native header, and the
# empty native title that used to overlay the avatar must not come back.
grep -q 'headerShown: false' apps/mobile/components/thread/header/chat-route-header.tsx
if grep -q 'headerTitle: () => null' apps/mobile/components/thread/header/chat-route-header.tsx \
  || grep -q 'headerTitle: () => <ChatHeaderTitle' apps/mobile/components/thread/header/chat-route-header.tsx; then
  echo "::error::the chat route carries a native header again; it would swallow touches on the avatar"
  exit 1
fi
grep -q 'ChatHeaderBar' apps/mobile/components/thread/thread-screen.tsx
grep -q 'chatHeaderLayout({ safeTop: insets.top' apps/mobile/components/thread/thread-screen.tsx

# The native modules the client ships: one Swift module per feature, compiled by prebuild.
for module in rakazo-connectors rakazo-realtime-audio rakazo-voice-chat rakazo-document-scanner \
  rakazo-pdf-view rakazo-quick-look photo-picker message-image-actions rakazo-composer-keyboard \
  rakazo-calendar rakazo-list-scroll rakazo-notifications rakazo-file-drop rakazo-fold-regions \
  rakazo-install-source rakazo-network-cache rakazo-sheet-layout rakazo-app-icon rakazo-app-usage; do
  test -f "apps/mobile/modules/${module}/expo-module.config.json" ||
    { echo "::error::native module ${module} is missing from the tree"; exit 1; }
done

npm i -g pnpm@12.18.0
# Fast e2e path: the tree is patched and pnpm is on PATH; the native app comes from an earlier run.
if [ -n "${SKIP_NATIVE:-}" ]; then exit 0; fi
pnpm install --frozen-lockfile

cd apps/mobile
# The config is dynamic, so a patch-level drift is reported rather than repaired.
pnpm exec expo install --check ||
  echo "::warning::expo patch-level version drift ignored (app.config.ts is dynamic, so --fix cannot write it)"
pnpm exec expo prebuild --platform ios --no-install

# Upstream ships an Icon Composer package of its own, and prebuild without --clean leaves it in
# the project: actool would then compile it as the app icon and the app would show two marks on
# launch. The Bot mark is one PNG, so drop both Icon Composer packages and fail loudly if the
# project still names either of them.
rm -rf ios/Rakazo/Rakazo.icon ios/Rakazo/Bot.icon
if grep -Rqs -E 'Rakazo\.icon|Bot\.icon' ios/Rakazo.xcodeproj/project.pbxproj; then
  echo "::error::the Xcode project still references an Icon Composer package after prebuild"
  exit 1
fi

# expo.name must remain Rakazo so prebuild still writes this folder and scheme.
# The home-screen label is CFBundleDisplayName (Bot), not the project name.
if [ -d ios/Bot ] && [ ! -d ios/Rakazo ]; then
  echo "::error::prebuild created ios/Bot; expo.name must stay Rakazo so the Xcode project stays Rakazo"
  exit 1
fi
test -f ios/Rakazo/Info.plist || { echo "::error::prebuild did not write ios/Rakazo/Info.plist"; exit 1; }

# The app checks the self-hosted update channel at launch. Prebuild writes that from app.json — a
# build where it silently vanished would ship an app that can never be updated without a reinstall.
if ! grep -Rqs 'EXUpdatesURL' ios/Rakazo/Info.plist ios/Rakazo/Supporting/Expo.plist; then
  echo "::error::prebuild did not write EXUpdatesURL: the app would have no update channel"
  exit 1
fi
grep -Rqs 'https://rakazo.163ll.com/ota/manifest' ios/Rakazo/Info.plist ios/Rakazo/Supporting/Expo.plist \
  || { echo "::error::the update channel is not the self-hosted one"; exit 1; }

# The typeface has to be in the built bundle, not merely in the source.
/usr/libexec/PlistBuddy -c 'Print :UIAppFonts' ios/Rakazo/Info.plist | tee /dev/stderr | grep -q 'XVF-Regular.ttf'

cd ios
pod install --repo-update || pod install
# A simulator-only check needs the prepared project, not the device build.
if [ -n "${PREPARE_ONLY:-}" ]; then exit 0; fi
# Expo's module scan has a hard 5 s timeout a loaded runner can miss ("Build again to retry the
# scan"); the second build is incremental and repeats only that phase.
for attempt in 1 2 3; do
  xcodebuild -workspace Rakazo.xcworkspace -scheme Rakazo -configuration Release \
    -destination 'generic/platform=iOS' -derivedDataPath build \
    CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" build \
    | tee "$HERE/xcodebuild.log" && break
  [ "$attempt" = 3 ] && exit 1
  echo "xcodebuild attempt $attempt failed; retrying"
done

rm -rf Payload && mkdir -p Payload
cp -R build/Build/Products/Release-iphoneos/Rakazo.app Payload/
zip -qry "$HERE/Rakazo-unsigned.ipa" Payload

cd "$HERE"
unzip -l Rakazo-unsigned.ipa | head -20
ls -lh Rakazo-unsigned.ipa

# What the delivered package must carry, checked on the artifact itself.
IPA_PLIST="$(mktemp -d)"
unzip -q -o Rakazo-unsigned.ipa 'Payload/Rakazo.app/Info.plist' -d "$IPA_PLIST"
/usr/libexec/PlistBuddy -c 'Print :UIAppFonts' "$IPA_PLIST/Payload/Rakazo.app/Info.plist" | grep -q 'XVF-Regular.ttf'
/usr/libexec/PlistBuddy -c 'Print :CFBundleDisplayName' "$IPA_PLIST/Payload/Rakazo.app/Info.plist" | grep -qx Bot
/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$IPA_PLIST/Payload/Rakazo.app/Info.plist" | grep -qx 1.0.24
unzip -l Rakazo-unsigned.ipa | grep -E 'XVF-Regular.ttf'

# The app icon is compiled from the Bot PNG by actool (resized and masked), so it cannot be
# compared byte for byte with the source; the package must at least carry a compiled icon set.
unzip -l Rakazo-unsigned.ipa | grep -q 'Payload/Rakazo.app/AppIcon60x60@2x.png' ||
  { echo "::error::the package carries no compiled app icon"; exit 1; }
