#!/usr/bin/env bash
# v35 gates: the avatar manifest reader, the viewer's JS-thread gestures, per-picture cards,
# the folder lead, and the web page reading the same manifest.
# Run from the patched source tree root (build.sh calls it right after `git apply`), or on a copy
# of that tree to prove the checks fail when the work is missing.
set -euo pipefail

fail() { echo "::error::$1"; exit 1; }
want() { grep -q -- "$1" "$2" || fail "$3"; }
wantF() { grep -qF -- "$1" "$2" || fail "$3"; }
gone() { grep -Rqs -- "$1" "$2" && fail "$3" || true; }
goneF() { grep -RqsF -- "$1" "$2" && fail "$3" || true; }

APPS=apps/mobile
CORE=packages/core/src/lumen-manifest.ts
WEB=packages/ui-web/src/lumen-manifest.ts

# --- 1. The manifest reader: one pure module the phone and the web both use ------------------
test -f "$CORE" || fail "the manifest rules are missing from @rakazo/core"
want "export function parseLumenManifest" "$CORE" "the manifest is not parsed"
want "export function lumenManifestPicture" "$CORE" "the manifest does not pick a picture"
want "export function lumenManifestBot" "$CORE" "the manifest does not match a bot"
want "export function lumenManifestUrl" "$CORE" "the manifest address is not built"
want "listVariant" "$CORE" "the manifest ignores a row's list variant"
want "listSizePt" "$CORE" "the manifest ignores a row's own list size"
wantF 'other?.[kind]' "$CORE" "a missing picture does not fall through the other theme"
want "schemaVersion" "$CORE" "the manifest does not check its schema version"
want "url.protocol" "$CORE" "the manifest would load a path that is not a web address"
wantF 'export * from "./lumen-manifest.js";' packages/core/src/index.ts "core does not export the manifest rules"

test -f "$APPS/lib/lumen/lumen-manifest.ts" || fail "the phone's manifest module is missing"
want "@rakazo/core" "$APPS/lib/lumen/lumen-manifest.ts" "the phone reimplements the manifest rules"
test -f "$APPS/lib/lumen/lumen-manifest-store.ts" || fail "the reduce-motion store is missing"
want "reduceMotionChanged" "$APPS/lib/lumen/lumen-manifest-store.ts" "the store ignores Reduce Motion"
test -f "$APPS/lib/lumen/lumen-manifest.test.ts" || fail "the manifest has no tests"

# --- 2. Avatars are drawn in the client; a photo still wins; the chief has no extra star ------
want "OpenMinisBotAvatar" "$APPS/components/bot-avatar.tsx" "BotAvatar does not draw the OpenMinis body"
want "useLumenReducedMotion" "$APPS/components/openminis-bot-avatar.tsx" "the avatar ignores Reduce Motion"
want "data:image/" "$APPS/components/bot-avatar.tsx" "a photo a bot was given no longer draws"
want "suppressMainStar" "$APPS/components/bot-avatar.tsx" "the chief could get an extra star"

# --- 3. The avatar adds no Reanimated worklets to the body ----------------------------------
gone "useAnimatedProps" "$APPS/components/openminis-bot-avatar.tsx" "the avatar body animates SVG props on the UI thread"
gone "createAnimatedComponent" "$APPS/components/openminis-bot-avatar.tsx" "the avatar body wraps SVG in an animated component"

# --- 4. The viewer's swipe never calls a JS function on the UI thread; the strip fills around
# the current one. v34's real-device recording: the swipe worklet called ImageViewerIndex.clamp
# (a plain function) and the app died on the first swipe. v35 answered by running the swipe on the
# JS thread (runOnJS(true)), which also made it act only on release. The smooth round (2026-11-29)
# pages on the UI thread under the finger at 120 Hz, so the gate now holds the invariant itself:
# every UI-thread block calls only Reanimated/RNGH APIs and helpers that carry "worklet", and the
# page index reaches React only through scheduleOnRN.
V="$APPS/components/image-artifact-viewer.tsx"
P="$APPS/lib/image-pager.ts"
CHECK="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/check-worklet-calls.py"
test -f "$P" || fail "the pager's worklet arithmetic is missing"
if grep -q "runOnJS(true)" "$V"; then
  # The JS-thread swipe is safe from the crash but cannot follow the finger; accept it only alone.
  goneF "pagerMove(" "$V" "the viewer mixes a JS-thread swipe with the UI-thread pager"
else
  wantF "scheduleOnRN(go, target)" "$V" "the swipe's page turn does not reach React through scheduleOnRN"
  goneF "ImageViewerIndex.clamp(target" "$V" "the swipe worklet calls ImageViewerIndex.clamp (the v34 crash)"
  # CI 46263976145: the picture's own pan (manual activation) reaches UIKit's Began at ~10 pt and,
  # not being simultaneous with the pager's pan, made it fail, so a swipe never turned the page.
  wantF "simultaneousWithExternalGesture(pager.gesture)" "$V" "the picture's pan and the pager's pan exclude each other (swipe never pages on iOS)"
  python3 "$CHECK" "$V" "const swipe = useMemo(" "const trackStyle" \
    --api useMemo,cancelAnimation,withSpring,withTiming,scheduleOnRN \
    --worklet "pagerBegin=$P" --worklet "pagerMove=$P" --worklet "pagerRelease=$P" --worklet "pagerOffset=$P" \
    || fail "the viewer's swipe calls a JS function on the UI thread"
  python3 "$CHECK" "$V" "const gesture = useMemo(() => {" "const animatedStyle = useAnimatedStyle(" \
    --api useMemo,withSpring,withTiming,scheduleOnRN \
    --worklet "clampPan=$V" --worklet "resetToRest=$V" --worklet "restoreBackdrop=$V" --worklet "close=$V" \
    --worklet "shouldDismissImage=$APPS/lib/image-dismiss.ts" \
    || fail "the picture's zoom/pan/close gestures call a JS function on the UI thread"
  python3 "$CHECK" "$V" "const scrub = useMemo(() => {" "const style = useAnimatedStyle(" \
    --api useMemo,withTiming,scheduleOnRN \
    --worklet "centre=$V" \
    || fail "the filmstrip's scrub calls a JS function on the UI thread"
fi
want "galleryNeighbourOrder" "$V" "the strip does not fetch the neighbours first"
want "ImageViewerIndex.clamp(startIndex" "$V" "the viewer lost its index guard"
want "export function galleryNeighbourOrder" "$APPS/lib/image-stack-layout.ts" "the neighbour order is missing"

# --- 5. A message's pictures load one by one and show as they land --------------------------
S="$APPS/components/image-card-stack.tsx"
gone "Promise.all" "$S" "the cards still wait for every picture"
want "setUris((current)" "$S" "the cards are not filled in one at a time"
want "ActivityIndicator" "$S" "a picture that is still loading shows no spinner"
# CI 46270652430: the long-press scrub's onFinalize also runs for a plain tap (BEGAN -> FAILED) and
# opened the viewer a second time; closing one left the other behind. Only a started scrub opens.
wantF "imageStackScrubReleaseOpens(started" "$S" "a tap on the picture stack opens the viewer twice (scrub release + tap)"

# --- 6. The folder lead: the field, the sheet, the settings page, and the badge --------------
want "leadSectionId" packages/contracts/src/domain.ts "the bot has no folder-lead field"
want "leadSectionId" "$APPS/components/bot-organize-modal.tsx" "the long-press sheet cannot make a lead"
want "小组长" "$APPS/components/bot-organize-modal.tsx" "the sheet's lead action is unlabelled"
want "leadSectionId" "$APPS/app/bot-settings.tsx" "the settings page cannot make a lead"
want "向主 Bot" "$APPS/app/bot-settings.tsx" "the settings page does not say what a lead may not do"
want 'kind === "lead"' "$APPS/components/bot-avatar.tsx" "the avatar draws no lead badge"
want "lead" "$APPS/lib/avatar-badges.ts" "the badge planner does not know a lead"
want "leadSectionId" "$APPS/components/inbox/inbox-rows.tsx" "the inbox rows never show the lead badge"

# --- 7. The web reads the same manifest and shows the same lead ------------------------------
test -f "$WEB" || fail "the web has no manifest reader"
want "lumenManifestPicture" "$WEB" "the web does not pick from the manifest"
want "sessionStorage" "$WEB" "the web caches no copy"
want "prefers-reduced-motion" "$WEB" "the web ignores Reduce Motion"
want "lumenManifestPictureFor" packages/ui-web/src/bot-avatar.tsx "the web avatar ignores the manifest"
want "LeadFlag" packages/ui-web/src/bot-avatar.tsx "the web avatar draws no lead badge"
want "leadSectionId" apps/web/src/pages/shell/bot-panel.tsx "the web settings cannot make a lead"
want "小组长" apps/web/src/pages/shell/bot-settings-sections.tsx "the web settings hide the lead row"

echo "v35 gates passed"
