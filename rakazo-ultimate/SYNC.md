# 客户端同步官方 main：阶段 3（2026-12-05）

本分支 `feat/sync-upstream-20261205` 把 iOS 客户端从「官方 2026-11-14 + 本地全量补丁」改为
「官方 main + 分批迁回的补丁」。阶段 2 把全部定制迁完；**阶段 3（本提交）是服务端三期
`local-20261205up4` 上线后对客户端做的全量核对与 7 项修复**，`build.sh` 只应用
`client-stage3-20261205.patch` 一个补丁（阶段 2 的补丁文件已随之删除，历史仍在 git 里）。

## 阶段 3 交付（本提交）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage3-20261205.patch`（567 个文件，53.0k 行新增 / 11.6k 删除，含二进制资源） |
| 基准 | 官方 `elie222/rakazo` @ `23e38e36`（与阶段 2 同一个基准） |
| 工作树 | `work/custom-tree` 提交 `242d81cf`（阶段 2 的 `ae1a5d8c` + 7 项修复） |
| 类型检查 | `apps/mobile`、`packages/contracts`、`packages/core` 各自 `tsc --noEmit -p <tsconfig>` 全 0 |
| 测试 | 本次涉及的 10 个测试文件 192/192（thread-composer 92、artifact-open 22、bot 契约 4、voice-realtime 契约 4 等），复核时 214 项里只有 1 个文件因共享 `node_modules` 缺 `expo/build/utils/getBundleUrl` 在加载期失败（与代码无关） |

7 项修复（`build.sh` 里每条都有门禁）：

1. **PPT/Office/PDF 直接预览**：`lib/artifacts/artifact-open.ts` 先 `quickLookOpens(mimeType)` →
   `openInQuickLook()`，失败或没有模块才回落到 `Sharing.shareAsync`。
2. **后台思考**：`app/bot-settings.tsx` 在「思考」下补独立「后台思考」（跟随前台 = null / 指定深度），
   读 `bots/get`、存 `bots/update`；`packages/contracts` 的 `BotSchema`/`UpdateBotInput` 带 `backgroundThinkingLevel`。
3. **输入框 ModelChip**：恢复官方右下角切模型胶囊，并接回 `ComposerKeyboard`、官方 slash 语义、
   发送等录音转写；`general` 页补回「Model picker in chat」「Send with Enter」两个开关。
4. **模型设置页**：恢复官方布局（主模型 / Bot 模型 / 审批模型 / 电脑操作模型 / 生图模型），
   删除 `ScenarioModelSlots`（114 无此 RPC）。
5. **Bot 详情页 404 红字**：删除绑定旧前后台 `FrontDeskTask` 的 `BotProfileTabs`。
6. **旧前后台残留**：`thread-sync.ts` / `thread-screen.tsx` 不再轮询 `frontDeskTasks`，工作行只读
   transcript + `activeRuns`。
7. **实时语音契约**：`realtime-protocol.ts` 解析服务端会发的 `tool.call` / `tool.done`，`ready` 带 `tools[]`，
   与 `work/up4/docs/realtime-voice-114.md` 对齐。

## 阶段 2（上一提交，保留供对照）

阶段 2 把全部定制一次性迁完，`build.sh` 当时只应用 `client-stage2-20261205.patch`
（568 个文件，52.9k 行新增 / 11.4k 删除，含二进制资源）。

## 阶段 2 交付

| 项 | 值 |
|---|---|
| 补丁 | `client-stage2-20261205.patch`（568 个文件，52.9k 行新增 / 11.4k 删除，含二进制资源） |
| 内容 | 阶段 1 的应用身份 + 聊天头栏，加上旧 7 个补丁的全部功能：文档/PDF/快扫、通话与语音、手机与 MCP 连接器、模型与 vault、新 Bot 选择器、收件箱与设置页定制、UX/smooth |
| 类型检查 | `apps/mobile` 的 `lib`/`components`/`app` 分目录 `tsc --noEmit` 全 0；`packages/contracts`、`packages/core` 全 0 |
| 原生模块 | 19 个自建模块全部在树里，`build.sh` 逐个校验 `expo/modules/*/expo-module.config.json` |
| 头栏门禁 | 路由 `headerShown: false`、`ChatHeaderBar` 在 `thread-screen.tsx`、`chat-header-hero.tsx` 的 `testID="chat-header-pill"` 等仍在 `build.sh` 里校验 |

阶段 2 收敛时修掉的「半合并」问题：上游改名/改形参的 API（`waitForModelOAuth` 要点名对象、
`takeIncomingShare(threadKey)`、`createInboxBot` 需要 `send`、`cronLabels(locale)`、
`botModelState` 去掉 `spaceDefaultLabel`、`InboxHeader` 新增 `activityMode/toggleActivityMode`、
`IntegrationDetail` 新增 `organizationName/toolsFailed/onOpenChatApp`、`GlassIconButton` 的读屏动作、
`useComposerDictation.finish` 等）；补回被合并丢掉的定制：收件箱行菜单的「设为主 Bot / 替换主 Bot /
分享为模板 / Bot 设置」、IntegrationDetail 的「工具权限」折叠区、`useInboxHeader` 左侧 Account、
聊天头栏回到阶段 1 的「整条头栏由聊天自绘」（路由不再有任何原生头栏，头像触控不会被吃掉）、
群组头像席位的眼墨与 Lumen 本体一致。

## 阶段 1（上一提交，保留供对照）

阶段 1 只交付应用身份与聊天头栏，其余补丁分模块迁；其说明见本文件此前的记录，历史仍在 git 里。

## 上游基准

| 项 | 值 |
|---|---|
| 仓库 | `elie222/rakazo`（public，`git clone` 走这条） |
| 基准 SHA | `23e38e36`（2026-12-04 23:41 +02:00，"Share files into Exact chat drafts (#7840)"） |
| 与 114 服务端 | 服务端跑 `b3077904`（2026-12-04 19:52Z），本基准在其之后 6 个提交，RPC 只多不少 |
| 与官方 main 最新 | 抓取时 main 已到 `682db5d0`（每几小时就有新提交）；本轮钉死 `23e38e36`，因为补丁必须对一个确定的树验证 |

客户端旧基点 `12e6f5a7`（2026-11-14）到 `23e38e36` 是 **2,105 个提交**，其中 `#5179`
（2026-11-17）把 `apps/mobile/lib`、`components` 按主题拆进子目录，`packages/core` 同样拆分。
旧补丁是按平铺路径写的，逐个重放会在 900 多个文件上失配（详见
`work/upstream-sync-20261205/ANALYSIS.md`）。

## 本轮交付（build.sh 实际应用的补丁）

1. `client-brand-20261205.patch` — 应用身份
   - `apps/mobile/app.json`：Bot 图标 / 启动图（含深色）/ 显示名 `Bot`、`1.0.24`、
     `expo-font` + XVF 六款字体、自托管更新通道
     `https://rakazo.163ll.com/ota/manifest`、连接器与相册的权限说明句、`CADisableMinimumFrameDurationOnPhone`。
   - 资源：`bot-icon.png`、`splash-icon.png`、`splash-icon-dark.png`、`notification-icon.png`、
     `monochrome-icon.png`、`adaptive-icon.png`、`icon-background.png`、`favicon.png`、
     `assets/fonts/xvf/*.ttf`。
2. `client-chat-header-20261205.patch` — 聊天头栏（**含头像触控修复**）
   - 新增 `packages/core/src/threads/chat-header-layout.ts`（64 pt 头像、28 pt 药丸、磨砂带、
     首条消息的留白；33 个单元测试走 6 种机型）。
   - 新增 `apps/mobile/components/thread/header/`：`chat-header-bar.tsx`（返回/侧栏按钮、聊天动作、
     Restore）、`chat-header-hero.tsx`（64 pt 头像 + 名字药丸）、`chat-header-frost.tsx` 与
     `.ios.tsx`（iOS 26 用系统 bar 材质，更早用 0.9 不透明纸面）。
   - `chat-header-title.tsx`：抽出 `useChatTitle()` 给头栏复用。
   - `chat-route-header.tsx`：聊天路由改为 **`headerShown: false`**。
   - `thread-header.tsx`：不再 `setOptions` 设原生标题，只发布标题数据与 Restore 动作。
   - `thread-screen.tsx`：自己算 `chatHeaderLayout(...)` 的头栏高度与留白，渲染 `ChatHeaderBar`。

## 头像触控修复（本轮必修）

**根因**：旧实现把 `headerTitle` 设为 `() => null`，再把 `<ChatHeaderHero>` 放进页面内容里绝对定位。
iOS 的原生 `UINavigationBar` 仍然是不透明的覆盖层（`headerTransparent` 只让背景透明，视图还在），
它的命中测试先吃掉落在头像上方区域的触摸，所以点头像、长按头像都没有反应；而且头像本身没绑
`onLongPress`。

**修法**：整条头栏交给聊天自己画 —— 路由 `headerShown: false`，没有原生导航栏可拦截；
`ChatHeaderBar` 里按钮、头像、药丸同属一层 JS 视图：
- 头像：`onPress` → 资料页（群里是群设置），`onLongPress` → 聊天动作（资料 / 设置 / 邀请 / 删除，
  iOS 用系统 action sheet）。
- 药丸：`onPress` → 同上目标。
- `build.sh` 里有回归门禁：`chat-route-header.tsx` 必须 `headerShown: false`，且一旦再出现
  `headerTitle: () => null` / 原生 `ChatHeaderTitle` 就直接失败。

## 7 个旧补丁的迁移状态

| 旧补丁 | 文件数 | 状态 |
|---|---|---|
| `client.patch` | 938 | **未迁**。它是「全量定制 + 一批更早的上游文件」的混合体：其中 107 个 `packages/adapters`、69 个 `apps/api`、58 个 `apps/web` 文件其实是把更晚的上游改动反向带回来（例如把 `agent-environment.prompt.ts` 又并回去），iOS 包用不到，本轮按「不迁」处理。`apps/mobile` 部分按模块拆成下面几项。 |
| `client-newbot.patch` | 9 | 未迁（新 Bot 面板的自绘头像选择器） |
| `client-6942.patch` | 2 | 未迁，待确认上游是否已吸收（`thread-feedback` 已换路径） |
| `client-ux.patch` | 18 | 未迁（SSE error 事件、中文错误文案、ledger 行状态、lean inbox 轮询） |
| `client-smooth.patch` | 15 | 未迁（图片翻页、通话波形、键盘跟手） |
| `client-avatar.patch` | 2 | 未迁（首页头像 60 pt、置顶块 100 pt） |
| `client-animated-avatar.patch` | 28 | **部分迁**：64 pt 头栏、药丸、磨砂、`chat-header-layout`、触控修复落在本分支；头像的六态表演（idle/listening/thinking/speaking/done/error）、`avatar-pose`/`avatar-face-*`、CallCard 跟麦克风电平、旧 `thread-edge-fade` 改造**未迁**，本轮头栏用上游自己的 `BotAvatar`（自带 idle/working/眨眼/打字点）。 |

`client.patch` 里 `apps/mobile` 侧的定制，按下一步的顺序还缺：字体全局注入（`lib/app-font.ts` +
`_layout` 挂载）、提示音（`assets/sounds/grok/*`）、文档扫描与 PDF/Office 预览、实时通话音频模块、
手机连接器、照片选择器、预加载/启动预热、i18n 抽取与中文补全。

## 本地验证（本轮实际跑过的）

- 两个补丁在干净 `23e38e36` 树上 `git apply --check --binary` 通过（`work/apply-test`）。
- `vitest`：`apps/mobile/components/thread/header` 7 个文件 45 例全过（含重写的
  `chat-route-header.test.tsx` 4 例），`packages/core/src/threads/chat-header-layout.test.ts` 33 例全过。
- TypeScript：整包 `tsc` 在本沙箱因内存上限跑不完（3 GB / CommitLimit 1.5 GB）；
  改为对改动文件及其依赖子图做 `tsc --noEmit`（7 个头栏文件 + `thread-screen.tsx`），除上游既有的
  `ask-block.tsx` 一处 `autoComplete` 重复属性外无报错。
- **未验证**：真机/模拟器上的实际手感（tap/长按）、iOS 26 磨砂材质、分屏下的侧栏按钮、
  键盘避让；这些要等 CI 的模拟器启动检查与人工装机。

## 下一步（按 build.sh 里补丁顺序往后加）

1. 头像六态表演（`avatar-pose`/`avatar-face-*` + `CallCard`）— 头栏已经留好 `size/state` 接口。
2. 字体注入 + 提示音。
3. `client-ux`（SSE 错误、中文文案）→ `client-smooth`（UI 线程翻页/键盘）。
4. 文档扫描、文件预览、实时音频、连接器、照片选择器、预载/启动预热（各自单独一个补丁 + 门禁）。
5. 每加一片都在 CI 上跑一次；`avatar_e2e=true` 留给头像表演回迁之后。
