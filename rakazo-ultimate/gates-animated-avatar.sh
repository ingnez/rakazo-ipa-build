#!/usr/bin/env bash
# Animated header avatar gates (client-animated-avatar.patch, 2026-12-03, redesigned 2026-12-04): the
# small avatar at the top of every chat (one circle with the name pill over its bottom edge, a frosted
# header, the first message resting below both) and the call avatar are driven on the UI thread by shared values only, every
# UI-thread block calls only worklets (the v34 crash class), Reduce Motion / off-screen / photo
# bots keep a still picture, and the 28 pt title avatar is still the plain BotAvatar.
# The old 96 pt stage with its collapse chevron is gone and must not come back.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fail() { echo "::error::$1"; exit 1; }
want() { grep -qF -- "$1" "$2" || fail "$3"; }
gone() { grep -qF -- "$1" "$2" && fail "$3" || true; }

APPS=apps/mobile
CORE=packages/core/src/avatar-pose.ts
AV="$APPS/components/animated-bot-avatar.tsx"
HERO="$APPS/components/chat-header-hero.tsx"
FROST="$APPS/components/chat-header-frost.tsx"
THREAD="$APPS/components/thread/thread-screen.tsx"
CALL="$APPS/components/CallCard.tsx"
CHECK="$HERE/check-worklet-calls.py"
LAYOUT=packages/core/src/chat-header-layout.ts
FIT=packages/core/src/avatar-face-fit.ts

test -f "$CORE" || fail "the avatar pose module is missing from @rakazo/core"
test -f packages/core/src/avatar-pose.test.ts || fail "the avatar pose has no tests"
want 'export * from "./avatar-pose.js";' packages/core/src/index.ts "core does not export the avatar pose"
for s in idle listening thinking speaking done error; do want "\"$s\"" "$CORE" "the pose has no $s state"; done
want "reducedMotion" "$CORE" "the pose ignores Reduce Motion"

test -f "$AV" || fail "AnimatedBotAvatar is missing"
want "useFrameCallback" "$AV" "the avatar clock is not a UI-thread frame callback"
want "frames.setActive(running)" "$AV" "the avatar clock does not stop off screen / under Reduce Motion"
want "useLumenReducedMotion" "$AV" "the avatar ignores Reduce Motion"
want "useAvatarOnScreen" "$AV" "the avatar keeps moving off screen"
want 'startsWith("data:image/")' "$AV" "a photo bot no longer keeps its photo"
gone "setInterval" "$AV" "the avatar steps frames on the JS thread"
gone "requestAnimationFrame" "$AV" "the avatar steps frames on the JS thread"
gone "useAnimatedProps" "$AV" "the avatar animates SVG props (keep to animated styles)"

python3 "$CHECK" "$AV" "const frames = useFrameCallback((frame) => {" "}, false);" \
  --api useFrameCallback --worklet "avatarStageFps=$CORE" || fail "the avatar's frame callback calls a JS function"
python3 "$CHECK" "$AV" "const pose = useDerivedValue<AvatarStagePose>(() =>" "const bodyStyle" \
  --api useDerivedValue --worklet "avatarPose=$CORE" || fail "the avatar's pose block calls a JS function"
for block in "const bodyStyle = useAnimatedStyle(" "const eyeStyle = useAnimatedStyle(" "const arcStyle = useAnimatedStyle(" "const mouthStyle = useAnimatedStyle(" "const dotStyle = useAnimatedStyle("; do
  python3 "$CHECK" "$AV" "$block" "return (" --api useAnimatedStyle || fail "an avatar style block calls a JS function: $block"
done

test -f "$HERO" || fail "the chat header's avatar and pill are missing"
test -f "$LAYOUT" || fail "the chat header layout is missing"
test -f packages/core/src/chat-header-layout.test.ts || fail "the chat header layout has no tests"
want 'export * from "./chat-header-layout.js";' packages/core/src/index.ts "core does not export the chat header layout"
want "CHAT_HEADER_AVATAR = 64" "$LAYOUT" "the header avatar is not 64 pt"
want "CHAT_HEADER_PILL_OVERLAP = 10" "$LAYOUT" "the pill does not lie over the avatar's bottom edge"
want "<ChatHeaderHero" "$THREAD" "the chat does not show the header avatar and pill"
want "<ChatHeaderFrost" "$THREAD" "the chat has no frosted header"
want "chatHeaderLayout(" "$THREAD" "the chat's header does not come from the layout"
want "padding: headerLayout.clearance" "$THREAD" "the message list is not inset by the header's clearance (the first message would rest under the avatar)"
want "layout.avatarTop" "$HERO" "the header avatar is not placed from the layout"
want "layout.pillTop" "$HERO" "the name pill is not placed from the layout"
want 'testID="chat-header-pill"' "$HERO" "the name pill has no id for the layout E2E"
want "avatar-stage-" "$HERO" "the header avatar does not carry its state in its id"
want "headerTitle: () => null" "$APPS/components/chat-route-header.tsx" "the native bar still draws a title under the avatar"
want 'title: ""' "$APPS/components/chat-route-header.tsx" "the native bar is still given a title string (it draws through the avatar)"
want 'title: ""' "$APPS/components/thread/thread-header.tsx" "the chat still sets a native title after mount (it draws through the avatar; run 47239081309)"
want "headerTitle: () => null" "$APPS/components/thread/thread-header.tsx" "setOptions no longer keeps the header title empty"
test ! -e "$APPS/components/avatar-stage.tsx" || fail "the 96 pt stage is back"
test ! -e packages/core/src/avatar-stage-layout.ts || fail "the 96 pt stage layout is back"
if grep -rqE '<AvatarStage[ />]|avatar-stage-(handle|closed|backing)|StageBacking' "$APPS/components" "$APPS/lib" --include='*.ts' --include='*.tsx' --exclude='*.test.*'; then fail "the stage, its handle or its chevron is back in the app"; fi
test -f "$FROST" || fail "the header frost is missing"
want 'material: "bar"' "$APPS/components/chat-header-frost.ios.tsx" "the iOS header frost no longer uses the system bar material"
gone "expo-blur" "$FROST" "the frost needs a native module (it must stay OTA-publishable)"
want "CHAT_TITLE_AVATAR_SIZE = 28" "$APPS/components/chat-title-avatar.tsx" "the 28 pt title avatar changed"
want "<BotAvatar" "$APPS/components/chat-title-avatar.tsx" "the title avatar is no longer the plain BotAvatar"
want "<CallAvatar" "$CALL" "the call does not show the live avatar"
want "subscribeCallLevel" "$CALL" "the call avatar ignores the microphone level"
want "onLevel: publishCallLevel" "$APPS/lib/call-session.ts" "the call does not publish the microphone level"
want "L\${w / 2} 0 L" "$FIT" "the error face is no longer the squeezed chevron eyes"

# The face stays on its body (run 47101701984: the error face's right "<" reached past the teardrop's
# edge, white on a light page): the avatar draws the fitted layout, clips its strokes to the body as a
# last resort, and the fit table is checked against every body outline and every pose by a test.
test -f "$FIT" || fail "the face fit is missing"
test -f packages/core/src/avatar-face-fit.test.ts || fail "the face fit has no tests"
test -f packages/core/src/avatar-face-geometry.ts || fail "the face fit tests have no geometry"
want 'export * from "./avatar-face-fit.js";' packages/core/src/index.ts "core does not export the face fit"
gone 'avatar-face-geometry' packages/core/src/index.ts "test-only face geometry is exported to the app"
want "avatarFittedFace(spec)" "$AV" "the avatar draws the unfitted face"
gone "avatarFaceLayout(" "$AV" "the avatar bypasses the face fit"
want "clip-path=" "$AV" "the face's strokes are not clipped to the body"
want "avatarArcPath(" "$AV" "the avatar draws its own arcs, not the checked ones"
want "avatarArcRotate(" "$AV" "error chevrons still follow the face tilt (run 47120938436: '>' read as '¬')"
want "export function avatarArcRotate" "$FIT" "avatarArcRotate is missing"
want "error-state chevron eyes are upright" packages/core/src/avatar-face-fit.test.ts "the face fit test does not require error eyes to be upright"
want "the teardrop" packages/core/src/avatar-face-fit.test.ts "the face fit test lost its control (an unfitted face must fail)"
want "HARD_MARGIN" packages/core/src/avatar-face-fit.test.ts "the face fit test has no margin"
for key in '"3"' '"7"' '"9"' 'chief'; do want "$key: { scale" "$FIT" "the face fit table lost the body $key"; done
for shape in 0 1 2 3 4 5 6 7 8 9 10 11 12; do want "\"$shape\": {" "$FIT" "the face fit table has no row for shape $shape"; done

# The E2E harness: its screenshot collection must not abort a green run (47077515649), and the
# avatar run must be able to see the speaking state (scripted replies stream live: 47058759358).
bash "$HERE/e2e-harness/test-collect-shots.sh" || fail "the E2E screenshot collection test failed"
bash "$HERE/e2e-harness/test-wait-api-ready.sh" || fail "the API readiness wait test failed"
python3 "$HERE/e2e-harness/verify-sign-in-retry.py" --self-test || fail "the sign-in retry check failed"
want "WAIT_API_READY" "$HERE/sim-v37-ui-e2e.sh" "the E2E wrapper does not point at wait-api-ready.sh"
want "waitUntilApiReady" "$HERE/e2e-harness/patch-harness-load.py" "the screenshot CLI is not told to wait until the API is ready"
want "E2E_STREAM_SCRIPTED" "$HERE/e2e-harness/patch-scripted-slow-reply.py" "the avatar E2E cannot make the test model stream a reply"
want "E2E_STREAM_SCRIPTED=1" "$HERE/sim-avatar-e2e.sh" "the avatar E2E does not turn live streaming on"
for id in idle listening thinking speaking done error; do
  want "avatar-stage-$id" "$HERE/e2e-harness/overlays/ios-screenshots/flows/avatar.yaml" "the avatar E2E never checks the $id state"
done
# The header's frames, not just its looks: the layout E2E dumps the hierarchy of four chats and
# the checker compares the avatar's and the pill's frames with the first message's.
python3 "$HERE/e2e-harness/check-header-layout.py" --self-test || fail "the header layout checker failed its self-test"
FLOWS="$HERE/e2e-harness/overlays/ios-screenshots/flows"
for flow in layout-bot layout-keyboard layout-long-name layout-group; do
  test -f "$FLOWS/$flow.yaml" || fail "the layout E2E has no $flow flow"
done
want "avatar-stage-handle" "$FLOWS/avatar.yaml" "the avatar E2E no longer asserts the chevron is gone"
want "chat-header-pill" "$FLOWS/avatar.yaml" "the avatar E2E no longer checks the name pill"
want 'avatar-layout@light avatar-layout@dark' "$HERE/sim-avatar-e2e.sh" "the avatar run does not run the layout section in light and dark"
want "check-header-layout.py" "$HERE/sim-v37-ui-e2e.sh" "the E2E wrapper does not check the header's frames"
want "E2E_EXTRA_DEVICES" "$HERE/sim-avatar-e2e.sh" "the layout E2E is not run on other device sizes"
want "patch-layout-section.py" "$HERE/sim-v37-ui-e2e.sh" "the E2E wrapper does not install the layout section"
want "patch-publish-shots.py" "$HERE/sim-v37-ui-e2e.sh" "the E2E wrapper does not keep A1/L1 stills"
# The layout checker may not excuse the run-47239081309 bug it was written to catch: a native bar
# title left in the button row sits on the avatar, and only title: "" keeps it away.
want "the native bar still draws its title" "$HERE/e2e-harness/check-header-layout.py" "the layout checker no longer fails on a native title over the avatar"
gone "it is not a message over the avatar" "$HERE/e2e-harness/check-header-layout.py" "the layout checker excuses a native title in the button row"
want "the keyboard scenario needs it up" "$HERE/e2e-harness/check-header-layout.py" "the layout checker no longer proves the keyboard scenario has the keyboard up"
# A tagged section writes screenshots-avatar-light.log: logging screenshots-$SECTION.log kept the
# run log empty for exactly the sections that failed (47239081309).
want 'screenshots-$TAG.log' "$HERE/sim-v37-ui-e2e.sh" "the run log still drops a tagged section's Maestro output"
want "section-timings.txt" "$HERE/sim-v37-ui-e2e.sh" "the run does not record how long each section took"
want 'log config --mode "level:off"' "$HERE/e2e-harness/extra-device.sh" "the other device sizes keep their unified log on and their sections crawl"
want "avatar-layout*) return 0" "$HERE/sim-v37-ui-e2e.sh" "the layout section is still filmed (it made run 47239081309 time out)"
gone "A9-collapsed" "$HERE/sim-avatar-e2e.sh" "the avatar run still needs the fold-away screens"
echo "animated avatar gates passed"
