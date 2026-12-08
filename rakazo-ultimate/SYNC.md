# 客户端同步官方 main：阶段 9（2026-12-08）

本分支 `feat/stage9-cartoon-avatars` 在阶段 8 的基础上配套服务端 `feat/up25-cartoon-avatars` 与 `feat/up26-avatar-relay-settings`，全面升级客户端视觉、Bot 头像与品牌图标体系：
1. **纯白底 3D 卡通四态角色头像**：所有 Bot 引入纯白圆底 3D 卡通四态头像（`idle` / `happy` / `think` / `work` 戴耳机敲银色笔记本电脑），在列表、头栏与资料页以 Reanimated 平滑淡入淡出、呼吸微动、切换轻跳、干活打字轻点及点按挥手呈现；聊天页用户气泡自动按角色柔和强调色做 Muse 风淡彩着色（纯白底自动回落到柔和天蓝 `#CFE2FF`）；新建 Bot 后立即刷新并轮询等待服务端自动生成专属四态角色；资料页支持点击「换个形象」输入描述重新生成。
2. **全新 Muse 极简风 Bot 品牌图标与浅/深色启动页（方案 D）**：桌面图标（`bot-icon.png`）、浅色启动页（`#FFFFFF` + `splash-icon.png`）、深色启动页（`#0A0C10` + 无白边 `splash-icon-dark.png`）、通知/单色图标、设置页 `app-mark.png`、小组件 `AppMark` 与 `favicon.png` 全套同步更新为纯白底电光蓝飘带 `B` 徽标。
3. **客户端可配置头像生成中转与模型**：在 `设置 -> 模型 -> 头像生成设置`（`avatar-generation.tsx`）新增原生配置页，可直接填写中转 Base URL、API Key（服务端加密存储、留空保留原 Key）、生图模型（如 `muse/flux`）和角色描述文字模型，并支持一键「测试并拉取中转模型列表」点选模型及恢复服务端默认配置。
4. **微信/Muse 风多气泡对话节奏（配套服务端 `up27`）**：新增纯函数 `splitConversationalBubbles`（`apps/mobile/lib/messages/conversational-bubbles.ts`）并接入 `message-bubble.tsx` 的 `MessageTextCard`，将 Bot 已完成的 2–4 段简短口语纯文本自动拆成最多 3 个自然叠放圆角气泡（内角贴合、长按复制与快捷操作保持完整），长文、代码块、表格、标题、列表与流式输出则原样保持单气泡。

`build.sh` 只应用 `client-stage9-20261208.patch` 一个全量补丁（阶段 8 补丁随之移除，内容已并入）。

## 阶段 9 交付（本提交）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage9-20261208.patch`（684 个文件，含二进制资源） |
| 基准 | 官方 `elie222/rakazo` @ `23e38e36`（与阶段 2–8 同一个基准） |
| 配套服务端 | `feat/up27-pickle-soul-and-proactivity`（`6433176cb`，包含 `up25`/`up26` 全部改动） |
| 代码风格 | `Biome check` 检查全部 14 个阶段 9 新增/改动核心文件 0 报错 |
| 类型检查 | `apps/mobile` 全部阶段 9 改动文件 `tsc --noEmit` 0 报错（仅 2 个阶段 7 遗留单测 `bot-profile.test.tsx`、`thread-feedback.test.tsx` 存在既有报错） |
| 测试 | 8 个文件 185 例全过：`conversational-bubbles` 4、`avatar-config` 2、`avatar-packs` 4、`character-avatar` 2、`chat-header-hero` 2、`inbox-render` 34、`thread-composer` 93、`i18n` 44（另验证 `message-presentation` 26） |
| 离线核对 | 补丁在干净 `23e38e36` 树上 `git apply --check --binary` 与实际应用通过；打完补丁的树通过 `build.sh` 阶段 1–9 全部静态门禁 |

## 阶段 8（2026-12-08，已并入本补丁）

本分支 `feat/stage8-realtime-voice-ux` 在阶段 7 的基础上继续对齐服务端 `feat/up19-realtime-voice-ux`，重点补齐实时语音通话与文字聊天之间的体验落差：`PCM16` 真实音量包络驱动头像与声波动画、`CallCard` 随自绘头栏高度动态停靠并移除 76px 裁切、固定 2 行实时字幕与后台工具状态提示、可展开滚动的通话记录抽屉、输入栏空草稿时的拇指区静音/挂断控制、通话中纯文字消息直接注入实时会话，以及保持通话中设备日历上下文不断开。`build.sh` 只应用 `client-stage8-20261208.patch` 一个全量补丁（阶段 7 补丁随之移除，内容已并入）。

### 阶段 8 交付记录

| 项 | 值 |
|---|---|
| 补丁 | `client-stage8-20261208.patch`（672 个文件，含二进制资源） |
| 基准 | 官方 `elie222/rakazo` @ `23e38e36`（与阶段 2–7 同一个基准） |
| 配套服务端 | `feat/up19-realtime-voice-ux`（`5140cf5f7`） |
| 代码风格 | `Biome check` 检查全部 13 个阶段 8 新增/改动文件 0 报错 |
| 类型检查 | `packages/contracts`、`packages/core` `tsrs --noEmit` 全 0；`apps/mobile` 全部阶段 8 改动文件 0 报错（仅 2 个阶段 7 遗留单测 `bot-profile.test.tsx`、`thread-feedback.test.tsx` 存在既有报错，详见下文说明） |
| 测试 | 6 个文件 128 例全过：`realtime-pcm-level` 2、`realtime-protocol` 4、`realtime-call` 14、`thread-send` 8、`call-card-keep-awake` 7、`thread-composer` 93 |
| 离线核对 | 补丁在干净 `23e38e36` 树上 `git apply --check --binary` 与实际应用通过；打完补丁的树通过 `build.sh` 阶段 1–8 全部静态门禁 |

> 注：`apps/mobile` 全量类型检查中，2 个与实时语音无关的既有阶段 7 单测文件（`lib/bots/bot-profile.test.tsx(432,11)`、`lib/thread/send/thread-feedback.test.tsx(110-136)`）仍有旧类型错误，阶段 8 所有改动文件均为 0 错误。

## 阶段 7（2026-12-07 凌晨，已并入本补丁）

本分支 `feat/sync-upstream-20261205` 把 iOS 客户端从「官方 2026-11-14 + 本地全量补丁」改为
「官方 main + 分批迁回的补丁」。阶段 2 把全部定制迁完；阶段 3 是服务端三期 `local-20261205up4`
上线后对客户端的 7 项修复；阶段 4 是他装上阶段 3 后逐屏反馈的 6 处打磨；阶段 5 是头栏磨砂与
小笔电；阶段 6 是 `up12` 服务端要手机配合的 6 件事；阶段 7 修复了他装上阶段 6 后仍坏的
5 处：发出去还挂着「正在发送…」、长模型名盖住输入框提示、OpenAI 兼容默认值还停在旧模型、
点进 Bot 没有静默预热、大文件仍受 300 MiB 硬顶。

### 阶段 7 交付记录

| 项 | 值 |
|---|---|
| 补丁 | `client-stage7-20261206.patch`（669 个文件，含二进制资源） |
| 基准 | 官方 `elie222/rakazo` @ `23e38e36`（与阶段 2–6 同一个基准） |
| 对照服务端 | `up13` 分支 `port-20261206up13`（`/root/rzbuild/v3/wt-custom`，`2adfaa978`）只读核对契约 |
| 类型检查 | `packages/contracts`、`packages/core` 各自 `tsc --noEmit -p` 全 0；`apps/mobile` 改动文件及其依赖子图全 0（沙箱里仓库自带的 tsgo 受线程上限跑不动，用 TypeScript 5.9 同配置跑） |
| 测试 | 8 个文件 112 例全过：`thread-accepted` 4、`thread-warmup` 6、`outbox-disk` 36、`artifact-stream` 9、`pick-attachments` 8、契约附件 18、模型默认值 3、模型设置表单 28 |
| 离线核对 | 补丁在干净 `23e38e36` 树上 `git apply --check --binary` 通过；打完补丁的树跑 `build.sh` 全部门禁（含阶段 7 新增）全过，反向门禁已验证会拦 |

五处改动（`build.sh` 里每条都有门禁）：

1. **「正在发送…」不再挂着**：根因是服务端 91 ms 就回了 200，可客户端把「已被接收」仍记作
   `pending`——气泡只有等回显 seq 出现在当前transcript 里才会消失；回显一旦没落地（刷新失败、
   消息在窗口外、seq 对不上），就永远停在「正在发送…」。现在 `threads/send` 一返回就把发送标成
   **`accepted`**：气泡立刻按「已发送」的样子画（不带进度条、不带 Sending…、不透明度 1），只在
   等 transcript 把它显示回来；transcript 一旦越过它的 seq（`confirmAcceptedThrough`，按屏幕上
   最高 seq 判断，即使消息在分页窗口外）或回显出现，气泡就撤掉。另外：`threads/send` 加了
   60 s 自己的超时（以前一个卡死的请求会把整个发送队列堵住，后面的消息全排队）；重连分支加了
   退避等待（以前网络路径一变就无间隔地重订阅+刷新，表现为「发卡」）。
2. **长模型名不再盖住提示**：`ModelChip` 有 196 pt 上限（`MODEL_CHIP_MAX_WIDTH`），名字和思考档
   位同处一个可收缩的盒子，各自 `numberOfLines={1}` + 尾部省略；输入框里的「给 … 发消息」占位符
   改为包在一层 `overflow: "hidden"` 的绝对定位盒子里——以前输入框被挤窄后，绝对定位的占位文字
   会画到框外、跑到胶囊底下。
3. **OpenAI 兼容默认值拉满**：`packages/contracts` 的 `DEFAULT_MODEL_CONTEXT_WINDOW` 从
   `131_072` 改为 `1_048_576`，`DEFAULT_MODEL_MAX_TOKENS` 从 `16_384` 改为 `393_216`；一个什么都不
   上报的连接（Ollama、LM Studio、vLLM）不再被按旧模型的窗口截断，对应测试同步改。
4. **点进 Bot 静默预热**：新增 `lib/thread/thread-warmup.ts`，聊天页一出现就对**这一个** Bot 发一次
   `threads/warmup { botId }`（`packages/contracts` 按 up13 补齐了 `warmup` 的入参/出参：`botId`、
   可选 `threadId`/`familyId` → `{ warmed, reason? }`），按「服务器 + botId」记 4 分钟冷却去重；
   群聊、只读、后台、非焦点都不发；up13 之前的服务端没有这个 procedure，404 被静默吞掉。
5. **大文件真的没有总量上限了**：up13 把 300 MiB 总上限拆掉、改成有界分块流式（`ATTACHMENT_NO_LIMIT`
   = `MAX_SAFE_INTEGER`，上传按块读、边收边写）。客户端随之：契约与选择器的上限改成「没有上限，
   除非服务端自己配了」；≥32 MiB 的文件走 `uploadArtifactChunked`——用 `expo-file-system` 的
   `FileHandle.readBytes` 按 8 MiB 切片、`expo/fetch` 以 `duplex: "half"` 的 `ReadableStream` 直接
   流式发出（不声明 Content-Length，服务端按 chunked 收）；这个构建没有流式 fetch 时回落到原来的
   整文件原生二进制上传，再回落到 12 MiB 以内的小文件 Base64（`expo/fetch` 根本不支持流式请求体时也走整文件上传；
服务端自己回了 413/404 则照原样报错，不换一种方式重传同一份文件）。发送队列不再把大文件复制进 outbox
   （>16 MiB 只记 `sourceUri` 引用，原文件没了就报 `ATTACHMENT_UNAVAILABLE`），所以 300 MiB 的
   本地预算不会再拦住一个 2 GB 的文件。

## 阶段 6（上一提交，保留供对照）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage6-20261206.patch`（664 个文件，已并入 `client-stage7-20261206.patch`） |
| 基准 | 官方 `elie222/rakazo` @ `23e38e36` |
| 提交 | `b54786d`（六项）+ `3033eb7`（未读只留头像红点） |

`up12` 服务端要手机配合的六件事（`build.sh` 里每条都有门禁）：听写时保留录音、屏幕不熄；网络
切换后历史自动续上（不再停在重连）；未读只留头像上的一个红点（置顶磁贴不再多一个胶囊/字面
「, unread」）；头栏用真的模糊；工作行的状态取自服务端 snapshot 的 `tasks`；300 MiB 以内的文件
双向走二进制流而不是 Base64。

## 阶段 5（上一提交，保留供对照）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage5-20261205.patch`（575 个文件，含二进制资源） |
| 基准 | 官方 `elie222/rakazo` @ `23e38e36`（与阶段 2、3、4 同一个基准） |
| 工作树 | `work/custom-tree` 提交 `285e4de7`（阶段 4 的 `3e110566` + 本次两处） |
| 类型检查 | `packages/core` 全 0；`apps/mobile` 改动文件及其依赖子图 `tsc --noEmit` 全 0 |
| 测试 | 头栏布局 51（原 33 + 新增 18）、头栏磨砂 3、头栏状态行 2、头像徽章 4、收件箱与头像状态 65 等全过 |

三处改动（`build.sh` 里每条都有门禁）：

1. **头栏真的透字了**：原来 iOS 15+ 用 SwiftUI `ultraThin` 材质铺在 10% 页面色下面，可在深色
   页面上这层材质落地就是一条均匀的灰带——后面的消息一点看不见，底边还是硬切。现在磨砂改成
   **页面色本身的竖向渐变**（0.86 → 0.7 → 0.44 → 0.18 → 0，用 `react-native-svg` 画），消息
   从下面滚上来时逐段透出来，到顶部化进页面色里；静止时后面本来就没东西，所以一条带子都看不到。
   iOS 平台变体（连同材质）已删除，两端画同一份。
2. **小笔电重画成 MacBook**：原来是深色屏幕 + 厚白边的方块，读起来像一台小电视。现在是参照
   Pickle 的**背面视角**：银色上盖（顶端倒角反光、底边压暗、盖背一个小标），下面一条薄银色底
   座、右角探出盖沿，盖与键盘之间一线屏幕漏光，桌子上一圈淡影（浅色模式更淡）。倾斜 7°，
   干活时按打字节拍轻点并微微前倾；机器人低头看键盘。
3. **干活时名字下面一行状态**：`thinking` 时在名字药丸下画一颗细胶囊（琥珀点 + 与聊天页脚同
   一句「处理中…」或当前步骤），`chatHeaderLayout` 只在它出现时才为它留高度（磨砂底边与首条
   消息留白同步加高一行）；静止时这一行不存在，头栏与原来一样高。

## 阶段 4（上一提交，保留供对照）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage4-20261205.patch`（575 个文件，已并入 `client-stage5-20261205.patch`） |
| 基准 | 官方 `elie222/rakazo` @ `23e38e36` |
| 工作树 | `work/custom-tree` 提交 `3e110566`（阶段 3 的 `242d81cf` + 6 项打磨） |

阶段 4 的 6 项打磨（`build.sh` 里每条都有门禁）：

1. **Providers 列表显示真实模型数**：`packages/core` 导出 `servedModels()`，`model-providers.tsx`
   改用它计数——此前用 `connectionModels()`（只算「有可编辑设置」的模型），Anthropic 与
   OpenAI Codex 因此显示「0 个模型」。设置页仍用 `connectionModels()`。
2. **长列表不再挤在一起**：`native-markdown.tsx` 的 `list` 用正文行高（17/24）并加 `itemSpacing: 4`，
   段落行高同步调到 24，接近旧 `react-native-markdown-display` 客户端的疏朗感；底层支持
   `lineHeight` / `itemSpacing` / `gapWidth`，已核对 1.2.0 的 TypeScript 类型。
3. **输入框模型胶囊默认开**：`composerModelPicker` 未设置时的默认值改为 `true`，
   「设置 → 通用 → Model picker in chat」仍可关。
4. **聊天头栏的磨砂不再挡死消息**：iOS 15+ 改用 SwiftUI `ultraThin` 材质（原先只在 iOS 26
   用 `bar`，而 `bar` 接近不透明），上面只铺 10% 的页面色；Android/无材质时 0.72 淡纸面。
   门禁禁止 `material: "bar"` 回来。
5. **头像加圆圈，干活时敲小电脑**：`BotAvatar`（首页主 Bot、收件箱行、置顶磁贴）与
   `AnimatedBotAvatar`（聊天头栏）都套上圆形底座（角色占 80%，细边），
   `state === "thinking"`（或 bot 正在跑）时在角色身前画一台银色小笔电，屏幕发光，按思考节拍轻点；
   空闲/听/说/完成/错误时收起，Reduce Motion 下静止。
6. **未读一眼可见**：收件箱行与置顶磁贴的头像右上角加亮红圆点（`UNREAD_RED`，带页面色描边），
   首页主 Bot 头像加同款圆点并在名字旁加「有新消息」红胶囊，活动列表的「Unread」分组默认展开。

另：删掉 `packages/chat-ui/src/native/render-rules.tsx`（旧 markdown 引擎的渲染规则，引用早已
不存在的 `./ast`、`./lists`、`./table`，没有任何引用），`packages/chat-ui` 才能整体 `tsc` 通过。

## 阶段 3（上一提交，保留供对照）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage3-20261205.patch`（567 个文件，53.0k 行新增 / 11.6k 删除，含二进制资源；阶段 4、5 已并入 `client-stage5-20261205.patch`） |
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

## 早期补丁（阶段 1、2，历史）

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
