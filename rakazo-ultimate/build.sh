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
# blur, and 300 MiB files stream instead of Base64. Stage 7 made the phone behave against up13: a
# send that no longer says "正在发送…" once the server has it, a long model name that stays inside
# its chip, OpenAI-compatible defaults at the 1M window, a silent warm-up when a bot's chat opens,
# and no 300 MiB ceiling (files stream in bounded chunks at any size). Stage 8 made the phone obey
# up16: replies stream as they are written unless turned off, the helper controls the front desk
# gained are listed and named, and a helper's pushed step reaches the chat between snapshots.
# Stage 9 was the scene slots the server has had since up13: 快速解答, 代码与分析 and 高难任务 each
# run a model of their own (scenario:fast / scenario:code / scenario:heavy), with the effort that
# scene thinks at, and a scene left empty follows 主模型. Stage 3 removed that block when the 114
# server had no such RPC; the server has it now (models/scenarios), so the page shows the three
# slots again — in the official model page's own style, beside it, not instead of it.
# Stage 10 brought the realtime voice call up to the text chat's standard against the up19 server:
# the waveform and the avatar move on the mic's own PCM16 envelope, the call card docks under the
# self-drawn header instead of being clipped at a fixed 76 pt, the live caption keeps two lines with
# a transcript drawer under it, thumb-height mute and hang-up sit in the composer while a call is
# open, a message typed during a call goes into the live conversation instead of opening a new turn,
# and the device calendar stays connected for the call.
# Stage 11 merged the cartoon avatars onto stage 10: every bot gets a 4-pose 3D
# cartoon character on a pure white circular backdrop (`idle`, `happy`, `think`, `work` with
# headphones and a silver laptop) crossfading with breathing, a hop and tap-to-wave, a soft pastel
# tint on the person's own bubbles, a fresh pack right after a bot is created, a "New look" /
# 换个形象 button on the bot profile, the Option D Bot mark with its light and dark splash, and
# Settings -> Model -> 头像生成设置 (models-avatar-generation-row) for the relay model.
# Stage 12 merged the up27 conversational cadence onto stage 11: a bot's finished casual reply
# of 2–4 short plain beats is drawn as up to three stacked rounded bubbles joined at their inner
# corners (WeChat/Muse), while streaming text, long paragraphs, code, tables, headings,
# blockquotes, lists and bold section headers stay in one bubble.
# Stage 13 opened the album's videos beside its photos: the photo-library sheet
# filters for images and videos, and a picked video is copied out as the file the camera wrote it
# (QuickTime `.mov` with HEVC included, or MP4) and uploaded as that file, never decoded or
# re-encoded as a picture. A large video stays on disk and streams; the chat's file limit is the
# server's own.
# Stage 14 wired iOS Share Sheet support and frequent-bot suggestions into the client.
# Stage 15 bypassed build-time-only appleSharedContainers via live Mach-O App Group detection and
# universal SUBQUERY share activation.
# Stage 16 made single-Bundle-ID self-signed sharing bulletproof via native AppDelegate openURL
# capture, Documents/Inbox draining, _layout.tsx Linking listeners, and UIPasteboard fallback.
# Stage 17 fixed the self-cancelling `useIncomingShareImport` `useEffect` loop and stabilized share
# import dependencies.
# Stage 18 — this script — unifies per-bot foreground + background model & thinking controls in
# both Bot Settings (`bot-settings.tsx` + `bot-model.tsx`) and the chat composer model sheet
# (`chat-model.tsx` with `前台对话 | 后台任务` segmented switch, syncing React Query cache on save
# and displaying explicit `默认（中）` labels matching server `up31`), fixes composer placeholder
# overlap beside `ModelChip` (`minWidth: 0, overflow: "hidden"`), and fixes iOS Share Sheet
# top-row frequent-bot suggestions by decoding `.webp` 3D avatars via `ImageIO`
# (`CGImageSourceCreateWithURL` / `CGImageSourceCreateThumbnailAtIndex` + guaranteed PNG fallback),
# fixing 1-on-1 `INSendMessageIntent` (`speakableGroupName: nil`, `\.recipients`, `groupIdentifier`),
# and donating interactions from both `/share` and `ShareIntoViewController`.
# Stage 19 — this script — makes the Share Sheet top row debuggable on the owner's re-signed phone:
# donations follow Apple's documented conversation form (`speakableGroupName` named after the bot,
# its 3D picture bound to `\.speakableGroupName`, the bot also as recipient), every donation and the
# exact error iOS answers is logged, the share extension declares `NSUserActivityTypes` too, the
# `/share` picker donates with the bot's 3D face instead of the letter badge, and 设置 → 通用 →
# 分享推荐 shows the extension, intents, the entitlements the re-signer applied, the provisioning
# profile and the donation log, with one tap to donate every bot at once.
# Stage 20 — this script — upgrades client responsiveness, animation & reliability against up34:
# error retry parity (visibleRetry), send->working haptic dedup (1.8s), calmer 5s activity pacing
# & focus-gated Live Activity with 30m staleDate + 20m resume cleanup, queued offline bubble styling,
# immediate botId avatar-pack lookup (zero first-frame bubble flash), richer 3D avatar poses & 2.4s
# background done hold, subtle fade/slide multi-bubble beat reveal, live working Inbox preview,
# and ios.buildNumber 7.
# Stage 21 — this script — upgrades every 3D cartoon avatar into a continuous 120Hz UI-thread
# living character stage: 14 bespoke bot archetypes (cyber_coder, star_chief, mystic_oracle,
# xray_medic, sleuth_detective, quill_author, stage_presenter, power_coach, lucky_tycoon,
# gear_ops, gourmet_chef, jet_postman, memo_scribe, sunny_companion) with continuous 5-act
# multi-pose autonomous idle loops, distinct signature motion grooves, rotating SVG energy rings
# & 2.5D parallax floating props, live voice/work reactivity, 3-combo tap stunts, character
# metadata persistence in avatar-packs, and ios.buildNumber 8.
# Stage 22 — this script — syncs 28 upstream mobile PRs on top of Stage 21 (preserving 23e38e36
# native lockfiles & all Stage 1–21 customizations): testkit/Lingui test stand-ins (#8162/#8165),
# MCP/Skills UI & direct source presets matched to up41 (#7961/#8048/#8336/#8337/#8359/#8400/#8453/#8483),
# NativeSheet iOS 26 sheet height (#8391), header Save actions (#8401), expanded composer height reset (#8374),
# layout/keyboard/picker fixes (#7832/#7986/#8113/#8120/#8181/#8206/#8335/#8362), streaming byte caps (#8039),
# multi-step messaging guide (#8071), call playback speed control & 3s startup watchdog (#7714/#7843),
# saved-cursor resume & hot-path perf (#8445/#8458/#8468/#8485), and ios.buildNumber 9.
# Stage 23 — this script — fixes the iOS Lock Screen push notification 3D avatar bug (IMG_3419) &
# upgrades Group Chat UX end-to-end against server up42: NotificationService checks opportunistic
# App Group Library/Caches/rakazo-push-avatars/<safeBotId>.png (populated by RakazoShareBridge) and
# falls back to sender.avatarLarge ?? sender.avatar (4096-char budget), setting intent.sender image;
# P0 multi-bot concurrency/mention/helper-stop/handoff/LiveActivity/failedRuns/activity fixes; smart
# group routing (selectSmartGroupResponders + replyPolicy smart/lead/roundtable + notifyOnFinish),
# living 3D GroupSeats with green active ring, 24pt clustered speaker avatars, HandoffRelayCard,
# quick group mention strip, targeted ComposerReplyBar, Share Sheet group targets, and buildNumber 10.
# Stage 24 — this script — fixes the Build 10 launch crash (static react-native import in
# avatar-packs.ts so Metro never emits asyncRequire("react-native") -> NativeEventEmitter crash),
# completes Group Collab v2 against up43 (group charter instructions, restoreArchivedGroup, per-bot
# stopBotId, NotificationService speakableGroupName 3D avatar, thread pins, sequential autoSpeak,
# quick mode chip & Lead summary pill, group Share Sheet donations), elevates app-wide UI ergonomics
# & dark-mode legibility, fills 100% zh-CN/TW Lingui catalogs, and bumps ios.buildNumber to 11.
# Stage 25/26/27/28 — this script — fixes Build 10 launch crash + Group Collab v2, adds Duet XVF
# typography, fixes Dark->Light NativeInboxList header repaint (IMG_3426), adds Duet
# task-starter carousels with brand logos & reads disclosures (IMG_3427), adds 1:1
# Make Studio showreel + 11 recurring templates + MakeFlow live page editor + pinned tab bar +
# Now/Later operational Tasks hub (IMG_3428 / IMG_3429), Stage 28 completes AlarmKit
# fireAt/timer_start + pre-iOS 26 fallback, MakeFlow immediate chat launch/dedupe/undo,
# interactive Page preview, Tasks live alarms & inline instructions, full-height composer,
# and Stage 29 keeps the phone's connector socket alive across a background suspend (resume dials
# again instead of trusting a WebSocket iOS killed), asks a chat's opening read once more when the
# radio has just woken up (`thread-live.ts` `openingRead`), unifies every bot's chat into Claude
# Duet's palette (one terracotta bubble and one voice key for all bots, 16 pt at 400 by default,
# 87% bubbles, a solid foot fade under the composer and workspace bar), and adds the live
# Appearance panel (size 14–18, weights 300–700, text/bubble/voice colours, reset), and
# Stage 30 puts the bot column back to the page's full 96% by default — 87% left a strip of
# empty page down the right — and gives that same panel a 气泡宽度 choice (87 留白 / 92 适中 /
# 96 宽) that every bot's bubble, its choice and file cards and a call's card read as they draw,
# and Stage 31 adds 1:1 Claude Duet interactive `/task` sub-threads, 3 curved SVG stems,
# Swarm Mode (`🐝 蜂群`) command center + cluster cards, full-text quotes + folded `👍`,
# single-pill clean header + `≡` quick drawer, 13-domain brand badges, Make tap-to-pick,
# `[💻]` PiP + privacy curtain, 1/N approval wizard + reject notes, Monochrome voice disc,
# secret masking, and Memory screen resilience, with ios.buildNumber 18.
# One patch carries everything, so the built app is exactly the tree that was type-checked clean
# (`tsrs --noEmit`) and tested; see SYNC.md.
#
# The workflow only checks this branch out and calls this script, so a change here needs no
# workflow edit: push the branch and re-dispatch the run.
set -euxo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# The upstream tree this patch set was made against.
UPSTREAM="elie222/rakazo"
BASE="98484648"

# The server baked into the JS bundle (EXPO_PUBLIC_API_URL); the login screen can still point the
# app at another server at runtime.
export EXPO_PUBLIC_API_URL="${EXPO_PUBLIC_API_URL:-https://rakazo.163ll.com}"
export EXPO_NO_TELEMETRY=1
export CI=1

cd "$HERE"
rm -rf src
# Offline Linux gate uses the pinned upstream tree without partial-clone lazy fetch.
if [ "${SKIP_NATIVE:-}" = 1 ] && [ -n "${RAKAZO_UPSTREAM_MIRROR:-}" ]; then
  git clone --no-checkout --no-local "$RAKAZO_UPSTREAM_MIRROR" src
else
  git clone --filter=blob:none "https://github.com/${UPSTREAM}.git" src
fi
cd src
git checkout "$BASE"
test "$(git rev-parse HEAD)" = 98484648bca9f9ebc9216aafa77c4d0daed1a4ac
git log -1 --format='upstream %H %s'

# The whole client: identity, the self-drawn chat header, every feature of the fork with the
# stage-3 fixes, the stage-4 polish pass, the stage-5 corrections, the stage-6 up12 list, the
# stage-7 up13 list, the stage-8 up16 list, the stage-9 scene slots, the stage-10 up19 realtime
# voice call, the stage-11 cartoon avatars, the stage-12 up27 multi-bubble cadence, the
# stage-13 album videos, stage-14/15/16/17 iOS share sheet/Open-In/import fix, and stage-18
# unified per-bot foreground/background model+thinking controls, placeholder overlap fix, and
# WebP ImageIO Share Sheet suggestion fix, stage-19 Share Sheet suggestion diagnostics,
# stage-20 client polish & Live Activity reliability, stage-21 continuous 120Hz living 3D
# character choreography & 14 bespoke VFX archetypes, and stage-22 upstream perf/UX/playback
# speed/MCP-Skills sync, stage-23 extreme group chat UX & 3D push notification avatars, stage-24
# Group Collab v2 + Build 10 launch crash fix + app-wide UX & i18n polish, stage-25 Duet
# typography/warm-paper chat/seamless dark headers, stage-26 dark->light repaint fix +
# Duet starter carousels + 3-tab Tasks & 7-kind Make Studio speed-dial (build 13), and stage-27
# 1:1 Duet MakeFlow live page studio, 10 recurring templates, pinned tab bar, Now/Later tasks hub,
# interactive Page preview, live phone alarms, inline instructions, full-height composer (build 15),
# and stage-29 connector resume + wake retry + one chat appearance for every bot, and
# stage-30's 96% bot column with the panel's own 气泡宽度 (build 17), and
# stage-31's 1:1 Duet sub-threads, curved stems, native Swarm, G1–G10 gems & Memory fix (build 18), and
# stage-32's full 14-bee audit sweep (13 PNG paragraph brand icons, CRLF SSE, /task SSE/reconcile, [⊞ | ⓘ] separation, 1/N wizard, Make in-studio picker, PiP isolation, AlarmKit/Notifications/Share native fixes, Settings & Memory upgrades, build 19), and
# stage-33's full 1:1 Claude Duet transformation (direct-to-main-bot launch, 78%/22% warm-paper tree drawer, [⊞° | I] & searchable Duet settings, 5x8x6 manual avatar studio with 14 calligrapher actions, all 80 animated inline drawings, and 21 Duet PNG icons/splashes/lock-screen & Share Sheet medallions, build 20), and
# stage-34's Mosen 1.1.2 Cloud Computer & Remote Mac/Desktop stack (native 60fps H.264 RakazoRemoteScreen + 120Hz CADisplayLink RakazoRemoteTrackpad + persistent root PiP, Dark Cockpit & 中文直输/语音直落, Mac Companion Agent pairing & single-window portrait resize + physical yield, build 21), and
# stage-35's 1:1 Claude Duet polish + 12-bee audit sweep (48pt header [≡]/[⊞°|I] & 83% tree drawer with plate=false, living autonomous bot avatars + 3-stage tap-to-poke, 80 boiling-ink animated drawings + DuetWelcomeCard, instant sync cold-launch & direct /thread fast-path, pageSheet fix for blank /integrations & /new-bot sheets, per-beat excerpt quote, /task live SSE + Swarm/Make/in-app OAuth, and MRDP 19-byte scroll / [0x11, act, btn] / AlarmKit / LiveActivity native fixes, build 22), and
# stage-36's Pig Bot rebrand + Claude Duet 1:1 transcript polish (borderless /task lead ABOVE bot reply + curved stem + inline speech-bubble glyph, downward quote arc + borderless 1:1 quote card, natural unforced paragraph cadence up to 5 beats, ~2.6x living avatar motion amplitude, "Pig Bot" workspace/app display name & "主Bot", full user-visible Rakazo brand removal across settings/locales, and swipe-right in chat to open ChannelQuickDrawer, build 23), and
# stage-37's live foreground & background `/task` avatar action switching (`resolveAvatarToolHint` classifying search/read/computer/write/think/wait steps from `foregroundLiveLine ?? backgroundActivity.line` silently into `ChatHeaderBar -> ChatHeaderHero -> DuetLineAvatar` with `statusLabel={undefined}`, cyclic `BACKGROUND_WORK_CYCLE_MODES` fallback replacing single frozen `ambient`, and `autonomousLife` on all drawer bot avatars) + Cloud Computer & Personal Mac fullscreen zoom (`100%/150%/200%` & `适合窗口/填满窗口` + zoomed/filled panning across native `RakazoRemoteScreenView` `AVSampleBufferDisplayLayer` & fallback WebView, build 24), and
# stage-38's unified three-tier thread gesture mutex (`THREAD_SWIPE_COMMIT_DX = 44`, `THREAD_DRAWER_EDGE_BEZEL_WIDTH = 24`, eliminating `drawerTouchRef` / `startPageX.value <= 88` conflicts), 16-locale `NSAlarmKitUsageDescription`, 72 broken test repairs + `vitest.config.ts` stubs, and 8-package `tsrs` + 782-file Vitest JSON numeric floor hard gate (build 25), and
# stage-39's Batch 2 direct `<Svg>` avatar primitives + shared module clock + drawer viewport culling & unified `/task` SSE parser reuse + timeout/reconnect hardening (build 26), and
# stage-40's full UI/prompt i18n cleanup across ~105 mobile files + linguiZh removal + CallCard tool descriptors + third-party label + 17-locale strict compile + fallbackLocales:en + Fast-Path UI E2E harness (build 27), and
# stage-41's 1:1 Claude Duet (`Aibo.app` + `IMG_3547`) Light/Dark dual-theme Settings & Chat visual polish (Update button removal, `#F6F5F1`/`#FFFFFF` & `#141414`/`#21201F` white-card Settings with flat monochrome `DuetSwitch`, `#EAE8E2` Done pill, `sheetGrabberVisible`, `22pt` pill search bar & text-indented dividers, natural CJK `formatTimeUntil`, `20x20` `1.25pt` emerald/grey curved stems, `#F3CCBC` user bubble, clean `+` attach icon, bubble-following default voice disc, floating `⌄` & `🐝` clearance, and 260 original monoline hand-drawn creatures bringing total animated drawings to 340, build 28).
# stage-42's full-client 20-bee audit sweep & IMG_3551/IMG_3552 fixes (zero-thrash SSE & Frame-1 sync launch, PhoneConnector heartbeat/4002, 120Hz retainMap/retainSet streaming + UI-worklet swipe-to-reply + in-thread search + pinned bar, 32pt XVFMono fenced code blocks + duetPrismTheme + NativeMarkdownTable, /task subthread live SSE + SwarmBoardSheet + ChannelQuickDrawer fastMainBot fix, Routines includeActiveRuns + RunErrorSheet, Cloud Computer single screenUrl + privacy curtain, Live Activity rakazobot:// deep-link routing + showLocalWorkActivity waiting sync + bottom thread-takeover-banner, and 169 new zh-CN/zh-TW translations, build 29).
# Stage 43 binds screen actions and helper stops to the active run, routes approval to the owning
# chat, and reconciles resumed tasks, transient activity and tool outcomes on reconnect (build 30).
# Stage 44 adds per-bot native Codex, account-specific efforts and public run summaries (build 31).
# Stage 45 adds opt-in native background effort, independent service tiers and live work status (build 32).
# Stage 46 pins native relay models to their selected compatible connection (build 33).
# Stage 47 rebases the fork onto upstream 98484648, taking the contract package from the
# server's up82 tree (build 34).
# Stage 48 is stage 47 without upstream's Metro `inlineRequires: true`: Build 34 never left the
# launch screen on a phone (every cold start, 2026-12-16), the failure metro.config.js already
# recorded for this fork (build 35).
# Stage 49 measures where a cold start's time goes: launch marks sent once in the
# `x-rakazo-launch` header after the launch settles, and a simulator-only module profile
# (sim-launch-profile.sh) (build 36).
# Stage 51 keeps saved shape ids and shared animation clips on mobile. Web/Exact
# artwork lives behind the avatar-art subpath. No geometry solver ships.
git apply -v "$HERE/client-stage53-20261216.patch"
git apply -v "$HERE/client-stage54.patch"
git apply -v "$HERE/client-stage55.patch"
git apply -v "$HERE/client-stage56.patch"
git apply -v "$HERE/client-stage57.patch"
git apply -v "$HERE/client-stage58.patch"
git apply -v "$HERE/client-stage59.patch"
git apply -v "$HERE/client-stage60.patch"
git apply -v "$HERE/client-stage61.patch"
git apply -v "$HERE/client-stage62.patch"
# Stage 63 (Build 52) draws the chat transcript in a native UIKit module behind an Appearance switch.
git apply -v "$HERE/client-stage63.patch"
test -f apps/mobile/modules/rakazo-native-transcript/ios/RakazoTranscriptView.swift
test -f apps/mobile/modules/rakazo-native-transcript/ios/RakazoNativeTranscript.podspec
grep -q '"modules": \["RakazoNativeTranscriptModule"\]' apps/mobile/modules/rakazo-native-transcript/expo-module.config.json
grep -q 'rakazo.native-transcript' apps/mobile/lib/appearance/native-transcript-setting.ts
grep -q 'RakazoNativeTranscriptView' apps/mobile/lib/native/native-transcript.ts
# Stage 64 (Build 58) keeps the sending bubble inside the chat list under one clientNonce key
# through the server echo, eases sub-24pt receipt/capsule shifts, and hides the read receipt once
# the bot has answered.
git apply -v "$HERE/client-stage64.patch"
grep -q 'if (msg.role !== "user") return undefined;' apps/mobile/components/thread/thread-rows.tsx
grep -Fq 'key: `outbox:${attempt.clientNonce}`' apps/mobile/components/thread/thread-rows.tsx
grep -q 'store.sendKeys.get(item.message.seq)' apps/mobile/components/thread/thread-message-list.tsx
grep -q 'Math.abs(delta) < 0.5' apps/mobile/lib/thread/send/own-send-motion.ts
if grep -q 'SEND_SHIFT_MIN_PX' apps/mobile/lib/thread/send/own-send-motion.ts; then
  echo "::error::SEND_SHIFT_MIN_PX threshold returned"
  exit 1
fi
# Stage 65 (Build 59) aligns the sending bubble's row box with MessageRow (zero pixel shift
# when the send becomes read), adds the main-assistant + topic-channel UI (Home channel hub,
# drawer topic channels, new/edit/archive channel, assistant · channel header title, Memory
# center channel strip) with the 32 Duet channel glyphs, and probes up97 channels/* endpoints
# with the existing bots/* roster as the up96 fallback.
git apply -v "$HERE/client-stage65.patch"
grep -q 'export function outgoingMessageColumnLayout' apps/mobile/lib/messages/message-row-layout.ts
grep -q 'outgoingMessageColumnLayout({' apps/mobile/components/thread/failed-send-bubble.tsx
grep -q 'testID="failed-send-column"' apps/mobile/components/thread/failed-send-bubble.tsx
grep -q 'headerAdjacent ? 0 : layout.marginTop' apps/mobile/components/thread/failed-send-bubble.tsx
grep -q 'headerAdjacent: threadHeaderFloats() && displayMessages.length === 0' apps/mobile/components/thread/thread-rows.tsx
grep -q 'alignItems: "flex-end"' apps/mobile/components/thread/failed-send-bubble.tsx
test -f apps/mobile/components/thread/failed-send-bubble.test.tsx
test -f apps/mobile/lib/channels/channel-model.ts
test -f apps/mobile/lib/channels/channel-glyphs.ts
test -f apps/mobile/lib/channels/channel-api.ts
test -f apps/mobile/lib/channels/channel-themes.ts
test -f apps/mobile/lib/channels/channel-store.ts
test -f apps/mobile/lib/channels/use-channels.ts
# Stage 66 (Build 61) is the channels-only Build 60 work plus the Claude pill refinement: one
# New channel entry (header + in the drawer, no New Bot anywhere), every non-main channel drawn
# with its ChannelGlyphBadge (main 小猪包 keeps its pig avatar), the Aibo channel detail screen,
# compact single-line drawer rows, the #channel jump pill with a thin line icon and theme-colored
# curved tail, silent 14 pt send slots with an in-place read fade, and the chat header showing
# only the pig avatar (tap opens its settings) for the main channel or a compact badge + name
# pill for a topic channel (tap opens channel-settings).
git apply -v "$HERE/client-stage66.patch"
test -f apps/mobile/components/channels/channel-avatar.tsx
test -f apps/mobile/components/channels/channel-reference-pills.tsx
test -f apps/mobile/lib/channels/channel-references.ts
test -f apps/mobile/lib/channels/use-channel-appearance.ts
test -f packages/testkit/src/react-native-svg-test-stub.tsx
grep -q "export const CHANNEL_AVATAR" apps/mobile/components/channels/channel-avatar.tsx || grep -q "export const ChannelAvatar" apps/mobile/components/channels/channel-avatar.tsx
grep -q "CHANNEL_GLYPH_WASH_LINE_FALLBACK" apps/mobile/components/channels/channel-glyph-icon.tsx
grep -Fq "CHANNEL_REF_ARC_PATH = \"M 13 14 C 6.5 14, 1.5 19, 1.5 33\"" apps/mobile/components/channels/channel-reference-pills.tsx
grep -q "channel-jump-pill-" apps/mobile/components/channels/channel-reference-pills.tsx
grep -q "duet.elevatedCardSurface" apps/mobile/components/channels/channel-reference-pills.tsx
grep -q "testID=\"drawer-new-channel\"" apps/mobile/components/thread/channel-quick-drawer.tsx
grep -q "testID=\"drawer-settings\"" apps/mobile/components/thread/channel-quick-drawer.tsx
grep -q "drawer-main-channel" apps/mobile/components/thread/channel-quick-drawer.tsx
grep -q "Your main channel" apps/mobile/components/thread/channel-quick-drawer.tsx
grep -q "msgstr \"您的主频道\"" packages/i18n/locales/zh-CN/messages.po
grep -q "DRAWER_TREE_BRANCH_PATH = \"M 10 10 C 10 19, 14 22, 24 22\"" apps/mobile/components/thread/channel-quick-drawer.tsx
grep -q "drawer-tree-rail" apps/mobile/components/thread/channel-quick-drawer.tsx
! grep -q "headerAction" apps/mobile/components/thread/channel-quick-drawer.tsx
! grep -q "drawer-header-new-channel" apps/mobile/components/thread/channel-quick-drawer.tsx
! grep -q "Topic channels" apps/mobile/components/thread/channel-quick-drawer.tsx
! grep -q "TreeElbow" apps/mobile/components/thread/channel-quick-drawer.tsx
! grep -q "drawer-new-bot" apps/mobile/components/thread/channel-quick-drawer.tsx
grep -q "chat-header-channel-pill" apps/mobile/components/thread/header/chat-header-hero.tsx
grep -q "chat-title-channel-badge" apps/mobile/components/thread/header/chat-title-avatar.tsx
grep -q "channel-settings" apps/mobile/components/thread/header/chat-header-hero.tsx
grep -q "channel-settings" apps/mobile/components/thread/header/chat-header-title.tsx
grep -q "return channelName;" apps/mobile/lib/channels/channel-model.ts
grep -q "testID=\"channel-detail\"" apps/mobile/app/channel-settings.tsx
grep -q "channel-ask-input" apps/mobile/app/channel-settings.tsx
grep -q "channel-action-routine" apps/mobile/app/channel-settings.tsx
grep -q "testID=\"outgoing-sending-status\"" apps/mobile/components/thread/peer-receipt-line.tsx
! grep -q "Sending…" apps/mobile/components/thread/peer-receipt-line.tsx
grep -q "appearStyle" apps/mobile/components/thread/peer-receipt-line.tsx
grep -q "react-native-svg-test-stub" vitest.config.ts
grep -q "Channel details" packages/i18n/locales/zh-CN/messages.po
grep -q "channel-jump-pill" apps/mobile/components/channels/channel-reference-pills.test.tsx 2>/dev/null || true
test -f apps/mobile/lib/channels/channel-avatar.test.ts
test -f apps/mobile/lib/channels/channel-references.test.ts
test -f apps/mobile/lib/channels/channel-glyphs.test.ts
test -f apps/mobile/components/channels/channel-glyph-icon.tsx
test -f apps/mobile/components/channels/channel-glyph-badge.tsx
test -f apps/mobile/components/channels/channel-form.tsx
test -f apps/mobile/components/channels/main-channel-summary.tsx
test -f apps/mobile/app/new-channel.tsx
test -f apps/mobile/app/channel-settings.tsx
grep -q 'export const CHANNEL_GLYPH_NAMES' apps/mobile/lib/channels/channel-glyphs.ts
grep -q 'export const CHANNEL_GLYPHS' apps/mobile/lib/channels/channel-glyphs.ts
grep -q 'export function channelHeaderTitle' apps/mobile/lib/channels/channel-model.ts
grep -q 'export function parseChannelList' apps/mobile/lib/channels/channel-model.ts
grep -q 'export async function probeChannels' apps/mobile/lib/channels/channel-api.ts
grep -q 'channels/create' apps/mobile/lib/channels/channel-api.ts
grep -q 'bots/create' apps/mobile/lib/channels/channel-api.ts
grep -q 'memory/channelSummaries' apps/mobile/lib/channels/channel-api.ts
grep -q 'channelHeaderTitle' apps/mobile/components/thread/header/chat-header-title.tsx
grep -q 'testID="main-channel-summary"' apps/mobile/components/channels/main-channel-summary.tsx
grep -q 'MainChannelSummary' apps/mobile/app/index.tsx
grep -q 'drawer-new-channel' apps/mobile/components/thread/channel-quick-drawer.tsx

# Stage 67 (Build 62) — real-device polish: all 32x2 channel glyph paths normalized to absolute
# M/L/C/Z (no arcs so RNSVGPathParser never truncates), one shared server channel look across
# home cards / inbox rows / drawer / chat header / channel detail, topic-channel header capsule
# centred with the 48 pt glass buttons, channel instructions read from bots/get and edited in
# place, sub-channel settings hiding Soul / How other bots see it, tighter task connector arc,
# uncropped drawer group rows, persistent Documents artifact cache with offline open + sent-file
# capture + silent receive precache, stable outbox-echo row keys with no second scroll glide,
# RN streaming ink fade, and the remote-screen PiP / mini-window entries hidden.
git apply -v "$HERE/client-stage67.patch"
test -f apps/mobile/lib/artifacts/artifact-offline-cache.ts
test -f apps/mobile/lib/artifacts/artifact-prefetch.ts
grep -q "Build 62: every glyph path" apps/mobile/lib/channels/channel-glyphs.ts
grep -q "C86.77 51" apps/mobile/lib/channels/channel-glyphs.ts
! grep -Eq '"[Mm][^"]*[Aa]' apps/mobile/lib/channels/channel-glyphs.ts
grep -q "publishChannelLooks" apps/mobile/lib/channels/channel-store.ts
grep -q "rememberChannelLook" apps/mobile/lib/channels/channel-model.ts
grep -q "sendRowKeyForSeq" apps/mobile/components/thread/thread-message-list.tsx
grep -q "rememberSendRowKey" apps/mobile/lib/thread/send/own-send-motion.ts
grep -q "lastOwnSendAt" apps/mobile/lib/thread/scroll/thread-list-scroll.ts
grep -q "StreamingInkFade" apps/mobile/components/thread/reply-motion.tsx
grep -q "StreamingInkFade" apps/mobile/components/thread/message-bubble.tsx
grep -q "HEADER_BUTTON_TOP_OFFSET" apps/mobile/components/thread/header/chat-header-hero.tsx
grep -q "TopicChannelBadge" apps/mobile/components/thread/header/chat-header-hero.tsx
! grep -q "chat-header-minimize" apps/mobile/components/thread/header/chat-header-bar.tsx
grep -q "FLOATING_PIP_OVERLAYS_VISIBLE" apps/mobile/app/_layout.tsx
grep -q "FLOATING_PIP_OVERLAYS_VISIBLE ? <MiniWindow /> : null" apps/mobile/app/_layout.tsx
grep -q "channel-instructions-editor" apps/mobile/app/channel-settings.tsx
grep -q "bots/get" apps/mobile/app/channel-settings.tsx
! grep -q 'focus: "instructions"' apps/mobile/app/channel-settings.tsx
grep -q "isSubchannel" apps/mobile/app/bot-settings.tsx
grep -q "C 2.2 12.5 4.5 10.2 7.2 10.2" apps/mobile/components/thread/thread-connector-stem.tsx
grep -q "groupRow" apps/mobile/components/thread/channel-quick-drawer.tsx
grep -q "persistentPathsBase" apps/mobile/lib/artifacts/artifact-open.ts
grep -q "rememberSentArtifactBytes" apps/mobile/lib/thread/send/thread-feedback.ts
grep -q "precacheMessageArtifacts" apps/mobile/components/thread/thread-screen.tsx
grep -q '"version": "1.0.0"' apps/mobile/app.json
grep -q '"buildNumber": "62"' apps/mobile/app.json
# Stage 68 (Build 63) — C-line SQLite local store + resumable URLSession SSE (messages and
# channel roster cached on disk, offline paging), D-line layered Core Haptics (RakazoHaptics) and
# 14 Aibo .caf cues (7 AiboFeatureCore + 7 ClaudeVoice) with the tray/drawer/send spring rhythm,
# the Metal voice blob (RakazoVoiceBlob, ClaudeVoiceUI/default.metallib), standalone
# NativeLiveTextFade for RN streamed bubbles (no A-line transcript/bubble/tool-card files),
# realtime voice picker + start timeout, and the 1.0.0-only version label (build 63 stays internal).
git apply -v "$HERE/client-stage68.patch"
test -f apps/mobile/modules/rakazo-local-store/ios/RakazoLocalStoreModule.swift
test -f apps/mobile/modules/rakazo-local-store/ios/RakazoSSEClient.swift
test -f apps/mobile/lib/store/local-store.ts
test -f apps/mobile/lib/store/offline-read.ts
grep -q "subscribeNativeSSE" apps/mobile/lib/api/native-sse.ts
grep -q "readCachedThread" apps/mobile/lib/thread/thread-sync.ts
grep -q "readCachedOlderMessages" apps/mobile/lib/thread/thread-paging.ts
grep -q "readCachedRpc" apps/mobile/lib/channels/use-channels.ts
test -f apps/mobile/modules/rakazo-haptics/ios/RakazoHapticsModule.swift
grep -q "case trayOpen, drawerSlide" apps/mobile/modules/rakazo-haptics/ios/RakazoHapticsModule.swift
test -f apps/mobile/modules/rakazo-voice-blob/ios/VoiceBlobView.swift
test -f apps/mobile/modules/rakazo-voice-blob/ios/ClaudeVoiceUI/default.metallib
test -f apps/mobile/lib/native/voice-blob.ts
grep -q "VoiceBlobView" apps/mobile/components/calls/CallCard.tsx
test "$(ls apps/mobile/assets/sounds/aibo/*/*.caf | wc -l | tr -d ' ')" = "14"
grep -q "aibo/ClaudeVoice/toolApprovalNeeded.caf" apps/mobile/lib/sound-assets.ts
grep -q "aibo/AiboFeatureCore/answerReady.caf" apps/mobile/lib/sound-assets.ts
grep -q 'hapticSurface("trayOpen")' apps/mobile/components/composer-attach-tray.tsx
grep -q 'hapticSurface("drawerSlide")' apps/mobile/components/thread/thread-drawer.tsx
grep -q 'hapticSurface("sendFlight")' apps/mobile/components/composer/thread-composer.tsx
grep -q "if (NativeLiveTextFade)" apps/mobile/components/thread/reply-motion.tsx
grep -q "NativeLiveTextFade" apps/mobile/components/thread/message-bubble.tsx
! test -f apps/mobile/modules/rakazo-native-transcript/ios/RakazoBubbleCell.swift
! test -f apps/mobile/modules/rakazo-native-transcript/ios/Cards/RakazoToolCard.swift
grep -q "VOICE_CALL_START_TIMEOUT_MS" apps/mobile/lib/thread/thread-voice.ts
grep -q "voice/realtimeCatalog" "apps/mobile/app/(settings)/voice.tsx"
grep -q "realtime-voice-preference" "apps/mobile/app/(settings)/voice.tsx"
grep -q "loadRealtimeVoicePreference" apps/mobile/lib/realtime-voice.ts
grep -q '"version": "1.0.0"' apps/mobile/app.json
grep -q '"buildNumber": "63"' apps/mobile/app.json
! grep -q '(${build})' apps/mobile/lib/platform/app-version.ts
! grep -q 'task-live-step' apps/mobile/components/thread/special-message-card.tsx
grep -q 'ShimmerText' apps/mobile/components/thread/special-message-card.tsx
grep -q 'titleAccent' apps/mobile/components/thread/special-message-card.tsx
grep -q 'LinkPreviewCard' apps/mobile/components/thread/message-row.tsx
grep -q 'drawer-memory-center' apps/mobile/components/thread/channel-quick-drawer.tsx
grep -q 'ChannelGlyphBadge' apps/mobile/components/thread/channel-quick-drawer.tsx
grep -q 'memory-channel-section' 'apps/mobile/app/(settings)/memory.tsx'
grep -q 'fetchChannelSummaries' 'apps/mobile/app/(settings)/memory.tsx'
# Stage 69 (Build 64) — fixes the Build 63 crashes and polish: ChannelAvatar's useSyncExternalStore
# snapshot is the stable merged pref object (no Maximum update depth loop), the server's isMain
# flag syncs into the shared main-bot store and bot-profile passes isMain, task-left draws the
# same r = 11 quarter circle as quote-below, workingFooter sits in a fixed-height bottom slot,
# and Bailian qwen3.8 / qwen3.5 realtime models list only their supported voices with a Tina
# fallback for legacy Cherry / Ethan. Version goes to 1.0.1 (buildNumber 64).
git apply -v "$HERE/client-stage69.patch"
grep -q 'return currentPrefs()\[botId\];' apps/mobile/lib/channels/channel-store.ts
grep -q 'syncServerMainBot' apps/mobile/lib/main-bot.ts
grep -q 'useServerMainBotSync' apps/mobile/lib/main-bot-sync.ts
grep -q 'useServerMainBotSync();' apps/mobile/app/_layout.tsx
grep -q 'isMain={Boolean(bot.isMain)}' apps/mobile/app/bot-profile.tsx
test -f apps/mobile/lib/voice/realtime-voice-models.ts
grep -q 'QWEN_OMNI_35_38_VOICES' apps/mobile/lib/voice/realtime-voice-models.ts
grep -q 'resolveRealtimeVoice' apps/mobile/lib/realtime-voice.ts
grep -q 'QWEN_OMNI_FALLBACK_VOICE' apps/mobile/lib/voice/realtime-voice-models.ts
grep -q 'M 18 3 L 13 3 C 6.92 3 2 7.92 2 14 L 2 18' apps/mobile/components/thread/thread-connector-stem.tsx
grep -q 'WORKING_FOOTER_SLOT_HEIGHT' apps/mobile/components/thread/thread-message-list.tsx
grep -q 'paddingTop: bottomInset + 6' apps/mobile/components/thread/thread-message-list.tsx
test -f apps/mobile/lib/channels/channel-store.test.ts
test -f apps/mobile/components/channels/channel-avatar-store.test.tsx
grep -q '"version": "1.0.1"' apps/mobile/app.json
grep -q '"buildNumber": "64"' apps/mobile/app.json
# Stage 70 (Build 65) — iOS native APNs device token registration: push.ts reads the raw APNs
# hex device token with expo-notifications getDevicePushTokenAsync (normalized to lowercase
# 64–200 hex), sends it through notifications/registerPush so the server can deliver to
# api.sandbox.push.apple.com directly, never lets an Expo token failure block it, re-registers
# when the token rolls or the app returns to the foreground after notifications were allowed,
# and keeps Android on its Expo token. Version goes to 1.0.2 (buildNumber 65).
git apply -v "$HERE/client-stage70.patch"
grep -q 'getDevicePushTokenAsync' apps/mobile/lib/notifications/push.ts
grep -q 'normalizeApnsDeviceToken' apps/mobile/lib/notifications/push.ts
grep -Fq 'APNS_DEVICE_TOKEN = /^[0-9a-f]{64,200}$/' apps/mobile/lib/notifications/push.ts
grep -q 'notifications/registerPush' apps/mobile/lib/notifications/push.ts
grep -q 'addPushTokenListener' apps/mobile/lib/notifications/push.ts
grep -Fq 'hasSession && !onShareSelect) void registerPushToken' apps/mobile/app/index.tsx
grep -q 'normalizeApnsDeviceToken' apps/mobile/lib/notifications/push.test.ts
grep -Fq '"version": "1.0.2"' apps/mobile/app.json
grep -Fq '"buildNumber": "65"' apps/mobile/app.json
# Stage 71 (Build 66) — removes the send/reply completion haptics and sounds (send confirmation,
# answerReady, ask-card answer and the arrived-reply soft haptic), keeps press-time feedback,
# repairs the icon badge staying stale after reading (foreground generation retry + inbox recount),
# pins the permanent Pig Duet bundle id com.ingnez.pigduet and App Group group.com.ingnez.pigduet
# across the app and its extensions, and moves the version to 1.0.3 (buildNumber 66).
git apply -v "$HERE/client-stage71.patch"
! grep -q 'hapticSuccess' apps/mobile/lib/thread/send/thread-send.ts
! grep -q 'answerReady' apps/mobile/lib/thread/thread-live.ts
! grep -q 'hapticSuccess' apps/mobile/lib/thread/thread-answer.ts
! grep -q 'hapticArrival' apps/mobile/components/thread/thread-screen.tsx
grep -q 'hapticImpact();' apps/mobile/lib/thread/send/thread-send.ts
grep -q 'noteRunCompleted();' apps/mobile/lib/thread/thread-live.ts
grep -q 'inboxBadgeGenerationMatches' apps/mobile/lib/notifications/app-badge.ts
grep -q 'notifyInboxChanged' apps/mobile/lib/thread/thread-read.ts
grep -q 'setBadgeEpoch' apps/mobile/app/index.tsx
grep -Fq '"bundleIdentifier": "com.ingnez.pigduet"' apps/mobile/app.json
grep -Fq '"appGroupId": "group.com.ingnez.pigduet"' apps/mobile/app.json
grep -Fq 'com.ingnez.pigduet.widgets' apps/mobile/app.json
grep -Fq 'com.ingnez.pigduet.notifications' apps/mobile/app.json
grep -Fq 'com.ingnez.pigduet.expo-sharing-extension' apps/mobile/app.json
grep -Fq 'DEFAULT_APP_GROUP = "group.com.ingnez.pigduet"' apps/mobile/plugins/with-agent-notifications.js
grep -Fq '"version": "1.0.3"' apps/mobile/app.json
grep -Fq '"buildNumber": "66"' apps/mobile/app.json
# Stage 72 (Build 67) — aligns the chat top bar and channel drawer with Claude Duet: a thick soft
# top fade wash that covers the whole control row, equal-height round header controls with a single
# symmetric account circle and a 48 pt centred channel capsule, the Pig Duet serif drawer brand,
# hairline r=10 tree arcs, tinted line channel glyphs and an icon-aligned + New channel row; plus a
# 180 ms settle for small layout landings after the send window, a locked 56 pt working footer
# slot, and Live Activity / Dynamic Island upgrades (on-device timer, warm keyline, progress ring,
# voice waveform glow and a soft done check). Version goes to 1.0.4 (buildNumber 67).
git apply -v "$HERE/client-stage72.patch"
grep -q 'chatHeaderFrostStops' apps/mobile/components/thread/header/chat-header-frost.tsx
grep -q 'solidEnd' apps/mobile/components/thread/header/chat-header-bar.tsx
grep -q 'CHAT_HEADER_BUTTON_SIZE' packages/core/src/threads/chat-header-layout.ts
grep -q 'channelCapsule' apps/mobile/components/thread/header/chat-header-hero.tsx
grep -q 'DRAWER_BRAND' apps/mobile/components/thread/channel-quick-drawer.tsx
grep -q 'DRAWER_TREE_RAIL_WIDTH' apps/mobile/components/thread/channel-quick-drawer.tsx
grep -q 'C 8 17.52 12.48 22 18 22' apps/mobile/components/thread/channel-quick-drawer.tsx
grep -q 'SEND_SETTLE_MS' apps/mobile/lib/thread/send/own-send-motion.ts
grep -q 'SEND_SETTLE_MAX_SHIFT' apps/mobile/lib/thread/send/own-send-motion.ts
grep -q 'WORKING_FOOTER_SLOT_HEIGHT = 56' apps/mobile/components/thread/thread-message-list.tsx
grep -q 'WORKING_FOOTER_TALL_HEIGHT = 72' apps/mobile/components/thread/thread-message-list.tsx
grep -q 'LiveTimerText' apps/mobile/ios-widgets/RakazoWidgets.swift
grep -q 'keylineTint' apps/mobile/ios-widgets/RakazoWidgets.swift
grep -q 'keylineTint' apps/mobile/ios-widgets/WorkLiveActivity.swift
grep -q 'LiveDoneMark' apps/mobile/ios-widgets/WorkLiveActivity.swift
grep -q 'startedAt: Date? = nil' apps/mobile/modules/rakazo-notifications/ios/WorkActivityAttributes.swift
grep -q 'WorkActivityAttributes(startedAt: Date())' apps/mobile/modules/rakazo-notifications/ios/RakazoWorkActivities.swift
grep -Fq '"version": "1.0.4"' apps/mobile/app.json
grep -Fq '"buildNumber": "67"' apps/mobile/app.json
# Stage 73 (Build 68) — hardens the live chat stream and its fallback, and fixes Build 67's
# regressions: the top wash no longer hangs below the control row (no whitened message under the
# header), the Live Activity uses no indeterminate ProgressView and uses Text(start, style: .timer),
# the native SSE client never suspends the URLSession task mid-response, every return to active or
# a stalled active run reconciles the snapshot, and the typing dots breathe softly.
# Version goes to 1.0.5 (buildNumber 68).
git apply -v "$HERE/client-stage73.patch"
grep -q 'CHAT_HEADER_FROST_FOOT = 2' packages/core/src/threads/chat-header-layout.ts
grep -q 'solidEnd={compactWorkspace ? undefined : layout.buttonTop}' apps/mobile/components/thread/header/chat-header-bar.tsx
grep -q 'Text(start, style: .timer)' apps/mobile/ios-widgets/RakazoWidgets.swift
if grep -v '^[[:space:]]*///' apps/mobile/ios-widgets/RakazoWidgets.swift | grep -q 'ProgressView'; then
  echo "::error::Live Activity must not use indeterminate ProgressView"
  exit 1
fi
if grep -v '^[[:space:]]*///' apps/mobile/ios-widgets/WorkLiveActivity.swift | grep -q 'ProgressView'; then
  echo "::error::Live Activity must not use indeterminate ProgressView"
  exit 1
fi
grep -q 'stallWatchdog' apps/mobile/lib/thread/thread-live.ts
grep -q 'subscribeAppState' apps/mobile/lib/thread/thread-live.ts
grep -q 'foreground thread resync' apps/mobile/lib/thread/thread-live.ts
grep -q 'stalled thread resync' apps/mobile/lib/thread/thread-live.ts
grep -q 'ACTIVE_UNSUBSCRIBED_REFRESH_MS = 5_000' apps/mobile/lib/thread/refresh.ts
grep -q 'breathing' apps/mobile/components/thread/typing-beat.tsx
grep -q 'Build 68: never suspend the URLSession task' apps/mobile/modules/rakazo-local-store/ios/RakazoSSEClient.swift
grep -q 'LiveProgressRing' apps/mobile/ios-widgets/WorkLiveActivity.swift
grep -q 'LiveWorkingBar' apps/mobile/ios-widgets/WorkLiveActivity.swift
grep -Fq '"version": "1.0.5"' apps/mobile/app.json
grep -Fq '"buildNumber": "68"' apps/mobile/app.json
# Stage 74 (Build 69) — puts the real Aibo typefaces in place (Anthropic Sans Mobile static
# wght 300-700 slices + Italic under XVF, Anthropic Serif Mobile as XVFSerif for the drawer
# wordmark, JetBrains Mono untouched), wires the seven remaining Core Haptics surfaces
# (bubbleLift, cardSwipeAway, cardSwipeLater, cardPullSecond, deckLand, toolbarTap,
# approvalAppear — no send/reply completion haptics and no answerReady sound), polishes the
# typing dots with a soft spring wave and breathing, and roots out the long-background freeze:
# native SSE watchdog on its own queue, per-stream queues, a 35 s JS read timeout, foreground
# resync and large-gap cursor jumps, batched replay persistence with transient events skipped,
# throttled watch roster invalidation with Keychain off the main thread, cached App Group
# resolution and a LaunchWaitingRoom retry/home escape. Version goes to 1.0.6 (buildNumber 69).
git apply -v "$HERE/client-stage74.patch"
test -f apps/mobile/assets/fonts/xvf/XVF-Italic.ttf
test -f apps/mobile/assets/fonts/xvf/XVFSerif-Regular.ttf
test -f apps/mobile/assets/fonts/xvf/XVFSerif-Semibold.ttf
test -f apps/mobile/assets/fonts/xvf/XVFSerif-Italic.ttf
python3 - <<'PY'
import struct
def tables(path):
    with open(path, 'rb') as f:
        data = f.read()
    count = struct.unpack('>H', data[4:6])[0]
    out = {}
    for i in range(count):
        tag, _cs, off, length = struct.unpack('>4sIII', data[12 + i * 16:28 + i * 16])
        out[tag.decode('latin1')] = (off, length)
    return data, out
expect = {
    'XVF-Light.ttf': (300, 684), 'XVF-Regular.ttf': (400, 684), 'XVF-Medium.ttf': (500, 684),
    'XVF-Semibold.ttf': (600, 684), 'XVF-Bold.ttf': (700, 684), 'XVF-Italic.ttf': (400, 634),
    'XVFSerif-Regular.ttf': (400, 729), 'XVFSerif-Semibold.ttf': (600, 729),
    'XVFSerif-Italic.ttf': (400, 633),
}
for name, (weight, glyphs) in expect.items():
    data, t = tables('apps/mobile/assets/fonts/xvf/' + name)
    os2_off, _ = t['OS/2']
    fs = struct.unpack('>H', data[os2_off + 8:os2_off + 10])[0]
    usw = struct.unpack('>H', data[os2_off + 4:os2_off + 6])[0]
    maxp_off, _ = t['maxp']
    ng = struct.unpack('>H', data[maxp_off + 4:maxp_off + 6])[0]
    if fs != 0: raise SystemExit(f'{name}: fsType={fs} is not 0')
    if usw != weight: raise SystemExit(f'{name}: weight {usw} != {weight}')
    if ng != glyphs: raise SystemExit(f'{name}: glyphs {ng} != {glyphs}')
    if b'Anthropic' not in data and 'Anthropic'.encode('utf-16-be') not in data:
        raise SystemExit(f'{name}: not an Anthropic face')
print('Aibo fonts ok')
PY
grep -q '"version": "1.0.6"' apps/mobile/app.json
grep -q '"buildNumber": "69"' apps/mobile/app.json
grep -q 'XVF-Italic.ttf' apps/mobile/app.json
grep -q 'XVFSerif-Regular.ttf' apps/mobile/app.json
grep -q 'XVFSerif-Semibold.ttf' apps/mobile/app.json
grep -q 'fontFamily: "XVFSerif"' apps/mobile/components/thread/channel-quick-drawer.tsx
! grep -q 'fontFamily: "Georgia"' apps/mobile/components/thread/channel-quick-drawer.tsx
grep -q 'APP_SERIF_FONT_FAMILY = "XVFSerif"' apps/mobile/lib/app-font.ts
grep -q 'hapticSurfaceSafe("bubbleLift")' apps/mobile/components/messages/message-context-menu.tsx
grep -q 'hapticSurfaceSafe("toolbarTap")' apps/mobile/components/composer/thread-composer.tsx
grep -q 'hapticSurfaceSafe("cardSwipeAway")' apps/mobile/components/inbox/inbox-swipe-content.ios.tsx
grep -q 'hapticSurfaceSafe("cardSwipeLater")' apps/mobile/components/inbox/inbox-swipe-content.ios.tsx
grep -q 'hapticSurfaceSafe("deckLand")' apps/mobile/components/inbox/inbox-swipe-content.ios.tsx
grep -q 'hapticSurfaceSafe("cardPullSecond")' apps/mobile/components/thread/message-row.tsx
grep -q 'hapticSurfaceSafe("deckLand")' apps/mobile/components/thread/message-row.tsx
grep -q 'hapticSurfaceSafe("approvalAppear")' apps/mobile/lib/feedback/semantic-feedback.ts
! grep -q 'hapticSuccess' apps/mobile/lib/thread/send/thread-send.ts
! grep -q 'answerReady' apps/mobile/lib/thread/thread-live.ts
grep -q 'TYPING_BEAT' apps/mobile/lib/thread/work-mark-motion.ts
grep -q 'typingScale' apps/mobile/components/thread/typing-beat.tsx
grep -Fq 'return base * (1 + 0.22 * sin(wave * CGFloat.pi * 2))' apps/mobile/modules/rakazo-native-transcript/ios/RakazoWorkingMark.swift
grep -q 'rakazo.sse.watchdog' apps/mobile/modules/rakazo-local-store/ios/RakazoSSEClient.swift
! grep -q 'task.suspend()' apps/mobile/modules/rakazo-local-store/ios/RakazoSSEClient.swift
grep -q 'rakazo.sse.client' apps/mobile/modules/rakazo-local-store/ios/RakazoSSEModule.swift
grep -q 'READ_TIMEOUT_MS = 35_000' apps/mobile/lib/api/native-sse.ts
grep -q 'SSEStreamReadTimeout' apps/mobile/lib/api/native-sse.ts
grep -q 'calibratedCursor = Math.max(calibratedCursor, nextCursor)' apps/mobile/lib/thread/thread-live.ts
grep -q 'const refreshed = await refresh().catch' apps/mobile/lib/thread/thread-live.ts
grep -q 'applyRefreshedCursor(refreshed)' apps/mobile/lib/thread/thread-live.ts
grep -q 'calibrate resumed thread run' apps/mobile/lib/thread/thread-live.ts
grep -q 'TRANSIENT_TYPES' apps/mobile/lib/api/thread-platform.ios.ts
grep -q 'persistBatch' apps/mobile/lib/api/thread-platform.ios.ts
grep -q 'saveHistoryBatch' apps/mobile/lib/store/thread-history.ts
grep -q 'persistBatch' apps/mobile/lib/api/thread-order.ts
grep -q 'onEvents' apps/mobile/lib/api/native-sse.ts
grep -q 'ROSTER_WATCH_MIN_INTERVAL_MS' apps/mobile/lib/api/roster-signals.ts
grep -q 'watchKeychainQueue' apps/mobile/native/watch/WatchRelay.swift
grep -q 'appGroupCache' apps/mobile/modules/rakazo-notifications/ios/RakazoShareBridge.swift
grep -q 'launch-waiting-room-retry' apps/mobile/components/launch/launch-waiting-room.tsx
grep -q 'VERIFY_RETRY_MS' apps/mobile/app/thread.tsx
# Stage 75 (Build 70) — real-device fixes after Build 69: the Live Activity and Dynamic Island
# return to the Build 66 clean rendering base (no AnyView, no Text timer, no fixedSize, no layer
# shadows, no card glow; the island carries the pig mark left and a calm orange-white trimmed ring
# right), the chat header gets a native UIBlurEffect backdrop masked to fade out by the button
# row's bottom edge (never over a message below the controls) with clearer Liquid Glass buttons,
# and the typing beat is bigger and bouncier (7.2 pt lift, 880 ms period, 0.26 spring scale,
# 0.30-0.92 ink) in both RN and the native mark. Version goes to 1.0.7 (buildNumber 70).
git apply -v "$HERE/client-stage75.patch"
grep -q 'RakazoHeaderBlurView' apps/mobile/modules/rakazo-native-transcript/ios/RakazoHeaderBlurView.swift
grep -q 'UIVisualEffectView' apps/mobile/modules/rakazo-native-transcript/ios/RakazoHeaderBlurView.swift
grep -q 'CAGradientLayer' apps/mobile/modules/rakazo-native-transcript/ios/RakazoHeaderBlurView.swift
grep -q 'RakazoHeaderBlurView' apps/mobile/modules/rakazo-native-transcript/ios/RakazoNativeTranscriptModule.swift
grep -q 'NativeHeaderBlur' apps/mobile/lib/native/native-transcript.ts
grep -q 'NativeHeaderBlur' apps/mobile/components/thread/header/chat-header-frost.tsx
grep -q 'layout.buttonTop + BUTTON' apps/mobile/components/thread/header/chat-header-bar.tsx
grep -q 'variant="clear"' apps/mobile/components/thread/header/chat-header-bar.tsx
grep -q 'variant="clear"' apps/mobile/components/thread/header/chat-header-hero.tsx
grep -q 'variant?: "regular" | "clear"' apps/mobile/components/native/glass-surface.tsx
grep -q 'variant' apps/mobile/components/native/glass-surface.ios.tsx
grep -q 'struct LiveProgressRing' apps/mobile/ios-widgets/RakazoWidgets.swift
grep -q '.trim(from: 0, to: 0.32)' apps/mobile/ios-widgets/RakazoWidgets.swift
grep -q 'LiveProgressRing(size: 15)' apps/mobile/ios-widgets/WorkLiveActivity.swift
if grep -v '^[[:space:]]*///' apps/mobile/ios-widgets/WorkLiveActivity.swift | grep -qE 'AnyView|fixedSize|style: \.timer|liveCardGlow|\.shadow\(|LiveTimerText|LiveWorkingBar'; then
  echo "::error::WorkLiveActivity must stay on the Build 66 clean rendering base"
  exit 1
fi
if grep -v '^[[:space:]]*///' apps/mobile/ios-widgets/RakazoWidgets.swift | grep -qE 'liveCardGlow|glowingAppMark|\.shadow\(|style: \.timer|LiveTimerText|LiveWorkingBar|LiveDoneMark'; then
  echo "::error::RakazoWidgets must stay on the Build 66 clean rendering base"
  exit 1
fi
! grep -q 'startedAt' apps/mobile/modules/rakazo-notifications/ios/WorkActivityAttributes.swift
! grep -q 'startedAt' apps/mobile/modules/rakazo-notifications/ios/RakazoWorkActivities.swift
grep -q 'WorkActivityAttributes()' apps/mobile/modules/rakazo-notifications/ios/RakazoWorkActivities.swift
grep -q 'periodMs: 880' apps/mobile/lib/thread/work-mark-motion.ts
grep -q 'liftHeight: 7.2' apps/mobile/lib/thread/work-mark-motion.ts
grep -q 'scaleGain: 0.26' apps/mobile/lib/thread/work-mark-motion.ts
grep -q 'opacityMin: 0.3' apps/mobile/lib/thread/work-mark-motion.ts
grep -q 'opacityMax: 0.92' apps/mobile/lib/thread/work-mark-motion.ts
grep -q 'TYPING_BEAT.periodMs' apps/mobile/components/thread/duet-status-line.tsx
grep -Fq 'return base * (1 + 0.26 * sin(wave * CGFloat.pi * 2))' apps/mobile/modules/rakazo-native-transcript/ios/RakazoWorkingMark.swift
grep -q 'duration: 0.88' apps/mobile/modules/rakazo-native-transcript/ios/RakazoWorkingMark.swift
grep -q 'isRemovedOnCompletion = false' apps/mobile/modules/rakazo-native-transcript/ios/RakazoWorkingMark.swift
grep -Fq '"version": "1.0.7"' apps/mobile/app.json
grep -Fq '"buildNumber": "70"' apps/mobile/app.json
# Stage 76 (Build 71) keeps scrolling text soft behind the chat controls in both themes.
# The native material stays at full strength through the centre of the button row.
activity_files=$(shasum -a 256 apps/mobile/ios-widgets/{RakazoWidgets,WorkLiveActivity}.swift \
  apps/mobile/modules/rakazo-notifications/ios/{WorkActivityAttributes,RakazoWorkActivities}.swift)
git apply -v "$HERE/client-stage76.patch"
printf '%s\n' "$activity_files" | shasum -a 256 -c -
grep -Fq '"version": "1.0.8"' apps/mobile/app.json
grep -Fq '"buildNumber": "71"' apps/mobile/app.json
grep -Fq 'UIBlurEffect(style: .systemChromeMaterial)' apps/mobile/modules/rakazo-native-transcript/ios/RakazoHeaderBlurView.swift
grep -Fq 'buttonTop + CHAT_HEADER_BUTTON_SIZE' apps/mobile/components/thread/header/chat-header-frost.tsx
grep -Fq 'fadeStart={rowOffset(0.5)}' apps/mobile/components/thread/header/chat-header-frost.tsx
grep -Fq 'variant: "regular"' apps/mobile/components/native/glass-surface.ios.tsx
if grep -Fq 'variant="clear"' apps/mobile/components/thread/header/chat-header-{bar,hero}.tsx; then
  echo "::error::Chat header controls must keep regular Liquid Glass"
  exit 1
fi
if grep -Eq 'hapticSuccess|hapticArrival|answerReady' apps/mobile/lib/thread/{send/thread-send,thread-answer,thread-live}.ts \
    apps/mobile/components/thread/thread-screen.tsx apps/mobile/lib/{feedback/semantic-feedback,sound-names}.ts; then
  echo "::error::A send or reply completion cue returned"
  exit 1
fi
# Verify the linked entry points in the compiled libraries before running the native build.
python3 - <<'PY'
from pathlib import Path
from struct import unpack_from

def check_library(path, count, vertex, fragment):
    data = Path(path).read_bytes()
    size, table = unpack_from("<QQ", data, 16)
    if data[:4] != b"MTLB" or size != len(data) or unpack_from("<I", data, table)[0] != count:
        raise SystemExit(f"Invalid Metal library: {path}")
    for kind, name in enumerate((vertex, fragment)):
        entry = name.encode() + b"\0"
        record = b"NAME" + len(entry).to_bytes(2, "little") + entry + b"TYPE\x01\x00" + bytes([kind])
        if record not in data:
            raise SystemExit(f"Missing compiled function {name} in {path}")

check_library("apps/mobile/modules/rakazo-native-transcript/ios/AiboFeatureCore/default.metallib",
              19, "aiboMascotVertex", "aiboTaskWavesFragment")
check_library("apps/mobile/modules/rakazo-voice-blob/ios/ClaudeVoiceUI/default.metallib",
              2, "voiceVisualizerVertexShader", "voiceVisualizerFragmentShader")
PY
# Stage 77 (Build 72) merges the Build 72 polish line (softer chat header, smoother replies,
# board widget, offline text/voice queue and the Open Main Channel shortcut) with the Cloud
# Computer trackpad and mouse controls, and renames the home-screen display name to Pig Duet.
# Version goes to 1.0.9 (buildNumber 72).
activity_files_b72=$(shasum -a 256 apps/mobile/ios-widgets/{RakazoWidgets,WorkLiveActivity}.swift \
  apps/mobile/modules/rakazo-notifications/ios/{WorkActivityAttributes,RakazoWorkActivities}.swift)
git apply -v "$HERE/client-stage77.patch"
printf '%s\n' "$activity_files_b72" | shasum -a 256 -c -
grep -Fq '"version": "1.0.9"' apps/mobile/app.json
grep -Fq '"buildNumber": "72"' apps/mobile/app.json
grep -Fq '"CFBundleDisplayName": "Pig Duet"' apps/mobile/app.json
grep -Fq '"name": "Rakazo"' apps/mobile/app.json
if grep -Fq '"CFBundleDisplayName": "Pig Bot"' apps/mobile/app.json; then
  echo "::error::the home-screen display name must be Pig Duet"
  exit 1
fi
grep -Fq 'UIBlurEffect(style: .systemChromeMaterial)' apps/mobile/modules/rakazo-native-transcript/ios/RakazoHeaderBlurView.swift
grep -Fq 'function headerFrostStops' apps/mobile/components/thread/header/chat-header-frost.tsx
grep -Fq 'const steps = 24;' apps/mobile/components/thread/header/chat-header-frost.tsx
grep -Fq 'maskStops={stops}' apps/mobile/components/thread/header/chat-header-frost.tsx
grep -Fq 'stopOpacity={stop.wash}' apps/mobile/components/thread/header/chat-header-frost.tsx
grep -Fq 'variant="clear"' apps/mobile/components/thread/header/chat-header-bar.tsx
grep -Fq 'variant="clear"' apps/mobile/components/thread/header/chat-header-hero.tsx
test -f apps/mobile/components/computers/remote-mouse-bar.tsx
test -f apps/mobile/components/computers/use-remote-pointer.ts
test -f apps/mobile/lib/computers/remote-pointer.ts
test -f apps/mobile/lib/computers/computer-pointer-bridge.ts
! test -f apps/mobile/lib/computer-trackpad.ts
grep -Fq 'export function RemoteMouseBar(' apps/mobile/components/computers/remote-mouse-bar.tsx
grep -Fq 'export function createRemotePointer(' apps/mobile/lib/computers/remote-pointer.ts
grep -Fq 'import { RemoteMouseBar } from "./remote-mouse-bar";' apps/mobile/components/computers/computer-remote-window.tsx
grep -Fq 'export function hasSavedUnsentSends(): boolean' apps/mobile/lib/thread/send/outbox-disk.ts
grep -Fq 'export type PendingVoiceClip = {' apps/mobile/lib/composer/composer-dictation.ts
grep -Fq 'Will retry automatically' apps/mobile/components/thread/failed-send-bubble.tsx
grep -Fq 'struct OpenMainChannelIntent: AppIntent' apps/mobile/ios-intents/RakazoIntents.swift
grep -Fq 'rakazobot://main-channel' apps/mobile/ios-intents/RakazoIntents.swift
grep -Fq '打开 Pig Duet 看任务卡。' apps/mobile/ios-widgets/RakazoBoardWidget.swift
grep -Fq 'DEFAULT_APP_GROUP = "group.com.ingnez.pigduet"' apps/mobile/plugins/with-agent-notifications.js
test -f apps/mobile/modules/rakazo-native-transcript/ios/AiboFeatureCore/default.metallib
test -f apps/mobile/modules/rakazo-voice-blob/ios/ClaudeVoiceUI/default.metallib
test "$(ls apps/mobile/assets/sounds/aibo/*/*.caf | wc -l | tr -d ' ')" = "14"
if grep -Eq 'hapticSuccess|hapticArrival|answerReady' apps/mobile/lib/thread/{send/thread-send,thread-answer,thread-live}.ts \
    apps/mobile/components/thread/thread-screen.tsx apps/mobile/lib/{feedback/semantic-feedback,sound-names}.ts; then
  echo "::error::A send or reply completion cue returned"
  exit 1
fi
# Stage 78 (Build 73 -> Build 74 / Pig Duet 1.1.0) carries the complete Build 73 polish line
# (native micro-interactions, pure-paper chat header gradient IMG_3881, restored Build 72 outgoing
# message animation on both iOS lists, Home Screen Quick Actions, voice playback speed with
# collapsible transcripts, on-demand cloud clipboard and workspace file transfer, offline English
# pronunciation, channel avatar/theme persistence, remote-desktop Chinese IME commits, smoother
# low-speed trackpad motion with paced writes, no host-less black-screen Picture in Picture, and
# per-card photo retry) plus the Build 74 "Pig Code" release: the four-tab workspace capsule
# (Chat / Tasks / Pig Code / Create) with a standalone cloud-computer accessory circle, the
# bridge-aware Pig Code pane with quota rings, the settings top frost with the "{count} 个可用"
# skills copy, the Chinese Bot->频道 sweep, and each channel's glyph and theme in task messages
# and handoffs. Version goes to 1.1.0 (buildNumber 74).
activity_files_b73=$(shasum -a 256 apps/mobile/ios-widgets/{RakazoWidgets,WorkLiveActivity}.swift \
  apps/mobile/modules/rakazo-notifications/ios/{WorkActivityAttributes,RakazoWorkActivities}.swift)
git apply -v "$HERE/client-stage78.patch"
printf '%s\n' "$activity_files_b73" | shasum -a 256 -c -
grep -Fq '"version": "1.1.0"' apps/mobile/app.json
grep -Fq '"buildNumber": "74"' apps/mobile/app.json
grep -Fq '"CFBundleDisplayName": "Pig Duet"' apps/mobile/app.json
grep -Fq '"name": "Rakazo"' apps/mobile/app.json
if grep -Fq '"CFBundleDisplayName": "Pig Bot"' apps/mobile/app.json; then
  echo "::error::the home-screen display name must be Pig Duet"
  exit 1
fi
grep -Fq 'channelGlyph?: unknown' apps/mobile/lib/channels/channel-model.ts
grep -Fq 'channelTheme?: unknown' apps/mobile/lib/channels/channel-model.ts
grep -Fq 'channelTheme: input.theme' apps/mobile/lib/channels/channel-api.ts
test -f apps/mobile/modules/rakazo-remote-screen/ios/RakazoRemoteKeyboardModule.swift
grep -Fq 'setMarkedText' apps/mobile/modules/rakazo-remote-screen/ios/RakazoRemoteKeyboardModule.swift
grep -Fq 'RakazoRemoteKeyboardModule' apps/mobile/modules/rakazo-remote-screen/expo-module.config.json
test -f apps/mobile/modules/rakazo-remote-screen/ios/RemoteTrackpad.swift
grep -Fq 'struct TrackpadAcceleration' apps/mobile/modules/rakazo-remote-screen/ios/RemoteTrackpad.swift
grep -Fq '1.05 + 0.95' apps/mobile/modules/rakazo-remote-screen/ios/RemoteTrackpad.swift
grep -Fq 'nextSendAt = now + 0.008' apps/mobile/modules/rakazo-remote-screen/ios/RemoteTrackpad.swift
grep -Fq 'static let interval: TimeInterval = 0.16' apps/mobile/modules/rakazo-remote-screen/ios/RemoteTrackpad.swift
test -f apps/mobile/lib/computers/pointer-speed.ts
grep -Fq 'pointerSpeedOptions' apps/mobile/lib/computers/pointer-speed.ts
test -f apps/mobile/lib/computers/remote-pip.ts
grep -Fq 'FLOATING_PIP_OVERLAYS_VISIBLE = false' apps/mobile/lib/computers/remote-pip.ts
grep -Fq 'let hasHost = hasPipHost' apps/mobile/modules/rakazo-remote-screen/ios/RakazoRemoteSessionManager.swift
grep -Fq 'registerRetry' apps/mobile/components/image-card-stack.tsx
grep -Fq 'Image failed to load. Tap to retry.' apps/mobile/components/image-card-stack.tsx
test -f apps/mobile/modules/rakazo-native-transcript/ios/RakazoSendFlight.swift
grep -Fq 'final class RakazoSendFlight' apps/mobile/modules/rakazo-native-transcript/ios/RakazoSendFlight.swift
test -f apps/mobile/lib/platform/quick-actions.ts
grep -Fq 'export type QuickAction' apps/mobile/lib/platform/quick-actions.ts
test -f apps/mobile/modules/rakazo-voice-chat/ios/RakazoQuickActionsModule.swift
grep -Fq 'takeQuickAction' apps/mobile/modules/rakazo-voice-chat/ios/RakazoQuickActionsModule.swift
grep -Fq 'export function SpeechRateButton(' apps/mobile/components/voice/speech-rate-button.tsx
test -f apps/mobile/components/media/audio-transcript.tsx
grep -Fq 'export const AudioTranscript' apps/mobile/components/media/audio-transcript.tsx
test -f apps/mobile/lib/computers/computer-clipboard.ts
grep -Fq 'export const COMPUTER_CLIPBOARD_LIMIT' apps/mobile/lib/computers/computer-clipboard.ts
test -f apps/mobile/lib/computers/computer-files.ts
grep -Fq 'export class ComputerFileTooLargeError' apps/mobile/lib/computers/computer-files.ts
test -f apps/mobile/components/computers/computer-files-sheet.tsx
grep -Fq 'buttonCenter: number' apps/mobile/components/thread/header/chat-header-frost.tsx
grep -Fq '<ChatHeaderFrost buttonCenter={buttonsTop + BUTTON / 2} height={headerHeight} />' apps/mobile/components/thread/header/chat-header-bar.tsx
! test -f apps/mobile/components/thread/scroll-to-bottom-button.ios.tsx
! test -f apps/mobile/components/thread/scroll-to-bottom-button-fallback.tsx
test -f docs/native-full/BUILD_73.md
test -f apps/mobile/modules/rakazo-pronunciation/ios/RakazoPronunciationModule.swift
grep -Fq 'AVSpeechSynthesizer()' apps/mobile/modules/rakazo-pronunciation/ios/RakazoPronunciationModule.swift
grep -Fq 'language == "en-US" || language == "en-GB"' apps/mobile/modules/rakazo-pronunciation/ios/RakazoPronunciationModule.swift
grep -Fq 'AVSpeechUtteranceDefaultSpeechRate * (rate == 0.75 ? 0.75 : 1)' apps/mobile/modules/rakazo-pronunciation/ios/RakazoPronunciationModule.swift
test -f apps/mobile/modules/rakazo-pronunciation/expo-module.config.json
grep -Fq 'RakazoPronunciationModule' apps/mobile/modules/rakazo-pronunciation/expo-module.config.json
test -f apps/mobile/lib/voice/english-pronunciation.ts
grep -Fq 'export type PronunciationEngine' apps/mobile/lib/voice/english-pronunciation.ts
grep -Fq 'export function createPronunciationPreference' apps/mobile/lib/voice/english-pronunciation.ts
test -f apps/mobile/components/thread/english-pronunciation.tsx
grep -Fq 'export function useEnglishPronunciation(' apps/mobile/components/thread/english-pronunciation.tsx
grep -Fq 'useEnglishPronunciation' apps/mobile/components/thread/message-row.tsx
grep -Fq 'msgstr "英语发音"' packages/i18n/locales/zh-CN/messages.po
# Build 74 — Pig Code workspace: four-tab capsule, standalone cloud-computer accessory, bridge tasks and quota rings.
test -f packages/contracts/src/coding/pig-code.ts
test -f apps/mobile/lib/pig-code/model.ts
test -f apps/mobile/lib/pig-code/client.ts
test -f apps/mobile/components/pig-code/pig-code-pane.tsx
grep -Fq 'export function PigCodePane(' apps/mobile/components/pig-code/pig-code-pane.tsx
grep -Fq 'export function QuotaCards(' apps/mobile/components/pig-code/quota-cards.tsx
grep -Fq 'export function CodeThreadSheet(' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq 'export function remainingQuotas(' apps/mobile/lib/pig-code/model.ts
grep -Fq 'export function activeThreads(' apps/mobile/lib/pig-code/model.ts
grep -Fq 'export const pigCodeApi = {' apps/mobile/lib/pig-code/client.ts
grep -Fq 'import { PigCodePane } from "../pig-code/pig-code-pane";' apps/mobile/components/thread/thread-screen.tsx
grep -Fq '<PigCodePane' apps/mobile/components/thread/thread-screen.tsx
grep -Fq 'export type ThreadWorkspaceTab = "chat" | "tasks" | "code" | "make" | `page:${string}`;' apps/mobile/components/thread/thread-workspace-bar.tsx
grep -Fq '{ tab: "code", icon: "code", label: t`Pig Code`, onPress: onPressCode }' apps/mobile/components/thread/thread-workspace-bar.tsx
grep -Fq 'shape="capsule"' apps/mobile/components/thread/thread-workspace-bar.tsx
grep -Fq 'shape="circle"' apps/mobile/components/thread/thread-workspace-bar.tsx
grep -Fq 't`Cloud computer`' apps/mobile/components/thread/thread-workspace-bar.tsx
grep -Fq '<ChatGlyph name="computer"' apps/mobile/components/thread/thread-workspace-bar.tsx
# Build 74 — settings top frost, "{count} 个可用" skills copy and the Chinese channel wording sweep.
test -f apps/mobile/components/settings/settings-header-frost.tsx
grep -Fq 'export function SettingsHeaderFrost()' apps/mobile/components/settings/settings-header-frost.tsx
grep -Fq 'backgroundColor={native.groupedPage}' apps/mobile/components/settings/settings-header-frost.tsx
grep -Fq 'SettingsHeaderFrost />' 'apps/mobile/app/(settings)/_layout.tsx'
grep -Fq 'useState<number | null>(null)' apps/mobile/app/bot-settings.tsx
grep -Fq 't`${ph({ count: skillsCount })} available`' apps/mobile/app/bot-settings.tsx
grep -Fq 'stopColor={backgroundColor ?? tokens.background}' apps/mobile/components/thread/header/chat-header-frost.tsx
grep -Fq 'msgstr "{count} 个可用"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "此频道未启用 {names}"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "允许当前频道使用"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "已连接，当前频道未启用"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "此频道还没有连接这一类服务。"' packages/i18n/locales/zh-CN/messages.po
# Build 74 — every channel's glyph and theme in task messages and handoffs.
grep -Fq 'bot?: MobileBot;' apps/mobile/components/channels/channel-avatar.tsx
grep -Fq 'const row = bot && serverChannelLook(bot);' apps/mobile/components/channels/channel-avatar.tsx
grep -Fq '<ChannelAvatar bot={candidate} size={36} />' apps/mobile/components/tasks/task-subthread-screen.tsx
grep -Fq 'bot={author}' apps/mobile/components/tasks/task-subthread-screen.tsx
grep -Fq 'bot={from.bot}' apps/mobile/components/thread/message-bubble.tsx
grep -Fq 'bot={to.bot}' apps/mobile/components/thread/message-bubble.tsx
grep -Fq 'bot={bot}' apps/mobile/components/tasks/swarm-board-sheet.tsx
# Stage 79 (Build 75 / Pig Duet 1.1.1) — real progressive frosted chat header (soft translucent
# paper + native blur, no opaque white band), floating transparent bottom fade, removal of the
# automatic pronunciation capsule under bubbles, hidden finished reasoning-summary fold row,
# compact localized shell approval card, compact link preview card, quieter task progress label,
# peer-chat frost + channel glyph avatars, and the complete Pig Code workspace: new-task sheet
# with per-agent models, reasoning/service tier/cyber access/runtime options, accounts sheet
# with sign-in status and authorization link/code, thread archive with confirmation, and the
# up108 bridge contract alignment (real option ids in options, connected flag, top-level
# allowedRuntimeModes). Version goes to 1.1.1 (buildNumber 75).
git apply -v "$HERE/client-stage79.patch"
grep -Fq '"version": "1.1.1"' apps/mobile/app.json
grep -Fq '"buildNumber": "75"' apps/mobile/app.json
grep -Fq '"CFBundleDisplayName": "Pig Duet"' apps/mobile/app.json
# Build 75 — progressive translucent header frost (never an opaque wash).
test -f apps/mobile/components/thread/header/chat-header-frost.tsx
grep -Fq 'const TOP_WASH = 0.66;' apps/mobile/components/thread/header/chat-header-frost.tsx
grep -Fq 'const TOP_BLUR = 0.9;' apps/mobile/components/thread/header/chat-header-frost.tsx
if grep -Fq 'const TOP_WASH = 1' apps/mobile/components/thread/header/chat-header-frost.tsx; then
  echo "::error::the chat header frost must never paint an opaque band"
  exit 1
fi
grep -Fq 'solid' apps/mobile/components/settings/settings-header-frost.tsx
grep -Fq 'let sorted = maskStops' apps/mobile/modules/rakazo-native-transcript/ios/RakazoHeaderBlurView.swift
# Build 75 — floating transparent bottom fade (no opaque block under the composer).
grep -Fq '{ offset: "1", opacity: 0.78 },' apps/mobile/components/thread/thread-edge-fade.tsx
if grep -Fq '{ offset: "0.4", opacity: 1 }' apps/mobile/components/thread/thread-edge-fade.tsx; then
  echo "::error::the bottom fade must stay translucent"
  exit 1
fi
# Build 75 — no automatic pronunciation capsule under bubbles; tighter Chinese/English gate.
grep -Fq 'control: null,' apps/mobile/components/thread/english-pronunciation.tsx
if grep -Fq '{english?.control}' apps/mobile/components/thread/message-row.tsx; then
  echo "::error::the pronunciation capsule must not render under message bubbles"
  exit 1
fi
grep -Fq 'function onlyNames(' apps/mobile/lib/voice/english-pronunciation-text.ts
grep -Fq 'const share = latin / (latin + cjk);' apps/mobile/lib/voice/english-pronunciation-text.ts
# Build 75 — hide the finished reasoning-summary fold row beside chat bubbles.
grep -Fq 'if (!live) return null;' apps/mobile/components/thread/reasoning-summary.tsx
# Build 75 — compact localized shell approval card.
test -f apps/mobile/lib/cards/command-approval.ts
grep -Fq 'export function parseCommandApprovalDetail(' apps/mobile/lib/cards/command-approval.ts
grep -Fq 'export function isShellApprovalTitle(' apps/mobile/lib/cards/command-approval.ts
test -f apps/mobile/components/cards/command-approval-detail.tsx
grep -Fq 'export function CommandApprovalDetailView(' apps/mobile/components/cards/command-approval-detail.tsx
grep -Fq 'Allow running commands' apps/mobile/components/cards/AskTitle.tsx
grep -Fq 'ios="terminal"' apps/mobile/components/cards/AskTitle.tsx
grep -Fq 'row-reverse' apps/mobile/components/cards/AskActions.tsx
# Build 75 — compact link preview card and quieter task progress label.
grep -Fq 'function compactPreviewTitle(' apps/mobile/components/thread/link-preview-card.tsx
grep -Fq 'cardThumb' apps/mobile/components/thread/link-preview-card.tsx
grep -Fq 'fontSize: 12.5' apps/mobile/components/thread/special-message-card.tsx
# Build 75 — peer-chat frost and channel glyph/theme avatars (no old bot faces).
grep -Fq 'ChatHeaderFrost' apps/mobile/app/peer-chat.tsx
grep -Fq 'bot={peerBot}' apps/mobile/app/peer-chat.tsx
grep -Fq 'bot={messageBot}' apps/mobile/app/peer-chat.tsx
grep -Fq 'bot={peerBot}' apps/mobile/components/thread/message-bubble.tsx
grep -Fq 'bot?: MobileBot;' apps/mobile/components/thread/peer-receipt-line.tsx
grep -Fq 'bot={bot}' apps/mobile/components/thread/peer-receipt-line.tsx
# Build 75 — Pig Code: models/options, accounts, archive and the up108 bridge contract.
test -f apps/mobile/lib/pig-code/catalog.ts
grep -Fq 'export function modelCatalog(' apps/mobile/lib/pig-code/catalog.ts
grep -Fq 'export function selectionPayload(' apps/mobile/lib/pig-code/catalog.ts
grep -Fq 'export function codeAccounts(' apps/mobile/lib/pig-code/catalog.ts
grep -Fq 'pickBoolean(rec, "connected")' apps/mobile/lib/pig-code/catalog.ts
grep -Fq 'allowedRuntimeModes' apps/mobile/lib/pig-code/catalog.ts
test -f apps/mobile/components/pig-code/new-task-sheet.tsx
grep -Fq 'export function NewTaskSheet(' apps/mobile/components/pig-code/new-task-sheet.tsx
test -f apps/mobile/components/pig-code/accounts-sheet.tsx
grep -Fq 'export function AccountsSheet(' apps/mobile/components/pig-code/accounts-sheet.tsx
grep -Fq "Reusing this device's sign-in on 114 for now." apps/mobile/components/pig-code/accounts-sheet.tsx
grep -Fq 'pigCode/models' apps/mobile/lib/pig-code/client.ts
grep -Fq 'pigCode/accounts' apps/mobile/lib/pig-code/client.ts
grep -Fq 'pigCode/accountLogin' apps/mobile/lib/pig-code/client.ts
grep -Fq 'pigCode/threadArchive' apps/mobile/lib/pig-code/client.ts
grep -Fq 'person.crop.circle' apps/mobile/components/pig-code/pig-code-pane.tsx
grep -Fq 'Archive this thread?' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq 'export const PigCodeRuntimeMode' packages/contracts/src/coding/pig-code.ts
grep -Fq 'allowedRuntimeModes' packages/contracts/src/coding/pig-code.ts
test -f apps/mobile/lib/pig-code/catalog.test.ts
test -f apps/mobile/lib/cards/command-approval.test.ts
grep -Fq 'msgstr "允许运行命令"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "当前复用 114 本机登录态，待服务端升级 up108 后支持一键重登。"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "归档需服务端升级后生效。"' packages/i18n/locales/zh-CN/messages.po
# Stage 80 (Build 76 / Pig Duet 1.1.2) — Claude-style complete line channel icons
# (ChannelGlyphBadge variant="line"), the P0 new-task-sheet keyboard/focus fix, the Reasoning
# effort label, the Pig Code four-section workspace (Sessions | Changes | Usage | Settings), the
# usage page (pigCode/usage cost/token/limits), custom endpoints (pigCode/customProviders*), the
# changes viewer (pigCode/changes) and the up109 bridge contract alignment (threadInterrupt,
# threadSend mode, quota windows/unavailable/resetCredits). Version goes to 1.1.2 (buildNumber 76).
git apply -v "$HERE/client-stage80.patch"
grep -Fq '"version": "1.1.2"' apps/mobile/app.json
grep -Fq '"buildNumber": "76"' apps/mobile/app.json
grep -Fq '"CFBundleDisplayName": "Pig Duet"' apps/mobile/app.json
# Build 76 — channel glyphs render the complete Aibo line art instead of broken wash fragments.
grep -Fq 'variant="line"' apps/mobile/components/channels/channel-glyph-badge.tsx
if grep -Fq 'variant="wash"' apps/mobile/components/channels/channel-glyph-badge.tsx; then
  echo "::error::channel badges must use the complete line glyphs"
  exit 1
fi
test -f apps/mobile/components/channels/channel-glyph-badge.test.tsx
# Build 76 — stable keyboard-lift hold/release; new-task sheet keyboard measurement.
grep -Fq 'const hold = useCallback(() => undefined, []);' apps/mobile/lib/keyboard-lift.ts
grep -Fq 'const release = useCallback(() => undefined, []);' apps/mobile/lib/keyboard-lift.ts
test -f apps/mobile/lib/keyboard-lift-hooks.test.tsx
grep -Fq 'useReanimatedKeyboardAnimation' apps/mobile/components/pig-code/new-task-sheet.tsx
grep -Fq 'Custom endpoints use their model defaults.' apps/mobile/components/pig-code/new-task-sheet.tsx
grep -Fq 'Reasoning effort' apps/mobile/lib/pig-code/catalog.ts
grep -Fq 'msgstr "推理强度"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "服务档位"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "安全访问"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "推理強度"' packages/i18n/locales/zh-TW/messages.po
# Build 76 — Pig Code four sections: Sessions | Changes | Usage | Settings.
grep -Fq 'export function PigCodePane(' apps/mobile/components/pig-code/pig-code-pane.tsx
grep -Fq 'openNewTaskSignal' apps/mobile/components/pig-code/pig-code-pane.tsx
grep -Fq 'export function ChangesPane(' apps/mobile/components/pig-code/changes-pane.tsx
grep -Fq 'export function UsagePane(' apps/mobile/components/pig-code/usage-pane.tsx
grep -Fq 'export function CustomProvidersSection(' apps/mobile/components/pig-code/custom-providers-section.tsx
grep -Fq 'export function AccountsView(' apps/mobile/components/pig-code/accounts-sheet.tsx
grep -Fq 'export function summarizeUsage(' apps/mobile/lib/pig-code/usage.ts
grep -Fq 'export function projectBadge(' apps/mobile/lib/pig-code/palette.ts
grep -Fq 'onPress={onPress}' apps/mobile/components/pig-code/quota-cards.tsx
test -f apps/mobile/components/pig-code/usage-pane.test.tsx
test -f apps/mobile/components/pig-code/changes-pane.test.tsx
test -f apps/mobile/components/pig-code/custom-providers-section.test.tsx
test -f apps/mobile/components/pig-code/new-task-sheet.test.tsx
test -f apps/mobile/lib/pig-code/usage.test.ts
test -f apps/mobile/lib/pig-code/custom-providers.test.ts
# Build 76 — T3 Code compose accessory and the up109 bridge contract.
grep -Fq 'ios="square.and.pencil"' apps/mobile/components/thread/thread-workspace-bar.tsx
grep -Fq 'codeNewTaskSignal' apps/mobile/components/thread/thread-screen.tsx
grep -Fq 'pigCode/usage' apps/mobile/lib/pig-code/client.ts
grep -Fq 'pigCode/changes' apps/mobile/lib/pig-code/client.ts
grep -Fq 'pigCode/customProviders' apps/mobile/lib/pig-code/client.ts
grep -Fq 'pigCode/customProviderUpsert' apps/mobile/lib/pig-code/client.ts
grep -Fq 'pigCode/threadInterrupt' apps/mobile/lib/pig-code/client.ts
grep -Fq 'threadInterrupt' packages/contracts/src/coding/pig-code.ts
grep -Fq 'customProviderId' packages/contracts/src/coding/pig-code.ts
grep -Fq 'resetCredits' packages/contracts/src/coding/pig-code.ts
grep -Fq 'z.enum(["auto", "queue", "steer", "restart"])' packages/contracts/src/coding/pig-code.ts
grep -Fq 'msgstr "用量页需服务端升级 up108 后生效。"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "中转端点无订阅限额（费用 / token 页可见）"' packages/i18n/locales/zh-CN/messages.po
# Stage 81 (Build 77 / Pig Duet 1.1.3) — T3-aligned Pig Code session page (own headline header
# + three-cell capsule, Markdown replies with copy/share/diff/elapsed, floating composer with
# model/options sheet and attachment menu), full-screen new session page with real branch and
# worktree switching, project picker + add project (create / add-local / clone / status / cancel),
# No project (projectId null), and the complete up110 bridge contract (fsBrowse, projectCreate,
# projectAddLocal, projectClone*, branches, branchSwitch, attachmentUpload, attachmentBytes,
# workspace, attachments). Version goes to 1.1.3 (buildNumber 77).
git apply -v "$HERE/client-stage81.patch"
grep -Fq '"version": "1.1.3"' apps/mobile/app.json
grep -Fq '"buildNumber": "77"' apps/mobile/app.json
grep -Fq '"CFBundleDisplayName": "Pig Duet"' apps/mobile/app.json
test -f apps/mobile/components/pig-code/code-chrome.tsx
test -f apps/mobile/components/pig-code/code-markdown.tsx
test -f apps/mobile/components/pig-code/model-options-sheet.tsx
test -f apps/mobile/components/pig-code/project-picker.tsx
test -f apps/mobile/lib/pig-code/markdown.ts
test -f apps/mobile/lib/pig-code/markdown.test.ts
grep -Fq 'export function PigCodeHeader(' apps/mobile/components/pig-code/code-chrome.tsx
grep -Fq 'export function CodeMarkdown(' apps/mobile/components/pig-code/code-markdown.tsx
grep -Fq 'export function ModelOptionsSheet(' apps/mobile/components/pig-code/model-options-sheet.tsx
grep -Fq 'export function ProjectPicker(' apps/mobile/components/pig-code/project-picker.tsx
grep -Fq 'export function AddProjectPage(' apps/mobile/components/pig-code/project-picker.tsx
grep -Fq 'export function NewTaskSheet(' apps/mobile/components/pig-code/new-task-sheet.tsx
grep -Fq 'export function CodeThreadSheet(' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq 'export function CodeComposer(' apps/mobile/components/pig-code/code-composer.tsx
grep -Fq 'pigCodeApi.branches(' apps/mobile/components/pig-code/new-task-sheet.tsx
grep -Fq 'pigCodeApi.branchSwitch(' apps/mobile/components/pig-code/new-task-sheet.tsx
grep -Fq 'pigCodeApi.fsBrowse(' apps/mobile/components/pig-code/project-picker.tsx
grep -Fq 'pigCodeApi.projectCreate(' apps/mobile/components/pig-code/project-picker.tsx
grep -Fq 'pigCodeApi.projectAddLocal(' apps/mobile/components/pig-code/project-picker.tsx
grep -Fq 'pigCodeApi.projectClone(' apps/mobile/components/pig-code/project-picker.tsx
grep -Fq 'pigCodeApi.projectCloneStatus(' apps/mobile/components/pig-code/project-picker.tsx
grep -Fq 'pigCodeApi.projectCloneCancel(' apps/mobile/components/pig-code/project-picker.tsx
grep -Fq 'pigCodeApi.attachmentUpload(' apps/mobile/components/pig-code/code-composer.tsx
grep -Fq 'pickDocuments(' apps/mobile/components/pig-code/code-composer.tsx
grep -Fq 'pickFromLibrary(' apps/mobile/components/pig-code/code-composer.tsx
grep -Fq 'takePhoto(' apps/mobile/components/pig-code/code-composer.tsx
grep -Fq 'Clipboard.setStringAsync(' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq 'messageElapsed(' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq '<CodeMarkdown text={message.text} />' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq 'fsBrowse: z.strictObject' packages/contracts/src/coding/pig-code.ts
grep -Fq 'projectCreate: z.strictObject' packages/contracts/src/coding/pig-code.ts
grep -Fq 'projectAddLocal: z.strictObject' packages/contracts/src/coding/pig-code.ts
grep -Fq 'projectClone: z.discriminatedUnion' packages/contracts/src/coding/pig-code.ts
grep -Fq 'projectCloneStatus: z.strictObject' packages/contracts/src/coding/pig-code.ts
grep -Fq 'projectCloneCancel: z.strictObject' packages/contracts/src/coding/pig-code.ts
grep -Fq 'branches: z.strictObject' packages/contracts/src/coding/pig-code.ts
grep -Fq 'branchSwitch: z.strictObject' packages/contracts/src/coding/pig-code.ts
grep -Fq 'attachmentUpload: z.strictObject' packages/contracts/src/coding/pig-code.ts
grep -Fq 'attachmentBytes: z.strictObject' packages/contracts/src/coding/pig-code.ts
grep -Fq 'noProject:' packages/contracts/src/coding/pig-code.ts
grep -Fq 'PigCodeWorkspace' packages/contracts/src/coding/pig-code.ts
grep -Fq 'PigCodeAttachment' packages/contracts/src/coding/pig-code.ts
grep -Fq 'projectId: PigCodeId.nullable()' packages/contracts/src/coding/pig-code.ts
grep -Fq 'workspace: PigCodeWorkspace.optional()' packages/contracts/src/coding/pig-code.ts
grep -Fq 'attachments: z.array(PigCodeAttachment)' packages/contracts/src/coding/pig-code.ts
grep -Fq 'pigCode/fsBrowse' apps/mobile/lib/pig-code/client.ts
grep -Fq 'pigCode/projectCreate' apps/mobile/lib/pig-code/client.ts
grep -Fq 'pigCode/projectAddLocal' apps/mobile/lib/pig-code/client.ts
grep -Fq 'pigCode/projectClone' apps/mobile/lib/pig-code/client.ts
grep -Fq 'pigCode/projectCloneStatus' apps/mobile/lib/pig-code/client.ts
grep -Fq 'pigCode/projectCloneCancel' apps/mobile/lib/pig-code/client.ts
grep -Fq 'pigCode/branches' apps/mobile/lib/pig-code/client.ts
grep -Fq 'pigCode/branchSwitch' apps/mobile/lib/pig-code/client.ts
grep -Fq 'pigCode/attachmentUpload' apps/mobile/lib/pig-code/client.ts
grep -Fq 'pigCode/attachmentBytes' apps/mobile/lib/pig-code/client.ts
grep -Fq 'projectId === null' apps/mobile/lib/pig-code/model.ts
grep -Fq 'attachments: extras.attachments' apps/mobile/lib/pig-code/model.ts
grep -Fq 'localizedChoiceLabel' apps/mobile/lib/pig-code/catalog.ts
grep -Fq 'favorite: pickBoolean' apps/mobile/lib/pig-code/catalog.ts
grep -Fq 'msgstr "问点什么"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "当前工作副本"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "无项目"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "添加项目"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "新建会话"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "搜索项目"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "工作树"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "拍照或录像"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "模型与选项"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "会话操作"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "GitHub 仓库"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "推理强度"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "会话追问的模型切换需服务端桥接升级。"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "問點什麼"' packages/i18n/locales/zh-TW/messages.po
grep -Fq 'msgstr "目前工作副本"' packages/i18n/locales/zh-TW/messages.po
grep -Fq 'msgstr "無專案"' packages/i18n/locales/zh-TW/messages.po
grep -Fq 'msgstr "新增專案"' packages/i18n/locales/zh-TW/messages.po
grep -Fq 'msgstr "新增會話"' packages/i18n/locales/zh-TW/messages.po
grep -Fq 'msgstr "搜尋專案"' packages/i18n/locales/zh-TW/messages.po
# Stage 82 (Build 78 / Pig Duet 1.1.4) — approval card fixes (Deny left / Allow once right as
# equal flex: 1 / minWidth: 0 self-drawn capsules in a non-wrapping row, long shell commands
# collapsed to 8 lines with a 展开全文/收起 toggle), solid opaque Pig Code top fade above scroll
# content on every Pig Code page, thread composer dock lifting with the system/third-party keyboard
# frames, and model options read from the focused model's full option list with localized values.
# Version goes to 1.1.4 (buildNumber 78).
git apply -v "$HERE/client-stage82.patch"
grep -Fq '"version": "1.1.4"' apps/mobile/app.json
grep -Fq '"buildNumber": "78"' apps/mobile/app.json
grep -Fq '"CFBundleDisplayName": "Pig Duet"' apps/mobile/app.json
test -f apps/mobile/components/cards/command-approval-detail.test.tsx
test -f apps/mobile/components/pig-code/code-chrome.test.tsx
test -f apps/mobile/components/pig-code/thread-sheet.test.tsx
grep -Fq 'function ApprovalRowButton(' apps/mobile/components/cards/AskActions.tsx
grep -Fq 'style={styles.approvalCell}' apps/mobile/components/cards/AskActions.tsx
grep -Fq 'approvalCell: { flex: 1, minWidth: 0 }' apps/mobile/components/cards/AskActions.tsx
grep -Fq 'approvalRow: {' apps/mobile/components/cards/AskActions.tsx
if grep -Fq 'row-reverse' apps/mobile/components/cards/AskActions.tsx; then
  echo "::error::approval row still uses row-reverse"
  exit 1
fi
if grep -Fq 'fill={approvalRow' apps/mobile/components/cards/AskActions.tsx; then
  echo "::error::approval row still stretches native buttons"
  exit 1
fi
grep -Fq 'COMMAND_PREVIEW_LINES = 8' apps/mobile/components/cards/command-approval-detail.tsx
grep -Fq 'COMMAND_PREVIEW_CHARS = 360' apps/mobile/components/cards/command-approval-detail.tsx
grep -Fq 'collapsedBlock: { maxHeight: 180, overflow: "hidden" }' apps/mobile/components/cards/command-approval-detail.tsx
grep -Fq 'Show full command' apps/mobile/components/cards/command-approval-detail.tsx
grep -Fq 'numberOfLines={collapsed ? COMMAND_PREVIEW_LINES : undefined}' apps/mobile/components/cards/command-approval-detail.tsx
grep -Fq 'PIG_CODE_TOP_FADE_INSET = 56' apps/mobile/components/pig-code/code-chrome.tsx
grep -Fq 'PIG_CODE_TOP_FADE_LENGTH = 32' apps/mobile/components/pig-code/code-chrome.tsx
grep -Fq 'export function pigCodeTopFadeStops(' apps/mobile/components/pig-code/code-chrome.tsx
grep -Fq 'zIndex: 4' apps/mobile/components/pig-code/code-chrome.tsx
grep -Fq 'testID="pig-code-top-fade"' apps/mobile/components/pig-code/code-chrome.tsx
grep -Fq 'useReanimatedKeyboardAnimation' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq 'testID="pig-code-composer-dock"' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq 'testID="pig-code-keyboard-spacer"' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq 'PIG_CODE_HEADER_HEIGHT + 28' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq 'PIG_CODE_HEADER_HEIGHT + 22' apps/mobile/components/pig-code/new-task-sheet.tsx
grep -Fq 'PIG_CODE_HEADER_HEIGHT + 14' apps/mobile/components/pig-code/project-picker.tsx
grep -Fq 'const focusedRow =' apps/mobile/components/pig-code/model-options-sheet.tsx
grep -Fq 'const valueFor = (group: CodeOptionGroup)' apps/mobile/components/pig-code/model-options-sheet.tsx
grep -Fq 'testID="pig-code-thread-model-note"' apps/mobile/components/pig-code/model-options-sheet.tsx
grep -Fq "Follow-ups keep this session's settings. Start a new session to change models." apps/mobile/components/pig-code/model-options-sheet.tsx
grep -Fq 'case "persistent":' apps/mobile/lib/pig-code/catalog.ts
grep -Fq 'case "ultrathink":' apps/mobile/lib/pig-code/catalog.ts
grep -Fq 'if (key === "default") return t`Default`;' apps/mobile/lib/pig-code/catalog.ts
grep -Fq 'msgstr "追问沿用本会话的模型与设置；如需切换模型请新建会话。"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "收起"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "深度思考"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "此模型没有可配置的选项。"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "追問沿用本會話的模型與設定；如需切換模型請新增會話。"' packages/i18n/locales/zh-TW/messages.po
grep -Fq 'msgstr "展開全文"' packages/i18n/locales/zh-TW/messages.po
if grep -Fq 'msgstr "会话追问的模型切换需服务端桥接升级。"' packages/i18n/locales/zh-CN/messages.po; then
  echo "::error::old follow-up model note is still in the catalog"
  exit 1
fi
# Stage 83 (Build 79 / Pig Duet 1.1.5) — real T3 0.1.14 provider brand icons everywhere in Pig
# Code (ModelOptionsSheet rail + header, composer capsule, Usage cost/token/limits, accounts,
# custom providers, quota cards, thread rows/cards) with relay suffix badges, normalized model
# display names (GPT-6.3-Astra / GPT-6.2-Sol / GPT-6.1 Terra / GPT-6-Luna) while keeping raw model
# ids, T3-aligned Usage limits (brand icon header, Weekly + 剩余 XX% chevron, even-pace tick bar,
# reset countdown with +N% refill and pace copy) and cost/token palette (#8C7BD1 / #D97757 /
# Codex white-charcoal), T3 Markdown file chips M↓ + horizontal tables + mono hash columns,
# thread auto-sync polling (1.8s while running/awaiting reply, final refetch then stop, foreground
# refresh), message meta timestamps, and extra ScrollView bottom padding above the floating dock.
# Version goes to 1.1.5 (buildNumber 79).
git apply -v "$HERE/client-stage83.patch"
grep -Fq '"version": "1.1.5"' apps/mobile/app.json
grep -Fq '"buildNumber": "79"' apps/mobile/app.json
grep -Fq '"CFBundleDisplayName": "Pig Duet"' apps/mobile/app.json
test -f apps/mobile/components/pig-code/provider-icon.tsx
test -f apps/mobile/components/pig-code/provider-icon.test.tsx
test -f apps/mobile/components/pig-code/code-markdown.test.tsx
test -f apps/mobile/components/pig-code/thread-sync.test.tsx
test -f apps/mobile/components/pig-code/code-chrome.test.tsx
test -f apps/mobile/components/pig-code/thread-sheet.test.tsx
test -f apps/mobile/components/pig-code/usage-pane.test.tsx
grep -Fq 'export function PigCodeProviderIcon(' apps/mobile/components/pig-code/provider-icon.tsx
grep -Fq 'const CLAUDE_PATH =' apps/mobile/components/pig-code/provider-icon.tsx
grep -Fq 'const ANTIGRAVITY_PATH =' apps/mobile/components/pig-code/provider-icon.tsx
grep -Fq '#D97757' apps/mobile/components/pig-code/provider-icon.tsx
grep -Fq 'LinearGradient' apps/mobile/components/pig-code/provider-icon.tsx
grep -Fq 'export function providerBadgeText(' apps/mobile/components/pig-code/provider-icon.tsx
grep -Fq 'PigCodeProviderIcon' apps/mobile/components/pig-code/model-options-sheet.tsx
grep -Fq 'PigCodeProviderIcon' apps/mobile/components/pig-code/usage-pane.tsx
grep -Fq 'PigCodeProviderIcon' apps/mobile/components/pig-code/code-composer.tsx
grep -Fq 'PigCodeProviderIcon' apps/mobile/components/pig-code/accounts-sheet.tsx
grep -Fq 'PigCodeProviderIcon' apps/mobile/components/pig-code/custom-providers-section.tsx
grep -Fq 'PigCodeProviderIcon' apps/mobile/components/pig-code/quota-cards.tsx
grep -Fq 'PigCodeProviderIcon' apps/mobile/components/pig-code/pig-code-pane.tsx
grep -Fq 'PigCodeProviderIcon' apps/mobile/components/pig-code/thread-sheet.tsx
for f in model-options-sheet.tsx usage-pane.tsx code-composer.tsx pig-code-pane.tsx thread-sheet.tsx; do
  if grep -Fq 'circle.hexagongrid' "apps/mobile/components/pig-code/$f"; then
    echo "::error::$f still has placeholder circle.hexagongrid"
    exit 1
  fi
  if grep -Fq 'sparkles-outline' "apps/mobile/components/pig-code/$f"; then
    echo "::error::$f still has placeholder sparkles-outline"
    exit 1
  fi
done
grep -Fq 'testID="pig-code-composer-provider-icon"' apps/mobile/components/pig-code/code-composer.tsx
grep -Fq 'export function formatModelDisplayName(' apps/mobile/lib/pig-code/catalog.ts
grep -Fq '"GPT-6.3-Astra"' apps/mobile/lib/pig-code/catalog.ts
grep -Fq '"GPT-6.2-Sol"' apps/mobile/lib/pig-code/catalog.ts
grep -Fq '"GPT-6.1 Terra"' apps/mobile/lib/pig-code/catalog.ts
grep -Fq '"GPT-6-Luna"' apps/mobile/lib/pig-code/catalog.ts
grep -Fq 'export function quotaLimitReading(' apps/mobile/lib/pig-code/usage.ts
grep -Fq 'if (provider === "antigravity") return "#8C7BD1";' apps/mobile/lib/pig-code/usage.ts
grep -Fq 'if (provider === "codex") return appearance === "dark" ? "#E4E4E7" : "#3A3A3C";' apps/mobile/lib/pig-code/usage.ts
grep -Fq 'if (provider === "claude-code") return "#D97757";' apps/mobile/lib/pig-code/usage.ts
grep -Fq 'quotaLimitReading(limit, Date.now())' apps/mobile/components/pig-code/usage-pane.tsx
grep -Fq 'testID="usage-limit-bar"' apps/mobile/components/pig-code/usage-pane.tsx
grep -Fq 'testID="usage-limit-tick"' apps/mobile/components/pig-code/usage-pane.tsx
grep -Fq 'msgstr "用量消耗适中"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "暂不支持实时额度"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "{duration}后 +{percent}%"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "{duration}后重置"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "用量消耗適中"' packages/i18n/locales/zh-TW/messages.po
grep -Fq 'export function isFileReference(' apps/mobile/lib/pig-code/markdown.ts
grep -Fq 'testID="pig-code-markdown-table-scroll"' apps/mobile/components/pig-code/code-markdown.tsx
grep -Fq 'fileLinkBadge' apps/mobile/components/pig-code/code-markdown.tsx
grep -Fq 'M↓' apps/mobile/lib/pig-code/palette.ts
grep -Fq 'export const PIG_CODE_SYNC_INTERVAL_MS = 1800;' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq 'refetchInterval: polling ? PIG_CODE_SYNC_INTERVAL_MS : false,' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq 'subscribeAppState' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq 'refetchInterval' apps/mobile/lib/query/screen-query.ts
grep -Fq 'paddingBottom: bottomInset + composerHeight + 40,' apps/mobile/components/pig-code/pig-code-pane.tsx
grep -Fq 'zIndex: 4' apps/mobile/components/pig-code/code-chrome.tsx
grep -Fq 'PIG_CODE_TOP_FADE_INSET = 56' apps/mobile/components/pig-code/code-chrome.tsx
grep -Fq 'PIG_CODE_TOP_FADE_LENGTH = 32' apps/mobile/components/pig-code/code-chrome.tsx
grep -Fq 'Follow-ups keep this session'\''s settings. Start a new session to change models.' apps/mobile/components/pig-code/model-options-sheet.tsx
grep -Fq 'case "persistent":' apps/mobile/lib/pig-code/catalog.ts
grep -Fq 'case "ultrathink":' apps/mobile/lib/pig-code/catalog.ts
if grep -Fq 'formatModelDisplayName' apps/mobile/components/pig-code/code-composer.tsx; then
  echo "::error::composer should only display the normalized catalog label"
  exit 1
fi
# Stage 84 (Build 80 / Pig Duet 1.1.6) — T3 live work timeline in Pig Code: `已工作 XX 秒` header
# with a hairline divider, collapsible thinking (brain) and command (>_) rows whose detail opens in
# a mono box, 2+ consecutive completed commands folded into `已运行 N 条命令`, collapse choices
# preserved across the 1.8s poll; up111 contract (PigCodeStep, runStartedAt / runElapsedMs / steps /
# model / runtimeMode / options, messages text max 12000); new-task send opens the created session
# straight away; session list `工作中 · N` group with spinning working pill, live elapsed clock and
# 3s polling; thread model panel prefilled from real model/runtime/options (xhigh → 超高) with an
# honest `目录默认` fallback; working `•••` dots at the message tail; soft assistant reply bubbles;
# compact no-ring quota cards; solid Pig Code header backdrop so scrolled segments never collide.
# Version goes to 1.1.6 (buildNumber 80).
git apply -v "$HERE/client-stage84.patch"
grep -Fq '"version": "1.1.6"' apps/mobile/app.json
grep -Fq '"buildNumber": "80"' apps/mobile/app.json
grep -Fq '"CFBundleDisplayName": "Pig Duet"' apps/mobile/app.json
test -f apps/mobile/components/pig-code/code-activity-steps.tsx
test -f apps/mobile/components/pig-code/working-indicator.tsx
test -f apps/mobile/lib/pig-code/activity.ts
test -f apps/mobile/lib/pig-code/activity.test.ts
grep -Fq 'export const PigCodeStepKind = z.enum(["thinking", "command", "tool", "status"]);' packages/contracts/src/coding/pig-code.ts
grep -Fq 'export const PigCodeStepStatus = z.enum(["running", "done", "failed"]);' packages/contracts/src/coding/pig-code.ts
grep -Fq 'detail: z.string().max(1200).nullable().optional(),' packages/contracts/src/coding/pig-code.ts
grep -Fq 'durationMs: z.int().nonnegative().nullable().optional(),' packages/contracts/src/coding/pig-code.ts
grep -Fq 'runStartedAt: time.nullable().optional(),' packages/contracts/src/coding/pig-code.ts
grep -Fq 'runElapsedMs: z.number().nonnegative().nullable().optional(),' packages/contracts/src/coding/pig-code.ts
grep -Fq 'steps: z.array(PigCodeStep).max(80).optional(),' packages/contracts/src/coding/pig-code.ts
grep -Fq 'text: z.string().max(12000),' packages/contracts/src/coding/pig-code.ts
grep -Fq 'export function cleanStepTitle(' apps/mobile/lib/pig-code/activity.ts
grep -Fq 'export function buildStepGroups(' apps/mobile/lib/pig-code/activity.ts
grep -Fq 'export function formatWorkedLabel(' apps/mobile/lib/pig-code/activity.ts
grep -Fq 'export function formatRanCommands(' apps/mobile/lib/pig-code/activity.ts
grep -Fq 'export const PIG_CODE_LIST_POLL_INTERVAL_MS = 3000;' apps/mobile/lib/pig-code/activity.ts
grep -Fq 'export function selectionFromThreadSettings(' apps/mobile/lib/pig-code/catalog.ts
grep -Fq 'export function CodeActivitySteps(' apps/mobile/components/pig-code/code-activity-steps.tsx
grep -Fq 'pig-code-step-detail-' apps/mobile/components/pig-code/code-activity-steps.tsx
grep -Fq 'pig-code-command-group-toggle' apps/mobile/components/pig-code/code-activity-steps.tsx
grep -Fq 'pig-code-worked' apps/mobile/components/pig-code/code-activity-steps.tsx
grep -Fq 'CodeActivitySteps' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq 'pig-code-assistant-bubble' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq 'pig-code-working-dots' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq 'ActivityDots' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq 'threadSettings={threadSettings}' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq 'expandedOverrides={stepOverrides}' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq 'pig-code-working-header' apps/mobile/components/pig-code/pig-code-pane.tsx
grep -Fq 'Working ·' apps/mobile/components/pig-code/pig-code-pane.tsx
grep -Fq 'WorkingPill' apps/mobile/components/pig-code/pig-code-pane.tsx
grep -Fq 'pig-code-header-backdrop' apps/mobile/components/pig-code/pig-code-pane.tsx
grep -Fq 'refetchInterval: hasWorkingThreads ? PIG_CODE_LIST_POLL_INTERVAL_MS : false,' apps/mobile/components/pig-code/pig-code-pane.tsx
grep -Fq 'onStarted={(threadId, startedProjectId) => {' apps/mobile/components/pig-code/pig-code-pane.tsx
grep -Fq 'onStarted?: (threadId: string, projectId?: string | null) => void;' apps/mobile/components/pig-code/new-task-sheet.tsx
grep -Fq 'onSent?.(result ?? null);' apps/mobile/components/pig-code/code-composer.tsx
grep -Fq 'pig-code-thread-model-defaults' apps/mobile/components/pig-code/model-options-sheet.tsx
grep -Fq 'Catalog defaults' apps/mobile/components/pig-code/model-options-sheet.tsx
grep -Fq 'export function workingAccent(' apps/mobile/lib/pig-code/palette.ts
grep -Fq 'quota-bar-' apps/mobile/components/pig-code/quota-cards.tsx
if grep -Fq '<Circle' apps/mobile/components/pig-code/quota-cards.tsx; then
  echo "::error::quota-cards should not draw the old rings"
  exit 1
fi
grep -Fq 'msgstr "已工作 {duration}"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "工作中 · {count}"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "已运行 {count} 条命令"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "目录默认"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "超高"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'export function threadResumeKind(' apps/mobile/lib/pig-code/activity.ts
grep -Fq 'threadResumeKind(thread?.status, previewSteps)' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq 'const CONTINUE_PROMPT = "继续";' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq 'resume.run(codeTask({ threadId: thread.threadId }, CONTINUE_PROMPT, newClientId()));' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq 'pig-code-resume-bar' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq 'pig-code-resume-status' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq 'pig-code-resume-button' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq 'ios={resumeKind === "failed" ? "arrow.clockwise" : "play.fill"}' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq 'android={resumeKind === "failed" ? "refresh" : "play"}' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq 'shows Continue on an interrupted thread' apps/mobile/components/pig-code/thread-sheet.test.tsx
grep -Fq 'shows Retry on a failed thread' apps/mobile/components/pig-code/thread-sheet.test.tsx
grep -Fq 'msgstr "已中断"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "执行失败"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "已中斷"' packages/i18n/locales/zh-TW/messages.po
grep -Fq 'msgstr "執行失敗"' packages/i18n/locales/zh-TW/messages.po
# Stage 85 (Build 81 / Pig Duet 1.1.7) — main chat top-centre avatar progress ring: a hairline
# coral arc (completed/total filled, else a slow traveling arc) with a small count capsule opens
# the simple In-progress tasks sheet (title, live elapsed with no invented start time, status,
# current step, completed/total, collapsible milestones timeline and the task brief). It reads the
# chat's own snapshot: activeRuns, progress: rows, running subagent / cloud_agent cards and the
# back-office ledger, deduped so one piece of work never counts twice and settled ledger rows
# silence stale running cards. With no live task the ring disappears and the avatar tap behaves as
# before. Pig Code `>_` opens a read-only terminal output sheet calling pigCode/terminal (up112):
# multi-terminal pills, status badge, cwd/worktree, truncated notice, refresh, dark monospace box
# with horizontal/vertical scroll and copy-all, honest `当前会话暂无打开的终端` empty state and a
# graceful unavailable state; the composer's Stop stays the interrupt action. Client pig-code.ts
# contract is byte-identical to up112 (terminal input/output, PigCodeStep, PigCodeModelOptions,
# runElapsedMs: z.int()). Version goes to 1.1.7 (buildNumber 81).
git apply -v "$HERE/client-stage85.patch"
grep -Fq '"version": "1.1.7"' apps/mobile/app.json
grep -Fq '"buildNumber": "81"' apps/mobile/app.json
grep -Fq '"CFBundleDisplayName": "Pig Duet"' apps/mobile/app.json
test -f apps/mobile/lib/thread/avatar-progress.ts
test -f apps/mobile/lib/thread/avatar-progress.test.ts
test -f apps/mobile/components/thread/header/avatar-progress-ring.tsx
test -f apps/mobile/components/thread/header/avatar-progress-ring.test.tsx
test -f apps/mobile/components/thread/active-tasks-sheet.tsx
test -f apps/mobile/components/thread/active-tasks-sheet.test.tsx
test -f apps/mobile/components/pig-code/terminal-sheet.tsx
test -f apps/mobile/components/pig-code/terminal-sheet.test.tsx
grep -Fq 'export function collectAvatarTasks(' apps/mobile/lib/thread/avatar-progress.ts
grep -Fq 'export function avatarRingProgress(' apps/mobile/lib/thread/avatar-progress.ts
grep -Fq 'export function avatarRingBadgeCount(' apps/mobile/lib/thread/avatar-progress.ts
grep -Fq 'export function avatarRingPalette(' apps/mobile/lib/thread/avatar-progress.ts
grep -Fq 'export function AvatarProgressRing(' apps/mobile/components/thread/header/avatar-progress-ring.tsx
grep -Fq 'testID="avatar-progress-ring"' apps/mobile/components/thread/header/avatar-progress-ring.tsx
grep -Fq 'testID="avatar-progress-badge"' apps/mobile/components/thread/header/avatar-progress-ring.tsx
grep -Fq 'export function ActiveTasksSheet(' apps/mobile/components/thread/active-tasks-sheet.tsx
grep -Fq 'active-task-steps-toggle-' apps/mobile/components/thread/active-tasks-sheet.tsx
grep -Fq 'active-task-brief-' apps/mobile/components/thread/active-tasks-sheet.tsx
grep -Fq 'collectAvatarTasks(snapshot)' apps/mobile/components/thread/header/chat-header-bar.tsx
grep -Fq 'progressTasks={avatarTasks}' apps/mobile/components/thread/header/chat-header-bar.tsx
grep -Fq 'progressTasks?: readonly AvatarProgressTask[];' apps/mobile/components/thread/header/chat-header-hero.tsx
grep -Fq '<AvatarProgressRing tasks={inProgressTasks} />' apps/mobile/components/thread/header/chat-header-hero.tsx
grep -Fq '<ActiveTasksSheet tasks={inProgressTasks}' apps/mobile/components/thread/header/chat-header-hero.tsx
grep -Fq 'setTasksOpen(true)' apps/mobile/components/thread/header/chat-header-hero.tsx
grep -Fq 'export function TerminalSheet(' apps/mobile/components/pig-code/terminal-sheet.tsx
grep -Fq 'pigCodeApi.terminal(threadId, selectedId ?? undefined)' apps/mobile/components/pig-code/terminal-sheet.tsx
grep -Fq 'terminal-empty-state' apps/mobile/components/pig-code/terminal-sheet.tsx
grep -Fq 'terminal-readonly-badge' apps/mobile/components/pig-code/terminal-sheet.tsx
grep -Fq 'terminal-truncated' apps/mobile/components/pig-code/terminal-sheet.tsx
grep -Fq 'terminal-copy-button' apps/mobile/components/pig-code/terminal-sheet.tsx
grep -Fq 'terminal-refresh' apps/mobile/components/pig-code/terminal-sheet.tsx
grep -Fq 'terminal-unavailable' apps/mobile/components/pig-code/terminal-sheet.tsx
grep -Fq 'TerminalSheet' apps/mobile/components/pig-code/thread-sheet.tsx
grep -Fq 'setTerminalOpen(true)' apps/mobile/components/pig-code/thread-sheet.tsx
if grep -Fq 'Terminal output needs the server bridge upgrade.' apps/mobile/components/pig-code/thread-sheet.tsx; then
  echo "::error::thread sheet should open the read-only terminal viewer, not the upgrade notice"
  exit 1
fi
grep -Fq 'terminal: z.strictObject({' packages/contracts/src/coding/pig-code.ts
grep -Fq 'const PigCodeTerminalSummary = z.object({' packages/contracts/src/coding/pig-code.ts
grep -Fq 'const PigCodeTerminalOutput = z.object({' packages/contracts/src/coding/pig-code.ts
grep -Fq 'terminals: z.array(PigCodeTerminalSummary).max(20),' packages/contracts/src/coding/pig-code.ts
grep -Fq 'history: z.string().max(48_000),' packages/contracts/src/coding/pig-code.ts
grep -Fq 'export const PigCodeStep = z.object({' packages/contracts/src/coding/pig-code.ts
grep -Fq 'runElapsedMs: z.int().nonnegative().nullable().optional(),' packages/contracts/src/coding/pig-code.ts
grep -Fq 'const PigCodeModelOptions = z' packages/contracts/src/coding/pig-code.ts
grep -Fq 'terminal: procedure(pigCodeInputs.terminal, pigCodeOutputs.terminal),' packages/contracts/src/coding/pig-code.ts
grep -Fq 'if (pigCodeProcedureMissing(error) || error instanceof z.ZodError) return null;' apps/mobile/lib/pig-code/client.ts
grep -Fq 'const terminalTimeout = { timeoutMs: 25_000 };' apps/mobile/lib/pig-code/client.ts
grep -Fq 'export function terminalViewerColors()' apps/mobile/lib/pig-code/palette.ts
grep -Fq 'shows the progress ring, opens the tasks sheet on tap' apps/mobile/components/thread/header/chat-header-hero.test.tsx
grep -Fq 'opens the read-only terminal sheet from the >_ header cell' apps/mobile/components/pig-code/thread-sheet.test.tsx
grep -Fq 'switches terminals with the pills' apps/mobile/components/pig-code/terminal-sheet.test.tsx
grep -Fq 'msgstr "进行中任务"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "当前会话暂无打开的终端"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "终端输出"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "只读查看"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "進行中任務"' packages/i18n/locales/zh-TW/messages.po
grep -Fq 'msgstr "當前會話暫無開啟的終端"' packages/i18n/locales/zh-TW/messages.po
grep -Fq 'msgstr "終端輸出"' packages/i18n/locales/zh-TW/messages.po
grep -Fq 'msgstr "只讀查看"' packages/i18n/locales/zh-TW/messages.po
# Stage 86 (Build 82 / Pig Duet 1.1.8) — cross-channel active tasks behind the avatar ring:
# the main chat's round avatar ring and In-progress tasks sheet join the chat's own snapshot with
# `threads.activeTasks` (up113): a light poll every 3 s while work is active and every 10 s when
# idle, paused in the background and refreshed at once on return; a 404, contract mismatch or
# being offline silently falls back to Build 81's single-chat snapshot. Tasks de-duplicate by
# stable `card:` / `ledger:` / `run:` ids keeping the freshest progress; the ring counts the
# summary's totalCount and fills by ratio only for a single task with completed/total (several
# tasks draw the rotating arc); each sheet card carries its source channel badge (Claude line
# glyph on the theme plate, channel name, 主频道 tag) and another chat's task offers 「前往 ›」
# to close the sheet and open that botId/threadId chat. Contracts active-tasks.ts and
# bots/channel.ts are byte-identical to up113; zh-CN / zh-TW add 前往 / 主频道 / the honest
# empty-state hint. Version goes to 1.1.8 (buildNumber 82).
git apply -v "$HERE/client-stage86.patch"
grep -Fq '"version": "1.1.8"' apps/mobile/app.json
grep -Fq '"buildNumber": "82"' apps/mobile/app.json
grep -Fq '"CFBundleDisplayName": "Pig Duet"' apps/mobile/app.json
test -f packages/contracts/src/threads/active-tasks.ts
test -f packages/contracts/src/threads/active-tasks.test.ts
test -f packages/contracts/src/bots/channel.ts
test -f apps/mobile/lib/thread/use-active-tasks.ts
test -f apps/mobile/lib/thread/use-active-tasks.test.tsx
grep -Fq 'export const ACTIVE_TASKS_DEFAULT_LIMIT = 30;' packages/contracts/src/threads/active-tasks.ts
grep -Fq 'export const ACTIVE_TASKS_MAX_LIMIT = 50;' packages/contracts/src/threads/active-tasks.ts
grep -Fq 'export const ActiveTaskSchema = z.object({' packages/contracts/src/threads/active-tasks.ts
grep -Fq 'channelGlyph: ChannelGlyphSchema.optional(),' packages/contracts/src/threads/active-tasks.ts
grep -Fq 'export const ChannelGlyphSchema = z.enum(CHANNEL_GLYPH_NAMES);' packages/contracts/src/bots/channel.ts
grep -Fq 'export const ChannelThemeSchema = z.enum(CHANNEL_THEME_KEYS);' packages/contracts/src/bots/channel.ts
grep -Fq 'activeTasks: oc.input(ActiveTasksInputSchema).output(ActiveTasksOutputSchema),' packages/contracts/src/threads/threads-rpc.ts
grep -Fq '} from "./threads/active-tasks.js";' packages/contracts/src/index.ts
grep -Fq 'export function crossChannelAvatarTask(' apps/mobile/lib/thread/avatar-progress.ts
grep -Fq 'export function mergeAvatarTasks(' apps/mobile/lib/thread/avatar-progress.ts
grep -Fq 'export function avatarTaskClaimKeys(' apps/mobile/lib/thread/avatar-progress.ts
grep -Fq 'export function isFresherAvatarTask(' apps/mobile/lib/thread/avatar-progress.ts
grep -Fq 'export function avatarRingBadgeCount(' apps/mobile/lib/thread/avatar-progress.ts
grep -Fq 'if (tasks.length !== 1) return null;' apps/mobile/lib/thread/avatar-progress.ts
grep -Fq 'export function useActiveTasks(' apps/mobile/lib/thread/use-active-tasks.ts
grep -Fq 'ACTIVE_TASKS_BUSY_INTERVAL_MS = 3_000;' apps/mobile/lib/thread/use-active-tasks.ts
grep -Fq 'ACTIVE_TASKS_IDLE_INTERVAL_MS = 10_000;' apps/mobile/lib/thread/use-active-tasks.ts
grep -Fq 'export async function fetchActiveTasks(' apps/mobile/lib/thread/use-active-tasks.ts
grep -Fq '"threads/activeTasks"' apps/mobile/lib/thread/use-active-tasks.ts
grep -Fq 'useAppForeground' apps/mobile/lib/thread/use-active-tasks.ts
grep -Fq 'useActiveTasks({ enabled: isMainChat && Boolean(botId) })' apps/mobile/components/thread/header/chat-header-bar.tsx
grep -Fq 'mergeAvatarTasks(localAvatarTasks, crossChannel.tasks,' apps/mobile/components/thread/header/chat-header-bar.tsx
grep -Fq 'progressTotalCount={avatarTotalCount}' apps/mobile/components/thread/header/chat-header-bar.tsx
grep -Fq 'currentThreadId={snapshot?.threadId}' apps/mobile/components/thread/header/chat-header-bar.tsx
grep -Fq 'progressTasks={avatarTasks}' apps/mobile/components/thread/header/chat-header-bar.tsx
grep -Fq 'collectAvatarTasks(snapshot)' apps/mobile/components/thread/header/chat-header-bar.tsx
grep -Fq 'totalCount={progressTotalCount}' apps/mobile/components/thread/header/chat-header-hero.tsx
grep -Fq 'pathname: "/thread"' apps/mobile/components/thread/header/chat-header-hero.tsx
grep -Fq 'botId: target.botId' apps/mobile/components/thread/header/chat-header-hero.tsx
grep -Fq 'threadId: task.threadId' apps/mobile/components/thread/header/chat-header-hero.tsx
grep -Fq 'onOpenTask={openTask}' apps/mobile/components/thread/header/chat-header-hero.tsx
grep -Fq 'active-task-channel-badge-' apps/mobile/components/thread/active-tasks-sheet.tsx
grep -Fq 'active-task-open-' apps/mobile/components/thread/active-tasks-sheet.tsx
grep -Fq 'task.threadId !== currentThreadId' apps/mobile/components/thread/active-tasks-sheet.tsx
grep -Fq '<ChannelGlyphBadge' apps/mobile/components/thread/active-tasks-sheet.tsx
grep -Fq 'Main channel' apps/mobile/components/thread/active-tasks-sheet.tsx
grep -Fq 'Go to' apps/mobile/components/thread/active-tasks-sheet.tsx
grep -Fq 'Tasks running in any channel will show up here.' apps/mobile/components/thread/active-tasks-sheet.tsx
grep -Fq 'const count = avatarRingBadgeCount(tasks, totalCount);' apps/mobile/components/thread/header/avatar-progress-ring.tsx
grep -Fq 'cross-channel active tasks (up113)' apps/mobile/lib/thread/avatar-progress.test.ts
grep -Fq 'mergeAvatarTasks (Build 82)' apps/mobile/lib/thread/avatar-progress.test.ts
grep -Fq 'polls every 3 s with active work and every 10 s when idle' apps/mobile/lib/thread/use-active-tasks.test.tsx
grep -Fq 'returns null instead of throwing for 404, contract mismatch and offline' apps/mobile/lib/thread/use-active-tasks.test.tsx
grep -Fq 'renders the source channel badge with its glyph, theme plate and name, marking the main channel' apps/mobile/components/thread/active-tasks-sheet.test.tsx
grep -Fq 'offers 「Go to ›」 only for tasks in another chat and reports the tapped task' apps/mobile/components/thread/active-tasks-sheet.test.tsx
grep -Fq 'passes the cross-channel total to the ring and jumps to another channel' apps/mobile/components/thread/header/chat-header-hero.test.tsx
grep -Fq 'msgstr "前往"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "主频道"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "任意频道有进行中的任务时都会显示在这里。"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "主頻道"' packages/i18n/locales/zh-TW/messages.po
grep -Fq 'msgstr "任意頻道有進行中的任務時都會顯示在這裡。"' packages/i18n/locales/zh-TW/messages.po
if grep -Fq 'rpc("threads/activeTasks"' apps/mobile/lib/thread/avatar-progress.ts; then
  echo "::error::snapshot collector must stay offline-only; the cross-channel summary belongs to use-active-tasks.ts"
  exit 1
fi
# Stage 87 (Build 83 / Pig Duet 1.1.9) — cross-screen UI/animation polish (no top-header
# fade/blur changes): the avatar ring follows only the current channel's tasks (other channels
# show a count badge on the top-left drawer button; the task sheet still lists every channel);
# running/queued work spins, waiting_reply/waiting_handoff breathes amber, and the last task
# flashes/contracts out; synced peer rows get a left channel-theme accent bar and fade-in; bottom
# workspace tabs/voice/action controls get press-scale bounce and the orange waveform button
# pulses; the channel drawer marks active tasks with running or amber waiting dots; ActiveTasks
# rows transition on add/remove and a task jump flashes the landed header; TerminalSheet fades
# newly polled lines and offers a jump-to-latest pill while scrolled up; CodeActivitySteps
# animates expand/collapse; Ask/Command Approval cards bounce on press with selection haptics and
# a selected-option check pop. Version goes to 1.1.9 (buildNumber 83).
git apply -v "$HERE/client-stage87.patch"
grep -Fq '"version": "1.1.9"' apps/mobile/app.json
grep -Fq '"buildNumber": "83"' apps/mobile/app.json
grep -Fq 'expect(app.version).toBe("1.1.9");' apps/mobile/lib/platform/build-config/app-config.test.ts
grep -Fq 'expect(app.ios.buildNumber).toBe("83");' apps/mobile/lib/platform/build-config/app-config.test.ts
grep -Fq 'export function avatarRingMotion(' apps/mobile/lib/thread/avatar-progress.ts
grep -Fq 'export function avatarTasksForChannel(' apps/mobile/lib/thread/avatar-progress.ts
grep -Fq 'export function crossChannelOtherTaskCount(' apps/mobile/lib/thread/avatar-progress.ts
grep -Fq 'AVATAR_RING_COMPLETION_MS' apps/mobile/components/thread/header/avatar-progress-ring.tsx
grep -Fq 'avatarRingPalette(appearance, motion)' apps/mobile/components/thread/header/avatar-progress-ring.tsx
grep -Fq 'testID="avatar-progress-completion"' apps/mobile/components/thread/header/avatar-progress-ring.tsx
grep -Fq 'const count = shown ? avatarRingBadgeCount(shown.tasks, shown.totalCount) : 0;' apps/mobile/components/thread/header/avatar-progress-ring.tsx
grep -Fq 'avatarTasksForChannel(' apps/mobile/components/thread/header/chat-header-hero.tsx
grep -Fq 'tasks={allProgressTasks}' apps/mobile/components/thread/header/chat-header-hero.tsx
grep -Fq 'testID="chat-header-landing-flash"' apps/mobile/components/thread/header/chat-header-hero.tsx
grep -Fq 'landingFlash: "1"' apps/mobile/components/thread/header/chat-header-hero.tsx
grep -Fq 'testID="chat-header-drawer-badge"' apps/mobile/components/thread/header/chat-header-bar.tsx
grep -Fq 'crossChannelOtherTaskCount(' apps/mobile/components/thread/header/chat-header-bar.tsx
grep -Fq 'testID="peer-receipt-accent"' apps/mobile/components/thread/peer-receipt-line.tsx
grep -Fq 'useChannelPref(bot?.id)' apps/mobile/components/thread/peer-receipt-line.tsx
grep -Fq 'enterStyle' apps/mobile/components/thread/peer-receipt-line.tsx
grep -Fq 'PressScale' apps/mobile/components/thread/thread-workspace-bar.tsx
grep -Fq 'scaleTo={0.93}' apps/mobile/components/thread/thread-workspace-bar.tsx
grep -Fq 'composer-voice-wave-pulse' apps/mobile/components/composer/thread-composer.tsx
grep -Fq 'DrawerActivityDot' apps/mobile/components/thread/channel-quick-drawer.tsx
grep -Fq 'drawer-task-dot-${motion}' apps/mobile/components/thread/channel-quick-drawer.tsx
grep -Fq 'avatarRingPalette(appearance, "waiting").badgeBg' apps/mobile/components/thread/channel-quick-drawer.tsx
grep -Fq 'LinearTransition.duration(220)' apps/mobile/components/thread/active-tasks-sheet.tsx
grep -Fq 'exiting={FadeOut.duration(150)}' apps/mobile/components/thread/active-tasks-sheet.tsx
grep -Fq 'terminal-jump-bottom' apps/mobile/components/pig-code/terminal-sheet.tsx
grep -Fq 'terminal-history-new-' apps/mobile/components/pig-code/terminal-sheet.tsx
grep -Fq 'LinearTransition.duration(200)' apps/mobile/components/pig-code/code-activity-steps.tsx
grep -Fq 'FadeIn.duration(180)' apps/mobile/components/pig-code/code-activity-steps.tsx
grep -Fq 'AnimatedPressable' apps/mobile/components/cards/AskActions.tsx
grep -Fq 'scale: 1 - held.value * 0.055' apps/mobile/components/cards/AskActions.tsx
grep -Fq 'hapticSuccess();' apps/mobile/components/cards/AskActions.tsx
grep -Fq 'ask-option-check' apps/mobile/components/cards/AskOptionRow.tsx
grep -Fq 'withSpring(1, { mass: 0.35, stiffness: 420, damping: 14 })' apps/mobile/components/cards/AskOptionRow.tsx
grep -Fq '<PressScale' apps/mobile/components/cards/command-approval-detail.tsx
grep -Fq 'keeps only the current channel' apps/mobile/lib/thread/avatar-progress.test.ts
grep -Fq 'marks active channel tasks with a running shimmer dot or an amber waiting dot' apps/mobile/components/thread/channel-quick-drawer.test.tsx
grep -Fq 'fades in newly polled lines and shows the jump pill while scrolled up' apps/mobile/components/pig-code/terminal-sheet.test.tsx
grep -Fq 'flashes the target header once when a task row lands in this chat' apps/mobile/components/thread/header/chat-header-hero.test.tsx
# Stage 88 (Build 84 / Pig Duet 1.1.10) — cross-channel/topic-channel motion polish, reply
# ergonomics and the long-quote jump fix: the topic channel header pill's 28 pt badge gains the
# same task-status ring as the avatar (rotating arc while running, warm amber breath while
# waiting_reply/waiting_handoff, short contraction/flash when the last task settles) driven only
# by the current sub-channel's tasks, with no count capsule and the pill layout unchanged; the
# main channel drawer button's cross-channel count badge breathes gently on a ~2 s cycle and
# holds still with reduced motion; QuickReplyPills fade/slide in staggered, spring under the
# finger and give selection haptics; ScrollToBottomButton floats in/out with a spring and pulses
# when unread count grows; the composer's Call/Send/Stop glyph switch uses spring scale and the
# attachment tray glides its height with a fade-out exit; QuotedMessageCard drops the global
# LayoutAnimation, never clears its measurement during render, and keeps one stable text
# subtree across collapse/expand so long quoted text no longer jumps; ComposerReplyBar stays one
# clipped line for long quotes. Version goes to 1.1.10 (buildNumber 84).
git apply -v "$HERE/client-stage88.patch"
grep -Fq '"version": "1.1.10"' apps/mobile/app.json
grep -Fq '"buildNumber": "84"' apps/mobile/app.json
grep -Fq 'expect(app.version).toBe("1.1.10");' apps/mobile/lib/platform/build-config/app-config.test.ts
grep -Fq 'expect(app.ios.buildNumber).toBe("84");' apps/mobile/lib/platform/build-config/app-config.test.ts
grep -Fq 'export const TOPIC_BADGE_RING_SIZE = 40;' apps/mobile/components/thread/header/avatar-progress-ring.tsx
grep -Fq 'export function TopicChannelProgressRing(' apps/mobile/components/thread/header/avatar-progress-ring.tsx
grep -Fq 'testID="topic-progress-ring"' apps/mobile/components/thread/header/avatar-progress-ring.tsx
grep -Fq 'testID="topic-progress-completion"' apps/mobile/components/thread/header/avatar-progress-ring.tsx
grep -Fq 'TopicChannelProgressRing tasks={inProgressTasks}' apps/mobile/components/thread/header/chat-header-hero.tsx
grep -Fq 'topicBadgeWrap' apps/mobile/components/thread/header/chat-header-hero.tsx
grep -Fq 'drawerBadgePulse' apps/mobile/components/thread/header/chat-header-bar.tsx
grep -Fq 'duration: 1000, easing: Easing.inOut(Easing.ease)' apps/mobile/components/thread/header/chat-header-bar.tsx
grep -Fq 'QuickReplyPill' apps/mobile/components/thread/quick-reply-pills.tsx
grep -Fq 'PILL_STAGGER_MS = 45' apps/mobile/components/thread/quick-reply-pills.tsx
grep -Fq 'hapticSelection();' apps/mobile/components/thread/quick-reply-pills.tsx
grep -Fq 'FadeInDown.springify()' apps/mobile/components/thread/scroll-to-bottom-button.tsx
grep -Fq 'withSequence(' apps/mobile/components/thread/scroll-to-bottom-button.tsx
grep -Fq 'FadeOutDown.duration(160)' apps/mobile/components/composer-attach-tray.tsx
grep -Fq 'LinearTransition.duration(220)' apps/mobile/components/composer-attach-tray.tsx
grep -Fq 'damping: 13, stiffness: 320, mass: 0.55' apps/mobile/components/composer/thread-composer.tsx
grep -Fq 'type QuoteMeasurement' apps/mobile/components/thread/reply-line.tsx
grep -Fq 'QuoteTextContainer' apps/mobile/components/thread/reply-line.tsx
if grep -Fq 'LayoutAnimation' apps/mobile/components/thread/reply-line.tsx; then
  echo "::error::quoted messages must not use global LayoutAnimation"
  exit 1
fi
grep -Fq 'maxHeight: collapsedHeight' apps/mobile/components/thread/reply-line.tsx
grep -Fq 'drives the badge ring only from the current sub-channel' apps/mobile/components/thread/header/chat-header-hero.test.tsx
grep -Fq 'breathes the drawer count badge on a gentle ~2 s cycle' apps/mobile/components/thread/header/chat-header-bar.test.tsx
grep -Fq 'contracts and fades the topic ring out after the last task settles' apps/mobile/components/thread/header/avatar-progress-ring.test.tsx
grep -Fq 'pulses the scroll-to-bottom pill when a new unread message arrives' apps/mobile/components/thread/thread-list-controls.test.tsx
grep -Fq "keeps a long collapsed quote's height and text node stable" apps/mobile/components/thread/thread-card-width.test.tsx
grep -Fq 'springs the trailing Call/Send glyph switch' apps/mobile/components/composer/thread-composer.test.tsx
grep -Fq 'draws the synced-peer thread with its channel theme accent bar on the left' apps/mobile/components/thread/peer-receipt-line.test.tsx
grep -Fq 'shows the other-channel active task count badge on the drawer button' apps/mobile/components/thread/header/chat-header-bar.test.tsx
# Stage 89 (Build 85 / Pig Duet 1.1.11) — Computer tab refresh on the Duet warm paper: the
# desktop preview card fits its landscape screen at 16:10 (no tall grey letterbox), the footer
# stops repeating the computer's name beside Take control and only shows a different status
# (a bot using it, a teammate in control, asleep); the Computer/Team-Private segmented row,
# Cloud computer details and the privacy-curtain switch share one compact settings card with
# light hairline dividers and inline icons; My Computer drops its nested bordered state box for
# the same warm card surface, breathing room and hairline divider; and the Chinese catalogs no
# longer put an English space before 的电脑 after a bot's name. Version goes to 1.1.11 (buildNumber 85).
git apply -v "$HERE/client-stage89.patch"
grep -Fq '"version": "1.1.11"' apps/mobile/app.json
grep -Fq '"buildNumber": "85"' apps/mobile/app.json
grep -Fq 'expect(app.version).toBe("1.1.11");' apps/mobile/lib/platform/build-config/app-config.test.ts
grep -Fq 'expect(app.ios.buildNumber).toBe("85");' apps/mobile/lib/platform/build-config/app-config.test.ts
grep -Fq 'aspectRatio: 16 / 10,' apps/mobile/app/computer.tsx
grep -Fq 'testID="computer-preview"' apps/mobile/app/computer.tsx
grep -Fq 'footerStatus = contextStatus === label ? null : contextStatus' apps/mobile/app/computer.tsx
grep -Fq 'testID="computer-settings-group"' apps/mobile/app/computer.tsx
grep -Fq 'testID="computer-details-row"' apps/mobile/app/computer.tsx
grep -Fq 'testID="privacy-curtain-row"' apps/mobile/app/computer.tsx
grep -Fq 'duet.settingsPageBackground' apps/mobile/app/computer.tsx
grep -Fq 'stacked={stacked}' apps/mobile/app/computer.tsx
if grep -Fq 'overviewChips' apps/mobile/app/computer.tsx; then
  echo "::error::computer page chips must stay inside the settings group card"
  exit 1
fi
grep -Fq 'android="desktop-outline"' apps/mobile/components/computers/computer-mode-picker.tsx
grep -Fq 'duet.settingsCardSurface' apps/mobile/components/computers/user-computer-section.tsx
grep -Fq 'testID="user-computer-divider"' apps/mobile/components/computers/user-computer-section.tsx
if grep -Fq 'styles.stateBox' apps/mobile/components/computers/user-computer-section.tsx; then
  echo "::error::My Computer must not nest a bordered state box inside its card"
  exit 1
fi
grep -Fq 'msgstr "{name}的电脑"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "{name}的電腦"' packages/i18n/locales/zh-TW/messages.po
grep -Fq 'msgstr "正在恢复 {name}的电脑"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "正在復原 {name}的電腦"' packages/i18n/locales/zh-TW/messages.po
grep -Fq 'fits the preview to a 16:10 frame instead of a tall letterboxed box' apps/mobile/lib/computers/computer-screen.test.tsx
grep -Fq 'groups the computer mode, details and privacy curtain in one settings card' apps/mobile/lib/computers/computer-screen.test.tsx
grep -Fq 'lays My Computer states on the warm card with a hairline divider, not a nested border box' apps/mobile/components/computers/computer-cockpit.test.tsx
# Stage 90 (Build 86 / Pig Duet 1.1.12) — client performance pass and E2E bundle-id alignment:
# - useScreenQuery only refetches on focus/foreground when its answer is stale, and the
#   low-frequency Space catalogs, skill/MCP lists and settings keep a 5-minute staleTime; chat
#   focus reuses a roster read moments ago and skips a repeated device-calendar check, cutting a
#   channel switch from ~25 concurrent RPCs to a handful while SSE invalidation, reads and
#   manual refresh still refresh immediately;
# - a live progress:<runId> streaming row is kept out of the stable transcript: 60 ms deltas
#   publish to a streaming store that only the streaming bubble subscribes to, the settled
#   transcript folds skip the live rows, and streaming Markdown re-parses at most every 120 ms
#   (the settled text renders at once), with the existing stable-key hand-off kept;
# - read-only snapshot polling moves to 1.5 s / 10 s, idle activeTasks polling to 15 s and the
#   header cross-channel poll pauses while another screen covers the chat;
# - the Maestro E2E harness, base flows and screenshot runner all use com.ingnez.pigduet.
# Version goes to 1.1.12 (buildNumber 86).
git apply -v "$HERE/client-stage90.patch"
grep -Fq '"version": "1.1.12"' apps/mobile/app.json
grep -Fq '"buildNumber": "86"' apps/mobile/app.json
grep -Fq 'expect(app.version).toBe("1.1.12");' apps/mobile/lib/platform/build-config/app-config.test.ts
grep -Fq 'expect(app.ios.buildNumber).toBe("86");' apps/mobile/lib/platform/build-config/app-config.test.ts
grep -Fq 'queryRef.current.isStale' apps/mobile/lib/query/screen-query.ts
grep -Fq 'export const LOW_FREQUENCY_RPC_STALE_MS' apps/mobile/lib/query/query.ts
grep -Fq '"models/credentials": CATALOG_STALE_MS' apps/mobile/lib/query/query.ts
grep -Fq '"mcp/servers/list": CATALOG_STALE_MS' apps/mobile/lib/query/query.ts
grep -Fq 'read.staleTime ?? 0' apps/mobile/lib/query/query.ts
grep -Fq 'export const MENTION_ROSTER_FOCUS_FRESH_MS = 60_000;' apps/mobile/lib/thread/thread-bots.ts
grep -Fq 'refreshMentionRosterOnFocus' apps/mobile/components/thread/thread-screen.tsx
grep -Fq 'export const DEVICE_CALENDAR_VISIT_FRESH_MS = 15_000;' apps/mobile/lib/personal-calendar/use-device-calendar.ts
grep -Fq 'export function createThreadStreamingStore' apps/mobile/lib/thread/thread-streaming.ts
grep -Fq 'export function isProgressOnlySnapshotChange' apps/mobile/lib/thread/thread-streaming.ts
grep -Fq 'isProgressOnlySnapshotChange(previousPublished, visible)' apps/mobile/lib/thread/thread-history.ts
grep -Fq 'streaming.publish(' apps/mobile/lib/thread/thread-history.ts
grep -Fq 'useStableProgressSplit' apps/mobile/lib/thread/thread-transcript.ts
grep -Fq 'StreamingMessageRow' apps/mobile/components/thread/thread-rows.tsx
grep -Fq 'useStreamingThreadMessage' apps/mobile/components/thread/thread-rows.tsx
grep -Fq 'streaming: history.streaming' apps/mobile/components/thread/thread-screen.tsx
grep -Fq 'export const STREAMING_MARKDOWN_THROTTLE_MS = 120;' packages/chat-ui/src/markdown.native.tsx
grep -Fq 'COMET_TAIL' apps/mobile/components/thread/header/avatar-progress-ring.tsx
grep -Fq 'avatar-progress-comet' apps/mobile/components/thread/header/avatar-progress-ring.tsx
grep -Fq 'avatar-progress-halo' apps/mobile/components/thread/header/avatar-progress-ring.tsx
grep -Fq 'topic-progress-comet' apps/mobile/components/thread/header/avatar-progress-ring.tsx
grep -Fq 'avatarRingPalette(appearance, motion, color)' apps/mobile/components/thread/header/avatar-progress-ring.tsx
grep -Fq 'TopicChannelProgressRing tasks={inProgressTasks} color={topicRingColor}' apps/mobile/components/thread/header/chat-header-hero.tsx
grep -Fq 'AvatarProgressRing tasks={inProgressTasks} color={avatarRingColor}' apps/mobile/components/thread/header/chat-header-hero.tsx
grep -Fq 'onLongPress={openChannelDetails}' apps/mobile/components/thread/header/chat-header-hero.tsx
grep -Fq 'View in-progress tasks' apps/mobile/components/thread/header/chat-header-hero.tsx
if grep -Fq 'peer-receipt-accent' apps/mobile/components/thread/peer-receipt-line.tsx; then
  echo "::error::the peer receipt line must not draw a standalone accent bar"
  exit 1
fi
test -f apps/mobile/lib/channels/chat-accent.ts
grep -Fq 'export function resolveChatAccent' apps/mobile/lib/channels/chat-accent.ts
grep -Fq 'export function stripBotColor' apps/mobile/lib/channels/chat-accent.ts
grep -Fq 'ChatAccentProvider' apps/mobile/components/thread/thread-screen.tsx
grep -Fq 'resolveUserBubble(chatAppearance, darkAppearance ? "dark" : "light", chatAccent)' apps/mobile/components/thread/thread-screen.tsx
grep -Fq 'useChatAccent' apps/mobile/components/thread/message-bubble.tsx
grep -Fq 'useChatAccent' apps/mobile/components/composer/thread-composer.tsx
grep -Fq 'useChatAccent' apps/mobile/components/thread/thread-workspace-bar.tsx
grep -Fq 'StreamingGlowBorder' apps/mobile/components/thread/message-bubble.tsx
test -f apps/mobile/components/thread/streaming-glow-border.tsx
grep -Fq 'const sendFill = chatAccent?.accent ?? tokens.primary' apps/mobile/components/composer/thread-composer.tsx
grep -Fq 'accent: chatAccent' apps/mobile/components/composer/thread-composer.tsx
grep -Fq 'FadeInDown.springify().damping(18).stiffness(220)' apps/mobile/components/thread/active-tasks-sheet.tsx
grep -Fq 'PIG_CODE_STATUS_STALE_MS' apps/mobile/components/pig-code/pig-code-pane.tsx
grep -Fq 'PIG_CODE_LIST_STALE_MS' apps/mobile/components/pig-code/pig-code-pane.tsx
grep -Fq 'const needModels =' apps/mobile/components/pig-code/pig-code-pane.tsx
grep -Fq 'catalogWasFallback' apps/mobile/components/pig-code/code-composer.tsx
if ! grep -A12 '  header: {' apps/mobile/components/pig-code/pig-code-pane.tsx | grep -Fq 'zIndex: 5,'; then
  echo "::error::Pig Code header must sit above headerBackdrop (zIndex 5)"
  exit 1
fi
grep -Fq 'useThrottledStreamingMarkdown' packages/chat-ui/src/markdown.native.tsx
grep -Fq 'const READ_ONLY_ACTIVE_REFRESH_MS = 1_500;' apps/mobile/lib/thread/refresh.ts
grep -Fq 'const READ_ONLY_IDLE_REFRESH_MS = 10_000;' apps/mobile/lib/thread/refresh.ts
grep -Fq 'export const ACTIVE_TASKS_IDLE_INTERVAL_MS = 15_000;' apps/mobile/lib/thread/use-active-tasks.ts
grep -Fq 'useActiveTasks({ enabled: isMainChat && Boolean(botId) && focused })' apps/mobile/components/thread/header/chat-header-bar.tsx
grep -Fq 'appId: com.ingnez.pigduet' apps/mobile/e2e/ios-screenshots/flows/thread.yaml
grep -Fq 'appId: com.ingnez.pigduet' apps/mobile/e2e/ios-screenshots/subflows/first-launch.yaml
grep -Fq 'const APP_ID = "com.ingnez.pigduet";' packages/testkit/src/screenshots/ios-app-screenshots.ts
grep -Fq 'appId: com.ingnez.pigduet' ../e2e-harness/overlays/ios-screenshots/flows/thread.yaml
grep -Fq 'appId: com.ingnez.pigduet' ../e2e-harness/overlays/ios-screenshots/subflows/sign-in.yaml
grep -Fq '"appId: com.ingnez.pigduet",' ../e2e-harness/patch-harness-hierarchy.py
grep -Fq 'com.ingnez.pigduet' ../e2e-harness/extra-device.sh
grep -Fq 'com.ingnez.pigduet' ../sim-v37-ui-e2e.sh
if grep -Fq 'com.rakazo.app' ../sim-v37-ui-e2e.sh || grep -rFq 'com.rakazo.app' ../e2e-harness/overlays ../e2e-harness/extra-device.sh ../e2e-harness/patch-harness-hierarchy.py; then
  echo "::error::E2E harness still names the upstream bundle id com.rakazo.app"
  exit 1
fi
if grep -rFq 'com.rakazo.app' apps/mobile/e2e/ios-screenshots; then
  echo "::error::E2E flows still name the upstream bundle id com.rakazo.app"
  exit 1
fi
# Stage 91 (Build 87 / Pig Duet 1.1.13) — old Pig Code threads can switch model/options again
# (up115 threadSend selection): the thread model sheet is no longer read-only — tapping a model or
# option marks the selection as edited, keeps it locally across preview/list polls, keeps the
# thread's Runtime choice when switching models, and sends the chosen agent/model/customProviderId/
# reasoningEffort/options/runtimeMode with the next follow-up; an untouched follow-up still sends
# only the message + attachments, and the contracts pig-code.ts matches up115 byte-for-byte
# (modelOptionMap, modelSelection, threadSend selection fields). Version goes to 1.1.13 (buildNumber 87).
git apply -v "$HERE/client-stage91.patch"
grep -Fq '"version": "1.1.13"' apps/mobile/app.json
grep -Fq '"buildNumber": "87"' apps/mobile/app.json
grep -Fq 'expect(app.version).toBe("1.1.13");' apps/mobile/lib/platform/build-config/app-config.test.ts
grep -Fq 'expect(app.ios.buildNumber).toBe("87");' apps/mobile/lib/platform/build-config/app-config.test.ts
grep -Fq 'const modelSelection = z' packages/contracts/src/coding/pig-code.ts
grep -Fq 'modelSelection: modelSelection.optional(),' packages/contracts/src/coding/pig-code.ts
grep -Fq 'export function threadSelectionPayload(' apps/mobile/lib/pig-code/catalog.ts
grep -Fq 'export function reasoningEffortFor(' apps/mobile/lib/pig-code/catalog.ts
grep -Fq 'threadSelectionPayload(entry, selection, activeAgent, customProviderId)' apps/mobile/components/pig-code/code-composer.tsx
grep -Fq 'threadSelectionEdited.current' apps/mobile/components/pig-code/code-composer.tsx
grep -Fq 'setThreadEdited(true)' apps/mobile/components/pig-code/code-composer.tsx
grep -Fq 'group.field === "runtimeMode"' apps/mobile/components/pig-code/code-composer.tsx
grep -Fq 'extras?.customProviderId ? { customProviderId: extras.customProviderId }' apps/mobile/lib/pig-code/model.ts
grep -Fq 'pig-code-thread-model-changed' apps/mobile/components/pig-code/model-options-sheet.tsx
grep -Fq 'For this session' apps/mobile/components/pig-code/model-options-sheet.tsx
grep -Fq 'const editable = !!selectionRow && focusedRow?.key === selectionRow.key;' apps/mobile/components/pig-code/model-options-sheet.tsx
if grep -Fq 'Follow-ups keep this session' apps/mobile/components/pig-code/model-options-sheet.tsx; then
  echo "::error::the thread model sheet still claims follow-ups cannot change models"
  exit 1
fi
grep -Fq 'msgstr "本次会话生效"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "更改会应用到本次追问及之后的对话。"' packages/i18n/locales/zh-CN/messages.po
grep -Fq 'msgstr "本次會話生效"' packages/i18n/locales/zh-TW/messages.po
grep -Fq 'msgstr "變更會套用到本次追問及之後的對話。"' packages/i18n/locales/zh-TW/messages.po
grep -Fq 'switches an existing thread' apps/mobile/components/pig-code/pig-code-pane.test.tsx
test -f packages/contracts/src/coding/pig-code.test.ts
# Stage 92 (Build 88 / Pig Duet 1.1.14) — Pig Code's model sheet stays open and unlocks every
# provider tab: picking a model no longer closes the sheet, and switching to any agent / Favorites
# tab makes its focused built-in model's options editable immediately. Tapping an option row or
# picking a value on another provider's tab also selects that focused model in the same update
# (agent + model + option values + threadEdited), so a follow-up's threadSend carries the new
# agent/model/options and a new task sends its chosen agent/model/options. The chat header frost
# is solid through the controls (IMG_3973) so scrolled tables and text never show through ☰ / 🔍 /
# account buttons. Version goes to 1.1.14 (buildNumber 88).
git apply -v "$HERE/client-stage92.patch"
grep -Fq '"version": "1.1.14"' apps/mobile/app.json
grep -Fq '"buildNumber": "88"' apps/mobile/app.json
grep -Fq 'expect(app.version).toBe("1.1.14");' apps/mobile/lib/platform/build-config/app-config.test.ts
grep -Fq 'expect(app.ios.buildNumber).toBe("88");' apps/mobile/lib/platform/build-config/app-config.test.ts
grep -Fq 'const editable = !!focusedRow && !focusedRow.custom;' apps/mobile/components/pig-code/model-options-sheet.tsx
grep -Fq 'const focusedIsSelection = !!focusedRow && focusedRow.key === selectionRow?.key;' apps/mobile/components/pig-code/model-options-sheet.tsx
grep -Fq 'onSelectOption: (group: CodeOptionGroup, value: string, target?: ModelSheetTarget) => void;' apps/mobile/components/pig-code/model-options-sheet.tsx
grep -Fq 'onSelectOption(group, item.id, targetForFocused());' apps/mobile/components/pig-code/model-options-sheet.tsx
grep -Fq 'function chooseOption(group: CodeOptionGroup, value: string, next?: ModelSheetTarget)' apps/mobile/components/pig-code/code-composer.tsx
grep -Fq 'values: { ...modelValues(nextAgent, next.model, current.values), [group.id]: value }' apps/mobile/components/pig-code/code-composer.tsx
if grep -Fq 'const editable = !!selectionRow && focusedRow?.key === selectionRow.key;' apps/mobile/components/pig-code/model-options-sheet.tsx; then
  echo "::error::the model sheet still locks options behind the selected row"
  exit 1
fi
if sed -n '/function chooseModel(/,/^  }/p' apps/mobile/components/pig-code/code-composer.tsx | grep -Fq 'setModelOpen(false)'; then
  echo "::error::choosing a model still closes the model sheet"
  exit 1
fi
grep -Fq 'lets a new task switch to Claude and edit options without closing the model sheet' apps/mobile/components/pig-code/new-task-sheet.test.tsx
grep -Fq 'lets an existing Codex thread switch to Claude and edit options without picking a model first' apps/mobile/components/pig-code/pig-code-pane.test.tsx
grep -Fq "auto-selects the focused favorite when editing options in a thread's Favorites tab" apps/mobile/components/pig-code/pig-code-pane.test.tsx
# Build 88 also makes the chat header paper solid through the controls (IMG_3973): scrolled tables
# and text never show through the buttons; the wash then fades smoothly to clear before content.
grep -Fq 'function chatHeaderFrostStops(' apps/mobile/components/thread/header/chat-header-frost.tsx
grep -Fq 'const stops = [{ offset: 0, blur: TOP_BLUR, wash: 1 }];' apps/mobile/components/thread/header/chat-header-frost.tsx
grep -Fq 'wash: fade(t ** 2.5),' apps/mobile/components/thread/header/chat-header-frost.tsx
if grep -Fq 'const TOP_WASH = 0.66;' apps/mobile/components/thread/header/chat-header-frost.tsx; then
  echo "::error::the chat header frost still lets text show through the controls"
  exit 1
fi
grep -Fq 'keeps the chat paper solid behind the controls' apps/mobile/components/thread/header/chat-header-frost.test.tsx
grep -Fq 'expect(top).toBe(1);' apps/mobile/components/thread/header/chat-header-bar.test.tsx
# Stage 93 (Build 89 / Pig Duet 1.1.15) — long quoted replies stop shaking the chat list and the
# live-voice key stays on the right while a reply generates. QuotedMessageCard no longer lets a
# clipped native line report (the collapsed maxHeight clips iOS TextKit to the lines that fit,
# reading 12 instead of 16) look like a short quote: clipped fragments are detected by text
# coverage, a quote's layout only grows, and an unclipped (or estimated) verdict is never lowered
# by a clipped report, which ends the expand <-> collapse height feedback loop. The composer
# keeps the live-voice Call pill right beside the Stop pill while generating (same trailing row,
# the dictation mic keeps its own slot), so a live call can be started mid-reply.
# Version goes to 1.1.15 (buildNumber 89).
git apply -v "$HERE/client-stage93.patch"
grep -Fq '"version": "1.1.15"' apps/mobile/app.json
grep -Fq '"buildNumber": "89"' apps/mobile/app.json
grep -Fq 'expect(app.version).toBe("1.1.15");' apps/mobile/lib/platform/build-config/app-config.test.ts
grep -Fq 'expect(app.ios.buildNumber).toBe("89");' apps/mobile/lib/platform/build-config/app-config.test.ts
grep -Fq 'export function isClippedQuoteLayout(' apps/mobile/components/thread/reply-line.tsx
grep -Fq 'export function mergeQuoteMeasurement(' apps/mobile/components/thread/reply-line.tsx
grep -Fq 'clipped: isClippedQuoteLayout(lines, safeText),' apps/mobile/components/thread/reply-line.tsx
grep -Fq 'Math.max(estimateQuoteLineCount(safeText), measured?.layout.count ?? 0)' apps/mobile/components/thread/reply-line.tsx
grep -Fq 'if (canAnimate && animHeightRef.current && (next || verifiedFullHeight !== undefined)) {' apps/mobile/components/thread/reply-line.tsx
if grep -Fq 'const lineCount = measured?.count ?? estimateQuoteLineCount(safeText);' apps/mobile/components/thread/reply-line.tsx; then
  echo "::error::the quote fold still trusts a clipped line count (jitter loop)"
  exit 1
fi
grep -Fq 'detects a clipped line report and keeps the larger measurement for the same quote' apps/mobile/components/thread/thread-card-width.test.tsx
grep -Fq 'keeps a long quote collapsed when the clipped layout reports only the lines that fit' apps/mobile/components/thread/thread-card-width.test.tsx
grep -Fq 'const callBesideStop =' apps/mobile/components/composer/thread-composer.tsx
grep -Fq 'testID="composer-call-beside-stop"' apps/mobile/components/composer/thread-composer.tsx
grep -Fq 'keeps the live voice key beside Stop while generating and starts a live call from it' apps/mobile/components/composer/thread-composer.test.tsx
grep -Fq 'keeps the live voice key beside composer-stop in 1:1 when canStop' apps/mobile/components/composer/thread-composer.test.tsx
# Stage 94 (Build 90 / Pig Duet 1.1.16) — every channel can load older history again. Build 88/89
# saved snapshots stored their transcript with `olderCursor: null`, and a connected `threads/get`
# refresh kept that null (mergeThreadHistory returned previous.olderCursor), dropping the server's
# real cursor so the load-earlier button disappeared and threads/messages was never requested.
# mergeThreadHistory now heals a null cursor from the oldest durable seq of the merged transcript
# when the server page still has older history and that seq is past 0; savedThreadSnapshot keeps
# the cursor (pointing at the oldest kept seq after slicing to 100) instead of writing null.
# Version goes to 1.1.16 (buildNumber 90).
git apply -v "$HERE/client-stage94.patch"
grep -Fq '"version": "1.1.16"' apps/mobile/app.json
grep -Fq '"buildNumber": "90"' apps/mobile/app.json
grep -Fq 'expect(app.version).toBe("1.1.16");' apps/mobile/lib/platform/build-config/app-config.test.ts
grep -Fq 'expect(app.ios.buildNumber).toBe("90");' apps/mobile/lib/platform/build-config/app-config.test.ts
grep -Fq 'function mergedOlderCursor(' packages/core/src/messages/message-pages.ts
grep -Fq 'olderCursor: mergedOlderCursor(previous, recent, messages),' packages/core/src/messages/message-pages.ts
if grep -Fq 'messages: applyImageSkips(merged, mergeMessagePages(previous.messages, recent.messages)),' packages/core/src/messages/message-pages.ts; then
  echo "::error::mergeThreadHistory still returns the previous olderCursor on connected refreshes"
  exit 1
fi
grep -Fq 'heals a saved snapshot whose olderCursor was dropped to null on a connected refresh' packages/core/src/messages/message-pages.test.ts
grep -Fq 'keeps olderCursor null when the merged thread already starts at seq 0' packages/core/src/messages/message-pages.test.ts
grep -Fq 'function savedOlderCursor(' apps/mobile/lib/inbox/saved-chats.ts
grep -Fq 'olderCursor: savedOlderCursor(' apps/mobile/lib/inbox/saved-chats.ts
if grep -Fq 'olderCursor: null,' apps/mobile/lib/inbox/saved-chats.ts; then
  echo "::error::savedThreadSnapshot still clears olderCursor when saving"
  exit 1
fi
grep -Fq "keeps a thread's older cursor across save and read" apps/mobile/lib/inbox/saved-chats.test.ts
grep -Fq 'points the saved older cursor at the oldest message kept after truncation' apps/mobile/lib/inbox/saved-chats.test.ts
# Stage 95 (Build 91 / Pig Duet 1.1.17) — light chat header frost and no zombie quiz decision.
# Build 88's opaque white wash painted over the channel title's side gaps; the chat header now
# paints no paper wash at all (wash 0) and keeps only the native progressive blur, strongest at
# the top and thinning to clear at the foot. Settings' solid header keeps its paper wash.
# The Tasks tab no longer counts quiz sheets as a pending decision (choice blocks whose
# questions[] hold the quiz and whose options[] is empty, which the server never marks submitted)
# while a fixed single-choice card (options[] without questions[]) still counts.
# Version goes to 1.1.17 (buildNumber 91).
git apply -v "$HERE/client-stage95.patch"
grep -Fq '"version": "1.1.17"' apps/mobile/app.json
grep -Fq '"buildNumber": "91"' apps/mobile/app.json
grep -Fq 'expect(app.version).toBe("1.1.17");' apps/mobile/lib/platform/build-config/app-config.test.ts
grep -Fq 'expect(app.ios.buildNumber).toBe("91");' apps/mobile/lib/platform/build-config/app-config.test.ts
grep -Fq 'const TOP_BLUR = 0.65;' apps/mobile/components/thread/header/chat-header-frost.tsx
grep -Fq 'function chatHeaderFrostStops()' apps/mobile/components/thread/header/chat-header-frost.tsx
grep -Fq 'blur: TOP_BLUR * (1 - t ** 1.5),' apps/mobile/components/thread/header/chat-header-frost.tsx
grep -Fq 'wash: 0,' apps/mobile/components/thread/header/chat-header-frost.tsx
if grep -Fq 'const shoulder = Math.min(0.96, Math.max(0.05, buttonCenter / height));' apps/mobile/components/thread/header/chat-header-frost.tsx; then
  echo "::error::the chat header is still painted with Build 88's solid paper wash"
  exit 1
fi
grep -Fq 'if (solid) return solidHeaderFrostStops(buttonCenter, height);' apps/mobile/components/thread/header/chat-header-frost.tsx
grep -Fq 'keeps the chat header free of paper wash and clears the first message at safe top %i' apps/mobile/components/thread/header/chat-header-frost.test.tsx
grep -Fq "keeps the solid settings header's paper wash through the controls" apps/mobile/components/thread/header/chat-header-frost.test.tsx
grep -Fq 'leaves the chat header free of paper wash and clear of the resting content at safe top %i' apps/mobile/components/thread/header/chat-header-bar.test.tsx
grep -Fq 'function pendingTaskDecision(' apps/mobile/components/thread/pending-task-decision.ts
grep -Fq '!block.questions?.length &&' apps/mobile/components/thread/pending-task-decision.ts
grep -Fq 'block.options?.length &&' apps/mobile/components/thread/pending-task-decision.ts
grep -Fq 'function threadTasksBadgeCount(' apps/mobile/components/thread/pending-task-decision.ts
if grep -Fq 'if (block.kind === "choice" && !block.answerId && !block.submitted)' apps/mobile/components/thread/thread-screen.tsx; then
  echo "::error::the Tasks tab still counts every unanswered choice block as a pending decision"
  exit 1
fi
grep -Fq 'pendingTaskDecision(visibleMessages, answerableIds, readOnly)' apps/mobile/components/thread/thread-screen.tsx
grep -Fq 'threadTasksBadgeCount(' apps/mobile/components/thread/thread-screen.tsx
grep -Fq 'does not count an answered quiz sheet whose questions[] hold the quiz and options[] is empty' apps/mobile/components/thread/pending-task-decision.test.ts
grep -Fq 'still counts a fixed single-choice card with options[] and no questions[]' apps/mobile/components/thread/pending-task-decision.test.ts
# Stage 96 (Build 92 / Pig Duet 1.1.18) — approval capsule press fill and Claude warm ivory/charcoal paper.
# The Allow once / Deny capsules keep their explicit fill and border on a native Pressable inside a
# plain Animated.View bounce wrapper (Reanimated drops a function style on an animated Pressable).
# The default warm paper now matches Claude's ivory light and charcoal dark palette.
# Version goes to 1.1.18 (buildNumber 92).
git apply -v "$HERE/client-stage96.patch"
grep -Fq '"version": "1.1.18"' apps/mobile/app.json
grep -Fq '"buildNumber": "92"' apps/mobile/app.json
grep -Fq 'expect(app.version).toBe("1.1.18");' apps/mobile/lib/platform/build-config/app-config.test.ts
grep -Fq 'expect(app.ios.buildNumber).toBe("92");' apps/mobile/lib/platform/build-config/app-config.test.ts
if grep -Fq 'AnimatedPressable' apps/mobile/components/cards/AskActions.tsx; then
  echo "::error::AskActions still renders an AnimatedPressable with a function style"
  exit 1
fi
if grep -Fq 'createAnimatedComponent' apps/mobile/components/cards/AskActions.tsx; then
  echo "::error::AskActions still wraps Pressable in createAnimatedComponent"
  exit 1
fi
grep -Fq '<Animated.View style={[styles.approvalBounce, bounceStyle]}>' apps/mobile/components/cards/AskActions.tsx
grep -Fq 'backgroundColor: primary ? tokens.primary : tokens.muted,' apps/mobile/components/cards/AskActions.tsx
grep -Fq 'keeps the capsule fill and border on the Pressable itself instead of an AnimatedPressable' apps/mobile/components/cards/ask-actions.test.tsx
grep -Fq 'background: "#FAF9F5",' packages/ui-tokens/src/index.ts
grep -Fq 'card: "#FFFFFF",' packages/ui-tokens/src/index.ts
grep -Fq 'muted: "#F0EEE6",' packages/ui-tokens/src/index.ts
grep -Fq 'background: "#262624",' packages/ui-tokens/src/index.ts
grep -Fq 'dialog: "#30302E",' packages/ui-tokens/src/index.ts
grep -Fq 'mutedForeground: "#C2C0B6",' packages/ui-tokens/src/index.ts
grep -Fq 'faintForeground: "#9C9A92",' packages/ui-tokens/src/index.ts
grep -Fq 'settingsPageBackground: "#F5F4ED",' packages/ui-tokens/src/index.ts
grep -Fq 'settingsPageBackground: "#1F1E1D",' packages/ui-tokens/src/index.ts
grep -Fq 'settingsCardSurface: "#30302E",' packages/ui-tokens/src/index.ts
# Stage 97 (Build 93 / Pig Duet 1.1.19) — borderless chat on Claude's own paper.
# 1. The legacy grey chat overrides (cold-black canvas, dead-grey muted) are gone: chatPalette
#    inherits the warm ivory / warm charcoal palette itself while `muted` stays the quiet fill
#    for code rows, secondary pills and previews.
# 2. A bot's words drop their grey bubble and sit straight on the canvas, flush with the cards
#    under them; the person's own bubble keeps its fill. Inline drawings read the page colour and
#    fold in their frame's empty top and bottom. The Appearance preview matches the chat.
# 3. The chat header washes softly (0.72 at the top, 0.50 at the capsules' midline, 0 at the foot)
#    with the blur starting at 0.85, between Build 88's opaque wall and Build 91's clear glass.
# Version goes to 1.1.19 (buildNumber 93).
git apply -v "$HERE/client-stage97.patch"
grep -Fq '"version": "1.1.19"' apps/mobile/app.json
grep -Fq '"buildNumber": "93"' apps/mobile/app.json
grep -Fq 'expect(app.version).toBe("1.1.19");' apps/mobile/lib/platform/build-config/app-config.test.ts
grep -Fq 'expect(app.ios.buildNumber).toBe("93");' apps/mobile/lib/platform/build-config/app-config.test.ts
if grep -Fq 'muted: "#EEECEB"' packages/ui-tokens/src/index.ts; then
  echo "::error::the chat palette still overrides muted with the dead grey #EEECEB"
  exit 1
fi
if sed -n '/^const darkChatTokens/,/^};/p' packages/ui-tokens/src/index.ts | grep -Fq 'background: "#0B0B0B"'; then
  echo "::error::darkChatTokens still overrides the canvas with the cold black #0B0B0B"
  exit 1
fi
if sed -n '/^const lightChatTokens/,/^};/p' packages/ui-tokens/src/index.ts | grep -Fq 'foreground: "#10100F"'; then
  echo "::error::lightChatTokens still overrides the old foreground #10100F"
  exit 1
fi
grep -Fq 'glassFill: "#30302E",' packages/ui-tokens/src/index.ts
grep -Fq 'glassStroke: "#FAF9F526",' packages/ui-tokens/src/index.ts
grep -Fq 'backgroundColor: outgoing ? tokens.chatUser : "transparent",' apps/mobile/components/thread/message-bubble.tsx
if grep -Fq 'backgroundColor: outgoing ? tokens.chatUser : tokens.muted,' apps/mobile/components/thread/message-bubble.tsx; then
  echo "::error::a bot reply still wears the grey muted bubble"
  exit 1
fi
if grep -Fq ': reveal ? "transparent" : tokens.muted,' apps/mobile/components/thread/message-bubble.tsx; then
  echo "::error::a settled bot reply still falls back to the grey muted bubble"
  exit 1
fi
grep -Fq 'paddingHorizontal: outgoing ? 14 : 0,' apps/mobile/components/thread/message-bubble.tsx
grep -Fq '<DrawingSurfaceContext.Provider value={tokens.background}>' apps/mobile/components/messages/message-caption.tsx
grep -Fq 'style={{ alignSelf: "flex-start", marginVertical: -10 }}' apps/mobile/components/messages/message-caption.tsx
grep -Fq 'backgroundColor: "transparent", maxWidth: bubbleShare' 'apps/mobile/app/(settings)/appearance.tsx'
grep -Fq 'const TOP_BLUR = 0.85;' apps/mobile/components/thread/header/chat-header-frost.tsx
grep -Fq 'const TOP_WASH = 0.72;' apps/mobile/components/thread/header/chat-header-frost.tsx
grep -Fq 'wash: TOP_WASH * (1 - t * t),' apps/mobile/components/thread/header/chat-header-frost.tsx
if sed -n '/^function chatHeaderFrostStops/,/^}/p' apps/mobile/components/thread/header/chat-header-frost.tsx | grep -Fq 'wash: 0,'; then
  echo "::error::the chat header is still fully clear (Build 91 wash 0)"
  exit 1
fi
grep -Fq 'softly washes the chat header and clears the first message at safe top %i' apps/mobile/components/thread/header/chat-header-frost.test.tsx
grep -Fq "keeps the solid settings header's paper wash through the controls" apps/mobile/components/thread/header/chat-header-frost.test.tsx
grep -Fq 'softly washes the chat header and keeps it clear of resting content at safe top %i' apps/mobile/components/thread/header/chat-header-bar.test.tsx
# Stage 98 (Build 94 / Pig Duet 1.1.20) — real frosted header controls and a light assistant frame.
# 1. The chat header's round buttons, right capsule and channel title capsule use real regular
#    glass with a dense 90% fallback fill, so scrolled text never shows through them.
# 2. The chat header's soft wash starts at 0.95 with full 1.0 native blur and fades smoothly
#    (t**1.8) to nothing at its foot; settings keep their solid paper header.
# 3. A bot's words wear a light refined frame: white card paper (#FFFFFF) in light mode and warm
#    charcoal card (#30302E) in dark mode, a hairline border and symmetric 14 pt horizontal
#    padding. The streaming fill, inline drawing surface and Appearance preview match.
# Version goes to 1.1.20 (buildNumber 94).
git apply -v "$HERE/client-stage98.patch"
grep -Fq '"version": "1.1.20"' apps/mobile/app.json
grep -Fq '"buildNumber": "94"' apps/mobile/app.json
grep -Fq 'expect(app.version).toBe("1.1.20");' apps/mobile/lib/platform/build-config/app-config.test.ts
grep -Fq 'expect(app.ios.buildNumber).toBe("94");' apps/mobile/lib/platform/build-config/app-config.test.ts
if grep -Fq 'variant="clear"' apps/mobile/components/thread/header/chat-header-bar.tsx; then
  echo "::error::a chat header control still uses clear glass"
  exit 1
fi
test "$(grep -Fc 'backgroundColor: translucentColor(tokens.glassFill, 0.9),' apps/mobile/components/thread/header/chat-header-bar.tsx)" -eq 4
test "$(grep -Fc 'variant="regular"' apps/mobile/components/thread/header/chat-header-bar.tsx)" -eq 4
if grep -B3 'style={styles.channelCapsule}' apps/mobile/components/thread/header/chat-header-hero.tsx | grep -Fq 'variant="clear"'; then
  echo "::error::the channel title capsule still uses clear glass"
  exit 1
fi
grep -B3 'style={styles.channelCapsule}' apps/mobile/components/thread/header/chat-header-hero.tsx | grep -Fq 'variant="regular"'
grep -Fq '{ backgroundColor: translucentColor(tokens.glassFill, 0.9) },' apps/mobile/components/thread/header/chat-header-hero.tsx
grep -Fq 'const TOP_BLUR = 1.0;' apps/mobile/components/thread/header/chat-header-frost.tsx
grep -Fq 'const TOP_WASH = 0.95;' apps/mobile/components/thread/header/chat-header-frost.tsx
grep -Fq 'wash: TOP_WASH * (1 - t ** 1.8),' apps/mobile/components/thread/header/chat-header-frost.tsx
if grep -Fq 'const TOP_BLUR = 0.85;' apps/mobile/components/thread/header/chat-header-frost.tsx; then
  echo "::error::the chat header blur is still Build 93's 0.85"
  exit 1
fi
if sed -n '/^function chatHeaderFrostStops/,/^}/p' apps/mobile/components/thread/header/chat-header-frost.tsx | grep -Fq 'wash: TOP_WASH * (1 - t * t),'; then
  echo "::error::the chat header wash is still Build 93's 0.72 quadratic fade"
  exit 1
fi
grep -Fq 'if (solid) return solidHeaderFrostStops(buttonCenter, height);' apps/mobile/components/thread/header/chat-header-frost.tsx
grep -Fq 'backgroundColor: outgoing ? tokens.chatUser : tokens.card,' apps/mobile/components/thread/message-bubble.tsx
if grep -Fq 'backgroundColor: outgoing ? tokens.chatUser : "transparent",' apps/mobile/components/thread/message-bubble.tsx; then
  echo "::error::a bot reply is still borderless transparent (Build 93)"
  exit 1
fi
if grep -Fq 'borderless' apps/mobile/components/messages/message-caption.tsx; then
  echo "::error::message-caption still describes the Build 93 borderless bubble"
  exit 1
fi
grep -Fq 'borderWidth: StyleSheet.hairlineWidth, borderColor: tokens.border }' apps/mobile/components/thread/message-bubble.tsx
grep -Fq 'paddingHorizontal: 14,' apps/mobile/components/thread/message-bubble.tsx
grep -Fq '<ReplyFill color={outgoing ? tokens.chatUser : tokens.card} />' apps/mobile/components/thread/message-bubble.tsx
grep -Fq '<DrawingSurfaceContext.Provider value={tokens.card}>' apps/mobile/components/messages/message-caption.tsx
grep -Fq 'style={{ alignSelf: "flex-start", marginVertical: -10 }}' apps/mobile/components/messages/message-caption.tsx
grep -Fq '{ backgroundColor: tokens.card, maxWidth: bubbleShare }' 'apps/mobile/app/(settings)/appearance.tsx'
grep -Fq 'borderColor: tokens.border,' 'apps/mobile/app/(settings)/appearance.tsx'
grep -Fq 'draws every chat header control on regular glass with a dense fallback' apps/mobile/components/thread/header/chat-header-bar.test.tsx
# Stage 99 (Build 95 / Pig Duet 1.1.21) — the T3 client audit fixes and a calmer reply.
# 1. Calls & privacy: the realtime audio recovers after an interruption; a mute tapped before the
#    session attaches reaches the session and survives a restart.
# 2. Chat core: cold-start drafts survive; the in-chat search jumps once per query and steps
#    through matches; a streamed reply keeps one bubble tree while it splits, merges and settles;
#    reduced motion still clears the header highlight.
# 3. Animation & state: the avatar ring keeps its clock and halo border; the swarm sheet refreshes
#    quietly; running swarms count settled bees; failed channels read as failed; multi-bot Live
#    Activity rows merge and end per bot; Pig Code notices dismiss themselves and a failed refresh
#    keeps the open pane.
# 4. Reply motion: ReplyFill grows again (transparent frame, spring width/height, dots shrink out
#    of it), one whole paragraph at a time (520 ms beat, 1.2 s sentence fallback), ENRM ink timings
#    (kBubbleLead 0.185 / kFadeDuration 0.200 / kLineStep 0.033 / kMaxLineDelaySteps 8, lock hash
#    updated), no double fade, single chat glow removed; send flight 500 ms and bottom-aligned
#    shifts, streaming arrivals restart the shift clock at the bottom, the early realtime echo is
#    hidden while a pending send still shows it.
# 5. Subtraction: the avatar ring only for background or long runs; the dots bubble matches the
#    white card frame; the composer keeps its prompt for 2 s; date pills and read receipts fade
#    in only after the bubble lands.
# Version goes to 1.1.21 (buildNumber 95).
git apply -v "$HERE/client-stage99.patch"
grep -Fq '"version": "1.1.21"' apps/mobile/app.json
grep -Fq '"buildNumber": "95"' apps/mobile/app.json
grep -Fq 'expect(app.version).toBe("1.1.21");' apps/mobile/lib/platform/build-config/app-config.test.ts
grep -Fq 'expect(app.ios.buildNumber).toBe("95");' apps/mobile/lib/platform/build-config/app-config.test.ts
grep -Fq 'keptMute' apps/mobile/modules/rakazo-realtime-audio/ios/RakazoRealtimeAudioModule.swift
grep -Fq 'private var interrupted = false' apps/mobile/modules/rakazo-realtime-audio/ios/RakazoRealtimeAudioModule.swift
grep -Fq 'if (state.muted) session.setMuted(true);' apps/mobile/lib/calls/call-session.ts
grep -Fq 'composerDraftScopeKey' apps/mobile/components/composer/thread-composer.tsx
grep -Fq 'jumpedSearchKey' apps/mobile/components/thread/thread-screen.tsx
grep -Fq 'streamedInPlace' apps/mobile/components/thread/message-row.tsx
grep -Fq 'const chunked = bubbleChunks.length > 1 || keepInkView;' apps/mobile/components/thread/message-bubble.tsx
grep -Fq 'setFlashing(false), 760' apps/mobile/components/thread/header/chat-header-hero.tsx
grep -Fq 'ringShown' apps/mobile/components/thread/header/avatar-progress-ring.tsx
grep -Fq 'export function avatarRingTasks(' apps/mobile/lib/thread/avatar-progress.ts
grep -Fq 'AVATAR_RING_LONG_RUN_MS' apps/mobile/components/thread/header/chat-header-bar.tsx
grep -Fq 'fetchSnapshot = useCallback(async (showSpinner = false)' apps/mobile/components/tasks/swarm-board-sheet.tsx
grep -Fq 'settledByBatch' apps/mobile/components/thread/thread-tasks-pane.tsx
grep -Fq 'isWorkingActivity' apps/mobile/components/thread/channel-quick-drawer.tsx
grep -Fq 'rowIdentity' apps/mobile/modules/rakazo-notifications/ios/RakazoWorkActivities.swift
grep -Fq 'func removeLocal(botId: String?, groupId: String?)' apps/mobile/modules/rakazo-notifications/ios/RakazoWorkActivities.swift
grep -Fq 'removeLocalWorkActivity' apps/mobile/lib/notifications/work-activity.ts
grep -Fq 'export function usePigCodeNotice(' apps/mobile/components/pig-code/code-chrome.tsx
grep -Fq 'const host = status.data;' apps/mobile/components/pig-code/pig-code-pane.tsx
grep -Fq 'const INK_FADE_MS = 200;' apps/mobile/components/thread/reply-motion.tsx
grep -Fq 'const INK_FINISH_MS = 185 + 8 * 33 + INK_FADE_MS + 67;' apps/mobile/components/thread/reply-motion.tsx
grep -Fq 'export const REPLY_DOTS_FADE_MS = 50;' apps/mobile/components/thread/reply-motion.tsx
grep -Fq 'width.value = withSpring(layout.width, REPLY_FILL_SPRING);' apps/mobile/components/thread/reply-motion.tsx
grep -Fq 'backgroundColor: outgoing ? tokens.chatUser : reveal ? "transparent" : tokens.card,' apps/mobile/components/thread/message-bubble.tsx
grep -Fq 'export const PARAGRAPH_REVEAL_MAX_HOLD_MS = 1200;' apps/mobile/lib/messages/paragraph-reveal.ts
grep -Fq 'export const PARAGRAPH_REVEAL_PAUSE_MS = 520;' apps/mobile/lib/messages/paragraph-reveal.ts
grep -Fq 'static const CFTimeInterval kBubbleLead = 0.185;' patches/react-native-enriched-markdown@1.2.0.patch
grep -Fq 'static const CFTimeInterval kFadeDuration = 0.200;' patches/react-native-enriched-markdown@1.2.0.patch
grep -Fq 'static const CFTimeInterval kLineStep = 0.033;' patches/react-native-enriched-markdown@1.2.0.patch
grep -Fq 'enum { kMaxLineDelaySteps = 8 };' patches/react-native-enriched-markdown@1.2.0.patch
if grep -Fq 'kLineStep = 0.030' patches/react-native-enriched-markdown@1.2.0.patch; then
  echo "::error::the ink line step is still Build 77's 0.030"
  exit 1
fi
grep -Fq 'export const SEND_FLIGHT_MS = 500;' apps/mobile/lib/thread/send/own-send-motion.ts
grep -Fq 'Math.max(120,' apps/mobile/lib/thread/send/own-send-motion.ts
grep -Fq 'const from = currentOriginY + currentHeight - targetHeight;' apps/mobile/components/thread/send-flight.tsx
grep -Fq 'onStreamingProgressRef.current?.();' apps/mobile/lib/thread/thread-history.ts
grep -Fq 'markStreamingArrival' apps/mobile/lib/thread/scroll/thread-list-scroll.ts
grep -Fq 'pendingSends' apps/mobile/components/thread/thread-rows.tsx
grep -Fq 'const STEER_PROMPT_DELAY_MS = 2000;' apps/mobile/components/thread/thread-screen.tsx
grep -Fq 'export const TIME_SEPARATOR_APPEAR_DELAY_MS = 150;' apps/mobile/components/thread/time-separator.tsx
grep -Fq 'export const OUTGOING_RECEIPT_APPEAR_DELAY_MS = 150;' apps/mobile/components/thread/peer-receipt-line.tsx
grep -Fq 'background={glyph === "typing" ? tokens.card : tokens.background}' apps/mobile/components/thread/thread-list-controls.tsx
grep -Fq '69549527134e75672579d4c6139ce9bffe8cc71a36e72d442866b9480d958577' pnpm-lock.yaml
if grep -Fq '74b49b1b39a83608f97bb02193d2a3ca397e982eeb8b84d5408621dfd75fb4f6' pnpm-lock.yaml; then
  echo "::error::pnpm-lock still carries the old enriched-markdown patch hash"
  exit 1
fi
# Stage 100 (Build 96 / Pig Duet 1.1.22) — a warm reply bubble, a clean avatar plate and a reply
# that grows out of the typing dots.
# 1. A bot's words sit on the page's own quiet fill (`muted`, #F0EEE6 on the warm page) with no
#    frame. Build 94's pure white was 1.05:1 against the page and read as a patch stuck on it.
#    The typing dots, the growing ReplyFill, inline drawings and the Appearance preview match.
# 2. The header avatar sits on opaque page paper with a hairline. Its clear glass bent the words
#    scrolling behind it into a grey smudge on the avatar's face.
# 3. A direct reply stays out of the transcript until its first paragraph can show (FirstBeatGate).
#    Build 95 inserted an empty row with the first token: the dots jumped a row, the receipt left
#    early, and a short reply was marked as played, so it landed whole with no growth or fade.
#    Now the row, the receipt and the dots change in one commit; the row rises on the send clock
#    with its neighbours, and its saved copy keeps the same mounted row.
# 4. The dots do not flash again under a reply that just landed, and a flicker of thinking under
#    300 ms no longer opens the capsule and leaves its warm point behind.
# Version goes to 1.1.22 (buildNumber 96).
git apply -v "$HERE/client-stage100.patch"
grep -Fq '"version": "1.1.22"' apps/mobile/app.json
grep -Fq '"buildNumber": "96"' apps/mobile/app.json
grep -Fq 'expect(app.version).toBe("1.1.22");' apps/mobile/lib/platform/build-config/app-config.test.ts
grep -Fq 'expect(app.ios.buildNumber).toBe("96");' apps/mobile/lib/platform/build-config/app-config.test.ts
grep -Fq 'backgroundColor: outgoing ? tokens.chatUser : tokens.muted,' apps/mobile/components/thread/message-bubble.tsx
grep -Fq 'backgroundColor: outgoing ? tokens.chatUser : reveal ? "transparent" : tokens.muted,' apps/mobile/components/thread/message-bubble.tsx
grep -Fq 'backgroundColor: chunkReveal ? "transparent" : tokens.muted,' apps/mobile/components/thread/message-bubble.tsx
grep -Fq 'return <ReplyDots color={tokens.muted} />;' apps/mobile/components/thread/message-bubble.tsx
grep -Fq '<ReplyFill color={outgoing ? tokens.chatUser : tokens.muted} showDots={arrival} />' apps/mobile/components/thread/message-bubble.tsx
if grep -Eq 'tokens\.chatUser : (reveal \? "transparent" : )?tokens\.card|borderColor=\{|borderColor: (reveal|chunkReveal) \?' apps/mobile/components/thread/message-bubble.tsx; then
  echo "::error::a bot reply still wears the Build 94 white frame"
  exit 1
fi
if grep -Fq 'borderColor' apps/mobile/components/thread/reply-motion.tsx; then
  echo "::error::the growing reply still draws a frame"
  exit 1
fi
grep -Fq '<DrawingSurfaceContext.Provider value={tokens.muted}>' apps/mobile/components/messages/message-caption.tsx
grep -Fq 'background={glyph === "typing" ? tokens.muted : tokens.background}' apps/mobile/components/thread/thread-list-controls.tsx
grep -Fq '{ backgroundColor: tokens.muted, maxWidth: bubbleShare }' 'apps/mobile/app/(settings)/appearance.tsx'
grep -Fq 'testID="avatar-stage-plate"' apps/mobile/components/thread/header/chat-header-hero.tsx
if grep -Fq 'variant="clear"' apps/mobile/components/thread/header/chat-header-hero.tsx; then
  echo "::error::the header avatar still sits on clear glass"
  exit 1
fi
grep -Fq 'draws the avatar on opaque page paper so scrolled words never show through its face' apps/mobile/components/thread/header/chat-header-hero.test.tsx
grep -Fq "keeps a bot bubble's quiet fill apart from the page on every page background" packages/ui-tokens/src/appearance.test.ts
grep -Fq 'export class FirstBeatGate' apps/mobile/lib/thread/first-beat.ts
grep -Fq 'firstBeats.current!.apply(visible.messages, Date.now())' apps/mobile/lib/thread/thread-history.ts
grep -Fq 'firstBeatStartedAt(message.id)' apps/mobile/components/thread/message-bubble.tsx
grep -Fq 'const wordsShown =' apps/mobile/components/thread/message-bubble.tsx
grep -Fq 'export function useReplyRise(' apps/mobile/components/thread/send-flight.tsx
grep -Fq 'entering={rise}' apps/mobile/components/thread/message-row.tsx
grep -Fq 'if (streaming && (live || (!inGroup && sourceMessage.role === "bot"))) {' apps/mobile/components/thread/thread-rows.tsx
grep -Fq 'const REPLY_QUIET_MS = 450;' apps/mobile/components/thread/thread-list-controls.tsx
grep -Fq 'const THINKING_SETTLE_MS = 300;' apps/mobile/components/thread/thread-list-controls.tsx
grep -Fq 'keeps a short reply out of the chat until it is saved, then lands it on the shift clock' apps/mobile/lib/thread/thread-streaming.test.tsx
grep -Fq 'still grows a short reply that was saved before any of its words showed' apps/mobile/components/thread/thread-card-width.test.tsx
grep -Fq "keeps a direct reply's row mounted when its live copy is saved" apps/mobile/components/thread/thread-card-width.test.tsx
# Stage 62 (Build 51) follows public helper steps after the foreground reply.
grep -Fq 'publicHelperCaption(runningTasks, botId, snap.messages)' apps/mobile/components/thread/thread-screen.tsx
grep -Fq 'card?.progressState?.currentAction' apps/mobile/lib/thread/duet-status.ts
grep -Fq 'helper={showingHelper}' apps/mobile/components/thread/thread-list-controls.tsx
# Stage 61 (Build 50) listens for foreground work even without a narration line.
grep -q 'getReplyMark(wait.threadId, wait.runId)' apps/mobile/components/thread/thread-list-controls.tsx
grep -q 'getReplySteps(wait.threadId, wait.runId)' apps/mobile/components/thread/thread-list-controls.tsx
grep -q 'workArrival(arrival.value)' apps/mobile/components/thread/duet-status-line.tsx
grep -q 'ToolOperationOutcomeSchema.safeParse' packages/core/src/avatars/logo-avatar-activity-store.ts
# Stage 60 (Build 49) couples the inverted transcript to one local send and
# keeps the incoming ink fade in TextKit.
grep -q 'SendFlightContext.Provider' apps/mobile/components/thread/thread-message-list.tsx
grep -q 'ENRMReplyInk' patches/react-native-enriched-markdown@1.2.0.patch
grep -q 'kLineStep = 0.033' patches/react-native-enriched-markdown@1.2.0.patch
grep -q 'PARAGRAPH_REVEAL_MAX_HOLD_MS = 1200' apps/mobile/lib/messages/paragraph-reveal.ts
grep -q 'workLobe' apps/mobile/components/thread/work-mark.tsx
# Stage 59 (Build 48) keeps one switch per app, including when several accounts are connected.
grep -q 'botPluginProviderRef(item.slug)' apps/mobile/lib/bots/use-bot-apps.ts
# Stage 58 (Build 47) registers the connector sheet before the first render. Switching
# presentation inside the sheet itself changes its parents and can loop on mount.
grep -q 'name="bot-connectors"' apps/mobile/app/_layout.tsx
if grep -q 'presentation:' apps/mobile/app/bot-connectors.tsx; then
  echo "::error::Register the bot connector presentation in the root stack"
  exit 1
fi
grep -q 'homeShowsStandalonePane' apps/mobile/app/index.tsx
grep -q 'OutgoingReceiptSlot' apps/mobile/components/thread/message-row.tsx
# Stage 56 (Build 45): the bot access card writes its titles and empty-state lines with the
# Lingui macro directly; handing t through a callback shipped empty strings in Build 44.
grep -q 'files: t`文件和文档`' apps/mobile/components/bots/bot-access-card.tsx
if grep -q 'botAccessCopy((strings)' apps/mobile/components/bots/bot-access-card.tsx; then
  echo "::error::bot-access-card passes t through a callback again"
  exit 1
fi
# Stage 57 (Build 46): every moment of the phone has its own sound and a tiered haptic, the
# coldest launch waits in a room shaped like the chat that is coming, the page wears one of eight
# papers in light and in dark, and a task or an approval can be answered from the Lock Screen and
# from its paged Home Screen card.
for kept57 in apps/mobile/lib/feedback/semantic-feedback.ts apps/mobile/lib/sound-assets.ts \
    apps/mobile/lib/appearance/page-background.ts apps/mobile/components/launch/launch-waiting-room.tsx \
    apps/mobile/ios-widgets/RakazoBoardWidget.swift apps/mobile/ios-intents/CardAnswerIntent.swift; do
  test -f "$kept57" || { echo "::error::Missing Build 46 file $kept57"; exit 1; }
done
grep -q 'RakazoBoardWidget()' apps/mobile/ios-widgets/RakazoWidgets.swift
grep -q 'setPageBackground' 'apps/mobile/app/(settings)/appearance.tsx'
grep -q 'useWidgetBoard()' apps/mobile/app/_layout.tsx
grep -q 'loadPageBackground' apps/mobile/app/_layout.tsx
test ! -e scripts/generate-avatar-bodies.ts
# Keep the active graphics and notification paths, and reject accidental reintroduction
# of the synchronous geometry solver or unused native renderers.
for removed in packages/core/src/{avatar-spec,babygrok-face,babygrok-geometry,bot-motion-clips,bot-motion-clips-data,avatar-face-fit,avatar-face-geometry,openminis-avatar,avatars/logo-avatar-motion}.ts \
    apps/mobile/components/{lumen-bot-avatar,openminis-bot-avatar,bots/bot-laptop,bots/logo-avatar,bots/character-avatar,bots/character-vfx,composer/composer-model-chip}.tsx \
    apps/mobile/lib/bots/{character-choreography,logo-avatar-clock}.ts; do
  test ! -e "$removed" || { echo "::error::Retired avatar or composer code in $removed"; exit 1; }
done
for kept in packages/core/src/avatars/{avatar-shape,bot-avatar-shapes,notification-avatar,logo-avatar-art,illustrated-avatar,avatar-clips,avatar-clip-data,legacy-avatar-art}.ts \
    packages/core/src/mochi-avatar.ts packages/adapters/src/notifications/notification-identity.ts apps/mobile/lib/lumen/lumen-avatar.ts \
    apps/mobile/lib/{calls/call-deps,models/model-disconnect}.ts apps/mobile/components/{avatar-review-gallery,bots/duet-line-avatar,thread/products-block,cards/feedback-receipt-card,inbox/inbox-footer}.tsx; do
  test -f "$kept" || { echo "::error::Missing required file $kept"; exit 1; }
done
grep -q 'EXPO_PUBLIC_AVATAR_REVIEW' apps/mobile/app/_layout.tsx
grep -q 'export function chatAvatarState' packages/core/src/avatar-pose.ts
grep -q 'export function callAvatarState' packages/core/src/avatar-pose.ts
test ! -e apps/mobile/components/thread/file-preview-paper.tsx
grep -q 'testID="file-attachment-card"' apps/mobile/components/thread/file-attachment-card.tsx
grep -q 'onEndReached={onApproachHistoryStart}' apps/mobile/components/thread/thread-message-list.tsx
grep -q 'warmOnInputFocus()' apps/mobile/components/thread/thread-screen.tsx
grep -q 'id: MODEL_MENU_ACTION_ID' apps/mobile/components/composer/thread-composer.tsx
grep -q 'id: SWARM_PIN_ACTION_ID' apps/mobile/components/composer/thread-composer.tsx
grep -q 'id: SWARM_MENU_ACTION_ID' apps/mobile/components/composer/thread-composer.tsx
grep -q 'historyBarDirection' apps/mobile/lib/thread/scroll/history-bar.ts
if grep -q 'testID="composer-swarm-toggle"' apps/mobile/components/composer/thread-composer.tsx; then
  echo "::error::Swarm belongs in the + menu"
  exit 1
fi
# The gate metro.config.js promises: inline requires stay off until a build with them is seen to
# reach the home screen. Expo's default (no getTransformOptions override) leaves them off.
# Comment lines are left out: the file's own note names the block it must not contain.
if grep -vE '^[[:space:]]*//' apps/mobile/metro.config.js |
  grep -nE 'inlineRequires[[:space:]]*:[[:space:]]*true|getTransformOptions[[:space:]]*='; then
  echo "::error::apps/mobile/metro.config.js turns on Metro inlineRequires; this app never leaves the launch screen with it"
  exit 1
fi
# Stage 49: the launch marks stay wired, and the module profiler stays behind its flag, so the
# shipped bundle carries no polyfill (the .ipa is never built with EXPO_PUBLIC_LAUNCH_PROFILE).
test -z "${EXPO_PUBLIC_LAUNCH_PROFILE:-}"
head -3 apps/mobile/index.ts | grep -q 'import "./lib/platform/launch-mark-entry";'
head -3 apps/mobile/app/_layout.tsx | grep -q 'import "../lib/platform/launch-mark-layout";'
grep -q 'markLaunch("hidden")' apps/mobile/app/_layout.tsx
grep -q 'takeLaunchTimingHeader()' apps/mobile/lib/api/api.ts
grep -q 'if (process.env.EXPO_PUBLIC_LAUNCH_PROFILE === "1") {' apps/mobile/metro.config.js
grep -q 'launch-profile-polyfill.js' apps/mobile/metro.config.js

# The app's own identity: the Bot mark and splash, the XVF typeface, the display name, the
# self-hosted update channel, and the permission sentences the interface shows.
test -f apps/mobile/assets/bot-icon.png
test -f apps/mobile/assets/splash-icon.png
test -f apps/mobile/assets/splash-icon-dark.png
test -f apps/mobile/assets/notification-icon.png
test -f apps/mobile/assets/monochrome-icon.png
test -f apps/mobile/assets/fonts/xvf/XVF-Light.ttf
test -f apps/mobile/assets/fonts/xvf/XVF-Regular.ttf
test -f apps/mobile/assets/fonts/xvf/XVF-Medium.ttf
test -f apps/mobile/assets/fonts/xvf/XVF-Semibold.ttf
test -f apps/mobile/assets/fonts/xvf/XVF-Bold.ttf
node -e '
const p = require("./apps/mobile/app.json").expo;
const font = (p.plugins || []).find((x) => Array.isArray(x) && x[0] === "expo-font");
if (p.version !== "1.1.22") throw new Error("version is not 1.1.22");
if (p.ios.bundleIdentifier !== "com.ingnez.pigduet") throw new Error("ios.bundleIdentifier is not com.ingnez.pigduet");
const sharing = (p.plugins || []).find((x) => Array.isArray(x) && x[0] === "expo-sharing");
if (!sharing || sharing[1].ios?.appGroupId !== "group.com.ingnez.pigduet") throw new Error("share app group is not group.com.ingnez.pigduet");
if (p.icon !== "./assets/bot-icon.png") throw new Error("app icon is not the Bot mark");
if (!font || !font[1].fonts.some((f) => f.endsWith("XVF-Regular.ttf"))) throw new Error("XVF is not in the build");
if (p.updates.url !== "https://rakazo.163ll.com/ota/manifest") throw new Error("the update channel is not the self-hosted one");
const ip = p.ios.infoPlist;
if (ip.CFBundleDisplayName !== "Pig Duet") throw new Error("display name is not Pig Duet");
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
grep -q 'quickLookOpens(resolvedMimeType, name)' apps/mobile/lib/artifacts/artifact-open.ts
grep -q 'await openInQuickLook(shared.uri)' apps/mobile/lib/artifacts/artifact-open.ts
grep -q 'shareNamedFile(file, resolvedMimeType, name)' apps/mobile/lib/artifacts/artifact-open.ts
# 2. Background thinking sits under thinking in the bot settings, and the contract carries it.
grep -q 'backgroundThinkingLevel' apps/mobile/app/bot-settings.tsx
grep -q 'backgroundThinkingLevel' packages/contracts/src/bots/bot.ts
# 3. Check that the model picker opens from the native menu. Keep both preferences.
grep -Fq 'if (id === MODEL_MENU_ACTION_ID) return model?.onPress()' apps/mobile/components/composer/thread-composer.tsx
grep -q 'ComposerKeyboard' apps/mobile/components/composer/thread-composer.tsx
grep -q 'Model picker in chat' 'apps/mobile/app/(settings)/general.tsx'
grep -q 'Send with Enter' 'apps/mobile/app/(settings)/general.tsx'
# 4. The model settings page is the official one (main, bot, computer-use, image). Stage 9 brings
#    the scene slots back beside it, but never in place of the official lists; the fork's old
#    component and its device-side store stay gone.
grep -q 'modelRole="main"' 'apps/mobile/app/(settings)/models.tsx'
grep -q 'modelRole="computer"' 'apps/mobile/app/(settings)/models.tsx'
grep -q 'MediaModelSettings' 'apps/mobile/app/(settings)/models.tsx'
test ! -f apps/mobile/components/scenario-model-slots.tsx
test ! -f apps/mobile/lib/scenario-models.ts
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
grep -q 'PROSE_LINE_HEIGHT' packages/chat-ui/src/native/native-markdown.tsx
# 3. The model picker in the + menu is on until turned off in Settings -> General.
grep -q 'COMPOSER_MODEL_PICKER_STORAGE_KEY, true' apps/mobile/lib/composer/composer-model-picker-preference.ts
# 4. The chat header's frost lets the messages behind it read through: the page colour in a
#    gradient that thins out downwards, instead of a material that draws an even band over them.
grep -q 'function headerFrostStops' apps/mobile/components/thread/header/chat-header-frost.tsx
grep -q 'stopOpacity={stop.wash}' apps/mobile/components/thread/header/chat-header-frost.tsx
grep -q 'stopColor={backgroundColor ?? tokens.background}' apps/mobile/components/thread/header/chat-header-frost.tsx
if grep -qE 'material:|ultraThin|"bar"' apps/mobile/components/thread/header/chat-header-frost.tsx; then
  echo "::error::the header frost is a native material again; over a dark page it hides the messages"
  exit 1
fi
# 5. Both avatar entry points use Duet inside the badge.
grep -q 'export const AVATAR_BADGE_INNER = 0.8' apps/mobile/components/bots/avatar-badge.ts
grep -q 'testID="avatar-badge"' apps/mobile/components/bots/bot-avatar.tsx
grep -q 'DuetLineAvatar' apps/mobile/components/bots/bot-avatar.tsx
grep -q 'DuetLineAvatar' apps/mobile/components/animated-bot-avatar.tsx
# 5b. While the bot works, the header says what it is doing on a slim line under its name, and
#     core's layout reserves that line only while it is there.
grep -q 'export const CHAT_HEADER_STATUS_HEIGHT' packages/core/src/threads/chat-header-layout.ts
grep -q 'status?: boolean' packages/core/src/threads/chat-header-layout.ts
grep -q 'testID="chat-header-status"' apps/mobile/components/thread/header/chat-header-hero.tsx
grep -q 'statusLabel={undefined}' apps/mobile/components/thread/thread-screen.tsx
grep -q 'status: false,' apps/mobile/components/thread/thread-screen.tsx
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
# The same bot's private and shared conversations have separate sequence counters.
grep -Fq 'const screenKey = shownThreadId ?? threadKey;' apps/mobile/lib/thread/send/thread-feedback.ts
grep -Fq 'confirmAcceptedThrough(screenKey, latestSeq)' apps/mobile/lib/thread/send/thread-feedback.ts
grep -Fq 'receiptKey(attempt.payload) === threadKey' apps/mobile/lib/thread/send/thread-feedback.ts
tr -d '[:space:]' < apps/mobile/components/thread/thread-screen.tsx |
  grep -E 'useThreadFeedback\(threadKey,newClientId,echoed,latestTranscriptSeq,shownThreadId,?\)' >/dev/null
grep -q 'const SEND_TIMEOUT_MS' apps/mobile/lib/thread/send/thread-feedback.ts
grep -q 'timeoutMs: SEND_TIMEOUT_MS' apps/mobile/lib/thread/send/thread-feedback.ts
grep -q 'const accepted = state === "accepted";' apps/mobile/components/thread/failed-send-bubble.tsx
if grep -q 'sending = state === "pending" || state === "accepted"' apps/mobile/components/thread/failed-send-bubble.tsx; then
  echo "::error::an accepted send still reads as Sending…; the server already has it"
  exit 1
fi
# 2. The model picker lives in the plus menu. Check the field still clips the placeholder.
grep -q 'testID="composer-placeholder"' apps/mobile/components/composer/thread-composer.tsx
grep -q 'overflow: "hidden"' apps/mobile/components/composer/thread-composer.tsx
# 3. An OpenAI-compatible connection that reports no limits of its own gets the 1M window and the
#    output budget that goes with it, not an older model's 131k/16k.
grep -q 'DEFAULT_MODEL_MAX_TOKENS = 393_216' packages/contracts/src/models/model-connections.ts
grep -q 'DEFAULT_MODEL_CONTEXT_WINDOW = 1_048_576' packages/contracts/src/models/model-connections.ts
# 4. Opening a bot chat or focusing its composer warms that bot at most once per 90s, and says
#    nothing when the server predates up13 and has no such procedure.
test -f apps/mobile/lib/thread/thread-warmup.ts
grep -q 'THREAD_WARMUP_COOLDOWN_MS = 90_000' apps/mobile/lib/thread/thread-warmup.ts
grep -q 'rpc("threads/warmup", { botId })' apps/mobile/lib/thread/thread-warmup.ts
grep -q 'useThreadWarmup({' apps/mobile/components/thread/thread-screen.tsx
grep -qF 'leadBotId: inGroup ? groupMembers?.[0]?.botId : undefined' apps/mobile/components/thread/thread-screen.tsx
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

# Stage 8: what up16 asks of the phone. Each gate is a step back to a screen the 主人 reported, or
# to a contract the up16 server holds.
# 1. A reply streams as it is written unless the person turned it off: up16 streams by default on
#    every client, so a phone that still starts out waiting for the whole reply is the one that is
#    wrong. Only an explicit "off" (or a saved off) stops the live text.
grep -q 'return raw?.trim().toLowerCase() === "off" ? "off" : "on";' packages/core/src/messages/events.ts
grep -q 'export function responseStreamingEnabled(preference: ResponseStreamingPreference = "on"): boolean {' packages/core/src/messages/events.ts
grep -q 'return memoryPreference ?? "on";' apps/mobile/lib/preferences/response-streaming.ts
grep -q 'memoryPreference = memoryPreference ?? "on";' apps/mobile/lib/preferences/response-streaming.ts
if grep -q '=== "on" ? "on" : "off"' packages/core/src/messages/events.ts; then
  echo "::error::an unknown streaming value still turns streaming off; up16 defaults it on"
  exit 1
fi
# Both screens that read the preference draw it on before SecureStore answers, so the first frame
# of a chat is already streaming instead of flipping once the saved choice loads.
node -e '
const fs = require("fs");
for (const path of ["apps/mobile/lib/thread/thread-history.ts", "apps/mobile/app/(settings)/general.tsx"]) {
  const src = fs.readFileSync(path, "utf8");
  const match = /subscribeResponseStreaming,\s*getCachedResponseStreamingEnabled,\s*(\(\) => (?:true|false)),/.exec(src);
  if (!match) throw new Error(`${path} does not read the streaming preference`);
  if (match[1] !== "() => true") throw new Error(`${path} still draws streaming off before the saved choice loads`);
}
'

# 2. The helper controls up16 gives the front desk are tools the phone knows: an approval rule can
#    name them, and the working line says what they are doing rather than "Steer helper".
grep -q '"cancel_helper",' packages/contracts/src/bots/builtin-tools.ts
grep -q '"steer_helper",' packages/contracts/src/bots/builtin-tools.ts
grep -q '"helper_progress",' packages/contracts/src/bots/builtin-tools.ts
grep -q '"steer helper"' apps/mobile/lib/activity-label.ts
grep -q '"cancel helper"' apps/mobile/lib/activity-label.ts
grep -q '"helper progress"' apps/mobile/lib/activity-label.ts

# 3. A running helper's step, which up16 pushes into its card as thread.message.updated (at most
#    every 350 ms), reaches the chat: the ledger panel and the working line take the pushed step
#    from the card instead of waiting up to four seconds for the next snapshot.
grep -q 'export function withLiveHelperSteps' apps/mobile/lib/ledger-tasks.ts
grep -q 'withLiveHelperSteps(serverTasks, snap?.messages)' apps/mobile/components/thread/thread-screen.tsx
if grep -q 'frontDeskActivity(serverTasks)' apps/mobile/components/thread/thread-screen.tsx; then
  echo "::error::the working line ignores a pushed helper step until the next snapshot"
  exit 1
fi

# Stage 9: the three scenes beside 主模型. The server routes each message into 快速解答 / 代码与分析
# / 高难任务 and stores each scene's own model, so the model page shows the three slots with the
# effort each one runs at; a scene with no model of its own follows 主模型.
test -f apps/mobile/components/models/scenario-model-slots.tsx
grep -q 'ScenarioModelSlots' 'apps/mobile/app/(settings)/models.tsx'
grep -q 'models/scenarios' 'apps/mobile/app/(settings)/models.tsx'
grep -q 'models/setScenario' apps/mobile/components/models/scenario-model-slots.tsx
# Exactly the three scenes the phone configures: 生图模型 and 生视频模型 keep their own media rows.
grep -q '"fast"' apps/mobile/components/models/scenario-model-slots.tsx
grep -q '"code"' apps/mobile/components/models/scenario-model-slots.tsx
grep -q '"heavy"' apps/mobile/components/models/scenario-model-slots.tsx
if grep -qE '"(image|video)"' apps/mobile/components/models/scenario-model-slots.tsx; then
  echo "::error::the scene slots offer the image or video model; those stay in the media rows"
  exit 1
fi
# The effort menu starts on the scene's own default (快速解答 极简, 代码与分析 中, 高难任务 高), and
# choosing 跟随主模型 clears the scene's own rows rather than leaving orphans behind.
grep -q 'SCENARIO_DEFAULT_THINKING' apps/mobile/components/models/scenario-model-slots.tsx
grep -q 'primary: null, backups: \[\]' apps/mobile/components/models/scenario-model-slots.tsx
grep -q 'scenarioEffortChoices' apps/mobile/components/models/scenario-model-slots.tsx
grep -q 'export function scenarioChoices' apps/mobile/lib/models/scenario-slots.ts
grep -q 'export function scenarioEffortChoices' apps/mobile/lib/models/scenario-slots.ts
test -f apps/mobile/lib/models/scenario-slots.test.ts
# The names the server's scenes carry, in the language the phone shows them in.
grep -q 'msgid "Quick answers"' packages/i18n/locales/zh-CN/messages.po
grep -q 'msgid "Code and analysis"' packages/i18n/locales/zh-CN/messages.po
grep -q 'msgid "Hard tasks"' packages/i18n/locales/zh-CN/messages.po
grep -q 'msgstr "跟随主模型"' packages/i18n/locales/zh-CN/messages.po

# Stage 10: what up19 asks of the phone's realtime voice call. Each gate is a screen the 主人 called
# worse than text chat, or a contract the up19 server holds.
# 1. The waveform and the avatar follow the microphone's own PCM16 envelope, so a quiet room and a
#    raised voice do not look the same; the call card's rest clearance is a named constant the
#    header docking reads.
test -f apps/mobile/lib/realtime-pcm-level.ts
grep -q 'export function pcm16AudioLevel' apps/mobile/lib/realtime-pcm-level.ts
grep -q 'export const CALL_CARD_REST_CLEARANCE' apps/mobile/lib/call-level.ts
grep -q 'headerLayout.clearance + (call ? CALL_CARD_REST_CLEARANCE : 0)' apps/mobile/components/thread/thread-screen.tsx
# 2. The call card carries a two-line live caption, a transcript drawer that opens from it, and the
#    working line says what the bot's own tools are doing in the person's language.
grep -q 'testID="call-live-subtitle"' apps/mobile/components/calls/CallCard.tsx
grep -q 'testID="call-transcript-toggle"' apps/mobile/components/calls/CallCard.tsx
grep -q 'testID="call-transcript-drawer"' apps/mobile/components/calls/CallCard.tsx
grep -q 'export function realtimeToolKind' apps/mobile/lib/realtime-pcm-level.ts
# 3. Mute and hang-up are within thumb reach in the composer's own control slot while a call is open.
test -f apps/mobile/components/composer/composer-call-controls.tsx
grep -q '<ComposerCallControls' apps/mobile/components/composer/thread-composer.tsx
grep -q 'muted={callMuted}' apps/mobile/components/composer/thread-composer.tsx
grep -q 'onHangUp={onHangUpCall}' apps/mobile/components/composer/thread-composer.tsx
grep -q 'testID="composer-call-mute"' apps/mobile/components/composer/composer-call-controls.tsx
grep -q 'testID="composer-call-hangup"' apps/mobile/components/composer/composer-call-controls.tsx
# 4. A message typed during a call goes into the live conversation rather than opening a second turn
#    beside it: the send path hands plain text to the call session first.
grep -q 'export function sendRealtimeCallText' apps/mobile/lib/call-level.ts
grep -q 'export function sendTextToActiveRealtimeCall' apps/mobile/lib/calls/call-session.ts
grep -q 'sendRealtimeCallText(' apps/mobile/lib/thread/send/thread-send.ts
# 5. The device calendar stays connected during a call: up19 serves calendar requests inside the
#    live session too, and a phone that drops the bridge mid-call loses them.
grep -q 'useDeviceCalendar(fallbackBotId, focused && !readOnly);' apps/mobile/components/thread/thread-screen.tsx
if grep -q 'useDeviceCalendar(botId, focused && !readOnly && !inGroup && !onCall)' apps/mobile/components/thread/thread-screen.tsx; then
  echo "::error::the device calendar is dropped during a call again"
  exit 1
fi

# 6. The call speaks the phone's language too: the line spoken when the call connects and the status
#    the card shows while the bot runs a tool are in the catalogues, so a live call does not fall
#    back to English halfway through the Chinese interface.
grep -q 'msgstr "已接通，请讲。"' packages/i18n/locales/zh-CN/messages.po
grep -q 'msgstr "正在搜索网页…"' packages/i18n/locales/zh-CN/messages.po
grep -q 'msgstr "正在收尾通话…"' packages/i18n/locales/zh-CN/messages.po
grep -q 'msgstr "已接通，請說。"' packages/i18n/locales/zh-TW/messages.po

# Stage 11: the cartoon avatars (up25/up26), the Option D Bot mark and splash, and the avatar
# relay settings page. Each gate is a screen the person asked for, or a mark the package must
# carry.
# 1. Keep the avatar pack and settings APIs available for saved identities.
test -f apps/mobile/lib/bots/avatar-packs.ts
test -f apps/mobile/lib/bots/avatar-config.ts
grep -q 'export function useAvatarPack(' apps/mobile/lib/bots/avatar-packs.ts
grep -q 'export async function regenerateAvatarPack(' apps/mobile/lib/bots/avatar-packs.ts
grep -q 'export function avatarPackUserBubble(' apps/mobile/lib/bots/avatar-packs.ts
grep -q 'DuetLineAvatar' apps/mobile/components/bots/bot-avatar.tsx
grep -q 'DuetLineAvatar' apps/mobile/components/animated-bot-avatar.tsx
# Stage 29 replaced the per-bot bubble with the one Appearance record every chat reads.
grep -Fq 'resolveUserBubble(chatAppearance, darkAppearance ? "dark" : "light", chatAccent)' apps/mobile/components/thread/thread-screen.tsx
grep -q 'useAvatarPack(inGroup ? null : (botId ?? currentBot?.id))' apps/mobile/components/thread/thread-screen.tsx
# 2. A new bot has its pack before its first message, and its profile can draw a new look.
grep -q 'refreshAvatarPacks' apps/mobile/app/new-bot.tsx
grep -q 'BotLookPicker' apps/mobile/app/bot-settings.tsx
# 3. Settings -> Model carries the avatar generation row, and the screen it opens configures the
#    relay model: the page saves, and it can test the relay's models before saving.
test -f 'apps/mobile/app/(settings)/avatar-generation.tsx'
grep -q 'testID="models-avatar-generation-row"' 'apps/mobile/app/(settings)/models.tsx'
grep -q 'name="avatar-generation"' 'apps/mobile/app/(settings)/_layout.tsx'
# The relay read only fills that row's value, so it must not gate the page: a relay that is slow or
# unreachable would otherwise leave the model page blank until its request gives up.
node -e '
const fs = require("fs");
const src = fs.readFileSync("apps/mobile/app/(settings)/models.tsx", "utf8");
const load = /const load = useCallback\(([\s\S]*?)\n  \);/.exec(src);
if (!load) throw new Error("the model page no longer has its load callback");
if (!/void bestEffort\(\s*"read bot avatar generation settings"/.test(load[1])) throw new Error("the avatar relay read gates the model page again");
if (/bestEffort\(\s*"read bot avatar generation settings"/.test(load[1].replace(/void bestEffort\(\s*"read bot avatar generation settings"/, ""))) throw new Error("the avatar relay read is awaited inside the page load again");
'
grep -q 'export async function saveAvatarGenerationConfig(' apps/mobile/lib/bots/avatar-config.ts
grep -q 'export async function probeAvatarRelayModels(' apps/mobile/lib/bots/avatar-config.ts
# 4. Option D: the light splash is white, the dark one is near-black, and the package's mark is the
#    Bot PNG the icon plugin compiles.
grep -q '"backgroundColor": "#FFFFFF"' apps/mobile/app.json
grep -q '"backgroundColor": "#0A0C10"' apps/mobile/app.json
# 5. The avatar screens speak the phone's language.
grep -q 'msgstr "换个形象"' packages/i18n/locales/zh-CN/messages.po
grep -q 'msgstr "头像生成设置"' packages/i18n/locales/zh-CN/messages.po

# Stage 12: the up27 conversational cadence. A finished casual bot reply of 2–4 short plain beats
# is drawn as up to three stacked bubbles, joined at their inner corners; everything structured or
# still streaming stays in one bubble. The split is a pure function, so it is gated on its own
# rules and on the way the bubble card uses it.
test -f apps/mobile/lib/messages/conversational-bubbles.ts
test -f apps/mobile/lib/messages/conversational-bubbles.test.ts
node -e '
const fs = require("fs");
const src = fs.readFileSync("apps/mobile/lib/messages/conversational-bubbles.ts", "utf8");
const need = (re, why) => { if (!re.test(src)) throw new Error(why); };
need(/export function splitConversationalBubbles\(/, "the splitter is gone");
// Only short, plain prose splits: a long reply, or one with code, tables, headings, quotes,
// lists or bold section headers, must come back whole.
need(/return \[text\];/, "the splitter no longer has a single-bubble fallback");
need(/hasStructuredMarkdown\(normalized\)/, "the splitter no longer refuses structured markdown");
need(/MAX_TOTAL_CHARS/, "the splitter no longer caps the total reply length");
need(/MAX_PARAGRAPH_CHARS/, "the splitter no longer caps a single paragraph");
// Two beats at least (a single paragraph stays one bubble), and never more than three bubbles:
// a fourth short beat folds into the third.
need(/MAX_BUBBLES = 5/, "the bubble cap is not five");
need(/MAX_RAW_PARAGRAPHS/, "the splitter no longer caps the number of raw paragraphs");
need(/coalesceDrawingParagraphs\(rawParagraphs\)/, "drawing paragraphs are not coalesced");
need(/paragraphs\.length < 2/, "a single paragraph is split");
need(/paragraphs\.slice\(MAX_BUBBLES - 1\)\.join\("\\n"\)/, "a fourth beat is no longer folded into the third bubble");
const test = fs.readFileSync("apps/mobile/lib/messages/conversational-bubbles.test.ts", "utf8");
if ((test.match(/\bit\(/g) || []).length < 4) throw new Error("the splitter tests are gone");
'
# The bubble card splits a bot message into beats. Prose coalesces briefly and unfinished
# tables and code wait for the closing boundary. An outgoing message is
# never split.
node -e '
const fs = require("fs");
const src = fs.readFileSync("apps/mobile/components/thread/message-bubble.tsx", "utf8");
if (!/import \{ splitConversationalBubbles \} from "\.\.\/\.\.\/lib\/messages\/conversational-bubbles"/.test(src)) throw new Error("the bubble card no longer imports the splitter");
if (!/!outgoing && message\.role === "bot" && \(!streaming \|\| liveText\)/.test(src)) throw new Error("the bubble card splits messages that are outgoing or not a bot\u2019s");
if (!/const visibleText = liveText \? paced\.shown : contentText;/.test(src)) throw new Error("streaming reply bypasses the prose and structured Markdown gate");
if (!/\? splitConversationalBubbles\(visibleText\)\s*:\s*\[visibleText\];/.test(src)) throw new Error("the bubble card has no single-bubble fallback");
// The stacked bubbles are the same message: the first keeps its whole top-left corner and the last
// its bottom-left one, the ones between are joined, and every bubble keeps the long-press menu and
// the message\u2019s accessibility actions.
if (!/borderTopLeftRadius: isFirst \? (18|20) : 8/.test(src)) throw new Error("the stacked bubbles no longer join at the top corner");
if (!/borderBottomLeftRadius: isLast \? (18|20) : 8/.test(src)) throw new Error("the stacked bubbles no longer join at the bottom corner");
if (!/\{isFirst && speaker \? \(/.test(src)) throw new Error("the speaker name is repeated on every bubble");
const block = /if \(chunked\) \{([\s\S]*?)\n  \}\n  const caption = \(/.exec(src);
if (!block) throw new Error("the bubble card no longer draws one bubble per beat");
if (!/\{\.\.\.actionProps\}/.test(block[1])) throw new Error("a stacked bubble lost the message\u2019s own actions");
if (!/accessibilityActions=\{accessibilityActions\}/.test(block[1])) throw new Error("a stacked bubble lost the message\u2019s accessibility actions");
if (!/backgroundColor: chunkReveal \? "transparent" : tokens\.muted/.test(block[1])) throw new Error("a stacked bubble is no longer the received bubble\u2019s colour");
'

# Stage 13: the photo library offers the album's videos beside its photos. The sheet filters for
# both, a video is copied out as the file the camera wrote (HEVC .mov included) with no decode and
# no transcode, and the JavaScript reads that file instead of preparing a picture.
SWIFT=apps/mobile/modules/photo-picker/ios/PhotoPickerModule.swift
grep -q 'AsyncFunction("pickMedia")' "$SWIFT"
grep -q 'configuration.filter = videos ? .any(of: \[.images, .videos\]) : .images' "$SWIFT"
grep -q 'private static func preferredVideoType' "$SWIFT"
grep -q 'private static func readVideoFile' "$SWIFT"
grep -q 'private static func landVideo' "$SWIFT"
grep -q 'private static let videoFileTimeout' "$SWIFT"
# A video's file is copied as it is: the copy is the route, not an image encoder and not a JPEG.
grep -q 'loadFileRepresentation(forTypeIdentifier: type)' "$SWIFT"
grep -q 'guard let file = landVideo(' "$SWIFT"
# The picker the JavaScript asks for videos by name, and the answer says which items are videos.
grep -q 'export function canPickVideos' apps/mobile/lib/photo-picker.ts
grep -q 'pickMedia?(limit: number, videos: boolean)' apps/mobile/lib/photo-picker.ts
node -e '
const fs = require("fs");
const src = fs.readFileSync("apps/mobile/lib/composer/pick-attachments.ts", "utf8");
const need = (re, why) => { if (!re.test(src)) throw new Error(why); };
// Both pickers ask for videos: the app sheet and the system album behind it.
need(/pickPhotos\(Math\.max\(1, maxCount - existingCount\), true\)/, "the app picker no longer asks for videos");
need(/mediaTypes: \["images", "videos"\]/, "the system album no longer offers videos");
need(/videoExportPreset: ImagePicker\.VideoExportPreset\.Passthrough/, "a video is exported again instead of passed through");
need(/export function isVideoPick\(/, "nothing tells a picked video apart from a photo");
// A video takes its own path and does not enter the image preparation, whose decode and JPEG save
// a movie cannot survive.
const branch = /if \(video\) \{([\s\S]*?)\n        \} else \{/.exec(src);
if (!branch) throw new Error("the picked-item reader no longer branches on a video");
if (!/readUriForAttachment\(photo\.uri, maxBytes\)/.test(branch[1])) throw new Error("a video is no longer read from its own file");
if (/prepareImageAttachment\(/.test(branch[1])) throw new Error("a video is prepared as an image again");
// The tray has no picture for a video, so a video candidate carries no preview to draw.
if (/previewUri/.test(branch[1])) throw new Error("a video candidate still carries a picture preview");
'
# The composer says a failed album pick for what it is now: photos or videos.
grep -q 'Could not read photo or video' apps/mobile/lib/thread/send/thread-attachments.ts
grep -q 'No photo or video returned from library' apps/mobile/lib/thread/send/thread-attachments.ts
grep -q 'msgstr "照片或视频没能读出来' packages/i18n/locales/zh-CN/messages.po
grep -q 'msgstr "相册没有返回照片或视频' packages/i18n/locales/zh-CN/messages.po

# Stage 14/15/16: iOS Share Sheet & Open-In works on both wildcard and single-Bundle-ID certs.
test -f apps/mobile/modules/rakazo-notifications/ios/RakazoShareBridge.swift
test -f apps/mobile/lib/composer/share-suggestions.ts
grep -q "'Intents'" apps/mobile/modules/rakazo-notifications/ios/RakazoNotifications.podspec
grep -q "'UniformTypeIdentifiers'" apps/mobile/modules/rakazo-notifications/ios/RakazoNotifications.podspec
grep -q 'extractCodeSignAppGroups' apps/mobile/modules/rakazo-notifications/ios/RakazoShareBridge.swift
grep -q 'handleNativeOpenURL' apps/mobile/modules/rakazo-notifications/ios/RakazoShareBridge.swift
grep -q 'drainDocumentsInbox' apps/mobile/modules/rakazo-notifications/ios/RakazoShareBridge.swift
grep -q 'stageFileIntoCaches' apps/mobile/modules/rakazo-notifications/ios/RakazoShareBridge.swift
grep -q 'handleNativeOpenURL(url)' apps/mobile/modules/rakazo-notifications/ios/RakazoIncomingCalls.swift
grep -q 'onIncomingShareReady' apps/mobile/modules/rakazo-notifications/ios/RakazoIncomingCalls.swift
grep -q 'hasPendingDirectShare' apps/mobile/modules/rakazo-notifications/ios/RakazoIncomingCalls.swift
grep -q 'getResolvedShareContainerUri' apps/mobile/modules/rakazo-notifications/ios/RakazoIncomingCalls.swift
grep -q 'hasPendingSignedShare' apps/mobile/modules/rakazo-notifications/ios/RakazoIncomingCalls.swift
grep -q 'stageExternalShareFile' apps/mobile/modules/rakazo-notifications/ios/RakazoIncomingCalls.swift
grep -q 'donateBotShareInteraction' apps/mobile/modules/rakazo-notifications/ios/RakazoIncomingCalls.swift
grep -q 'getSignedSharedPayloads' apps/mobile/modules/rakazo-notifications/ios/RakazoIncomingCalls.swift
grep -q 'chooseIncomingShareThread(bot.id)' apps/mobile/app/share.tsx
grep -q 'getResolvedShareContainerUri' apps/mobile/lib/composer/incoming-share.ts
grep -q 'pickupPendingNativeShare' apps/mobile/lib/composer/incoming-share.ts
grep -q 'handleIncomingSystemUrl' apps/mobile/lib/composer/incoming-share.ts
grep -q 'subscribeNativeIncomingShare' apps/mobile/lib/composer/incoming-share.ts
grep -q 'Linking.getInitialURL()' apps/mobile/app/_layout.tsx
grep -q 'Linking.addEventListener("url"' apps/mobile/app/_layout.tsx
grep -q 'subscribeNativeIncomingShare' apps/mobile/app/_layout.tsx
grep -q 'subscribeIncomingShare' apps/mobile/lib/thread/send/thread-attachments.ts
# Stage 17: prevent the self-cancelling `useIncomingShareImport` effect loop from ever returning.
test -f apps/mobile/lib/thread/send/incoming-share-import.test.tsx
grep -q 'setIncomingTick' apps/mobile/lib/thread/send/thread-attachments.ts
grep -q 'getIncomingShare() && !importingShare.current' apps/mobile/lib/thread/send/thread-attachments.ts
grep -q 'sameStagedShare' apps/mobile/lib/composer/incoming-share.ts
if grep -qE 'incomingShareGeneration|useSyncExternalStore' apps/mobile/lib/thread/send/thread-attachments.ts; then
  echo "::error::useIncomingShareImport subscribes via useSyncExternalStore again; publish(null) from takeIncomingShare will cancel readSharedFiles"
  exit 1
fi

# Stage 18: unified per-bot foreground + background model & thinking controls (aligned with up31),
# composer placeholder overlap fix, and ImageIO WebP + 1-on-1 INSendMessageIntent share suggestions.
grep -q 'backgroundModelProvider' packages/contracts/src/bots/bot.ts
grep -q 'backgroundModelId' packages/contracts/src/bots/bot.ts
grep -q 'backgroundModelCredentialId' packages/contracts/src/bots/bot.ts
grep -q 'export function botBackgroundModelState(' packages/core/src/bots/bot-model.ts
grep -q 'export function botBackgroundModelPick(' packages/core/src/bots/bot-model.ts
grep -q 'botBackgroundModelState' apps/mobile/app/bot-settings.tsx
grep -q 'botBackgroundModelState' apps/mobile/app/chat-model.tsx
grep -q 'botBackgroundModelState' apps/mobile/app/bot-model.tsx
grep -q 'NativeSegmentedControl' apps/mobile/app/chat-model.tsx
grep -q 'Foreground chat' apps/mobile/app/chat-model.tsx
grep -q 'Background tasks' apps/mobile/app/chat-model.tsx
grep -q 'msgstr "前台对话"' packages/i18n/locales/zh-CN/messages.po
grep -q 'msgstr "后台任务"' packages/i18n/locales/zh-CN/messages.po
grep -q 'rpcQuery("bots/get"' apps/mobile/app/bot-settings.tsx
grep -q 'minWidth: 0,' apps/mobile/components/composer/thread-composer.tsx
grep -q "'ImageIO'" apps/mobile/modules/rakazo-notifications/ios/RakazoNotifications.podspec
grep -q 'import ImageIO' apps/mobile/modules/rakazo-notifications/ios/RakazoShareBridge.swift
grep -q 'CGImageSourceCreateWithURL' apps/mobile/modules/rakazo-notifications/ios/RakazoShareBridge.swift
# Stage 19 replaced stage 18's recipients-only form with Apple's documented conversation form.
grep -q 'speakableGroupName: INSpeakableString(spokenPhrase: trimmedName)' apps/mobile/modules/rakazo-notifications/ios/RakazoShareBridge.swift
grep -q 'forParameterNamed: \\\.speakableGroupName' apps/mobile/modules/rakazo-notifications/ios/RakazoShareBridge.swift
grep -q 'static func shareSuggestionDiagnostics()' apps/mobile/modules/rakazo-notifications/ios/RakazoShareBridge.swift
grep -q 'static func extractCodeSignEntitlements(' apps/mobile/modules/rakazo-notifications/ios/RakazoShareBridge.swift
grep -q 'rakazo-share-donation-log' apps/mobile/modules/rakazo-notifications/ios/RakazoShareBridge.swift
grep -q 'getShareSuggestionDiagnostics' apps/mobile/modules/rakazo-notifications/ios/RakazoIncomingCalls.swift
grep -q 'promise: Promise) in' apps/mobile/modules/rakazo-notifications/ios/RakazoIncomingCalls.swift
grep -q 'donateBotsForShareSheetNow' "apps/mobile/app/(settings)/share-suggestions.tsx"
grep -q '"share-suggestions"' apps/mobile/lib/settings/settings-sheet.ts
grep -q 'name="share-suggestions"' "apps/mobile/app/(settings)/_layout.tsx"
grep -q '/share-suggestions' "apps/mobile/app/(settings)/general.tsx"
grep -q 'avatarPackFor(bot.id)' apps/mobile/app/share.tsx
grep -q '<key>NSUserActivityTypes</key>' apps/mobile/plugins/with-share-extension.js
grep -q 'donateBotForShareSheet' apps/mobile/app/share.tsx
grep -q 'INInteraction(intent: intent, response: nil)' apps/mobile/plugins/with-share-extension.js
grep -q 'receiveIncomingFileUrl' apps/mobile/lib/composer/incoming-share.ts
grep -q 'receiveIncomingFileUrl' apps/mobile/app/+native-intent.tsx
grep -q 'rakazobot' apps/mobile/app/+native-intent.tsx
grep -q 'donateBotForShareSheet' apps/mobile/components/thread/thread-screen.tsx
node -e '
const fs = require("fs");
const appJson = JSON.parse(fs.readFileSync("apps/mobile/app.json", "utf8")).expo;
const sharePlugin = (appJson.plugins || []).find((p) => Array.isArray(p) && p[0] === "expo-sharing");
if (!sharePlugin) throw new Error("expo-sharing plugin missing from app.json");
const rule = sharePlugin[1]?.ios?.activationRule || {};
if (rule.supportsMovieWithMaxCount !== 10) throw new Error("share activationRule lost supportsMovieWithMaxCount");
if (rule.supportsAttachmentsWithMaxCount !== 10) throw new Error("share activationRule lost supportsAttachmentsWithMaxCount");
const pluginSrc = fs.readFileSync("apps/mobile/plugins/with-share-extension.js", "utf8");
for (const token of [
  "SHARE_URL_SCHEME = \"rakazobot\"",
  "UNIVERSAL_ACTIVATION_PREDICATE",
  "IntentsSupported",
  "INSendMessageIntent",
  "codeSignAppGroups(at:",
  "provisioningAppGroups(at:",
  "override func viewDidAppear(_ animated: Bool)",
  "startAccessingSecurityScopedResource",
  "stageToPasteboardFallback(",
  "closeOnce()",
  "UTType.item.identifier",
  "private func loadFileViaRepresentation(",
  "rakazo-share-target-bot-id",
  "rakazo-share-saved-at",
  "CFBundleDocumentTypes",
  "CFBundleTypeRole",
  "public.item",
]) {
  if (!pluginSrc.includes(token)) throw new Error("with-share-extension.js missing: " + token);
}
'

# The native modules the client ships: one Swift module per feature, compiled by prebuild.
for module in rakazo-connectors rakazo-realtime-audio rakazo-voice-chat rakazo-document-scanner \
  rakazo-pdf-view rakazo-quick-look photo-picker message-image-actions rakazo-composer-keyboard \
  rakazo-calendar rakazo-list-scroll rakazo-notifications rakazo-file-drop rakazo-fold-regions \
  rakazo-install-source rakazo-network-cache rakazo-sheet-layout rakazo-app-icon rakazo-app-usage \
  rakazo-remote-screen; do
  test -f "apps/mobile/modules/${module}/expo-module.config.json" ||
    { echo "::error::native module ${module} is missing from the tree"; exit 1; }
done

# Stage 20 checks: retry parity, haptic dedup, 5s pacing, queued UI, instant
# character pack lookup, richer poses + backgroundOnly hold, staggered beat reveal, live inbox
# status preview, and Live Activity staleDate + stale resume cleanup.
grep -q 'StaggeredBeat' apps/mobile/components/thread/message-bubble.tsx
grep -q 'endStaleLocalWorkActivityOnResume' apps/mobile/lib/notifications/work-activity.ts
grep -q 'endStaleLocalWorkActivityOnResume' apps/mobile/app/_layout.tsx
grep -q 'staleDate' apps/mobile/modules/rakazo-notifications/ios/RakazoWorkActivities.swift
grep -q 'liveBotActivityPreview' apps/mobile/components/inbox/inbox-rows.tsx
grep -q 'backgroundOnly' apps/mobile/lib/bots/avatar-packs.ts
grep -q 'backgroundOnly' apps/mobile/lib/avatar-stage.ts
grep -q 'visibleRetry' apps/mobile/components/thread/thread-screen.tsx
grep -q 'baseLabel' apps/mobile/lib/activity-pacing.ts
grep -q 'Waiting for network, will send automatically' apps/mobile/components/thread/failed-send-bubble.tsx
grep -q 'msgstr "等待网络，恢复后自动发送"' packages/i18n/locales/zh-CN/messages.po

# Verify the build number and the state passed to the active Duet avatars.
node -e '
const fs = require("fs");
const appJson = JSON.parse(fs.readFileSync("apps/mobile/app.json", "utf8")).expo;
if (String(appJson.ios?.buildNumber) !== "96") throw new Error("ios.buildNumber is not 96");
'
grep -q 'character: pack.character ?? null' apps/mobile/lib/bots/avatar-packs.ts
grep -q 'stageState={props.state}' apps/mobile/components/animated-bot-avatar.tsx
grep -q 'level={props.level}' apps/mobile/components/animated-bot-avatar.tsx
grep -q 'live={motion !== "static"}' apps/mobile/components/bots/bot-avatar.tsx

# Stage 22 checks: upstream mobile perf, UX fixes, playback speed, saved-cursor resume, and MCP/Skills UI.
test -f apps/mobile/modules/rakazo-sheet-layout/ios/RakazoSheetLayoutSubscriber.swift
test -f packages/core/src/calls/speech-rate.ts
grep -q 'SpeechRateButton' apps/mobile/components/calls/CallCard.tsx
grep -q 'CLIP_START_MS = 3_000' apps/mobile/lib/voice/voice.ts
grep -q 'savedReady' apps/mobile/lib/thread/thread-live.ts
grep -q 'retainThreadItem' apps/mobile/components/thread/thread-rows.tsx
grep -q 'directPresets' 'apps/mobile/app/(settings)/integrations.tsx'
grep -q 'IphoneConnectorGroup' 'apps/mobile/app/(settings)/integrations.tsx'
grep -q 'BotLookPicker' apps/mobile/app/bot-settings.tsx
grep -q 'backgroundThinkingLevel' apps/mobile/app/bot-settings.tsx

# Stage 23 checks: extreme group chat UX (up42 parity) & 3D push notification avatars.
grep -q 'rakazo-push-avatars' apps/mobile/native/notifications/NotificationService.swift
grep -q 'avatarLarge' apps/mobile/native/notifications/NotificationService.swift
grep -q 'cacheBotNotificationAvatar' apps/mobile/modules/rakazo-notifications/ios/RakazoShareBridge.swift
grep -q 'selectSmartGroupResponders' packages/core/src/composer/group-mentions.ts
grep -q 'replyPolicy' apps/mobile/app/group-settings.tsx
grep -q 'HandoffRelayCard' apps/mobile/components/thread/message-bubble.tsx

# Stage 24 checks: Build 10 launch crash prevention + Group Collab v2 (up43 parity).
if grep -RqsE --exclude='*.test.*' --exclude='*.test-support.*' 'import\(\s*["'\'']react-native["'\'']\s*\)' apps/mobile/app apps/mobile/components apps/mobile/lib; then
  echo "::error::dynamic import(\"react-native\") crashes Hermes NativeEventEmitter"
  exit 1
fi
grep -q 'restoreArchivedGroup' apps/mobile/lib/bots/bot-lifecycle.ts
grep -q 'stopBotId' packages/contracts/src/threads/threads-rpc.ts
grep -q 'group_charter' packages/core/src/bots/bot-messages.prompt.ts
grep -q 'GROUP_INSTRUCTIONS_MAX_LENGTH' apps/mobile/app/group-settings.tsx
grep -q 'onShowGroupRoster' apps/mobile/components/thread/header/chat-header-bar.tsx

# Stage 25 checks: Duet typography (XVF static opsz=16 slices + ChatProseWeightContext), warm-paper chat,
# seamless dark header, contextual quick-reply pills, and auto-hiding workspace bar.
test -f apps/mobile/lib/messages/quick-replies.ts
test -f apps/mobile/components/thread/quick-reply-pills.tsx
test -f apps/mobile/components/thread/thread-workspace-bar.tsx
grep -q 'QuickReplyPills' apps/mobile/components/thread/thread-screen.tsx
grep -q 'ThreadWorkspaceBar' apps/mobile/components/thread/thread-screen.tsx
grep -q 'ChatProseWeightContext' packages/chat-ui/src/native/native-markdown.tsx
grep -q 'headerBlurEffect: "none"' apps/mobile/lib/use-home-header.tsx
grep -q 'export const MESSAGE_COLUMN_SHARE = "100%"' apps/mobile/lib/messages/message-row-layout.ts

# Stage 26 checks: dark->light NativeInboxList header repaint, Duet task-starter carousel,
# in-thread 3-tab Tasks & 7-kind Make Studio speed-dial (buildNumber 13).
test -f apps/mobile/components/cards/AppConnectCarousel.tsx
test -f apps/mobile/lib/make/make-studio.ts
test -f apps/mobile/components/thread/thread-tasks-pane.tsx
test -f apps/mobile/components/thread/thread-make-pane.tsx
grep -q 'duetWorkspaceTokens' packages/ui-tokens/src/index.ts
grep -q 'MAKE_ARTIFACT_KINDS' packages/contracts/src/artifacts/pages.ts
grep -q 'findStarterTasks' packages/contracts/src/account/account-rpc.ts
grep -q 'ThreadMakePane' apps/mobile/components/thread/thread-screen.tsx

# Stage 27 checks: 1:1 Duet MakeFlow live studio, showreel & 10 recurring presets, pinned tab bar,
# Now/Later tasks hub, compact workspace header, and starter brand logos/disclosures (buildNumber 14).
test -f apps/mobile/components/thread/thread-make-flow.tsx
test -f apps/mobile/components/thread/thread-pinned-page-pane.tsx
test -f apps/mobile/lib/make/pinned-workspace-pages.ts
test -f apps/mobile/lib/cards/starter-brand-logos.ts
grep -q 'DUET_STUDIO_TEMPLATES' apps/mobile/lib/make/make-studio.ts
grep -q 'DUET_MAKE_SHOWREEL' apps/mobile/lib/make/make-studio.ts
grep -q 'workspaceTitle' apps/mobile/components/thread/header/chat-header-bar.tsx

# Stage 28 checks: AlarmKit fireAt/timers + pre-iOS 26 fallback, MakeFlow jump/dedupe/undo,
# InteractivePagePreview, Travel watcher 11th template, Tasks alarms & instructions, full-height composer (buildNumber 15).
test -f apps/mobile/components/pages/interactive-page-preview.tsx
grep -q 'phoneTimerStart' apps/mobile/modules/rakazo-connectors/ios/PhoneConnectorRunner.swift
grep -q 'FallbackNotificationAlarmStore' apps/mobile/modules/rakazo-connectors/ios/PhoneAlarmKit.swift
grep -q 'travel_watcher' apps/mobile/lib/make/make-studio.ts
grep -q 'onLaunchInChat' apps/mobile/components/thread/thread-make-flow.tsx
grep -q 'expandedModalOpen' apps/mobile/components/composer/thread-composer.tsx

# Stage 29 checks: the phone's socket is replaced on the way back from the background and repaired
# after a dead one or a backoff; a chat's opening read is asked twice on a retryable failure; every
# bot's chat draws one Duet palette with the Appearance record behind it (buildNumber 16, until
# Stage 30 moved it to 17).
test -f apps/mobile/lib/appearance/chat-appearance.ts
test -f apps/mobile/lib/appearance/chat-appearance.test.ts
test -f "apps/mobile/app/(settings)/appearance.tsx"
grep -q 'suspendPhoneConnectorSocket' apps/mobile/app/_layout.tsx
grep -q 'resumePhoneConnectorSocket({ fromBackground: true })' apps/mobile/app/_layout.tsx
grep -q 'async resume(' apps/mobile/lib/phone-connector-socket.ts
grep -q 'SOCKET_STALE_MS' apps/mobile/lib/phone-connector-socket.ts
grep -q 'const OPENING_RETRY_MS' apps/mobile/lib/thread/thread-live.ts
grep -q 'openingRead' apps/mobile/lib/thread/thread-live.ts
grep -q 'resolveUserBubble' apps/mobile/components/thread/thread-screen.tsx
grep -q 'resolveVoiceButton' apps/mobile/components/composer/thread-composer.tsx
grep -q 'ChatProseMetricsContext' apps/mobile/app/_layout.tsx
grep -q 'export const MESSAGE_COLUMN_SHARE = "100%"' apps/mobile/lib/messages/message-row-layout.ts
grep -q 'controlsPx' apps/mobile/components/thread/thread-composer-dock.tsx
grep -Fq '"buildNumber": "96"' apps/mobile/app.json
if grep -q 'chatUserBubbleColors\|avatarPackUserBubble' apps/mobile/components/thread/thread-screen.tsx; then
  echo "::error::the thread still tints the user's bubble by bot"
  exit 1
fi

# Plain links already appear in the transcript. An empty preview must not repeat the domain.
grep -Fq 'if (!cover) return null;' apps/mobile/components/thread/link-preview-card.tsx
grep -Fq 'testID="link-card-cover"' apps/mobile/components/thread/link-preview-card.tsx

# Stage 52 renders new lines on the native display clock and shows a passive,
# bot-scoped screen only for an active browser or computer step in a direct chat.
grep -Fq 'kLineStep = 0.033' patches/react-native-enriched-markdown@1.2.0.patch
grep -Fq 'kMaxLineDelaySteps = 8' patches/react-native-enriched-markdown@1.2.0.patch
grep -Fq 'useReplyMotion(' apps/mobile/components/thread/message-bubble.tsx
grep -Fq '<ThreadScreenCard' apps/mobile/components/thread/thread-screen.tsx
grep -Fq 'preview: true, viewOnly: true' apps/mobile/components/thread/thread-screen-card.tsx
grep -Fq '/novnc/session/view/' apps/mobile/components/thread/thread-screen-card.tsx
test -f apps/mobile/lib/thread/thread-screen-preview.test.ts

# Stage 51 uses the full reading width within the same margins as the composer.
# Keep the two narrower settings and verify the inline drawer and document layout.
test -f apps/mobile/components/thread/thread-drawer.tsx
grep -q 'menuFullWidth: wideAsk || fillsBubble || carriesFile' apps/mobile/lib/messages/message-row-layout.ts
if grep -q 'MainBotBadge' apps/mobile/components/bots/bot-avatar.tsx; then
  echo "::error::Unexpected star over the main bot"
  exit 1
fi
test -f apps/mobile/lib/appearance/chat-bubble-width.ts
grep -q 'export const CHAT_BUBBLE_WIDTHS = \[87, 92, 100\] as const' apps/mobile/lib/appearance/chat-bubble-width.ts
grep -q 'export const CHAT_BUBBLE_WIDTH_DEFAULT: ChatBubbleWidth = 100' apps/mobile/lib/appearance/chat-bubble-width.ts
grep -q 'export function bubbleColumnShare' apps/mobile/lib/appearance/chat-bubble-width.ts
grep -q 'export function bubbleColumnRatio' apps/mobile/lib/appearance/chat-bubble-width.ts
grep -q 'export const MESSAGE_COLUMN_SHARE = "100%"' apps/mobile/lib/messages/message-row-layout.ts
grep -q 'bubbleWidth = CHAT_BUBBLE_WIDTH_DEFAULT' apps/mobile/lib/messages/message-row-layout.ts
grep -q 'bubbleWidth: ChatBubbleWidth' apps/mobile/lib/appearance/chat-appearance.ts
grep -q 'export function chatBubbleShare' apps/mobile/lib/appearance/chat-appearance.ts
grep -q 'bubbleWidth: normalizeBubbleWidth(raw.bubbleWidth)' apps/mobile/lib/appearance/chat-appearance.ts
grep -q 'Bubble width' 'apps/mobile/app/(settings)/appearance.tsx'
grep -q 'msgstr "气泡宽度"' packages/i18n/locales/zh-CN/messages.po
grep -q 'label: bubbleWidthLabels\[width\]' 'apps/mobile/app/(settings)/appearance.tsx'
grep -q 'bubbleWidth,' apps/mobile/components/thread/message-row.tsx
grep -q 'chatBubbleShare(useChatAppearance())' apps/mobile/components/calls/VoiceChatCard.tsx
grep -q 'bubbleWidth: chatAppearance.bubbleWidth' apps/mobile/components/thread/failed-send-bubble.tsx
grep -q 'export function outgoingMessageColumnLayout' apps/mobile/lib/messages/message-row-layout.ts

# Stage 31 checks: 1:1 Duet `/task` sub-threads, Swarm Mode board & toggle, curved SVG stems,
# full-text quotes + folded `👍`, single-pill clean header + `≡` drawer, 13-domain link badges,
# Make element picker, `[💻]` PiP + privacy curtain, secret key masking, monochrome voice disc.
test -f apps/mobile/app/task.tsx
test -f apps/mobile/components/tasks/task-subthread-screen.tsx
test -f apps/mobile/components/tasks/swarm-board-sheet.tsx
test -f apps/mobile/components/thread/thread-connector-stem.tsx
test -f apps/mobile/components/thread/channel-quick-drawer.tsx
test -f apps/mobile/components/computer/computer-pip-overlay.tsx
test -f apps/mobile/lib/tasks/open-task-context.ts
test -f packages/core/src/security/secret-key-mask.ts
test -f packages/chat-ui/src/index.ts
grep -q 'OpenTaskContext' apps/mobile/app/_layout.tsx
grep -q 'SwarmBoardSheet' apps/mobile/app/_layout.tsx
grep -q 'ComputerPipOverlay' apps/mobile/app/_layout.tsx
grep -q 'export function fullMessageQuoteText' packages/core/src/messages/message-quote.ts
grep -q 'voiceMonochromeFill' packages/ui-tokens/src/index.ts
grep -q 'swarmMode' apps/mobile/components/thread/thread-screen.tsx
grep -q 'parallelCount' apps/mobile/components/thread/thread-screen.tsx

# Stage 32 checks: full 14-bee audit sweep (Build 19):
# 13 Retina PNG brand icons in EnrichedMarkdownText flowing paragraphs, thread-scoped 1/N AskWizardProvider,
# separated [⊞ | ⓘ] header actions, race-free onSetSwarmMode, numeric unreadCount scroll pill, CRLF SSE frame fix.
test -f packages/chat-ui/src/native/brand-link-icons.ts
test -f apps/mobile/components/cards/ask-wizard-context.tsx
grep -q 'brandLinkIconUri' packages/chat-ui/src/native/native-markdown.tsx
grep -q 'AskWizardProvider' apps/mobile/components/thread/thread-screen.tsx
grep -q 'onSetSwarmMode' apps/mobile/components/thread/thread-screen.tsx
grep -q 'onHeaderInfoPress' apps/mobile/components/thread/header/chat-header-bar.tsx
grep -q 'testID="scroll-to-bottom-pill"' apps/mobile/components/thread/scroll-to-bottom-button.tsx
grep -q 'group.com.ingnez.pigduet' apps/mobile/app.json
grep -q '"buildNumber": "96"' apps/mobile/app.json

# Stage 33 checks: 1:1 Claude Duet direct-to-main-bot launch, 78% tree drawer, [⊞° | I] & Duet settings,
# 5x8x6 manual avatar studio, 80 animated inline drawings & 21 Duet icons/push medallions (Build 20).
test "$(ls apps/mobile/lib/drawings/catalog/*.json | wc -l | tr -d ' ')" = "80"
test -f apps/mobile/lib/drawings/duet-drawings-registry.ts
test -f apps/mobile/components/drawings/duet-inline-drawing.tsx
test -f packages/chat-ui/src/drawing-context.tsx
test -f apps/mobile/lib/bots/duet-line-avatar.ts
test -f apps/mobile/components/bots/duet-line-avatar.tsx
grep -q 'DUET_LINE_SHAPES' apps/mobile/components/bots/bot-look-picker.tsx
grep -q 'DUET_ACTION_CATALOG' apps/mobile/components/bots/bot-look-picker.tsx
test "$(ls apps/mobile/assets/app-icons/*.png | wc -l | tr -d ' ')" = "11"
grep -q 'duet-v2' apps/mobile/modules/rakazo-notifications/ios/RakazoShareBridge.swift
grep -q 'duetFallbackAvatarImage' apps/mobile/native/notifications/NotificationService.swift
grep -q 'syncBotsNotificationAvatars' apps/mobile/components/thread/channel-quick-drawer.tsx
grep -q '/integrations' apps/mobile/components/thread/header/chat-header-bar.tsx
grep -q '/account' apps/mobile/components/thread/header/chat-header-bar.tsx
grep -q '"buildNumber": "96"' apps/mobile/app.json

# Stage 34 checks: native 60fps H.264 screen + 120Hz trackpad + persistent root PiP + My Computer cockpit + macOS companion agent (Build 21).
test -f apps/mobile/modules/rakazo-remote-screen/expo-module.config.json
grep -q 'RakazoRemoteScreenModule' apps/mobile/modules/rakazo-remote-screen/expo-module.config.json
grep -q 'RakazoRemoteTrackpadModule' apps/mobile/modules/rakazo-remote-screen/expo-module.config.json
grep -q 'RakazoRemotePipHostModule' apps/mobile/modules/rakazo-remote-screen/expo-module.config.json
test -f apps/mobile/lib/computers/native-remote-screen.ts
test -f apps/mobile/components/computers/computer-remote-window.tsx
test -f apps/mobile/components/computers/user-computer-section.tsx
test -f apps/mobile/components/computers/user-computer-remote-modal.tsx
grep -q 'NativePipHost' apps/mobile/app/_layout.tsx
test -f tools/rakazo-mac-agent/RakazoMacAgent.swift
test -f tools/rakazo-mac-agent/Info.plist
test -f tools/rakazo-mac-agent/install.sh
bash -n tools/rakazo-mac-agent/install.sh

# Stage 35 checks: Duet 48pt header & 83% drawer, living autonomous avatars, 80 boiling-ink drawings & welcome card,
# instant sync cold-launch, pageSheet fix for blank /integrations & /new-bot, per-beat quote, /task SSE, MRDP fixes (Build 22).
grep -q '"ON_ERROR_RECOVERY"' apps/mobile/app.json
grep -q 'pageSheet' apps/mobile/app/_layout.tsx
grep -q 'CHAT_HEADER_BUTTON_LANE = 116' packages/core/src/threads/chat-header-layout.ts
grep -q 'autonomousLife' apps/mobile/components/thread/header/chat-header-hero.tsx
test -f apps/mobile/components/thread/duet-welcome-card.tsx
grep -q 'DuetWelcomeCard' apps/mobile/components/thread/thread-screen.tsx
grep -Fq 'var packet = Data([Opcode.scroll, 0, 0])' apps/mobile/modules/rakazo-remote-screen/ios/RakazoRemoteSessionManager.swift
grep -Fq 'struct RemoteMotionBuffer' apps/mobile/modules/rakazo-remote-screen/ios/RemoteTrackpad.swift
grep -Fq 'var packet = Data([Opcode.mouseButton, action, button])' apps/mobile/modules/rakazo-remote-screen/ios/RakazoRemoteSessionManager.swift
grep -q '"buildNumber": "96"' apps/mobile/app.json

# Stage 36 checks: Pig Bot rebrand, borderless /task above bot reply, downward quote stem, natural bubbles, boosted living avatars & swipe-right drawer (Build 23).
grep -q 'statusLinesBeforeOpening' apps/mobile/lib/thread/thread-transcript.ts
grep -q 'DuetTaskBubbleGlyph' apps/mobile/components/thread/special-message-card.tsx
grep -q 'quote-below' apps/mobile/components/thread/reply-line.tsx
grep -q 'const DRAWER_BRAND = "Pig Duet"' apps/mobile/components/thread/channel-quick-drawer.tsx
grep -Fq '"CFBundleDisplayName": "Pig Duet"' apps/mobile/app.json
! grep -q 'github\.com/elie222/rakazo' 'apps/mobile/app/(settings)/account.tsx'
grep -q '"buildNumber": "96"' apps/mobile/app.json

# Stage 37 checks: live foreground & background `/task` avatar action switching, non-main drawer autonomousLife, and Cloud Computer / Remote Mac zoom + fit/fill controls (Build 24).
grep -q 'resolveAvatarToolHint' apps/mobile/lib/activity-label.ts
grep -q 'avatarToolHint' apps/mobile/components/thread/thread-screen.tsx
grep -q 'BACKGROUND_WORK_CYCLE_MODES' apps/mobile/components/bots/duet-line-avatar.tsx
grep -q 'setZoomScale' apps/mobile/modules/rakazo-remote-screen/ios/RakazoRemoteScreenModule.swift
grep -q 'setFitMode' apps/mobile/modules/rakazo-remote-screen/ios/RakazoRemoteScreenModule.swift
grep -q 'cockpitFitMode' apps/mobile/app/computer.tsx
grep -q 'Zoom \${ph({ pct })}%' apps/mobile/components/computers/computer-remote-window.tsx
grep -q 'msgstr "缩放 {pct}%"' packages/i18n/locales/zh-CN/messages.po
grep -q '"buildNumber": "96"' apps/mobile/app.json

# Stage 38 checks (Build 25): unified three-tier thread gesture mutex, 16-locale NSAlarmKitUsageDescription, and client test/typecheck hard gates.
test -f apps/mobile/lib/thread/thread-gesture-mutex.ts
test -f apps/mobile/lib/thread/thread-gesture-mutex.test.ts
grep -q 'THREAD_SWIPE_COMMIT_DX = 44' apps/mobile/lib/thread/thread-gesture-mutex.ts
grep -q 'THREAD_DRAWER_EDGE_BEZEL_WIDTH = 24' apps/mobile/lib/thread/thread-gesture-mutex.ts
! grep -q 'drawerTouchRef' apps/mobile/components/thread/thread-screen.tsx
! grep -q 'startPageX.value <= 88' apps/mobile/components/thread/message-row.tsx
grep -q 'NSAlarmKitUsageDescription' apps/mobile/locales/zh-Hans.json

# Stage 39 checks (Build 26): direct <Svg> living avatar primitives + shared clock + drawer viewport culling, and unified /task SSE hardening.
grep -q 'computeDuetFrameData' apps/mobile/lib/bots/duet-line-avatar.ts
grep -q 'subscribeDuetClock' apps/mobile/components/bots/duet-line-avatar.tsx
grep -q 'AvatarScreenFocus' apps/mobile/components/thread/thread-screen.tsx
grep -q 'AvatarScreenFocus' apps/mobile/components/thread/header/chat-header-title.tsx
grep -q 'SHARED_SSE_DECODER' apps/mobile/lib/api/rpc-stream.ts
grep -q 'export async function subscribeHelperThread' apps/mobile/lib/api/api-live.ts
grep -q 'from "../../lib/api/api-live"' apps/mobile/components/tasks/task-subthread-screen.tsx
grep -q '"buildNumber": "96"' apps/mobile/app.json

# Stage 40 static checks (Build 27): full i18n cleanup, zero linguiZh calls, CallCard descriptors, third-party label, fallbackLocales=en, bot-look testIDs.
grep -q 'fallbackLocales:' lingui.config.ts
grep -q 'TOOL_ACTIVITY_DESCRIPTORS' apps/mobile/components/calls/CallCard.tsx
grep -q 'OpenAI-compatible (third-party)' apps/mobile/lib/model-provider-label.ts
grep -q 'msgstr "OpenAI 兼容（第三方）"' packages/i18n/locales/zh-CN/messages.po
grep -q 'bot-look-shape-' apps/mobile/components/bots/bot-look-picker.tsx
grep -q 'bot-look-tint-' apps/mobile/components/bots/bot-look-picker.tsx
! grep -rn 'linguiZh(' apps packages/i18n/src

# Stage 41 static checks (Build 28): IMG_3547 Settings pixel alignment, Light/Dark dual-theme tokens, DuetSwitch, CJK reset duration, 20x20 curved stems, bubble-following default voice disc, and 260 original monoline creatures (340 total drawings).
! grep -q 'storeUpdateAvailable' 'apps/mobile/app/(settings)/account.tsx'
grep -q 'settingsPageBackground: "#F5F4ED"' packages/ui-tokens/src/index.ts
grep -q 'settingsSwitchOnTrack: "#1A1A1A"' packages/ui-tokens/src/index.ts
grep -q 'userPeachBubble: "#F3CCBC"' packages/ui-tokens/src/index.ts
grep -q 'stemChannelStroke: "#2E9B4E"' packages/ui-tokens/src/index.ts
grep -q 'voiceButtonStyle: "coral"' apps/mobile/lib/appearance/chat-appearance.ts
test -f apps/mobile/components/settings/duet-switch.ios.tsx
test -f apps/mobile/lib/drawings/duet-original-creatures.ts
grep -q 'DUET_MONOLINE_STYLE_GUIDE' apps/mobile/lib/drawings/duet-original-creatures.ts

# Stage 42 static checks (Build 29): 20-bee full-client optimization + IMG_3551/IMG_3552 Live Activity rakazobot:// routing, bottom takeover banner, 120Hz thread polish, duetPrismTheme & NativeMarkdownTable.
grep -q '"buildNumber": "96"' apps/mobile/app.json
grep -q 'openNotificationLink' apps/mobile/lib/notifications/open-notification.ts
grep -q 'rakazobot:' apps/mobile/lib/notifications/notification-open.ts
grep -q 'thread-takeover-banner' apps/mobile/components/thread/thread-screen.tsx
grep -q 'export function duetPrismTheme(' packages/ui-tokens/src/index.ts

# Stage 43 wiring must survive a cumulative patch replay.
grep -q 'waitingTakeoverRunId' apps/mobile/components/thread/thread-screen.tsx
grep -q 'runVersion' apps/mobile/lib/ledger-tasks.ts
grep -q 'approvalRevision' packages/contracts/src/threads/threads-rpc.ts
grep -q 'answerableAskMessageIds' packages/core/src/asks/answerable-ask.ts
# Stage 44 keeps the foreground switch in both entry points and summaries out of message text.
grep -q 'name="chat-model"' apps/mobile/app/_layout.tsx
grep -q '<ChatRuntimePicker' apps/mobile/app/chat-model.tsx
grep -q 'codexRuntimes' packages/core/src/bots/bot-model.ts
grep -q 'keepStopWhileTyping' apps/mobile/components/composer/thread-composer.tsx
grep -q 'ThreadReasoningPayloadSchema' packages/core/src/threads/thread-snapshot-events.ts
test -f apps/mobile/components/models/chat-runtime-picker.test.tsx
test -f apps/mobile/components/thread/reasoning-summary.test.tsx
grep -q 'wait={replyWaitTarget' apps/mobile/components/thread/thread-screen.tsx
grep -q 'getReplyPhase' apps/mobile/components/thread/reply-wait.tsx
test -f apps/mobile/components/thread/reply-wait.test.tsx
# Stage 45 keeps both model entry points, capability gating and public progress wired.
grep -q 'backgroundThinkingLevels' packages/contracts/src/models/model-connections.ts
grep -q 'serviceTiers' packages/contracts/src/models/model-connections.ts
grep -q 'backgroundCodexServiceTier' packages/contracts/src/bots/bot.ts
grep -q 'canSetBackgroundCodexEffort' packages/core/src/bots/bot-model.ts
for screen in apps/mobile/app/chat-model.tsx; do
  grep -q 'backgroundThinkingMenu' "$screen"
  grep -q 'guardedModelUpdate' "$screen"
  grep -q '<CodexServiceTierPicker' "$screen"
done
grep -q 'ThreadUserFacingProgressPayloadSchema' packages/core/src/threads/thread-snapshot-events.ts
grep -q 'status={workStatus}' apps/mobile/components/thread/thread-screen.tsx
grep -q 'thread-work-status' apps/mobile/components/thread/reasoning-summary.tsx
test -f apps/mobile/lib/models/chat-model-picker.test.tsx
# Stage 46 keeps relay pins explicit and independent across both lanes.
grep -q 'relayCodexModels' packages/core/src/bots/bot-model.ts
grep -q 'pinCompatibleModels' packages/core/src/models/model-providers.ts
grep -q 'NativeRelayEffortSchema' packages/contracts/src/bots/bot.ts
grep -q 'selected third-party provider processes conversation and tool context' apps/mobile/components/models/chat-runtime-picker.tsx
grep -q 'canSetBackgroundCodexEffort: pinCodex' apps/mobile/app/bot-model.tsx
for screen in apps/mobile/app/chat-model.tsx; do
  grep -q '<BackgroundRelayPicker' "$screen"
done
grep -q 'binds the chosen relay' apps/mobile/components/models/chat-runtime-picker.test.tsx
grep -q 'requires an explicit background relay mode' apps/mobile/components/models/chat-runtime-picker.test.tsx
python3 "$HERE/i18n/check-i18n.py" .

if [ -x /root/node24/bin/node ]; then
  export PATH="/root/node24/bin:$PATH"
fi
if [ "$(pnpm --version 2>/dev/null || true)" != "12.18.0" ]; then
  npm i -g pnpm@12.18.0
fi

# Upstream 98484648 raises package.json's node floor to ^24.24.0 (was ^24.15.0) and neither host
# meets it yet: host 114 ships /root/node24 v24.11.0, the macOS runner v24.22.3. The engine check
# is relaxed for the install instead of pinning node, so the lockfile stays authoritative.
INSTALL_FLAGS=(--config.engine-strict=false --frozen-lockfile --prefer-offline)
pnpm install "${INSTALL_FLAGS[@]}"

echo "== i18n gate: catalog-gaps check & strict lingui compile =="
node .agents/skills/translate/catalog-gaps.ts check zh-CN zh-TW
pnpm exec lingui compile --strict --typescript
rm -f packages/i18n/locales/*/messages.ts

for tsconfig in \
  packages/contracts/tsconfig.json \
  packages/core/tsconfig.json \
  packages/ui-tokens/tsconfig.json \
  packages/ui-tokens/scripts/tsconfig.json \
  packages/chat-ui/tsconfig.json \
  packages/i18n/tsconfig.json \
  packages/logging/tsconfig.json \
  apps/mobile/tsconfig.json; do
  echo "== tsrs --noEmit -p $tsconfig =="
  pnpm exec tsrs --noEmit -p "$tsconfig"
done

echo "== Native core entry must not load legacy avatar artwork =="
pnpm exec tsx -e '
  const core = require("./packages/core/src/index.ts");
  const files = Object.keys(require.cache).filter(path => path.includes("/packages/core/src/"));
  if (!files.length || !core.SHIPPED_BOT_AVATAR_SHAPE_KEYS?.length) throw new Error("Missing core module trace or stored shape ids");
  const legacy = files.filter(path => /\/(legacy-avatar-art|bot-avatar-shapes)\.ts$/.test(path));
  if (legacy.length) throw new Error("Loaded legacy avatar modules: " + legacy.join(", "));
  console.log("Core modules loaded:", files.length, "legacy avatar modules:", legacy.length);
'

echo "== E2E backend tsrs + tsx runtime import gate =="
pnpm --filter @rakazo/db generate
pnpm exec tsrs --noEmit -p packages/db/tsconfig.json
pnpm exec tsx -e '(async () => {
  await import("./packages/db/src/index.ts");
  await import("./packages/adapters/src/index.ts");
  await import("./apps/api/src/app.ts");
  await import("./packages/testkit/src/screenshots/ios-screenshot-backend.ts");
  await import("./packages/testkit/src/screenshots/ios-screenshot-seed.ts");
  console.log("[tsx-e2e-import-gate] ok");
})().catch((err) => { console.error(err); process.exit(1); });'
rm -rf packages/db/src/generated

VITEST_TMPDIR="$(mktemp -d "${TMPDIR:-/tmp}/rakazo-client-vitest-XXXXXX")"
VITEST_JSON="$VITEST_TMPDIR/report.json"
trap 'rm -rf "$VITEST_TMPDIR"' EXIT
env -u EXPO_PUBLIC_API_URL pnpm exec vitest run \
  --project isolated \
  --project shared \
  --reporter=default \
  --reporter=json \
  --outputFile.json="$VITEST_JSON" \
  packages/contracts \
  packages/core \
  packages/ui-tokens \
  packages/chat-ui \
  packages/i18n \
  packages/logging \
  apps/mobile/lib \
  apps/mobile/components \
  apps/mobile/plugins

VITEST_JSON="$VITEST_JSON" node -e '
const fs = require("node:fs");
const report = JSON.parse(fs.readFileSync(process.env.VITEST_JSON, "utf8"));
const results = Array.isArray(report.testResults) ? report.testResults : [];
const passedFiles = results.filter((r) => r.status === "passed");
const failedFiles = results.filter((r) => r.status !== "passed");
const pkgFloors = {
  "packages/contracts/": 65,
  "packages/core/": 189,
  "packages/ui-tokens/": 2,
  "packages/chat-ui/": 20,
  "packages/i18n/": 13,
  "packages/logging/": 14,
  "apps/mobile/": 479,
};
console.log(
  `[vitest-gate] files=${passedFiles.length}/${results.length} suites=${report.numPassedTestSuites}/${report.numTotalTestSuites} tests=${report.numPassedTests}/${report.numTotalTests} failed=${report.numFailedTests} pending=${report.numPendingTests}`
);
if (report.success !== true || report.numFailedTests !== 0 || report.numFailedTestSuites !== 0 || failedFiles.length !== 0) {
  throw new Error(`Vitest hard gate failed: success=${report.success} failedFiles=${failedFiles.length} numFailedTestSuites=${report.numFailedTestSuites} numFailedTests=${report.numFailedTests}`);
}
if (passedFiles.length < 782) {
  throw new Error(`Vitest file floor breached: expected >= 782 passed test files, got ${passedFiles.length}`);
}
for (const [prefix, minCount] of Object.entries(pkgFloors)) {
  const count = passedFiles.filter((r) => String(r.name).replaceAll("\\", "/").includes(`/${prefix}`)).length;
  if (count < minCount) {
    throw new Error(`Vitest package floor breached for ${prefix}: expected >= ${minCount}, got ${count}`);
  }
}
if (report.numPassedTestSuites < 1500) {
  throw new Error(`Vitest suite floor breached: expected >= 1500 passed suites, got ${report.numPassedTestSuites}`);
}
if (report.numPassedTests < 10800) {
  throw new Error(`Vitest test-case floor breached: expected >= 10800 passed tests, got ${report.numPassedTests}`);
}
if (report.numPendingTests > 15) {
  throw new Error(`Too many skipped/pending tests: expected <= 15 platform-conditional skips, got ${report.numPendingTests}`);
}
'
rm -rf "$VITEST_TMPDIR"
trap - EXIT

# Fast e2e / local verification path: typecheck & full unit test hard gates have passed;
# skip macOS-only swiftc, CocoaPods, and xcodebuild when SKIP_NATIVE=1.
if [ -n "${SKIP_NATIVE:-}" ]; then exit 0; fi
if [ "$(uname -s)" = "Darwin" ]; then
  xcrun --sdk macosx swiftc -O \
    -target "$(uname -m)-apple-macosx13.0" \
    -Xlinker -sectcreate -Xlinker __TEXT -Xlinker __info_plist -Xlinker tools/rakazo-mac-agent/Info.plist \
    tools/rakazo-mac-agent/RakazoMacAgent.swift \
    -o /tmp/rakazo-mac-agent-check
  rm -f /tmp/rakazo-mac-agent-check
fi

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
/usr/libexec/PlistBuddy -c 'Print :CFBundleDisplayName' ios/Rakazo/Info.plist | grep -Fx "Pig Duet" || { echo "::error::prebuild did not write the Pig Duet display name"; exit 1; }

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

# Stage 14/15 prebuild checks: dedicated rakazobot scheme, any-file Open-In types, universal Share activation, and patched Share Extension.
grep -q 'rakazobot' ios/Rakazo/Info.plist || { echo "::error::prebuild did not add rakazobot URL scheme"; exit 1; }
grep -q 'public.item' ios/Rakazo/Info.plist || { echo "::error::prebuild did not add CFBundleDocumentTypes"; exit 1; }
grep -q 'INSendMessageIntent' ios/expo-sharing-extension/Info.plist || { echo "::error::share extension Info.plist missing IntentsSupported"; exit 1; }
grep -q 'SUBQUERY' ios/expo-sharing-extension/Info.plist || { echo "::error::share extension Info.plist missing universal SUBQUERY activation rule"; exit 1; }
grep -q 'rakazobot' ios/expo-sharing-extension/Info.plist || { echo "::error::share extension Info.plist missing rakazobot MainTargetUrlScheme"; exit 1; }
grep -q 'NSUserActivityTypes' ios/expo-sharing-extension/Info.plist || { echo "::error::share extension Info.plist missing NSUserActivityTypes (stage 19)"; exit 1; }
grep -q 'codeSignAppGroups(at:' ios/expo-sharing-extension/ShareIntoViewController.swift || { echo "::error::ShareIntoViewController.swift missing live Mach-O App Group resolver"; exit 1; }
grep -q 'override func viewDidAppear(_ animated: Bool)' ios/expo-sharing-extension/ShareIntoViewController.swift || { echo "::error::ShareIntoViewController.swift missing viewDidAppear trigger"; exit 1; }
grep -q 'private func loadFileViaRepresentation(' ios/expo-sharing-extension/ShareIntoViewController.swift || { echo "::error::ShareIntoViewController.swift missing loadFileViaRepresentation fallback"; exit 1; }
grep -q 'rakazo-share-target-bot-id' ios/expo-sharing-extension/ShareIntoViewController.swift || { echo "::error::ShareIntoViewController.swift missing target bot forwarding"; exit 1; }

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
python3 "$HERE/ipa-icons.py" "$PWD/.." Payload/Rakazo.app
zip -qry "$HERE/Rakazo-unsigned.ipa" Payload

cd "$HERE"
unzip -l Rakazo-unsigned.ipa | sed -n '1,20p'
ls -lh Rakazo-unsigned.ipa

# What the delivered package must carry, checked on the artifact itself.
IPA_PLIST="$(mktemp -d)"
unzip -q -o Rakazo-unsigned.ipa 'Payload/Rakazo.app/Info.plist' -d "$IPA_PLIST"
/usr/libexec/PlistBuddy -c 'Print :UIAppFonts' "$IPA_PLIST/Payload/Rakazo.app/Info.plist" | grep -q 'XVF-Regular.ttf'
/usr/libexec/PlistBuddy -c 'Print :UIAppFonts' "$IPA_PLIST/Payload/Rakazo.app/Info.plist" | grep -q 'XVF-Medium.ttf'
/usr/libexec/PlistBuddy -c 'Print :UIAppFonts' "$IPA_PLIST/Payload/Rakazo.app/Info.plist" | grep -q 'XVF-Light.ttf'
/usr/libexec/PlistBuddy -c 'Print :CFBundleDisplayName' "$IPA_PLIST/Payload/Rakazo.app/Info.plist" | grep -Fx "Pig Duet"
/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$IPA_PLIST/Payload/Rakazo.app/Info.plist" | grep -Fxq 1.1.22
/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$IPA_PLIST/Payload/Rakazo.app/Info.plist" | grep -qx 96
/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$IPA_PLIST/Payload/Rakazo.app/Info.plist" | grep -qx com.ingnez.pigduet
/usr/libexec/PlistBuddy -c 'Print :ExpoShareIntoAppGroupId' "$IPA_PLIST/Payload/Rakazo.app/Info.plist" | grep -qx group.com.ingnez.pigduet
unzip -q -o Rakazo-unsigned.ipa 'Payload/Rakazo.app/PlugIns/*/Info.plist' -d "$IPA_PLIST"
/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$IPA_PLIST/Payload/Rakazo.app/PlugIns/RakazoWidgets.appex/Info.plist" | grep -qx com.ingnez.pigduet.widgets
/usr/libexec/PlistBuddy -c 'Print :RakazoWidgetAppGroup' "$IPA_PLIST/Payload/Rakazo.app/PlugIns/RakazoWidgets.appex/Info.plist" | grep -qx group.com.ingnez.pigduet
/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$IPA_PLIST/Payload/Rakazo.app/PlugIns/AgentNotifications.appex/Info.plist" | grep -qx com.ingnez.pigduet.notifications
/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$IPA_PLIST/Payload/Rakazo.app/PlugIns/expo-sharing-extension.appex/Info.plist" | grep -qx com.ingnez.pigduet.expo-sharing-extension
/usr/libexec/PlistBuddy -c 'Print :AppGroupId' "$IPA_PLIST/Payload/Rakazo.app/PlugIns/expo-sharing-extension.appex/Info.plist" | grep -qx group.com.ingnez.pigduet
unzip -l Rakazo-unsigned.ipa | grep -E 'XVF-(Light|Regular|Medium)\.ttf'

# Both device libraries have the same file name. Verify their bytes and bundle destinations.
unzip -p Rakazo-unsigned.ipa 'Payload/Rakazo.app/RakazoTaskWaves.bundle/default.metallib' \
  | cmp - src/apps/mobile/modules/rakazo-native-transcript/ios/AiboFeatureCore/default.metallib
unzip -p Rakazo-unsigned.ipa 'Payload/Rakazo.app/RakazoVoiceBlob.bundle/default.metallib' \
  | cmp - src/apps/mobile/modules/rakazo-voice-blob/ios/ClaudeVoiceUI/default.metallib

# Check both catalog and loose icon sizes in the final archive.
unzip -Z1 Rakazo-unsigned.ipa > "$IPA_PLIST/files"
for asset in Assets.car AppIcon.png AppIcon60x60@2x.png AppIcon60x60@3x.png AppIcon76x76@2x~ipad.png AppIcon83.5x83.5@2x~ipad.png; do
  grep -Fxq "Payload/Rakazo.app/$asset" "$IPA_PLIST/files"
done
/usr/libexec/PlistBuddy -c 'Print :CFBundleIcons:CFBundlePrimaryIcon:CFBundleIconName' "$IPA_PLIST/Payload/Rakazo.app/Info.plist" | grep -Fx AppIcon
# Stage 14: verify the built IPA embeds the Share Extension and registers rakazobot + public.item.
grep -q 'Payload/Rakazo.app/PlugIns/.*\.appex/Info\.plist' "$IPA_PLIST/files" ||
  { echo "::error::the package carries no embedded Share Extension (.appex)"; exit 1; }
/usr/libexec/PlistBuddy -c 'Print :CFBundleURLTypes' "$IPA_PLIST/Payload/Rakazo.app/Info.plist" | grep -q 'rakazobot'
/usr/libexec/PlistBuddy -c 'Print :CFBundleDocumentTypes' "$IPA_PLIST/Payload/Rakazo.app/Info.plist" | grep -q 'public.item'
