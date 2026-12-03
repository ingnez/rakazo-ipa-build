#!/usr/bin/env bash
# Animated header avatar gates (client-animated-avatar.patch, 2026-12-03): the stage at the top of a
# one-to-one chat and the call avatar are driven on the UI thread by shared values only, every
# UI-thread block calls only worklets (the v34 crash class), Reduce Motion / off-screen / photo
# bots keep a still picture, and the 28 pt title avatar is still the plain BotAvatar.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fail() { echo "::error::$1"; exit 1; }
want() { grep -qF -- "$1" "$2" || fail "$3"; }
gone() { grep -qF -- "$1" "$2" && fail "$3" || true; }

APPS=apps/mobile
CORE=packages/core/src/avatar-pose.ts
AV="$APPS/components/animated-bot-avatar.tsx"
STAGE="$APPS/components/avatar-stage.tsx"
THREAD="$APPS/components/thread/thread-screen.tsx"
CALL="$APPS/components/CallCard.tsx"
CHECK="$HERE/check-worklet-calls.py"
LAYOUT=packages/core/src/avatar-stage-layout.ts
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

test -f "$STAGE" || fail "the chat's avatar stage is missing"
want "AVATAR_STAGE_AVATAR = 96" "$LAYOUT" "the stage avatar is not 96 pt"
want "avatarStageGeometry(true).height" "$STAGE" "the stage's height does not come from the layout"
want "<AvatarStage" "$THREAD" "the chat does not show the avatar stage"
want "useChatAvatarState" "$THREAD" "the chat does not drive the avatar from its state"
want "streaming: hasLiveProgress || botComposing" "$THREAD" "a streaming reply does not make the avatar speak"
want "composingBots.split(\",\").includes(botId)" "$THREAD" "with streaming off (the default) a reply being written does not make the avatar speak"
want "CHAT_TITLE_AVATAR_SIZE = 28" "$APPS/components/chat-title-avatar.tsx" "the 28 pt title avatar changed"
want "<BotAvatar" "$APPS/components/chat-title-avatar.tsx" "the title avatar is no longer the plain BotAvatar"
want "<CallAvatar" "$CALL" "the call does not show the live avatar"
want "subscribeCallLevel" "$CALL" "the call avatar ignores the microphone level"
want "onLevel: publishCallLevel" "$APPS/lib/call-session.ts" "the call does not publish the microphone level"
want "<StageBacking" "$STAGE" "the stage has no opaque backing: chat text reads through the avatar"
gone "open ? <StageBacking" "$STAGE" "the backing is only drawn for the open stage: the collapse handle sits over chat text"
gone "AVATAR_STAGE_SOLID" "$STAGE" "the backing's solid height is hard-coded again: the chevron can fall in its fade (run 47101701984)"
want "const { solid, fade } = avatarStageGeometry(open)" "$STAGE" "the backing is not sized from the layout"
want "solid: height," "$LAYOUT" "the open backing is not solid through the chevron row"
want "L\${w / 2} 0 L" "$FIT" "the error face is no longer the squeezed chevron eyes"

# The face stays on its body (run 47101701984: the error face's right "<" reached past the teardrop's
# edge, white on a light page): the avatar draws the fitted layout, clips its strokes to the body as a
# last resort, and the fit table is checked against every body outline and every pose by a test.
test -f "$FIT" || fail "the face fit is missing"
test -f packages/core/src/avatar-face-fit.test.ts || fail "the face fit has no tests"
test -f packages/core/src/avatar-face-geometry.ts || fail "the face fit tests have no geometry"
test -f "$LAYOUT" || fail "the stage layout is missing"
test -f packages/core/src/avatar-stage-layout.test.ts || fail "the stage layout has no tests"
want 'export * from "./avatar-face-fit.js";' packages/core/src/index.ts "core does not export the face fit"
want 'export * from "./avatar-stage-layout.js";' packages/core/src/index.ts "core does not export the stage layout"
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
for id in idle listening thinking speaking done error closed; do
  want "avatar-stage-$id" "$HERE/e2e-harness/overlays/ios-screenshots/flows/avatar.yaml" "the avatar E2E never checks the $id state"
done
echo "animated avatar gates passed"
