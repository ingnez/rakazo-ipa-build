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
want "AVATAR_STAGE_HEIGHT = 120" "$STAGE" "the stage is not ~96-120 pt"
want "AVATAR_STAGE_AVATAR = 96" "$STAGE" "the stage avatar is not 96 pt"
want "<AvatarStage" "$THREAD" "the chat does not show the avatar stage"
want "useChatAvatarState" "$THREAD" "the chat does not drive the avatar from its state"
want "streaming: hasLiveProgress || botComposing" "$THREAD" "a streaming reply does not make the avatar speak"
want "composingBots.split(\",\").includes(botId)" "$THREAD" "with streaming off (the default) a reply being written does not make the avatar speak"
want "CHAT_TITLE_AVATAR_SIZE = 28" "$APPS/components/chat-title-avatar.tsx" "the 28 pt title avatar changed"
want "<BotAvatar" "$APPS/components/chat-title-avatar.tsx" "the title avatar is no longer the plain BotAvatar"
want "<CallAvatar" "$CALL" "the call does not show the live avatar"
want "subscribeCallLevel" "$CALL" "the call avatar ignores the microphone level"
want "onLevel: publishCallLevel" "$APPS/lib/call-session.ts" "the call does not publish the microphone level"
echo "animated avatar gates passed"
