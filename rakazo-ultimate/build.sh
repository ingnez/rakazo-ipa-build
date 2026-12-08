#!/usr/bin/env bash
# Builds the private "Bot" Rakazo iOS app: official upstream at the commit this patch set was made
# against, then the patch set applied on top, then an unsigned .ipa.
#
# Branch feat/sync-upstream-20261205 is the sync of the client to upstream main (2026-12-05).
# Stage 1 (earlier commit on this branch) carried only the app's identity and the self-drawn chat
# header. Stage 2 carried the whole forked client on top of upstream 23e38e36. Stage 3 was that
# client after the seven fixes the stage-3 audit left (Quick Look for Office/PDF artifacts,
# background thinking in the bot settings, the official ModelChip and composer keyboard, the
# official model settings page, the front-desk tabs and polls gone, the realtime voice contract
# aligned with the 114 up4 server). Stage 4 was the polish pass the running app asked for: a
# provider list that read "0 个模型", cramped bullet lists, the model chip off by default, a header
# frost that blacked out the messages behind it, avatars without their round frame and laptop, and
# unread chats nobody could see. Stage 5 was the two screens the master found
# still wrong after installing 4: the header's frost was an even grey band that hid whatever
# scrolled under it, and the little laptop looked like a box. Stage 6 — the up12 server's list — made
# dictation keep its recording, history resume after a network change, one unread mark, a real
# blur, and 300 MiB files stream instead of Base64. Stage 7 fixed up13 client issues (send status
# tracking, long model name overlapping placeholder, OpenAI-compatible defaults, silent bot warmup,
# and removing the 300 MiB hard ceiling). Stage 8 paired with `up19-realtime-voice-ux` so real-time
# voice matches text chat UX. Stage 9 — this script — pairs with `up25-cartoon-avatars`: every bot
# gets a 4-pose 3D cartoon character on a pure white circular backdrop (`idle`, `happy`, `think`,
# `work` with headphones + silver laptop) crossfading smoothly with gentle breathing/hop/tap-to-wave,
# soft Muse-style user bubble tint, immediate avatar-pack refresh after creating a new bot, and a
# "New look" / "换个形象" regenerate button on bot profile.
# One patch carries everything, so the built app is exactly the tree that was type-checked clean
# (`tsrs --noEmit` / `tsc --noEmit`) and tested; see SYNC.md.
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

# The whole client: identity, the self-drawn chat header, every feature of the fork with the
# stage-3 fixes, stage-4 polish pass, stage-5 corrections, stage-6 up12 list, stage-7 up13 list,
# stage-8 realtime-voice UX parity, and stage-9 3D cartoon white-background animated avatars.
git apply -v "$HERE/client-stage9-20261208.patch"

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
# No platform variant: the wash is drawn by React, so iOS and Android fade alike. A returning
# `.ios.tsx` is the SwiftUI material that read as a grey band over a dark page.
test ! -f apps/mobile/components/thread/header/chat-header-frost.ios.tsx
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
grep -q 'chatHeaderLayout({' apps/mobile/components/thread/thread-screen.tsx
grep -q 'safeTop: insets.top' apps/mobile/components/thread/thread-screen.tsx

# Stage 3: the seven fixes the stage-3 audit left, each one a way the app used to be wrong against
# the live 114 server (local-20261205up4). A build that loses any of them ships the old behaviour.
# 1. A document opens in the phone's own viewer, not the share sheet; the share sheet is only the
#    fallback when the viewer refuses the file or this build has no module.
grep -q 'quickLookOpens(mimeType)' apps/mobile/lib/artifacts/artifact-open.ts
grep -q 'await openInQuickLook(shared.uri)' apps/mobile/lib/artifacts/artifact-open.ts
grep -q 'shareNamedFile(file, mimeType, name)' apps/mobile/lib/artifacts/artifact-open.ts
# 2. Background thinking sits under thinking in the bot settings, and the contract carries it.
grep -q 'backgroundThinkingLevel' apps/mobile/app/bot-settings.tsx
grep -q 'backgroundThinkingLevel' packages/contracts/src/bots/bot.ts
# 3. The official model chip is back at the right of the input row, with its keyboard and the two
#    switches in general settings that turn them on; the voice button and send logic stay.
grep -q 'ModelChip' apps/mobile/components/composer/thread-composer.tsx
grep -q 'ComposerKeyboard' apps/mobile/components/composer/thread-composer.tsx
grep -q 'Model picker in chat' 'apps/mobile/app/(settings)/general.tsx'
grep -q 'Send with Enter' 'apps/mobile/app/(settings)/general.tsx'
# 4. The model settings page is the official one (main, bot, computer-use, image); the fork's
#    scenario slots do not exist on the 114 server and must not come back.
grep -q 'modelRole="main"' 'apps/mobile/app/(settings)/models.tsx'
grep -q 'modelRole="computer"' 'apps/mobile/app/(settings)/models.tsx'
grep -q 'MediaModelSettings' 'apps/mobile/app/(settings)/models.tsx'
test ! -f apps/mobile/components/scenario-model-slots.tsx
if grep -q 'ScenarioModelSlots' 'apps/mobile/app/(settings)/models.tsx'; then
  echo "::error::the model settings page uses the scenario slots again; the 114 server has no such RPC"
  exit 1
fi
# 5. The bot profile carries no front-desk tab block: its reads do not exist on the 114 server and
#    the red 404 text was the first thing the page showed.
test ! -f apps/mobile/components/bot-profile-tabs.tsx
if grep -q 'BotProfileTabs' apps/mobile/app/bot-profile.tsx; then
  echo "::error::the bot profile mounts the front-desk tabs again"
  exit 1
fi
# 6. The thread's work rows come from the server's snapshot ledger (stage 6, up12): `tasks` first,
#    with the old `frontDeskTasks` only as a field name an older server may still send. Nothing
#    polls the fork's removed front-desk RPC.
grep -q 'snap?.tasks ?? snap?.frontDeskTasks' apps/mobile/components/thread/thread-screen.tsx
if grep -qE 'frontDesk(Status|Poll|Refetch)\(' apps/mobile/lib/thread/thread-sync.ts apps/mobile/components/thread/thread-screen.tsx; then
  echo "::error::the thread polls the fork's removed front desk again"
  exit 1
fi
# 7. The realtime voice socket speaks the server's tool events; a client that drops them shows a
#    call where the bot never answers.
grep -q 'tool.call' apps/mobile/lib/realtime-protocol.ts
grep -q 'tool.done' apps/mobile/lib/realtime-protocol.ts

# Stage 4: the polish pass the running app asked for. Each gate is a step back to a screen the
# 主人 reported as wrong.
# 1. The providers list counts every model a connection serves. It counted only the models with
#    settings to edit, so Anthropic and OpenAI Codex read "0 个模型".
grep -q 'export function servedModels' packages/core/src/models/model-settings-form.ts
grep -q 'servedModels(credential, catalog).length' apps/mobile/components/models/model-providers.tsx
# 2. Long bullet lists are set on the body's own line height and spaced between items.
grep -q 'const LIST_ITEM_GAP' packages/chat-ui/src/native/native-markdown.tsx
grep -q 'itemSpacing: LIST_ITEM_GAP' packages/chat-ui/src/native/native-markdown.tsx
grep -q 'const PROSE_LINE_HEIGHT' packages/chat-ui/src/native/native-markdown.tsx
# 3. The composer's model chip is on until someone turns it off in Settings -> General.
grep -q 'COMPOSER_MODEL_PICKER_STORAGE_KEY, true' apps/mobile/lib/composer/composer-model-picker-preference.ts
# 4. The chat header's frost lets the messages behind it read through: the page colour in a
#    gradient that thins out downwards, instead of a material that draws an even band over them.
grep -q 'export const CHAT_HEADER_FROST_STOPS' apps/mobile/components/thread/header/chat-header-frost.tsx
grep -q 'stopOpacity={stop.alpha}' apps/mobile/components/thread/header/chat-header-frost.tsx
grep -q 'stopColor={tokens.background}' apps/mobile/components/thread/header/chat-header-frost.tsx
if grep -qE 'material:|ultraThin|"bar"' apps/mobile/components/thread/header/chat-header-frost.tsx; then
  echo "::error::the header frost is a native material again; over a dark page it hides the messages"
  exit 1
fi
# 5. Every bot body sits in a circular badge, and a working bot types on a little laptop: a silver
#    MacBook seen from behind (bright bevelled top edge, shaded foot, slim deck, lit keys), not the
#    dark-screen slab that read as a box.
grep -q 'export const AVATAR_BADGE_INNER = 0.8' apps/mobile/components/bots/avatar-badge.ts
test -f apps/mobile/components/bots/bot-laptop.tsx
grep -q 'testID="avatar-badge"' apps/mobile/components/bots/bot-avatar.tsx
grep -q 'testID="avatar-badge"' apps/mobile/components/animated-bot-avatar.tsx
grep -q 'BotLaptop' apps/mobile/components/animated-bot-avatar.tsx
grep -q 'testID="avatar-laptop"' apps/mobile/components/bots/bot-laptop.tsx
grep -q 'rotate(-7' apps/mobile/components/bots/bot-laptop.tsx
if grep -q '#1B2028' apps/mobile/components/bots/bot-laptop.tsx; then
  echo "::error::the laptop is the blocky dark-screen slab again; it reads as a box on the bot"
  exit 1
fi
# 5b. While the bot works, the header says what it is doing on a slim line under its name, and
#     core's layout reserves that line only while it is there.
grep -q 'export const CHAT_HEADER_STATUS_HEIGHT' packages/core/src/threads/chat-header-layout.ts
grep -q 'status?: boolean' packages/core/src/threads/chat-header-layout.ts
grep -q 'testID="chat-header-status"' apps/mobile/components/thread/header/chat-header-hero.tsx
grep -q 'statusLabel={workingLabel}' apps/mobile/components/thread/thread-screen.tsx
grep -q 'status: Boolean(workingLabel)' apps/mobile/components/thread/thread-screen.tsx
# 6. Unread chats are visible at a glance: one red disc on the avatar, and the Unread section open
#    by default. The pinned tile shows it on the avatar alone — the extra pill beside the name and
#    the literal ", unread" on the tile are gone (stage 6, the product's one-mark rule).
grep -q 'export const UNREAD_RED' apps/mobile/lib/inbox/unread-mark.ts
grep -q 'avatarUnreadBadge' apps/mobile/components/inbox/inbox-rows.tsx
grep -q 'unread={bot.unread}' apps/mobile/components/home-hero-body.tsx
if grep -qE 'hero-unread-pill|hero-unread-badge|", unread"' apps/mobile/components/home-hero-body.tsx apps/mobile/components/inbox/inbox-rows.tsx; then
  echo "::error::an unread mark besides the avatar dot came back"
  exit 1
fi
grep -q 'unreadCount, true' apps/mobile/components/inbox/inbox-activity.tsx

# Stage 7: what the phone still got wrong against up13. Each gate is a step back to a screen the
# 主人 reported, or to a contract the up13 server holds.
# 1. A send stops saying "正在发送…" the moment the server takes it: the accepted answer is its own
#    state, not a longer "pending", and the bubble is the sent message until the transcript shows
#    it back. A send that never answers is a stuck queue, so it has its own timeout.
grep -q 'state: "queued" | "pending" | "accepted" | "failed" | "refused"' apps/mobile/lib/thread/send/thread-feedback.ts
grep -q 'attempt.state = "accepted";' apps/mobile/lib/thread/send/thread-feedback.ts
grep -q 'export function confirmAcceptedThrough' apps/mobile/lib/thread/send/thread-feedback.ts
grep -q 'confirmAcceptedThrough(threadKey, latestSeq)' apps/mobile/lib/thread/send/thread-feedback.ts
grep -q 'useThreadFeedback(threadKey, newClientId, echoed, latestTranscriptSeq)' apps/mobile/components/thread/thread-screen.tsx
grep -q 'const SEND_TIMEOUT_MS' apps/mobile/lib/thread/send/thread-feedback.ts
grep -q 'timeoutMs: SEND_TIMEOUT_MS' apps/mobile/lib/thread/send/thread-feedback.ts
grep -q 'const accepted = state === "accepted";' apps/mobile/components/thread/failed-send-bubble.tsx
if grep -q 'sending = state === "pending" || state === "accepted"' apps/mobile/components/thread/failed-send-bubble.tsx; then
  echo "::error::an accepted send still reads as Sending…; the server already has it"
  exit 1
fi
# 2. A long model name ends in an ellipsis inside its own ceiling, and the composer's placeholder
#    is clipped to the field, so neither can draw under the other.
grep -q 'export const MODEL_CHIP_MAX_WIDTH' apps/mobile/components/composer/composer-model-chip.tsx
grep -q 'maxWidth: MODEL_CHIP_MAX_WIDTH' apps/mobile/components/composer/composer-model-chip.tsx
grep -q 'testID="composer-model-chip"' apps/mobile/components/composer/composer-model-chip.tsx
grep -q 'testID="composer-placeholder"' apps/mobile/components/composer/thread-composer.tsx
grep -q 'overflow: "hidden"' apps/mobile/components/composer/thread-composer.tsx
# 3. An OpenAI-compatible connection that reports no limits of its own gets the 1M window and the
#    output budget that goes with it, not an older model's 131k/16k.
grep -q 'DEFAULT_MODEL_MAX_TOKENS = 393_216' packages/contracts/src/models/model-connections.ts
grep -q 'DEFAULT_MODEL_CONTEXT_WINDOW = 1_048_576' packages/contracts/src/models/model-connections.ts
# 4. Entering a bot's chat silently warms that one bot, at most once per four minutes, and says
#    nothing when the server predates up13 and has no such procedure.
test -f apps/mobile/lib/thread/thread-warmup.ts
grep -q 'THREAD_WARMUP_COOLDOWN_MS = 4 \* 60_000' apps/mobile/lib/thread/thread-warmup.ts
grep -q 'rpc("threads/warmup", { botId })' apps/mobile/lib/thread/thread-warmup.ts
grep -q 'useThreadWarmup({ botId, groupId, focused, foreground, readOnly })' apps/mobile/components/thread/thread-screen.tsx
grep -q 'warmup: oc' packages/contracts/src/threads/threads-rpc.ts
grep -q 'botId: Id,' packages/contracts/src/threads/threads-rpc.ts
# 5. A file has no total-size ceiling: up13 streams it to storage in bounded chunks, so the phone
#    reads it in slices and sends a chunked body instead of a 300 MiB Base64 or one huge request.
grep -q 'ATTACHMENT_NO_LIMIT = Number.MAX_SAFE_INTEGER' packages/contracts/src/threads/attachments.ts
grep -q 'export const CHUNKED_UPLOAD_THRESHOLD_BYTES' apps/mobile/lib/artifacts/artifact-stream.ts
grep -q 'export async function uploadArtifactChunked' apps/mobile/lib/artifacts/artifact-stream.ts
grep -q 'export async function uploadArtifactFile' apps/mobile/lib/artifacts/artifact-stream.ts
grep -q 'duplex: "half"' apps/mobile/lib/artifacts/artifact-stream.ts
grep -q 'UPLOAD_CHUNK_BYTES' apps/mobile/lib/artifacts/artifact-stream.ts
grep -q 'uploadArtifactFile({' apps/mobile/lib/thread/send/unsent-sends.ts
grep -q 'return uploadArtifactStream(input);' apps/mobile/lib/artifacts/artifact-stream.ts
grep -q 'export const OUTBOX_COPY_MAX_BYTES' apps/mobile/lib/thread/send/outbox-disk.ts
if grep -q 'Math.min(Math.floor(maxBytes), ATTACHMENT_HARD_MAX_BYTES)' packages/contracts/src/threads/attachments.ts; then
  echo "::error::the 300 MiB ceiling is back; up13 streams files of any size"
  exit 1
fi

# Stage 8 (up19-realtime-voice-ux): real-time voice UX parity (PCM envelope, dynamic header docking,
# 2-line live caption + transcript drawer, thumb-level call controls, text-in-call injection, and
# keeping device calendar enabled during active calls).
test -f apps/mobile/lib/realtime-pcm-level.ts
grep -q 'export function pcm16AudioLevel' apps/mobile/lib/realtime-pcm-level.ts
grep -q 'export const CALL_CARD_REST_CLEARANCE' apps/mobile/lib/call-level.ts
grep -q 'testID="call-live-subtitle"' apps/mobile/components/calls/CallCard.tsx
grep -q 'testID="call-transcript-toggle"' apps/mobile/components/calls/CallCard.tsx
grep -q 'testID="call-transcript-drawer"' apps/mobile/components/calls/CallCard.tsx
test -f apps/mobile/components/composer/composer-call-controls.tsx
grep -q 'ComposerCallControls' apps/mobile/components/composer/thread-composer.tsx
grep -q 'export function sendTextToActiveRealtimeCall' apps/mobile/lib/calls/call-session.ts
grep -q 'sendRealtimeCallText(' apps/mobile/lib/thread/send/thread-send.ts
if grep -q 'useDeviceCalendar(botId, focused && !readOnly && !inGroup && !onCall)' apps/mobile/components/thread/thread-screen.tsx; then
  echo "::error::device calendar is disabled during calls again"
  exit 1
fi

# Stage 9 (up25/up26 cartoon avatars, Option D icon/splash, and avatar relay settings):
# animated 4-pose 3D cartoon avatars on pure white circular frames, disk-cached pack store with
# pending polling, Muse-style pastel user bubbles, auto-refresh on new bot creation, in-profile
# regenerate action, Option D white/blue Bot icon + light/dark splash, and Settings -> Models ->
# Avatar generation relay/model configuration with zh-CN/zh-TW translations.
test -f apps/mobile/lib/bots/avatar-packs.ts
test -f apps/mobile/lib/bots/avatar-config.ts
test -f apps/mobile/components/bots/character-avatar.tsx
test -f 'apps/mobile/app/(settings)/avatar-generation.tsx'
grep -q 'export function useAvatarPack(' apps/mobile/lib/bots/avatar-packs.ts
grep -q 'export async function regenerateAvatarPack(' apps/mobile/lib/bots/avatar-packs.ts
grep -q 'export function avatarPackUserBubble(' apps/mobile/lib/bots/avatar-packs.ts
grep -q 'export async function saveAvatarGenerationConfig(' apps/mobile/lib/bots/avatar-config.ts
grep -q 'export async function probeAvatarRelayModels(' apps/mobile/lib/bots/avatar-config.ts
grep -q 'backgroundColor: "rgb(255, 255, 255)"' apps/mobile/components/bots/character-avatar.tsx
grep -q 'CharacterAvatar' apps/mobile/components/bots/bot-avatar.tsx
grep -q 'CharacterAvatar' apps/mobile/components/animated-bot-avatar.tsx
grep -q 'avatarPackUserBubble' apps/mobile/components/thread/thread-screen.tsx
grep -q 'refreshAvatarPacks' apps/mobile/app/new-bot.tsx
grep -q 'regenerateAvatarPack' apps/mobile/app/bot-profile.tsx
grep -q 'testID="models-avatar-generation-row"' 'apps/mobile/app/(settings)/models.tsx'
grep -q 'name="avatar-generation"' 'apps/mobile/app/(settings)/_layout.tsx'
grep -q '"backgroundColor": "#FFFFFF"' apps/mobile/app.json
grep -q '"backgroundColor": "#0A0C10"' apps/mobile/app.json
grep -q 'msgstr "换个形象"' packages/i18n/locales/zh-CN/messages.po
grep -q 'msgstr "头像生成设置"' packages/i18n/locales/zh-CN/messages.po
# Stage 9.5 (up27 Pickle/Muse conversational multi-bubble cadence for casual bot prose):
test -f apps/mobile/lib/messages/conversational-bubbles.ts
grep -q 'export function splitConversationalBubbles(' apps/mobile/lib/messages/conversational-bubbles.ts
grep -q 'splitConversationalBubbles' apps/mobile/components/thread/message-bubble.tsx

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
