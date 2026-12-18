# 客户端同步记录 · 阶段 63（Build 52，2026-12-17）

在 `client-stage62.patch` 后应用 `client-stage63.patch`，版本为 1.0.24，iOS 构建号为 52。

- 新增本地 Expo 模块 [rakazo-native-transcript](apps/mobile/modules/rakazo-native-transcript)：9 个 Swift 文件加 `RakazoNativeTranscript.podspec`、`expo-module.config.json`、`package.json`，导出模块 `RakazoNativeTranscript`、主视图 `RakazoNativeTranscriptView` 与四个子视图，iOS 16.4 起、静态框架，由 `apps/mobile/modules` 自动发现。
- 「外观 → 实验」新增「原生聊天渲染」开关，默认关闭，写在 SecureStore（`rakazo.native-transcript`），中英简繁三份词条；非 iOS、原生模块缺失或子视图注册不全时一律退回原 RN 列表，已保存开启也不会把旧包卡住。
- 开关打开后，实时会话的滚动容器换成 UIKit 倒置容器：按稳定键承载原有 RN 行，列表两端分别保留待发消息与工作状态、历史加载控件；搜索跳转打开的固定分页仍由原有 ScrollView 显示，群聊与只读视图不变。
- 列表以下四层移到原生侧实现：发送飞入（首帧即有本人气泡墨色，`SEND_FLIGHT_MS` 内结束、落地无二次推挤）、右滑引用（横移超过 12 pt 且超过纵移两倍才接管，到 56 pt 一次选择反馈）与长按菜单（0.35 秒、允许移动 10 pt、回传窗口坐标）、流式段落只渐亮新增文字、工作胶囊 14 态矢量字形加打字点与连接弧线，明暗两套调色板按当前 trait 解析 RN 令牌。
- 新增三份离线测试覆盖开关快速切换与重启恢复、能力检测降级、可见窗口与槽位换算、发送时间窗与乱序确认、长按与右滑路由；另附真机功能对照清单、性能预算与 Swift 静态自查，逐项标注待 Mac runner 验证。
- 上游 `98484648` 按 `build.sh` 顺序重放阶段 53–63 补丁 0 冲突 0 fuzz，`git write-tree` 与源码 `bf47571` 加 `buildNumber 52` 整树一致。补丁只含 `apps/mobile`、`packages/i18n` 与 `app.json`，施工文档（`BRIEF_NATIVE_UIKIT_CHAT.md`、`NATIVE_TRANSCRIPT_*.md`、`SWIFT_SELF_CHECK.md`）不入包。Swift 编译、Fabric 挂载、触摸命中、帧率与真机观感仍需在 Mac runner 与设备上验证。

# 客户端同步记录 · 阶段 62（Build 51，2026-12-17）

在 `client-stage61.patch` 后应用 `client-stage62.patch`，版本为 1.0.24，iOS 构建号为 51。

- 单聊在本轮回复结束、且没有新的前台工作时，回复位置改由本会话最新一条公开助手任务占住，显示它当前步骤（搜索、读文件、读网页、写文件、改文件、起草邮件、执行命令、接入应用、操作电脑、建任务等）的本地化文案，绝不显示任务标题或步骤里的目标内容。群聊、只读视图、翻看历史、正在写回复、前台在跑、等待你回答，以及后台私有运行，都不会占用这个位置。
- 工具名与服务器对齐：新增 `search_web_searxng`（搜索）与 `apply_patch`（改文件）两个操作名。填密码、审批、付款、密钥一类步骤统一显示中性标记「后台助手协作中」，不暴露具体动作；任务排队中显示「任务启动中」。
- 点按该位置直接打开这条任务的进度详情，不再弹出「工作详情」浮层。
- 发送手感：去掉回复开始时的触感轻震——服务端慢过 1.8 秒时它会在发完消息后突然震手。其他按钮的触感、回复完成时的提示音与触感都不变；已核对输入框发送路径 `sendOrFinish` 只播发送音效，不额外调用触感。
- 发送后不再二次推挤：全列表位移只在发送飞行本身（450 毫秒）内、且位移达到 24 点（半行文字）以上时才做 120–450 毫秒动画。`•••` 胶囊挂载、上一条「· 已读」卸载这类几点的变化保持瞬时。
- 发送气泡首帧不再用 `opacity: 0` 隐藏一帧：墨色底从整栏宽度起算，正文只随竖向飞行下移，测到宽度后无缝接上，不再闪一下。
- 模拟器评审包新增只读入口：`sim-screens.sh` 只在临时副本里用 `e2e-harness/helper-progress-review.tsx` 替换头像画廊入口，按 `-RakazoHelperReview enabled` 启动后截下五种助手步骤的浅色与暗黑图，跑完自动删掉两个临时模块。

上游 `98484648` 重放阶段 53–62 补丁后与源码 `626822d` 加本阶段 9 个文件改动整树一致。`packages/ui-tokens` 及其 `scripts` 配置、`apps/mobile` 共三份 TypeScript 配置 0 错，`lingui compile --strict --typescript` 的 21 个语言目录 0 错，9 个改动文件的 Biome 0 error。`apps/mobile` 回归 518 个文件、5,934 项用例全部通过，`packages/ui-tokens` 2 个文件、115 项通过；本次改动的 `own-send-motion`、`thread-list-controls`、`work-mark-motion` 三份测试共 20 项已先单独跑绿。真机触感、发送动效与真实服务端的公开步骤文案仍需设备验证。

# 客户端同步记录 · 阶段 61（Build 50，2026-12-17）

在 `client-stage60.patch` 后应用 `client-stage61.patch`，版本为 1.0.24，iOS 构建号为 50。

- 单聊左下角直接订阅当前会话与本轮的公开思考、工具开始和结束事件。没有旁白、网页预览出现或两次事件落在同一帧时也可显示。短操作从开始计时最多补足 650 毫秒，回复正文、新操作或本轮结束立即接管。群聊和后台任务沿用原有隔离。
- 对照服务器 `edef85fa3` 的工具文案表，覆盖 172 个操作名。对凭据等操作用中性提示，MCP 仅按操作名分类。只在公开信号到来时展示对应状态。单点滑入后展开为双点，转回等待时三点展开，开启减弱动态效果时保持静止。
- 点开进度，按执行编号匹配当前轮最近 12 条工具结果。分别显示成功、失败、暂停、部分完成和结果未知。换文案不再自动打勾，不记录参数和错误正文。
- 账户页仅在站点启用计费时请求订阅状态，免去自托管环境的多余 404。

上游 `98484648` 重放补丁后与源码 `626822d` 整树一致。8 份 TypeScript 配置、15 个文件的 Biome、简繁中文目录、135 个界面选择条件和 iOS Hermes 生产导出通过。客户端回归共 837 个文件，12,318 项用例全部通过。

# 客户端同步记录 · 阶段 60（Build 49，2026-12-17）

在 `client-stage59.patch` 后应用 `client-stage60.patch`，版本为 1.0.24，iOS 构建号为 49。

- 单聊发送时，普通短文本气泡从输入区宽度向右收拢，历史消息按实际位移同步让位。发送确认沿用原来的起始时间，列表已到底时跳过重复滚动。翻历史、恢复旧消息、重试和开启“减弱动态效果”时跳过发送动画。
- 思考、搜索、阅读和撰写等状态共用固定高度的胶囊。图案根据状态变化，双点分合，三点依次起落。单聊的实时摘要放进“工作详情”，工具与输入状态按当前回合更新。
- 流式普通文字短暂合并首批内容，iOS 只渐显新增文字，按行和组合字符分组。保留代码块与表格保护。常规会话顶栏渐变在头像中线结束，保留按钮触控和状态栏对比度。
- 打包时保留 Xcode 编译的图标目录，给主图标和 10 个备用图标补齐标准 PNG 及声明。打包脚本检查实际输出的格式、尺寸和颜色，签名后桌面显示仍需真机验证。

从上游 `98484648` 重放补丁，与源码 `88a0acc` 的整树一致。8 份 TypeScript 配置、30 个文件的 Biome、简繁中文目录和 135 个界面选择条件通过。837 个测试文件共 12,307 项通过，无跳过。动效参数根据录屏估算，真机帧率与观感仍需验证。

# 客户端同步记录 · 阶段 59（Build 48，2026-12-17）

在 Build 47 的 `client-stage58.patch` 后应用 `client-stage59.patch`，保留版本 1.0.24，iOS 构建号升至 48。

- 六类连接器共用资料页的账号和授权数据。服务开关用 `provider:<slug>` 表示全部账号，兼容按账号保存的旧开关。某个账号停用后，如果还有可用账号，资料页会如实显示。
- 只读成员可以查看权限。读取失败时可重试，未拿到权限前不显示可用。目录缺项时可继续管理已连接服务。离开页面后取消未完成的授权等待。
- 新增多账号、只读成员、目录缺项、权限重试和离开页面后收到授权链接的回归测试。服务端同时支持保存前校验、恢复旧账号设置、执行中和定时任务重新核对 Bot 的开关。
- 修复模拟器检查仍寻找旧版「高级」入口的问题。现在打开「权限」，从资料页依次打开和关闭六类连接器，再经编辑页检查清空会话入口和删除警告并取消。

从上游 `98484648` 到阶段 59 的源码与测试树一致。静态构建检查、简繁中文、8 个 TypeScript 配置和 10 个文件的 Biome 检查通过。Vitest 通过 836 个文件、12,298 项测试，无跳过。模拟器脚本在隔离副本重放成功，135 个定位条件的严格静态检查通过。真机与真实第三方授权仍需设备验证。

# 客户端同步记录 · 阶段 58（Build 47，2026-12-17）

在 Build 46 的 `client-stage57.patch` 后应用 `client-stage58.patch`，保留版本 1.0.24，iOS 构建号升至 47。

- 会话缩小到浮窗后，指定停留在收件箱的首页直接显示会话列表。普通启动仍可自动进入主会话。
- 单聊中，只给最新发出的消息保留一行回执。发送中、等待回显、送达和已读共用 17pt，链接预览下方也提前留位。历史消息不留空行，失败和离线提示保留。
- Bot 资料的文件和文档、邮件、日历、团队对话、支付和凭据共用在根导航中预先注册的连接器弹窗，避免打开后更换页面父组件。统一服务标识匹配，修正部分已连接或已停用服务的显示。跳转自定义连接器时只替换当前弹窗。
- 补充六类入口、筛选、单个 Bot 授权开关、模拟连接、关闭和消息回执交接的回归测试。渲染异常页会显示出错组件，方便定位真机故障。

本地重放上游 `98484648` 至阶段 58 的全部补丁，源码与测试版本一致。构建脚本静态断言、简繁中文、8 个 TypeScript 配置和 21 个文件的 Biome 检查通过。Vitest 通过 836 个文件、12,293 项测试，无跳过。真机显示与第三方实际授权仍需设备验证。

# 客户端同步记录 · 阶段 57（Build 46，2026-12-17）

在 Build 45 之上应用 `client-stage57.patch`，构建号升到 46。

- 八个语义事件各有一个声音与一档触感：进入会话、离开、开始处理、回复就绪、重连中、重连成功、断连、需要审批。全部复用现有 27 个音频资源，没有新增音频文件；受「声音反馈」「触感反馈」两个设置开关与 App 是否在前台约束，并按表面分档（会话发送/到达、任务卡滑动、故事行、确认选择）。
- 最慢的一次冷启动多了等待室：先摆出正在到来的对话形状（两条气泡与输入框），等到 1.6 秒才解释自己在做什么，第一行真实内容落在占位处、不再跳屏；流式回复追平或截断时给出明确状态。
- 修复「创建」Tab 宫格塌成四分之一宽，以及发送飞行动画连播两次。
- 八档「页面背景」：暖米白、纯净白、清爽冷灰、淡青岩、海盐晴蓝、浅雾紫、樱花浅粉、苹果中性灰；每档浅色与暗黑各一套完整语义 Token（页面、卡片、描边、弹窗、磨砂、输入框、文字墨色）。聊天画布、顶部磨砂、底部输入框渐隐、设置页单元格同步跟随；消息行不再靠 `tokens.background` 猜亮暗。
- 锁屏与灵动岛直接答题/审批：等待中的运行把自己的问题与最多 3 个选项带进 Live Activity（审批只给允许/拒绝），按钮 1.2 秒后武装、批准需解锁生效；受保护输入只报「需要输入」，不泄露内容。
- Home Screen 分页任务卡：需要你处理 / 待查看 / 今天 / 进行中四组，页头显示「第 x 页，共 y 页」，可就地「暂不」（本地搁置 30 分钟，不作答、不作废）。
- 三条 Siri 短语：在 App 中听写、开始语音对话、打开任务卡（`rakazobot://board`）。
- 同步 21 种语言目录的新词条（zh-CN / zh-TW 已填全）。
- `ios.buildNumber` 升至 46。

# 客户端同步记录 · 阶段 56（Build 45，2026-12-17）

在 Build 44 之上应用 `client-stage56.patch`，构建号升到 45。

- 修复 Bot 详情页「可以访问的内容」卡片：6 个分类标题与 6 条未连接默认文案改为在 `BotAccessCard` 内直接用 Lingui `t` 宏写出；Build 44 把 `t` 当回调传给 `botAccessCopy`，编译期宏失效，真机上这些文字全部为空串。
- 同步 12 条新词条到 21 种语言目录（zh-CN / zh-TW 已填全）。
- `ios.buildNumber` 升至 45。

# 客户端同步记录 · 阶段 55（Build 44，2026-12-17）

构建从上游 `98484648` 开始，先应用 Build 43 的 `client-stage53-20261216.patch` 与 `client-stage54.patch`，再应用 `client-stage55.patch`。

- 合入 Duet Bot 详情页、连接器抽屉、创建 Tab 与设置三区改版，以及 12 项发送飞行、变形胶囊、正文渐亮与连接弧线色板打磨。
- 合入三家 CLI（Codex / Claude Code / Antigravity）编程会话界面、会话浮窗与隐私批准卡片；聊天顶栏菜单新增「编程会话」入口（服务端开启 coding 时可见）。
- 合入上游低冲突修复：移动端听写发送不中断进行中的转写（#8616）与停止时移除中止监听（#8763）。
- 修正两处旧测试：全宽 Ask 卡片宽度断言，以及移除已迁出 Bot 设置页的模型行旧测试。
- 同步 zh-CN / zh-TW 全量词条（新增编程会话与 Bot 详情文案）。

# 客户端同步记录 · 阶段 54（Build 43，2026-12-16）

构建从上游 `98484648` 开始，先应用 Build 42 的 `client-stage53-20261216.patch`，再应用 `client-stage54.patch`。保留设备包先上传、模拟器随后检查的流程。

- 同一登录会话、服务端、空间、目标和数据用途下，已通过的发送授权在内存保留 10 分钟。再次发送时在后台复核。撤销授权、切换接收方或检查出错后，下次重新检查。服务端仍会校验权限。
- 单聊文字从按下发送开始就预留回复和回执的空间。发送中、已送达各延迟 0.5 秒淡入，收到对应运行的读取信号便直接显示已读。打字点和工作状态共用一行，提示与头像稍后出现。发送键原位切换为停止键，提前点停止只作用于该次发送启动的运行。
- 同一 Bot 的共享和私聊会话分别核对消息序号。切换会话时，原会话的待发消息、回执和提前按下的停止操作不会转给新会话。
- 正常回显只合并对应消息。没有可匹配序号、缺少会话快照，或已确认发送两秒后仍未收到回显时才补读。
- 聊天和任务详情顶栏直接显示缩小按钮。竖向小窗默认位于右上方，宽约屏幕的三分之一。消息、工具步骤和回复通过实时事件更新，底栏显示标题和最新状态。点击回到原页，左上角关闭，拖动后吸附四角并避开键盘。切换空间或登录会话时关闭。
- 服务器返回文件夹负责人字段时才展示相应编辑入口，避免旧版接口忽略写入。清空角色设定照旧使用空字符串。
- Bot 记忆按服务端默认 24 KB 计量，共享记忆仍为 14 KB。导入前显示的用量包含日期标题和换行。遇到并发编辑时按最新内容重新计算。
- 原生验收时，在浅色和深色下各发送短句和多行文字，检查回执切换、停止按钮、回复首尾和键盘开合。分别缩小聊天和运行中的任务，确认新增内容会滚入，恢复后仍在原会话或任务。

# 客户端同步记录 · 阶段 53 补充（up88 服务端配套，Build 42，2026-12-16）

仍为 `client-stage53-20261216.patch`，应用到上游 `98484648`。需要服务端 up88 的 `threads.taskSteps` 新字段，旧服务端下不显示，行为不变。

- 任务详情页运行中时，如果你中途发的补充还没被任务收到，状态行下方显示「你的补充会在它下一步时送达」。
- 任务超过 2 分钟没有新步骤时显示「已有 N 分钟没有新动作」，随运行中的轮询刷新。
- 聊天页右滑拉出侧栏：拖动时每帧只改位移和透明度。之前每帧改整页的阴影浓度和圆角，每帧都要重新提交视图树，还要按整页内容重新算阴影，这是拖动卡顿的来源。现在阴影由一块不透明底板投下，只对底板做透明度动画；圆角在开始拖动时一次到位。
- 侧栏列表滚动时，可见范围按 60 点取整，不再每个滚动事件都重新渲染整个侧栏；头像动画仍有 120 点预留范围，判断不受影响。
- 浮动小窗：聊天页右上角菜单里的「缩小到小窗」，以及任务详情页顶栏新增的小窗按钮，会把当前对话或任务缩成右上角的小窗，然后回到上一页。小窗盖在所有页面上面：
  - 可以拖到四个角，松手时按手指的方向吸附；
  - 「–」收起成胶囊，点胶囊展开，「×」关闭；
  - 点内容区打开完整界面，同时关掉小窗。
  - 任务小窗显示当前步骤、状态和用时，只在任务进行中、App 在前台时每 2 秒刷新一次；对话小窗只显示标题。
  - 拖动和吸附全部跑在 UI 线程，只改位移，阴影由不透明底面投下。`check-worklet-calls.py` 检查通过。
- 深色模式下 Bot 正文发灰看不清：外观设置里选的文字颜色（比如 graphite `#4A4744`）以前在浅色和深色模式下都照用，深色卡片上对比度只有约 1.6:1。现在自选文字颜色只在与当前模式的气泡和卡片底色对比度都达到 4.5:1 时才用，否则用主题正文色；浅色模式下的效果不变。浅色字放到浅色模式下也按同样规则处理。外观设置页的预览也一样。
- 按段出：回复流式输出时只显示已写完的段落，排版和最终消息一致；正在写的那段显示为打字点。一段超过 280 字或停留 4 秒仍未写完时，先放出到最后一个完整句子；代码块和表格写完整再显示。新出现的气泡淡入。
- 未验证：没有客户端依赖，本机跑不了 tsc 和单测，要等 CI 构建和真机上手。补丁已在干净的 `98484648` 上 `git apply --check --binary` 通过。

# 客户端同步记录 · 阶段 53（Build 40，2026-12-16）

以阶段 52 的 `43f5919` 为基线，完整补丁 `client-stage53-20261216.patch` 应用到上游 `98484648`。

- 聊天中无封面的普通网址只保留可点击的原文。去掉额外的灰色域名条，保留有封面的卡片、表单、Bot 分享和实时浏览器。
- 清掉已停用的几何头像计算、旧渲染组件和关联测试。聊天和通话仍共用头像状态判断，保留推送头像、旧形状标识、评审入口及所有移动端资源。
- 删除已核对无引用的移动端组件，同一按钮的 iOS 和通用实现一起移除。保留主题兼容导出、产品卡、反馈卡、收件箱底栏、通话和模型断开处理。
- 打包检查覆盖正在使用的头像与推送链路，禁止旧头像求解器重新进入客户端。沿用原有测试数量下限。

# 客户端同步记录 · 阶段 52（Build 39，2026-12-16）

以阶段 51 的 `8d26d30` 为基线，完整补丁 `client-stage52-20261216.patch` 仍应用到上游 `98484648`。

- 单聊等待态显示三点小气泡，背景按最终宽高展开。iOS 按真实换行逐行淡入新内容，行间错开 30 毫秒，最多错开 150 毫秒。流式更新保留已出现的文字，开启系统减弱动态效果时直接显示。
- 当前用户的单聊任务操作浏览器或 Bot 电脑时，在聊天正文显示操作、只读画面和大屏入口。仅在可见时请求只读预览，接到画面连接确认才显示「实时」。只显示导航事件中能核实的域名，不保存浏览器地址或画面。
- 识别 Bot 自己持有的执行状态，重新进入运行中的对话仍可观看。点击「打开浏览器」直接看大屏，关闭后回到聊天。已停止的电脑不会被这个入口唤醒。
- 退到后台、切换聊天、离开可视区、进入大屏或结束任务会释放预览。普通搜索、个人电脑、群聊、历史记录和后台任务不触发预览。接入失败可重试，不主动唤醒、接管或续期。
- 保留名字牌、语音按钮和「＋」菜单中的模型及思考档入口，沿用同一阅读栏宽度和启动采样。

# 客户端同步记录 · 阶段 51（Build 38，2026-12-16）

基于阶段 50 的 8730606 和上游 98484648。完整补丁为 client-stage51-20261216.patch。

- 移除旧头像的轮廓生成、眼睛拟合和视线搜索，删除离线生成脚本。手机共用入口只读保存的形状编号和当前动画使用的关键帧。
- 网页和 Exact 从独立的 avatar-art 入口读取旧头像，按需生成单个 SVG 路径。测试校验旧数据的哈希、轮廓和眼睛边界。
- 主 Bot 保留原头像和名字，去掉黄色星标。侧栏由聊天整页随手指推开，松手后按速度和位置归位，保留气泡引用和竖向翻页。
- 默认宽档改为占满输入框的阅读栏，两侧各 16 点，保留 87% 和 92% 两个窄档。图片与超长文件混排时锁定卡片可用宽度，标题中间省略，连续文档间距 4 点。
- 增加入口加载检查，保留两次 Hermes 模拟器启动采样和完整客户端测试。

# 客户端同步记录 · 阶段 50（Build 37，2026-12-16）

以阶段 49 的 `55628cb` 为基线，保留上游 `98484648` 与启动采样。完整补丁为 `client-stage50-20261216.patch`。

- 聊天和任务回复中的文档卡只显示图标、标题和类型。点开后读取正文，长按菜单和辅助功能保留。整张卡片根据图标和纸张的颜色计算底色，浅色和深色审阅页加入四种文档样例。
- 聊天正文按原文换行，中英文及数字间不再自动加空格。旧版消息仅在显示时去掉行首的两格全角缩进。标题和连续编号归在同一气泡内，默认字号 16 pt、行高 23 pt、段间距 12 pt。深色聊天页使用近黑底、深灰气泡和暖白文字。
- 顶栏保留 Bot 名字牌和当前账户首字。底栏翻旧消息时收成聊天按钮与输入框，反向滑动或点聊天按钮展开。模型与思考深度、蜂群开关、保持开启、展开编辑器都在「＋」菜单，保留原有语音通话与麦克风按钮。
- 普通聊天在用户翻向旧消息、距顶部约 0.8 屏时请求上一页。每个游标只自动请求一次，可手动重试。滑动时只在未读按钮显隐变化时触发对应更新，输入栏高度变化不会强制打断惯性滚动。
- Build 36 的两次模拟器采样中，头像模块分别占用 12,687 和 13,156 毫秒。将 26 种头像的固定几何数据预先生成，测试逐项核对。修改轮廓算法后运行 `pnpm exec tsx scripts/generate-avatar-bodies.ts` 更新数据。
- 进入会话和点输入框共用 90 秒预热间隔。修正模拟器自动化脚本与当前导入、连接池和设置行结构的适配，保留流程断言。

# 客户端同步记录 · 阶段 46（Build 33，2026-12-15）

从 Stage 45 打包主干 `7c0f394` 和客户端源码 `9a59c584` 继续，沿用固定上游版本。

- 在「聊天模型」或「Bot 设置 → 高级 → 模型」内，个人空间内的 Bot 所有者可先选第三方中转站的模型与连接，再分别从「聊天模式」和「后台模式」开启原生 Codex。选项会提示所选第三方站点将处理会话和工具上下文。
- 支持服务端明确允许的 HTTPS OpenAI 兼容连接，覆盖 Responses 和显式或默认的 Chat Completions。前台、后台各读自己的能力列表。服务端只提供「无」时，仍可用原生模式。中转站菜单不提供快速、Ultra 或 Persistent。
- 快捷菜单、设置和搜索结果按连接 ID 和模型原名保存。同名连接分行，缺失绑定时提示重选。仅有一个连接也要主动选定，不会因空间默认或前台选择而自动开通后台。旧服未下发能力时隐藏入口。
- 切换原生模式保留普通思考深度，切换连接或型号会退出相应的原生模式。不会因升级修改已保存的 Bot、官方 Codex 原生档位和普通模式默认值。

| 项目 | 结果 |
|---|---|
| 客户端源码 | `c6c453a6baa0f4bbc70d4a733110d8b743a078f7` |
| 累计补丁 | `client-stage46-20261215.patch`，在 `23e38e365be76036bca372144c90ac47f0b95f16` 重放得到源码树 `3b41f267e33decfce1449f4fe2805cddffd409cb` |
| 选择与保存 | 6 个测试文件共 169 项通过。另以模拟凭据运行服务端连接列表、客户端选择器与两端契约，验证 16 行同名模型选择及前后台各 54 次更新，无真实中转站请求。 |
| 翻译 | 3 个新增词条覆盖 17 种语言，简繁中文无缺失及占位符不匹配。 |
| Linux 门禁 | `SKIP_NATIVE=1 bash build.sh` 通过类型、翻译和导入检查。798 个文件、2,214 个套件，11,659 项通过、2 项跳过、0 项失败。 |
| iOS JavaScript 包 | 离线 Metro 生产构建通过，4,497 个模块、66 项资源。核对产物中的 51 条新译文全部存在。 在独立副本两次回放界面测试补丁，130 个静态选择器全部匹配。 |
| 附加检查 | 与 Build 32 一致，额外的 `pnpm checks` 通过 222 项、未通过 14 项，全仓 `pnpm lint` 报 161 个错误和 65 个警告。本次修改的 14 个 TypeScript 文件均通过 Biome。扩展翻译测试 89 项通过、2 项未通过，两个波兰语空译文断言均在 Build 32 副本复现。 |
| 原生打包 | 模拟器亮暗主题、iOS 签名和 IPA 由 macOS 工作流验证。 |

---

# 客户端同步记录 · 阶段 45（Build 32，2026-12-15）

沿用 Stage 44 打包主干 `91d4103` 和固定上游版本。先回放 Stage 44 补丁，确认源码树与上一版记录的 `706c9023` 一致，再生成本次累计补丁。

- 「聊天模型 → 后台任务」和「Bot 设置 → 高级 → 模型」共用后台思考菜单。Bot 所有者手选支持的模型和连接后，能在原有档位之外选超高（Ultra）或持久（Persistent）。开启时保留普通档位，选择普通档位即可退出。后台自动分配和原生私聊的执行方式保持原样。
- 前台原生 Codex 和后台原生任务各有独立的「服务档位」。支持的连接与型号可从「标准」切到「快速」，菜单提醒快速档可能消耗更多额度。未配置时沿用标准档。新版客户端在旧版服务端隐藏新选项。
- 只有一个账号时，手选支持新档位的模型会绑定该账号。仍可选择跟随空间默认或后台自动分配。换账号、换型号和退出原生时撤销对应的快速档，后台换绑定同时撤销后台原生档。能力丢失后仍可切回标准和普通档位。保存前比较对应设置的旧值，避免覆盖其他设备上的更新。
- 私聊的实时工作状态显示在回复区底部，可与可折叠的推理摘要同时查看。状态只跟随当前会话和运行，正文开始、暂停或结束即让位。短句不写入对话正文，修复活动文案混入下一段流式文字的问题。新增四条界面文案，覆盖 17 种语言。

| 项目 | 结果 |
|---|---|
| 客户端源码 | `9a59c584811450bcb5be845f89f339ba6c44bd2d` |
| 累积补丁 | `client-stage45-20261215.patch`，在 `23e38e365be76036bca372144c90ac47f0b95f16` 重放得到源码树 `532a5729e4746852c4bbfaa89752967fdc81d1a1` |
| Linux 验证 | `SKIP_NATIVE=1`。类型、翻译和导入检查通过。798 个文件、2,213 个套件，11,641 项通过、2 项跳过、0 项失败。 |
| iOS JavaScript 包 | 离线 Metro 生产构建通过，4,497 个模块、66 项资源。临时副本两次应用端到端测试补丁，130 个静态选择器均匹配。 |
| 上游附加检查 | Build 31 与 Build 32 的 `pnpm checks` 都通过 222 项，剩余同样 14 项未通过。全仓 `pnpm lint` 均报 161 个错误、65 个警告。本次改动的 22 个 TypeScript 文件均通过 Biome。 |
| 原生打包 | `rakazo-ultimate.yml` 在 macOS 上构建并执行 UI 测试。 |

---

# 客户端同步记录 · 阶段 44（Build 31，2026-12-15）

本次从 Stage 43 的打包主干 `e1daf26` 和客户端源码 `6ba38ab0` 继续，配合 up70 的账号能力和公开推理摘要接口。

- 在「聊天模型」和 Bot 设置中，单独为前台聊天选择默认模式或原生 Codex。按当前账号和模型实际支持的档位显示 Ultra、Persistent。切换模式保留普通思考档位与后台配置。
- 原生模式运行中可直接发消息补充或修改要求。编辑草稿时保留停止按钮，停止不会清空草稿。
- 「处理中」显示提供方公开的摘要，支持展开和回看，完成时自动折叠。每次运行最多 1,800 字符，最多保留 12 条。摘要由独立字段传输，按运行标识关联回复，沿用 Duet 亮暗主题。
- 等待回复超过约两秒时显示已等秒数。只有当前会话和运行明确发出思考信号才显示「思考中」。执行步骤或摘要优先，切换会话、运行结束后清除计时。
- 顶部标题使用「聊天模型」。新增 7 条界面文案，覆盖 17 种语言，同步简繁中文词库。

| 项目 | 结果 |
|---|---|
| 客户端源码 | `c0ae1aa4f1a64c4cb35603069a40c9340d742d7f` |
| 累积补丁 | `client-stage44-20261215.patch`，在 `23e38e365be76036bca372144c90ac47f0b95f16` 重放得到源码树 `706c9023a2974961edd447133f05aab8b9bffa2e` |
| Linux 验证 | `SKIP_NATIVE=1`，从本地镜像检出固定上游提交。类型、翻译和导入检查通过。798 个文件、2,210 个套件，11,620 项通过、2 项跳过、0 项失败。 |
| 原生打包 | `rakazo-ultimate.yml` 在 macOS 上构建并执行 UI 测试。 |

---

# 客户端同步记录 · 阶段 43（Build 30，2026-12-15）

本次从 Stage 42 的打包主干 `e142bba` 和客户端源码 `5faeabd7` 继续，配合 up69 服务端修复交叉盲审中的客户端问题。

- 接管横幅、内联卡和打开电脑都校验当前用户持有的接管运行。遇到版本冲突立即重新读取状态。
- 每个助手卡片只呈现一项工作。续做关联当前运行，停止请求携带运行 ID 与版本，过期请求刷新后再操作。
- 任务详情与父会话共用同一个有效审批。取消或超时后不再把失效询问计为待办。忽略密钥询问时省略协议禁止的字段。
- 子线程重连时区分短暂的思考状态和业务变化，合并并发刷新。执行失败、部分完成和结果未知分别显示。

| 项目 | 结果 |
|---|---|
| 客户端源码 | `6ba38ab0bc5b63407ac0f8fb7f7395d16288548f` |
| 累积补丁 | `client-stage43-20261214.patch`，在 `23e38e365be76036bca372144c90ac47f0b95f16` 重放得到源码树 `0a4647b4d45e107aab07b23999345434c014ef1d` |
| Linux 验证 | `SKIP_NATIVE=1`，从本地镜像检出相同的固定上游提交。类型、翻译和导入检查通过。795 个文件、2,205 个套件，11,600 项通过、2 项跳过、0 项失败。 |
| 原生打包 | 由 `rakazo-ultimate.yml` 在 macOS 上构建并执行 UI 测试，仍从上游仓库检出固定提交。 |

---

# 客户端同步官方 main：阶段 42（Build 29，2026-12-14）

**阶段 42（本提交，Build 29）在 Stage 41（Build 28 / `75958d166`）基础上完成全端 20 蜜蜂无死角审计与优化重构，重点打通实机反馈（`IMG_3551` 跨 Bot 等待阻塞与内联任务卡、`IMG_3552` 锁屏 Live Activity「验模员 / 需要你输入」进不去与看不到接管卡），并全面升级网络建连、120Hz 对话流畅度、Markdown/代码高亮、`/task` 子线程与设置/云电脑体验**：

① **通知直达与接管可见性（`IMG_3552` 彻底闭环）**：
- 修复 [notification-open.ts](apps/mobile/lib/notifications/notification-open.ts)、[+native-intent.tsx](apps/mobile/app/+native-intent.tsx) 与 [open-notification.ts](apps/mobile/lib/notifications/open-notification.ts)，让 `notificationOpenTargetFromLink` 同时支持 `rakazobot://`（Live Activity）与 `rakazo://`，补充 `openNotificationLink` 冷/热启动去重跳链并始终保留聊天列表为返回根页；
- 修复 [work-activity.ts](apps/mobile/lib/notifications/work-activity.ts) 新启本地 Live Activity 后补发 `updateWorkActivity(waiting, stage)` 以立即刷新「需要你」角标与阶段文案；
- 在 [thread-screen.tsx](apps/mobile/components/thread/thread-screen.tsx) 底部输入框上方新增接管横幅 `thread-takeover-banner`（`需要你接管屏幕` + `跳过` / `打开电脑`），无论接管卡片是否被后续消息顶出可视区都能一键处理，同步修复 `MobileSnapshot.computer.takeoverRequested` 类型声明；配合服务端 `up68` 对跨 Bot `bot_message` 保留 `computer`/`mcp_approval` 卡片并禁止无人值守/跨 Bot 擅自触发 `request_takeover`。

② **网络、冷启、语音与手机连接器稳定性（Bee C1）**：
- 重构 [api-live.ts](apps/mobile/lib/api/api-live.ts) 消除 SSE 重连 499 抖动、升级首帧同步冷启与推送去重；
- 升级 [phone-connector-socket.ts](apps/mobile/lib/phone-connector-socket.ts) 25s 心跳与 `4002` 断线自愈、FNV-1a 分享防重落盘及 [CallCard.tsx](apps/mobile/components/calls/CallCard.tsx) / [voice-player-bar.tsx](apps/mobile/components/calls/voice-player-bar.tsx) / 原生 Swift 模块稳定性。

③ **120Hz 对话体验、发件箱与审批流（Bee C2）**：
- 补齐 `threads/stop` 1:1 乐观停止（<16ms 响应）、引用跳转 `y=0` 修复与 0ms `scrollToIndex`；
- 落地 120Hz `retainMap`/`retainSet` 流式渲染隔离、键盘抬升避让、UI Worklet 左滑引用、[thread-pins.ts](apps/mobile/components/thread/thread-pins.ts) 置顶消息栏与线程内消息搜索（`↑/↓` 导航）；
- 新增 [approval-conflict.ts](apps/mobile/lib/thread/send/approval-conflict.ts) 处理 `409 revision_conflict` 与 `Always allow on any site`，并完善 `AskWizardProvider` 与 `(apiBase, userId)` 多账号隔离发件箱。

④ **Duet 视觉系统、原生表格/代码高亮与 340 个手绘动效（Bee C3 + ui-tokens）**：
- 扩展 [ui-tokens/src/index.ts](packages/ui-tokens/src/index.ts) `duetPrismTheme` 暖色语法高亮主题与语义表面 Token，实现零硬编码 `#hex` 清理；
- 新增 [NativeMarkdownTable](packages/chat-ui/src/native/table.tsx) 支持横向平滑滚动与 TSV/CSV 一键复制，升级 `32pt` `XVFMono` `FenceHeader` 代码块，优化 CJK 中英文混排间距；
- 修复 `links/preview` 仅对稳态链接触发、`340` 个小动物动效共享 `subscribeDuetClock` 与 `idleLoop="none"`，精修 [chat-header-frost.tsx](apps/mobile/components/thread/header/chat-header-frost.tsx) 顶部毛玻璃渐隐并加强 [special-message-card.tsx](apps/mobile/components/thread/special-message-card.tsx) `/task` 内联脉冲胶囊。

⑤ **`/task` 子线程、蜂群看板、频道抽屉与 Bot 工坊（Bee C4）**：
- 升级 [task-subthread-screen.tsx](apps/mobile/components/tasks/task-subthread-screen.tsx)（兼容 `threads/taskSteps` 降级、实时 SSE 步骤流、[OutgoingDraftCard.tsx](apps/mobile/components/cards/OutgoingDraftCard.tsx) 草稿修改/拒发附言、`AskWizardProvider` 审批、独立停止、Duet 失败横幅与转交跳转）及 [swarm-board-sheet.tsx](apps/mobile/components/tasks/swarm-board-sheet.tsx)（去重、全部停止、单卡重试）；
- 修复 [channel-quick-drawer.tsx](apps/mobile/components/thread/channel-quick-drawer.tsx) `writeFastMainBot` 竞态并加入筛选/排序，完善 `5-MCP` 图标本地化、[chat-header-bar.tsx](apps/mobile/components/thread/header/chat-header-bar.tsx) 搜索与 `/chat-model` 快捷切换、[bot-look-picker.tsx](apps/mobile/components/bots/bot-look-picker.tsx) 头像装配及 [bot-settings.tsx](apps/mobile/app/bot-settings.tsx) Quick-Peek。

⑥ **例行任务、设置搜索、记忆容量、云电脑 PiP 与制品库（Bee C5）**：
- 升级 [routines.tsx](apps/mobile/app/routines.tsx) 与 [routine.tsx](apps/mobile/app/routine.tsx) 展示活跃运行 `includeActiveRuns`、`Last run failed` 错误详情弹窗 `RunErrorSheet` 与立即运行，支持空间级 `/routines`；
- 在 [account-search.ts](apps/mobile/lib/settings/account-search.ts) 提供全中文搜索词匹配，修复 [model-connection.tsx](apps/mobile/app/(settings)/model-connection.tsx) `reconnectRequired` 并增强思考深度选择器，[memory.tsx](apps/mobile/app/(settings)/memory.tsx) 加入乐观更新与 `MemoryCapacityBar`，[mcp-server.tsx](apps/mobile/app/(settings)/mcp-server.tsx) 分组权限与 OAuth 状态；
- 优化 [use-computer-boot.ts](apps/mobile/lib/computers/use-computer-boot.ts) 单一 `screenUrl` 状态与 PiP 隐私遮罩及 `⌥` 修饰键，增强 [artifacts.tsx](apps/mobile/app/artifacts.tsx) 类型筛选/PPTX-SVG 预览与 QuickLook，以及 [thread-make-flow.tsx](apps/mobile/components/thread/thread-make-flow.tsx) `↑ 上一级` DOM 元素选择器；
- 完成 Stage 42 新增全部 **169** 条简/繁 Lingui 译文与 `translations.json` 同步（`check-i18n.py`、`catalog-gaps.ts check zh-CN zh-TW`、`lingui compile --strict` 全 17 语种 0 错误）。

## 阶段 42 交付（Build 29）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage42-20261214.patch`（累积二进制补丁，含 Stage 1–41 与 Stage 42 全量升级，基于上游 `23e38e36`） |
| 基准与构建号 | 官方 `elie222/rakazo` @ `23e38e36`，`ios.buildNumber`: `"28"` → `"29"`，`CFBundleDisplayName`: `"Pig Bot"`，`st32src` 提交 `5faeabd7` |
| 回放与门禁树 | 干净树 `23e38e36` 补丁回放 `git write-tree` = `63cb55990f74069b2b884155163d125a8381aca1` |

---

# 历史：阶段 41（Build 28，2026-12-14）

**阶段 41（本提交，Build 28）在 Stage 40（Build 27 / `ee710e34` E2E 全绿基线）基础上解剖本地 Claude Duet 客户端（`Aibo.app` `1.261208.51`）并对照实机截图 `IMG_3547`，全面落地 Light / Dark 双主题语义 Token 的设置页与聊天页视觉精修、自然中文重置倒计时格式化，以及严格遵循 Duet 单线手绘参数规范的 260 个原创动态小活物/小物件（总计 340 个轻量矢量动效，完整保留模型配置、思考档位、96% 宽气泡、外观自定义面板及跟随气泡配色的默认语音圆钮）**：

① **移除设置页底部「更新」按钮**：移除 [account.tsx](apps/mobile/app/(settings)/account.tsx) 底部 `storeUpdateAvailable` 渲染的 `Update` 按钮与无用回调，完整保留 `<AppMark />`、`1.0.24 (28)` 版本号与 `Pig Bot` 标识及 E2E 锚点。

② **设置页 1:1 对齐 Claude Duet 实机图 `IMG_3547`（Light / Dark 双主题语义 Token）+ 自然中文倒计时修复**：
- 在 [ui-tokens/src/index.ts](packages/ui-tokens/src/index.ts) 与 [native.ts](apps/mobile/lib/native/native.ts) 定义 `settingsPageBackground`（亮 `#F6F5F1` / 暗 `#141414`）、`settingsCardSurface`（亮 `#FFFFFF` / 暗 `#21201F`）、极克制细边框 `settingsCardBorder`、顶栏浅暖灰「完成」胶囊 `settingsDonePillSurface`（亮 `#EAE8E2` / 暗 `#2A2926`）与开关双态 Token，并在 [app/_layout.tsx](apps/mobile/app/_layout.tsx) 开启 `sheetGrabberVisible: true` 顶部居中下拉短条；
- 新增 [duet-switch.ios.tsx](apps/mobile/components/settings/duet-switch.ios.tsx) / [duet-switch.tsx](apps/mobile/components/settings/duet-switch.tsx) 复刻 `AiboAccountFormSwitchStyle` 扁平现代胶囊开关（亮色开启深炭黑 `#1A1A1A` + 纯白实心正圆滑块、关闭浅暖灰 `#E3E1DB` + 纯白正圆滑块；暗黑模式对应高对比反色 `#F2F0EA` + `#141414` 滑块 / `#353431` + `#D8D5CE` 滑块）；
- 升级 [account.tsx](apps/mobile/app/(settings)/account.tsx) `22pt` 全宽纯白药丸搜索栏、[settings-group.tsx](apps/mobile/components/settings/settings-group.tsx) 文字左边缘缩进分隔线（带前导图标行 `48pt` 缩进、普通行 `16pt` 缩进，绝不顶头）及 [row-accessories.tsx](apps/mobile/components/ui/row-accessories.tsx) `13pt` 细单线 `>` / `↕` 指示符；
- 修复 [format-time-until.ts](packages/core/src/primitives/format-time-until.ts) 与 [computer-usage.ts](packages/i18n/src/computer-usage.ts) 在 iOS Hermes `NSMeasurementFormatter` 下把小时转成 `10,800秒` 且缺失 `day` 中文化导致 `1 day 10,800秒后重置` 的问题，统一输出 `1天3小时后重置`、`2小时30分钟后重置`、`25分钟后重置`。

③ **聊天页对齐 Claude Duet 视觉细节（Light / Dark 双主题）**：
- **引线弧度与颜色**：对照 `Aibo.app` `AiboThreadConnector`（`20×20 pt`）升级 [thread-connector-stem.tsx](apps/mobile/components/thread/thread-connector-stem.tsx) 圆弧贝塞尔半径（`r = 12`、`strokeWidth = 1.25`），频道流转与已完成任务使用清透翠绿（亮 `#2E9B4E` / 暗 `#3CC166`），普通状态使用柔灰（亮 `#B0ACA5` / 暗 `#8E8A83`）；
- **气泡、主按钮、`+` 号与语音按钮**：用户气泡默认改为浅暖杏粉 `#F3CCBC` 配 `#1A1A1A` 深黑字（暗黑 `#4A3328` 配 `#F5EFEA` 暖白字，对比度均 > 8.9:1）；主行动按钮采用 `#1A1A1A` / 暗黑反白；[thread-composer.tsx](apps/mobile/components/composer/thread-composer.tsx) 左侧 `+` 号移除灰色填充圆底改为干净纯黑/暗黑反白 `+`；右侧语音圆钮保持默认跟随气泡/主题色逻辑（`voiceButtonStyle: "coral"`，非纯黑）；
- **悬浮遮挡避让**：优化 [thread-edge-fade.tsx](apps/mobile/components/thread/thread-edge-fade.tsx)、[thread-message-list.tsx](apps/mobile/components/thread/thread-message-list.tsx) 与右置紧凑 `36pt` 回底圆钮 [scroll-to-bottom-button.ios.tsx](apps/mobile/components/thread/scroll-to-bottom-button.ios.tsx)，彻底避免压住文件卡片标题或左下 `🐝 蜂群` 胶囊。

④ **自创 260 个同风格轻量手绘单线动态小插画（总计 340 个插画）**：解剖 `Aibo.app` `aibo_morning_drawings.json`（`320×320`、`12fps`、`~5.8` 笔宽、沸墨尾帧），建立 [duet-original-creatures.ts](apps/mobile/lib/drawings/duet-original-creatures.ts) 参数化单线手绘规范 `DUET_MONOLINE_STYLE_GUIDE`（纯单色语义墨水 `#0B0B0B` / `#F0EFEC` + 可选淡石纸印记 `#DCD8CF` / `#454442`，零彩色渐变、零贴图膨胀，总代码体积 < 36 KB 且按需 LRU 生成），覆盖 26 类造型 × 10 种尾巴/极简线条表情与呼吸眨眼微动 = 260 个原创小活物/小物件，接入左上角对齐的 [duet-welcome-card.tsx](apps/mobile/components/thread/duet-welcome-card.tsx)（支持轻点切换同伴）及任务/创作/制品/设置搜索空态。

## 阶段 41 交付（Build 28）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage41-20261214.patch`（累积二进制补丁，含 Stage 1–40 与 Stage 41 全量升级，基于上游 `23e38e36`） |
| 基准与构建号 | 官方 `elie222/rakazo` @ `23e38e36`，`ios.buildNumber`: `"27"` → `"28"`，`CFBundleDisplayName`: `"Pig Bot"`，`st32src` 提交 `75958d166` |
| 检查与测试 | `Biome` 0 错误（UI `.tsx` 零硬编码 `#RRGGBB`）；17 语种 `lingui compile --strict` 与 `check-i18n.py` 0 错误；8 包 `tsrs --noEmit` 0 错误；`SKIP_NATIVE=1 build.sh` 端到端全量 Vitest 数值硬门禁（`784/784` 文件、`2,176/2,176` 套件、`11,493/11,495` 用例、`0` 失败、`2` skipped）；干净树 `23e38e36` 补丁回放 `git write-tree`（`dbaf839bd715f13c5e926a159d477f286c28664f`）精确一致；全 16 个 E2E 补丁双次幂等校验 `130 unique selectors, 0 MISSING/BADREGEX`；触发全量 `rakazo-ultimate.yml` IPA 出包 |

---

# 历史：阶段 40（Build 27，2026-12-13）

**阶段 40（本提交，Build 27）在 Stage 39（Build 26）基础上完成 Batch 3 客户端国际化全量补齐、全 17 语种 `.po` 词库对齐与 `lingui compile --strict` 校验，以及 GitHub Actions CI 模拟器快路径 UI E2E 全链路修复（继续完整保留全部既有定制与红线）**：

① **客户端裸中文国际化补齐与 17 语种 `.po` 词库同步**：按 6 大模块将 [apps/mobile](apps/mobile) 约 1,649 条真实 UI/搜索/提示文案、184 处中文源 `t\`...\`` 及 `CallCard` 语音工具状态与 [model-provider-label.ts](apps/mobile/lib/model-provider-label.ts) 第三方标签统一切换为标准英文源串 + Lingui `t\`...\` / msg\`...\``（同时 100% 保留 `lumen-emblems.ts` 内部人设表、`ACTION_VERBS`/`quick-replies` 业务正则、`小猪包`/`主空间` 匹配分支及 `Pig Bot` 品牌覆盖）；`lingui extract --clean` 清除全部 128 个遗留 CJK `msgid` 并对齐全 17 语种 `4,266` 词条，回填全量简/繁译文且在 [lingui.config.ts](lingui.config.ts) 配齐 `fallbackLocales: { default: "en" }` 通过 `lingui compile --strict`。

② **CI 模拟器快路径 UI E2E 全链路修复**：更新 [.github/workflows/rakazo-ultimate.yml](.github/workflows/rakazo-ultimate.yml)、[sim-screens.sh](rakazo-ultimate/sim-screens.sh)、[sim-v37-ui-e2e.sh](rakazo-ultimate/sim-v37-ui-e2e.sh) 与全部 12 个 [patch-*.py](rakazo-ultimate/e2e-harness) 适配上游搬家路径与 `--entry-file index.ts`（在 [patch-seed-connected-app.py](rakazo-ultimate/e2e-harness/patch-seed-connected-app.py) 补回 `Fixture Gmail` seed）；同步更新 12 份 Maestro Overlay、Stage 36–39 抽屉手势/胶囊按钮/Swarm 回归断言、LookPicker 确定性 `testID`（`bot-look-shape-leaf` / `bot-look-tint-sky`）、`verify-sign-in-retry.py` 与 `check-header-layout.py`。

## 阶段 40 交付（Build 27）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage40-20261213.patch`（累积二进制补丁，含 Stage 1–39 与 Stage 40 全量升级，基于上游 `23e38e36`） |
| 基准与构建号 | 官方 `elie222/rakazo` @ `23e38e36`，`ios.buildNumber`: `"26"` → `"27"`，`CFBundleDisplayName`: `"Pig Bot"` |
| 检查与测试 | `lingui compile --strict` 全 17 语种 0 错误；`catalog-gaps.ts check zh-CN zh-TW` 与 `check-i18n.py` 0 漏译；AST 复扫 0 `linguiZh` 与 0 `en` CJK `msgid`；8 包 `tsrs --noEmit` 0 错误；`SKIP_NATIVE=1 build.sh` 全量 Vitest 数值硬门禁通过；全量 E2E 补丁双次幂等通过且快路径模拟器 UI E2E `V37_UI_E2E=PASS` |

---

# 历史：阶段 39（Build 26，2026-12-13）

**阶段 39（本提交，Build 26）在 Stage 38（Build 25）基础上完成 Batch 2 客户端双核心性能与稳定性加固：活体头像直绘 SVG 原语与共享时钟、抽屉可见区裁剪，以及 `/task` SSE 解析器零分配统一复用与超时重连保护（100% 保留 Stage 36 ~2.6× 幅度与 Stage 37 前后台动作切态红线）**：

① **活体头像 JS 线程 SVG 重建性能优化**：[duet-line-avatar.ts](apps/mobile/lib/bots/duet-line-avatar.ts) 预计算静止态与 14 动作静态查表并复用 `Float64Array` 缓冲，导出统一几何引擎 `computeDuetFrameData`；[duet-line-avatar.tsx](apps/mobile/components/bots/duet-line-avatar.tsx) 在完整原生 `react-native-svg` 原语（`Svg`/`G`/`Path`/`Circle`/`Rect`/`Ellipse`）可用时彻底跳过 `<SvgXml>` 字符组装与解析、改走 `React.memo` 静态底盘/身形/配饰 + `<G>` 数值变换 + 动态嘴波路径，并以模块级共享订阅时钟 `subscribeDuetClock` 合并并发实例定时器；[channel-quick-drawer.tsx](apps/mobile/components/thread/channel-quick-drawer.tsx) 接入抽屉滚动视口裁剪（`[scrollY - 120, scrollY + viewportHeight + 120]`），[thread-screen.tsx](apps/mobile/components/thread/thread-screen.tsx) 在抽屉打开时通过 `AvatarScreenFocus` 暂停被遮挡主对话头头像空转。

② **`/task` SSE 解析器零分配复用与超时重连保护**：[api-live.ts](apps/mobile/lib/api/api-live.ts) 复用模块级 `SHARED_SSE_DECODER`、改为单趟无数组分配 `emitFrame` 扫描、超时复位超大 `scratch` 缓冲并导出 `subscribeHelperThread`；[task-subthread-screen.tsx](apps/mobile/components/tasks/task-subthread-screen.tsx) 移除 135 行重复 SSE 解析器并接入 `api-live.ts`（自动继承 `headersTimeoutMs` 握手超时、单次 `attemptAbort`、`28s` `IDLE_TIMEOUT_MS` 读超时、`streamError` 错误码），同时加固 `runStream` 的同步 `lastCursor`、无事件指数退避、重连静默补拉与 `subscribeNetworkPathChange` 切网即醒。

## 阶段 39 交付（Build 26）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage39-20261213.patch`（累积二进制补丁，含 Stage 1–38 与 Stage 39 全量升级，基于上游 `23e38e36`） |
| 基准与构建号 | 官方 `elie222/rakazo` @ `23e38e36`，`ios.buildNumber`: `"25"` → `"26"`，`CFBundleDisplayName`: `"Pig Bot"`，`st32src` 提交 `d3ec8138b` |
| 检查与测试 | `Biome` 0 错误（UI `.tsx` 零硬编码 `#RRGGBB`）；`tsrs --noEmit` 8 包 0 错误；`vitest run --project isolated --project shared` JSON 数值硬门禁（`>= 782` 文件 / `>= 1500` 套件 / `>= 10800` 用例、`0` 失败、`<= 15` pending）；Metro iOS 生产包（`4,474` 模块，`asyncRequire.*react-native = 0`）；干净树 `23e38e36` 补丁回放 `git write-tree`（`659bef7b59e00f1f13d1ff2fe9b66c12b5ec2480`）一致且 Stage 1–39 静态断言与硬门禁全通过 |

---

# 历史：阶段 38（Build 25，2026-12-13）

**阶段 38（本提交，Build 25）在 Stage 37（Build 24）基础上完成 `vitest.config.ts` 测试桩完善与 72 个存量失效用例修复、补全 16 份本地化 `NSAlarmKitUsageDescription` 权限文案、落地 `thread-gesture-mutex` 统一三层 RNGH 手势互斥（`44pt` 划动提交阈值 / `24pt` 边缘手势区），并在 `build.sh` 接入 8 包 `tsrs` 与 ≥782 文件 Vitest JSON 数值底线硬门禁**：

① **测试桩与 72 项失效用例修复 + 16 语种 `NSAlarmKitUsageDescription`**：更新 `vitest.config.ts` 测试桩配置并修复 72 个存量破损测试，同时为全量 16 份本地化文件（含 [zh-Hans.json](apps/mobile/locales/zh-Hans.json)）补齐 `NSAlarmKitUsageDescription` 权限说明。

② **统一三层 RNGH 手势互斥（`thread-gesture-mutex`）**：新增 [thread-gesture-mutex.ts](apps/mobile/lib/thread/thread-gesture-mutex.ts) 与 [thread-gesture-mutex.test.ts](apps/mobile/lib/thread/thread-gesture-mutex.test.ts)，以 `THREAD_SWIPE_COMMIT_DX = 44` 与 `THREAD_DRAWER_EDGE_BEZEL_WIDTH = 24` 统一协调对话三层手势互斥，移除 [thread-screen.tsx](apps/mobile/components/thread/thread-screen.tsx) 中的 `drawerTouchRef` 与 [message-row.tsx](apps/mobile/components/thread/message-row.tsx) 中的 `startPageX.value <= 88` 冲突判断。

③ **`build.sh` 8 包 `tsrs` + ≥782 文件 Vitest JSON 数值硬门禁**：将 `pnpm install --frozen-lockfile --prefer-offline`、8 份 `tsconfig.json`（`contracts`、`core`、`ui-tokens`、`ui-tokens/scripts`、`chat-ui`、`i18n`、`logging`、`apps/mobile`）的 `pnpm exec tsrs --noEmit`，以及 `vitest run --project isolated --project shared` JSON 数值硬门禁（0 失败、`>= 782` 通过文件与 7 组包级文件数底线、`>= 1500` 套件、`>= 10800` 用例、`<= 15` pending）前置到 `SKIP_NATIVE=1` 之前执行。

## 阶段 38 交付（Build 25）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage38-20261213.patch`（累积二进制补丁，含 Stage 1–37 与 Stage 38 全量升级，基于上游 `23e38e36`） |
| 基准与构建号 | 官方 `elie222/rakazo` @ `23e38e36`，`ios.buildNumber`: `"24"` → `"25"`，`CFBundleDisplayName`: `"Pig Bot"`，`st32src` 提交 `b761aaaa0` |
| 检查与测试 | `tsrs --noEmit` 8 包门禁；`vitest run --project isolated --project shared` JSON 数值硬门禁（`>= 782` 文件 / `>= 1500` 套件 / `>= 10800` 用例、`0` 失败、`<= 15` pending）；干净树 `23e38e36` 补丁回放 `git write-tree`（`a0a6bd2dc7774be3c4353bf913866e9a7130d042`）一致且 Stage 1–38 静态断言与硬门禁全通过 |

---

# 历史：阶段 37（Build 24，2026-12-12）

**阶段 37（本提交，Build 24）在 Stage 36（Build 23）基础上修复前后台跑任务时 Bot 头像卡死单一 `ambient` 动作的问题，并彻底修通云电脑与远程 Mac 全屏页的画面缩放（`100% / 150% / 200%` 与 `− / +`）及 `适合窗口 / 填满窗口` 模式**：

① **打通前后台实时工具动作信号源（继续保持名字下方零文字条）**：[thread-screen.tsx](apps/mobile/components/thread/thread-screen.tsx) 将 `liveActivityLine(snap?.messages ?? []) ?? backgroundActivity.line ?? newestOpenLedgerTask?.step ?? newestOpenLedgerTask?.title` 与等待状态（`avatarWaiting`）汇入新 `avatarToolHint`，经 [chat-header-bar.tsx](apps/mobile/components/thread/header/chat-header-bar.tsx) → [chat-header-hero.tsx](apps/mobile/components/thread/header/chat-header-hero.tsx) → [animated-bot-avatar.tsx](apps/mobile/components/animated-bot-avatar.tsx) 透传至活体头像，`statusLabel` 仍维持 `undefined`。

② **补齐 `search / read / web / computer / write / think / wait` 动作映射与后台轮换兜底**：[duet-line-avatar.ts](apps/mobile/lib/bots/duet-line-avatar.ts) 新增 `DuetAvatarToolHint` 联合类型；[activity-label.ts](apps/mobile/lib/activity-label.ts) 新增 `resolveAvatarToolHint`，把中英文工具步骤识别为 6 类工作态并排除通用 `正在处理`；[duet-line-avatar.tsx](apps/mobile/components/bots/duet-line-avatar.tsx) 的 `resolveDuetAvatarMode` 将全套具体工具提示置于 `backgroundOnly` `ambient` 拦截之前，并在后台无明确工具提示时通过 `BACKGROUND_WORK_CYCLE_MODES`（`thinking / reading / searching / writing`，4.2s 节拍）自然切态。

③ **抽屉全部专员 Bot 开启 `autonomousLife` 自主微动**：[channel-quick-drawer.tsx](apps/mobile/components/thread/channel-quick-drawer.tsx) 为非主 Bot 列表项的 `BotAvatar` 同步开启 `autonomousLife`。

④ **云电脑 & 远程 Mac 全屏 `100% / 150% / 200%` 缩放与 `适合窗口 / 填满窗口` 全链路接通**：[RakazoRemoteScreenView.swift](apps/mobile/modules/rakazo-remote-screen/ios/RakazoRemoteScreenView.swift)、[RakazoRemoteSessionManager.swift](apps/mobile/modules/rakazo-remote-screen/ios/RakazoRemoteSessionManager.swift) 与 [RakazoRemoteScreenModule.swift](apps/mobile/modules/rakazo-remote-screen/ios/RakazoRemoteScreenModule.swift) 新增 `setZoomScale` / `setFitMode` 属性与方法，按 `fit/fill` 计算 `displayLayer.frame = currentVideoRect()` 并打通单双指平移（`viewportPanRecognizer` / `handleDirectScroll`）；[computer-remote-window.tsx](apps/mobile/components/computers/computer-remote-window.tsx) 新增一键 `100% / 150% / 200%` 预设按钮、Reanimated 比例/位置联动与兜底 `WebView` `cockpit-fallback-viewport` 几何尺寸切换；[computer.tsx](apps/mobile/app/computer.tsx) 与 [user-computer-remote-modal.tsx](apps/mobile/components/computers/user-computer-remote-modal.tsx) 完整双向绑定缩放比例与适合/填满模式。

## 阶段 37 交付（Build 24）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage37-20261212.patch`（累积二进制补丁，含 Stage 1–36 与 Stage 37 全量升级，基于上游 `23e38e36`） |
| 基准与构建号 | 官方 `elie222/rakazo` @ `23e38e36`，`ios.buildNumber`: `"23"` → `"24"`，`CFBundleDisplayName`: `"Pig Bot"`，`st32src` 提交 `657017761` |
| 检查与测试 | `biome check` 全部改动文件 **0 错误**（UI `.tsx` 零硬编码 `#RRGGBB`）；`tsrs --noEmit` 5 包 **0 错误**；Vitest 8 套件 **152/152 通过**（含 `computer-cockpit`、`computer-viewport`、`computer-screen`、`activity-label`、`ledger-tasks`、`duet-line-avatar`、`chat-header-hero`、`chat-header-bar`）；Metro `expo export:embed` iOS 生产包（4,469 模块，`asyncRequire("react-native") = 0`）；干净树 `23e38e36` 补丁回放 `git write-tree`（`07319662499e967d873431256b2eb6f8cefa1929`）一致且 Stage 1–37 静态断言全通过 |

---

# 历史：阶段 36（Build 23，2026-12-12）

**阶段 36（本提交，Build 23）在 Stage 35（Build 22）基础上 1:1 对标 Claude Duet 完成 8 项体验精修、品牌独立更名「Pig Bot」与全链路去 Rakazo 化（全面对齐服务端 `local-up52c`）**：

① **主聊 `/task` 子线程行 1:1 复刻 Claude Duet（`IMG_3503`–`IMG_3505`）**：[packages/core/src/status-line.ts](packages/core/src/status-line.ts) 新增 `statusLinesBeforeOpening` 并接入 [thread-transcript.ts](apps/mobile/lib/thread/thread-transcript.ts)，[message-bubble.tsx](apps/mobile/components/thread/message-bubble.tsx) 将 `/task` 胶囊固定排在文本段上方（`gap: 2`），[thread-rows.tsx](apps/mobile/components/thread/thread-rows.tsx) 与 [message-row.tsx](apps/mobile/components/thread/message-row.tsx) 通过 `afterTaskLead` 建立 `2pt` 紧耦接；[special-message-card.tsx](apps/mobile/components/thread/special-message-card.tsx) 将 `TaskCapsule` 改为零边框无底框透明行，使用圆形对话框气泡线描图标 `DuetTaskBubbleGlyph` 配合左侧 `╭`（[thread-connector-stem.tsx](apps/mobile/components/thread/thread-connector-stem.tsx)）并与 `#专员` 绿色 `╭` 对齐；[native-markdown.tsx](packages/chat-ui/src/native/native-markdown.tsx) 将正文内联 `/task` 的 `#` 方块替换为 Duet 同款对话框轮廓 SVG。

② **引用气泡与向下连接弧线 1:1 修复（`IMG_3510`–`IMG_3511`）**：[reply-line.tsx](apps/mobile/components/thread/reply-line.tsx) 移除 `1px` 边框与单聊多余的 `↩ 作者` 表头，将缩放引用卡外侧缩进 `12pt`，并在底部外侧改用向下弯曲的 `quote-below`（`╮` / `╭`）[thread-connector-stem.tsx](apps/mobile/components/thread/thread-connector-stem.tsx) 顺滑接入下方回复气泡。

③ **彻底消除固定三段式回复与更自然的分泡节奏（`IMG_3507`–`IMG_3508`）**：配合服务端 `local-up52c` `human-voice.prompt.ts` 与 `小猪包` 指令解除三段式模板并将手绘动态插画 `![](drawing:<id>)` 触发率提升至 `~65–75%`，客户端 [conversational-bubbles.ts](apps/mobile/lib/messages/conversational-bubbles.ts) 移除 4 拆 3 硬折（`MAX_BUBBLES = 5`、`MAX_TOTAL_CHARS = 220`、`MAX_PARAGRAPH_CHARS = 105`）。

④ **Bot 活体头像动作幅度大幅增强 + 右滑进总览抽屉 + 更名「Pig Bot」与彻底去 Rakazo 化（`IMG_3506`/`IMG_3509`/`IMG_3512`/`IMG_3513`）**：[duet-line-avatar.tsx](apps/mobile/components/bots/duet-line-avatar.tsx) 与 [duet-line-avatar.ts](apps/mobile/lib/bots/duet-line-avatar.ts) 将闲置呼吸/微表情幅度提升约 `2.6×`（`42ms` 刷新、`2.3s` 呼吸周期、`0.75s` 首次触发、`2.1–3.8s` 间隔）并增强工作态幅值约 `1.45×`；[thread-screen.tsx](apps/mobile/components/thread/thread-screen.tsx)、[chat-header-bar.tsx](apps/mobile/components/thread/header/chat-header-bar.tsx) 与 [message-row.tsx](apps/mobile/components/thread/message-row.tsx) 支持聊天页左缘与空白区直接右滑展开 [channel-quick-drawer.tsx](apps/mobile/components/thread/channel-quick-drawer.tsx)；全局将主空间/应用显示名改名为「Pig Bot」（[app.json](apps/mobile/app.json) `CFBundleDisplayName: "Pig Bot"`、`ios.buildNumber`: `"23"`）与「主Bot」，删除 `account.tsx` 中 `基于 Rakazo` / `GitHub` 外链与 `支持/评分 Rakazo` 项，并将全部 16 份权限本地化 JSON 与 17 份 Lingui `.po` 译文替换为「Pig Bot」。

## 阶段 36 交付（Build 23）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage36-20261212.patch`（累积二进制补丁，含 Stage 1–35 与 Stage 36 全量升级，基于上游 `23e38e36`） |
| 基准与构建号 | 官方 `elie222/rakazo` @ `23e38e36`，`ios.buildNumber`: `"22"` → `"23"`，`CFBundleDisplayName`: `"Pig Bot"`，`st32src` 提交 `0f76b2707` |
| 检查与测试 | `biome check` 全部改动文件 **0 错误**（UI `.tsx` 零 `#RRGGBB` 硬编码）；`tsrs --noEmit` 5 包 **0 错误**；Vitest 19 文件 **198/198 通过**（含 `status-line`、`markdown.native`、`i18n`、`conversational-bubbles`、`duet-line-avatar`、`with-app-intents`、`with-apple-watch`）+ `with-share-extension` 9/9 通过；Metro `expo export:embed` iOS 生产包（4,469 模块，`asyncRequire("react-native") = 0`）；干净树 `23e38e36` 补丁回放 `git write-tree`（`a16a0cfab0224fa8ba795a452a44dd80ad3d0270`）一致且 Stage 1–36 静态断言全通过 |

---

# 历史：阶段 35（Build 22，2026-12-12）

**阶段 35（本提交，Build 22）全面解决 8 项真机体验与 Claude Duet 1:1 视觉细节问题 + 12 蜜蜂全端深度排障（全面对齐服务端 `local-up52`）**：

① **顶栏控件与左侧抽屉 1:1 对齐 Claude Duet（`IMG_3497` / `IMG_3498`）**：[chat-header-layout.ts](packages/core/src/threads/chat-header-layout.ts) 将两侧安全通道拓宽至 `CHAT_HEADER_BUTTON_LANE = 116`（保持 `CHAT_HEADER_AVATAR = 64`）；[chat-header-bar.tsx](apps/mobile/components/thread/header/chat-header-bar.tsx) 升级为 `16pt` 页边距、`48×48pt` 左上角不对称三杠按钮及 `96×48pt` 右上角无竖线一体胶囊（`21pt` 合并内墙 `⊞°` 与悬浮内嵌 `38pt` 用户首字母圆徽章 `16pt`）；[channel-quick-drawer.tsx](apps/mobile/components/thread/channel-quick-drawer.tsx) 扩至 `83%`（上限 `372pt`）、无灰底环 `plate={false}` 头像、完整跑道胶囊主频道、独立 `18×38` `╰` 弯枝线、去除头像重复红点与 `＋ 新建 Bot` 双加号、单行无副标题行收紧及 `48pt` 右侧露边菜单+实色遮缝帘。

② **修复 `/integrations`（`IMG_3499`）与 `/new-bot`（`IMG_3501`）半屏弹窗中段全白盲区 + 顶部关闭按钮**：[app/_layout.tsx](apps/mobile/app/_layout.tsx) 在 iOS 将 `(settings)`、`new-bot`、`server` 从触发 `RNSScreenView` `tryFindDescendantScrollView` KVO 高度覆写 Bug 的 `formSheet` + 小数高度切为原生 `pageSheet`；[(settings)/_layout.tsx](apps/mobile/app/(settings)/_layout.tsx) 在直接从右上角打开非 `account` 根页时提供左上角 `×` 关窗按钮并保留右侧 `+`；[account.tsx](apps/mobile/app/(settings)/account.tsx) 按 `me?.billingEnabled` 门控计费查询并补全 `/profile` 右箭头；[appearance.tsx](apps/mobile/app/(settings)/appearance.tsx) 改用响应式 `useMobileTokens()`。

③ **冷启动首屏秒进主频道（`IMG_3502`）**：[app.json](apps/mobile/app.json) 新增 `"checkAutomatically": "ON_ERROR_RECOVERY"` 与 `"fallbackToCacheTimeout": 0`；[api-server.ts](apps/mobile/lib/api/api-server.ts)、[appearance.ts](apps/mobile/lib/appearance/appearance.ts)、[chat-appearance.ts](apps/mobile/lib/appearance/chat-appearance.ts)、[i18n.ts](apps/mobile/lib/i18n/i18n.ts) 与 [launch-warmup.ts](apps/mobile/lib/launch-warmup.ts) 新增 `SecureStore.getItem` 同步水合与 `rakazo.fast-main-bot.v1` 主 Bot 快照（登出即清）；[app/index.tsx](apps/mobile/app/index.tsx) 首帧直跳 `/thread` 并跳过冗余 Inbox 拉取；[app/_layout.tsx](apps/mobile/app/_layout.tsx) 将头像清缓存延后至首帧后 1.5s 且统一容错启动 Promise。

④ **灵动拟真 Bot 头像 + 全量 80 组会动的手绘插画与欢迎卡（`IMG_3497`）**：新增无 Reanimated 依赖的 [avatar-focus.tsx](apps/mobile/lib/bots/avatar-focus.tsx)；[duet-line-avatar.ts](apps/mobile/lib/bots/duet-line-avatar.ts) 与 [duet-line-avatar.tsx](apps/mobile/components/bots/duet-line-avatar.tsx) 新增 `autonomousLife`（闲置 12fps/85ms 呼吸 + 每 4.5–8s 基于 Bot 造型的微表情，忙碌即刻让位）及 `pokeSignal` 轻点三段互动（挂载于 [chat-header-hero.tsx](apps/mobile/components/thread/header/chat-header-hero.tsx) 等）；[duet-inline-drawing.tsx](apps/mobile/components/drawings/duet-inline-drawing.tsx) 新增画完后末尾 3–4 帧沸墨循环（`idleLoop="boil"`）及流转分泡 4s 去重，[duet-drawings-registry.ts](apps/mobile/lib/drawings/duet-drawings-registry.ts) 加深浅色块 `#DCD8CF` 并扩充 60+ 语义别名；`markdown.ts` / `conversational-bubbles.ts` / `message-text.ts` 兼容全角空格 `\u3000`；[app/_layout.tsx](apps/mobile/app/_layout.tsx) 全局挂载 `InlineDrawingRendererContext`，空对话渲染 [duet-welcome-card.tsx](apps/mobile/components/thread/duet-welcome-card.tsx)；推送扩展与共享容器清旧缓存改用 `.duet-v2` 标记与 `duet:` 配饰完整解析。

⑤ **12 蜜蜂联合全面排障（聊天引用、`/task`、蜂群/Make/OAuth、Swift 硬件控屏/PiP/闹钟/网络）**：[thread-rows.tsx](apps/mobile/components/thread/thread-rows.tsx) 与 [thread-screen.tsx](apps/mobile/components/thread/thread-screen.tsx) 传参完整并清洗 Markdown 实现精准单段引用（`IMG_3472`），[special-message-card.tsx](apps/mobile/components/thread/special-message-card.tsx) 修复 `#专员` 左侧弧线；[task-subthread-screen.tsx](apps/mobile/components/tasks/task-subthread-screen.tsx) 修复 `\r\n` SSE、轮询保流与 `resolved` 清零；[swarm-board-sheet.tsx](apps/mobile/components/tasks/swarm-board-sheet.tsx)、[thread-make-flow.tsx](apps/mobile/components/thread/thread-make-flow.tsx)、[pinned-workspace-pages.ts](apps/mobile/lib/make/pinned-workspace-pages.ts) 与 [use-app-connect.ts](apps/mobile/lib/cards/use-app-connect.ts) / [use-connection-actions.ts](apps/mobile/components/integrations/use-connection-actions.ts) 实现蜂群退场延时、Make 单发防抖、App 内 `WebBrowser.openAuthSessionAsync` 授权及多卡横向滑动互斥；[RakazoRemoteSessionManager.swift](apps/mobile/modules/rakazo-remote-screen/ios/RakazoRemoteSessionManager.swift) 与 [app/computer.tsx](apps/mobile/app/computer.tsx) 修复 MRDP `0x11` 鼠标字节序、19 字节 `0x12` 滚轮、`sendKey(2)` 原子按键、退屏前先清 URL 止 403、AVCC 全帧校验与 PiP 保活；[PhoneAlarmKit.swift](apps/mobile/modules/rakazo-connectors/ios/PhoneAlarmKit.swift)、[RakazoWorkActivities.swift](apps/mobile/modules/rakazo-notifications/ios/RakazoWorkActivities.swift)、[RakazoIncomingCalls.swift](apps/mobile/modules/rakazo-notifications/ios/RakazoIncomingCalls.swift)、[server-headers.ts](apps/mobile/lib/api/server-headers.ts)、[thread-read.ts](apps/mobile/lib/thread/thread-read.ts) 与 [user-error.ts](packages/core/src/primitives/user-error.ts) 补全异步授权校验、灵动岛 `pushType: .token` 替换、后台任务超时防护及断网自动重连。

## 阶段 35 交付（Build 22）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage35-20261212.patch`（累积二进制补丁，含 Stage 1–34 与 Stage 35 全量升级，基于上游 `23e38e36`） |
| 基准与构建号 | 官方 `elie222/rakazo` @ `23e38e36`，`ios.buildNumber`: `"21"` → `"22"`，`st32src` 提交 `f53bcc686` |
| 检查与测试 | `biome check` 92 个改动 TS/TSX/JSON 文件 **0 错误**（UI `.tsx` 零新增硬编码色值）；`tsrs --noEmit` 5 包 **0 错误**；Metro `expo export:embed` iOS 生产包（4,470 模块，`asyncRequire("react-native") = 0`）；`RakazoMacAgent.swift` & `install.sh` 及 `@rakazo/contracts`/`@rakazo/core` 与服务端 `local-up52`（`75768a151`）字节对齐；干净树 `23e38e36` 补丁回放 `git write-tree`（`9aacb3cd7585bbfa7791f3b2c9e6adca2947fc72`）一致且 Stage 1–35 静态断言全通过 |

---

# 历史：阶段 34（Build 21，2026-12-12）

**阶段 34（本提交，Build 21）严格聚焦移植 Mosen 1.1.2 全栈云电脑与远端 Mac 控屏体验（`IMG_3491`–`IMG_3494`，全面对齐服务端 `local-20261212up51`，零改动非云电脑界面）**：

① **iOS 原生 60fps 硬件级 H.264 解码与双通道传输（[apps/mobile/modules/rakazo-remote-screen](apps/mobile/modules/rakazo-remote-screen)）**：新增 Swift 模块 `RakazoRemoteScreenModule` / `RakazoRemoteSessionManager` / `RakazoRemoteScreenView`，支持 Mac 局域网 `NWConnection` + `AES-256-GCM` 直连（`0.65s` 并发竞速、`4B` 长度帧）、Mac `wss://` 二进制中继（断网自动重连与 `4401`/`4403`/`4408` 过期刷新），以及 Linux 云电脑 `:6080` 原生 60fps H.264 流（`?stream=1`，不可用或 4.5s 首帧超时自动无黑屏回退 noVNC WebView）；`AVSampleBufferDisplayLayer` 配合解码失效 Flush + `0.2s` 节流请求关键帧与 `0.65s/1.5s` 切前台速探彻底消除黑屏。

② **120Hz 原生触控板与持久化两级系统画中画（PiP）**：新增 `RakazoRemoteTrackpadView` + `MosenTrackpadGestureRecognizer` 绕过 JS 桥直通原生发送，实现三段式 C¹ 平滑指针加速曲线、`CADisplayLink`（60–120Hz、`pow(0.055, dt)` 惯性滚动）、`270ms` 点按半拖、三指拖移、双指右键、三/四指系统手势及轻触觉反馈；在 [app/_layout.tsx](apps/mobile/app/_layout.tsx) 根层级挂载持久化 `RakazoRemotePipHostView` 支撑系统 `AVPictureInPictureController`（不破坏语音通话 `.playAndRecord`），并与 [computer-pip-overlay.tsx](apps/mobile/components/computer/computer-pip-overlay.tsx) 实现原生/JS 互斥降级及手动/后台双层隐私幕布。

③ **云电脑概览页、深色全屏驾驶舱、`中文直输` 与长按语音直落（[computer.tsx](apps/mobile/app/computer.tsx)、[computer-remote-window.tsx](apps/mobile/components/computers/computer-remote-window.tsx)）**：概览页对齐 `IMG_3493`（双指 `1..3×` 预览缩放、`你已接管`/`释放控制` 与右上角 iOS 26 玻璃维修菜单 `停止/恢复/重置/更新电脑`）；全屏深色驾驶舱（`#0C0E12`）配备底栏 `[直触 | 右键 | 键盘 | 释放控制]`（`250ms` 长按「键盘」即时语音听写并松手落盘电脑光标）与 `•••` 缩放/适合/填满/粘贴剪贴板/画质/三指拖移弹窗；新增 `RemoteMiniKeyboard`（152pt）与 `RemoteCompactComposeBar`（`直输`/`草稿` 双模拼音替换直输）及 `setKeyboardFocus`（24pt 光标避让动画）。

④ **「我的电脑」单窗口直连、竖屏自适应与 6 位码一键配对（[user-computer-section.tsx](apps/mobile/components/computers/user-computer-section.tsx)、[user-computer-remote-modal.tsx](apps/mobile/components/computers/user-computer-remote-modal.tsx)、[computers.tsx](apps/mobile/app/(settings)/computers.tsx)、[tools/rakazo-mac-agent](tools/rakazo-mac-agent)）**：展示运行中应用卡片图标（最多 10 个）与弹窗底部切换条（最多 14 个），支持 `fitMobile` 竖屏比例（`0.38..0.85`）自适应及断开/退出无损还原、`physicalYield` 物理键鼠优先让权提示横幅，并在「设置 → 电脑」提供优先执行切换（我的电脑 / 云电脑）与 6 位配对码一键复制安装 Mac 伴侣守护程序。

## 阶段 34 交付（Build 21）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage34-20261212.patch`（累积二进制补丁，含 Stage 1–33 全部内容与 Stage 34 全套云电脑/远端 Mac 改造，基于上游 `23e38e36`） |
| 基准与构建号 | 官方 `elie222/rakazo` @ `23e38e36`，`ios.buildNumber`: `"20"` → `"21"`，`st32src` 提交 `063a0ea07` |
| 检查与测试 | `biome check` 全部改动 JS/TS/JSON **0 错误**（UI `.tsx` 零硬编码色值）；`tsrs --noEmit`（`@rakazo/contracts` + `@rakazo/mobile`）**0 错误**；Vitest **81 文件 / 1,507/1,507 通过**；`expo export:embed` iOS 生产包（4,468 模块，`asyncRequire("react-native") = 0`）；修复 `RakazoMacAgent.swift`、`RakazoRemoteScreen` Swift `@MainActor`/CoreMedia 签名、`RakazoRemoteScreen.podspec`（`QuartzCore`）及 `contracts/devices/user-devices.ts` 叶子导出；干净树 `23e38e36` 补丁回放 `git write-tree`（`db97606183cd5853f17b2422873a4c05477d9793`）一致且 Stage 1–34 静态断言通过 |

---

# 历史：阶段 33（Build 20，2026-12-12）

**阶段 33（本提交，Build 20）基于 Stage 32 全面落地 Claude Duet（`Aibo.app` 1.261208.51）视觉与全栈交互改造，全面对齐服务端 `local-20261212up50`**：

① **直达主 Bot 启动流、78%/22% 暖纸树状抽屉、右上角 `[⊞° | I]` 与 1:1 Duet 设置页（`IMG_3483`/`3484`/`3485`）**：[app/index.tsx](apps/mobile/app/index.tsx) 在 iPhone 独立端打开即自动落入主 Bot（0 Bot 时呈现暖纸欢迎页，保留分栏与分享页入口）；[chat-header-bar.tsx](apps/mobile/components/thread/header/chat-header-bar.tsx) 对话态移除左上 `<` 仅保留圆形 `≡`，右上角改版为 `[⊞° | I]` 胶囊分别直达 `/integrations`（「插件」）与 `/account`（「设置」）；[channel-quick-drawer.tsx](apps/mobile/components/thread/channel-quick-drawer.tsx) 采用 Duet `ℯℯ` 顶标、「您的主频道」高亮胶囊、SVG `╰` 弯枝子频道与 `＋ 新建 Bot / 群聊` 并自动刷新列表与本地推送头像；[account.tsx](apps/mobile/app/(settings)/account.tsx) 与 [(settings)/_layout.tsx](apps/mobile/app/(settings)/_layout.tsx) 对齐居中「设置」+ 右上「完成」胶囊、实时设置检索及全套主题 token（0 硬编码颜色）。

② **`创建新 Bot`（`5 × 8 × 6` 手动捏脸工作台 + 14 种动作试看，`IMG_3473`）**：升级 [new-bot.tsx](apps/mobile/app/new-bot.tsx) 与 [bot-look-picker.tsx](apps/mobile/components/bots/bot-look-picker.tsx)，支持 `148pt` 可点击徽章、5 种造型（1×5 微缩卡）× 8 种植物色（4×2）× 6 款实时佩戴配饰（3×2 +「随机搭配」）× 14 种呼应动作实时试看，顶部「随机造型」与底部固定「创建」按钮，并以兼容线上服务端的 `#RRGGBB::shape_1XX` 格式写入（[duet-line-avatar.ts](apps/mobile/lib/bots/duet-line-avatar.ts)）。

③ **全套 21 张 16× 超采样 Duet 图标/启动屏与锁屏推送・Share Sheet 独立圆章（`323_1797045582.jpeg`）**：重绘主桌面图标 `bot-icon.png`、浅/深启动屏、11 张 `assets/app-icons/*.png` 配饰图标、`app-mark.png`、`notification-icon.png` 等全套 21 张 PNG；升级 `RakazoShareBridge.swift`（新增 `.duet-v2` 一次性清旧缓存标记及 CoreGraphics 实时陶瓷圆章渲染）、`NotificationService.swift`（`duetFallbackAvatarImage`）与 `RakazoIncomingCalls.swift`，彻底清除旧蓝 `B` 与 3D 土豆缓存。

④ **全量 80 套 12fps 动态手绘插画（78 目录 JSON + 2 二进制提取）与空状态页升级（`324_1797045667.jpeg`）**：将 80 套矢量画完整导入 [duet-drawings-registry.ts](apps/mobile/lib/drawings/duet-drawings-registry.ts)（`restIndex = Math.max(0, frames.length - rest)`，零遗漏），通过 [duet-inline-drawing.tsx](apps/mobile/components/drawings/duet-inline-drawing.tsx) 与 `@rakazo/chat-ui` / [conversational-bubbles.ts](apps/mobile/lib/messages/conversational-bubbles.ts) 自然并入正气泡并在 12fps 播完后零定时器静止，并升级任务/创作/产出空状态页；同步升级 `@rakazo/core` 语音/摘要清理链。

## 阶段 33 交付（Build 20）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage33-20261212.patch`（累积二进制补丁，含 Stage 1–32 全部内容与 Stage 33 全套改造，基于上游 `23e38e36`） |
| 基准与构建号 | 官方 `elie222/rakazo` @ `23e38e36`，`ios.buildNumber`: `"19"` → `"20"` |
| 检查与测试 | `biome check` 全 67 改动 JS/TS 文件 **0 错误**（UI `.tsx` 零硬编码色值）；`tsrs --noEmit` 五包（`contracts`/`core`/`ui-tokens`/`chat-ui`/`mobile`）**0 错误**；关联客户端 Vitest **46 文件 / 720/720 通过**；`expo export:embed` iOS 生产包（4,457 模块，17.1M，`asyncRequire("react-native") = 0`）；80 套插画 JSON + 21 张 PNG 规格验证全过；干净树 `23e38e36` 补丁回放 `git write-tree` 一致且 `build.sh` 静态门禁全过 |

# 历史：阶段 32 同步说明（Build 19，2026-12-12）

**阶段 32（本提交，Build 19）基于 Stage 31 完成 14 路全端深查（Bee 1–14）的全部发现（`全改`）**：

① **正文 13 大站点真 PNG 徽标、引用折叠、短气泡点攒防拉伸与无障碍/VoiceOver 修复**：新增 [brand-link-icons.ts](packages/chat-ui/src/native/brand-link-icons.ts)（13 个 48×48 Retina PNG 数据 URI）驱动 [native-markdown.tsx](packages/chat-ui/src/native/native-markdown.tsx) `EnrichedMarkdownText` 正文段落内联图标且跳过多余 favicon 请求；修复 CJK `@mention` 无空格词边界、[links.tsx](packages/chat-ui/src/native/links.tsx) 行高比例缩放与 `CodeFence` 记忆化；解除 `message-bubble.tsx` / `failed-send-bubble.tsx` / `reply-line.tsx` 嵌套 `<Pressable>` 长按与 VoiceOver 吞噬；修复 `thread-connector-stem.tsx` RTL 与空白缝、群状态行误挂 Lead 头像、混合 Swarm 卡片合并及 `Key` 稳定、短用户气泡点赞拉伸、`已读` 横向并排、以及 [reply-line.tsx](apps/mobile/components/thread/reply-line.tsx) `measuredLines` 行数折叠锁定。

② **顶栏 `[⊞ | ⓘ]` 语义解耦、Drawer、Scroll 计数与 Composer / 外观面板完善**：分离 [chat-header-bar.tsx](apps/mobile/components/thread/header/chat-header-bar.tsx) `[⊞]`（切工作台/返回对话）与 `[ⓘ]`/`[👥]`（打开操作菜单或群/助手资料）并拓宽 `92pt` 按钮通道；保留 [channel-quick-drawer.tsx](apps/mobile/components/thread/channel-quick-drawer.tsx) 退出动画、右滑/左滑关闭、SplitView 隐藏重复按钮并展示实时 `swarmBatches`；[thread-scroll.ts](packages/core/src/threads/thread-scroll.ts) 与 [scroll-to-bottom-button.ios.tsx](apps/mobile/components/thread/scroll-to-bottom-button.ios.tsx) 驱动精准数字 `有 N 条新消息`；[thread-composer.tsx](apps/mobile/components/composer/thread-composer.tsx) 修 `slash-picker` 高亮越位、去掉重复小结动作、全屏编辑器同步 `mentionBindings` 与安全区、放大附件裁切区并为极简白底语音键增加实心内盘，配合 [appearance.tsx](apps/mobile/app/(settings)/appearance.tsx) HEX 显式「应用」按钮。

③ **网络底座、`PhoneConnectorSocket`、`swarmMode` 竞态与 `/task`・`SwarmBoardSheet` 全面加固**：[api-live.ts](apps/mobile/lib/api/api-live.ts) 修复 Proxy 返回 `\r\n\r\n` SSE 分帧漏事件问题；`server-headers.ts` / `roster-signals.ts` / `incoming-calls.ts` / `thread-live.ts` / `thread-sync.ts` 接入请求头超时、弱网路径重连与未水合快速重试；[thread-send.ts](apps/mobile/lib/thread/send/thread-send.ts) 修复 `swarmMode` 提前清零竞态、支持语音携带 `swarmMode` 及卡片反馈 `isolatedDirect` 隔离；[task-subthread-screen.tsx](apps/mobile/components/tasks/task-subthread-screen.tsx) 增加防死循环路由守卫、`threads/subscribe` 实时流、`clientNonce` 对账、`queued`/`leased` 状态、交互式 `ask`/`choice`/`file`/`image` 渲染及转交目标校验；[swarm-board-sheet.tsx](apps/mobile/components/tasks/swarm-board-sheet.tsx) 支持选定单只蜜蜂广播、保留失败草稿、停机二次确认与 Ledger `resolvedAt` 可重开修正。

④ **Make 原位拾取、`1/N` 线程级审批、`[💻]` PiP、原生 Swift 模块与首页/记忆/设置全量打磨**：新增 [ask-wizard-context.tsx](apps/mobile/components/cards/ask-wizard-context.tsx) 替代全局 `Symbol.for`；Make「点选元素修改」留在 Studio 内直接发起修改（[thread-make-flow.tsx](apps/mobile/components/thread/thread-make-flow.tsx)）；`AppConnectCarousel` 与 `integrations.tsx` 匹配复合标识并释放慢请求锁；[computer-pip-overlay.tsx](apps/mobile/components/computer/computer-pip-overlay.tsx) 增加跨 Bot 隔离、前后台切换自动隐私遮帘且不卸载 `WebView`；修复 `PhoneAlarmKit.swift`（async cancel 竞态）、`NotificationService.swift` + `with-agent-notifications.js`（`group.com.rakazo.app` + 1:1/群头像绑定）、`WorkLiveActivity.swift`、`PhoneLocationConnector.swift`（并发定位队列）与 `with-share-extension.js`；首页 `app/index.tsx` 动态视图增加显式退出恢复控件，`memory.tsx` 升级全量列表与 Markdown 详情弹窗，`account.tsx` 补齐设置搜索并离开页清敏，`bot-settings`/`new-bot` 深浅切换实时重绘。

## 阶段 32 交付（Build 19）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage32-20261212.patch`（累积二进制补丁，含 Stage 1–31 全部内容与 Stage 32 全套改造，基于上游 `23e38e36`） |
| 基准与构建号 | 官方 `elie222/rakazo` @ `23e38e36`，`ios.buildNumber`: `"18"` → `"19"` |
| 检查与测试 | `biome check` 全 127 个改动 JS/TS/JSON **0 错误**（生产 `.tsx` 零硬编码 hex，零动态 RN 导入）；`tsrs --noEmit` 五包（`contracts`/`core`/`ui-tokens`/`chat-ui`/`mobile`）**0 错误**；Worklet 守卫 **5/5**；核心与回归 Vitest（`core` 19、`C1` 306、`C2` 65、`C3` 220、`C4` 364、TS 对齐集 148 及 `thread-feedback` Retry 回归）全部通过；`expo export:embed` iOS 生产包（4,375 模块，14M）；干净树 `23e38e36` 补丁回放 `git write-tree` 一致且 `build.sh` 静态门禁全过 |

# 历史：阶段 31 同步说明（Build 18，2026-12-12）

**阶段 31（本提交，Build 18）深度解剖 Claude Duet (`1.261208.51`) 并完整落地全栈交互能力、主聊去杂减噪、十大边角体验打磨、原生「🐝 蜂群模式」及记忆页异常修复（严格保留 Stage 29/30 全部成果：`96%` 默认列宽、`87/92/96%` 气泡宽度、400 常规字重、前后台连接器重连、首读重试）**：

① **真·互动式后台任务子线程 `/task`（1:1 对标 Duet）**：新增 [app/task.tsx](apps/mobile/app/task.tsx) 与 [task-subthread-screen.tsx](apps/mobile/components/tasks/task-subthread-screen.tsx)（圆角 `<` / `[≡ 标题 · 进行中]` / `✓` 顶栏、`↻` 刷新、语义清单 `plan` + 去重中文步骤、流中实时插话纠偏与即时一句话确认、结束后继续追问、`"挪给 #专员 >"` 调用真实后端 `threads/transferHelperTask` 转交执行）；主聊内只保留三组 `react-native-svg` 弧线（`╭` / `╮`）[thread-connector-stem.tsx](apps/mobile/components/thread/thread-connector-stem.tsx) 连着极简 `[≡ 任务标题]` 胶囊与绿色 `[☑ #PPT大师 >]` 卡片，点击卡片或 Markdown 内 `[标题](task:<id>)` 深链直入 `/task`。

② **主聊天室去杂减噪 & 引用/已读/折叠回应（`IMG_3464`）**：单聊仅后台任务活跃时收敛到底部不再重复刷屏，顶栏头像下方合并为单一顺滑药丸（`正在处理` / `正在处理 · N 路并行`），彻底本地化 `Fetching/Running` 英文泄漏；[reply-line.tsx](apps/mobile/components/thread/reply-line.tsx) / [failed-send-bubble.tsx](apps/mobile/components/thread/failed-send-bubble.tsx) 改为完整多段缩放引用（超 12 行才提供平滑展开）+ 弧线衔接 + 发出气泡 `已读`/`已送达`；[thread-rows.tsx](apps/mobile/components/thread/thread-rows.tsx) 自动将 Bot 的单 emoji 回复折叠为气泡角标 `👍`；[time-separator.tsx](apps/mobile/components/thread/time-separator.tsx) 采用圆角深浅底时间胶囊。

③ **原生「🐝 蜂群模式」（Swarm Mode）与多蜂总控面板**：输入栏新增一键 `🐝 蜂群` 开关与「保持开启」图钉，群聊/单聊联动服务端 `swarmMode` 并行调度（单轮最高 6 路正交分工），主聊自动聚合为紧凑蜂群汇总胶囊，点击打开 [swarm-board-sheet.tsx](apps/mobile/components/tasks/swarm-board-sheet.tsx) 查看每只蜜蜂实时进度、进入单个 `/task` 或**一键向全部活跃蜜蜂广播纠偏指令**。

④ **Duet 十大边角体验打磨（G1–G10）与记忆页修复（`IMG_3465`）**：
- **G1**：[packages/chat-ui](packages/chat-ui/src/native/links.tsx) 新增 13 个主流站点的内联 `<Svg><Path>` 徽标（GitHub / YouTube / Reddit / X / Figma / Notion / Linear / Slack / Google / Apple / arXiv / Wikipedia / npm）及 `task:` 内部任务链接识别；
- **G2 & G3**：输入栏精简重构并支持「黑白极简」(`monochrome`) Duet 语音键预设（默认开启，可在外观面板切换）；滚动到底按钮升级为 `有 N 条新消息` 智能胶囊；
- **G4 & G6**：顶栏左 `≡` 速切抽屉（[channel-quick-drawer.tsx](apps/mobile/components/thread/channel-quick-drawer.tsx)）＋ 右 `[⊞ | I]` 分段胶囊；[AppConnectCarousel.tsx](apps/mobile/components/cards/AppConnectCarousel.tsx) 升级为圆角方框彩色线描徽标＋连接引导；
- **G5 & G7 & G8 & G9 & G10**：全端密钥自动脱敏点击预览（[secret-key-mask.ts](packages/core/src/security/secret-key-mask.ts)、气泡与账号页）、`1/N` 审批队列指示与「拒绝并附言」、Make 预览 WebView 点选 DOM 元素精准微调、[💻] 可拖拽悬浮画中画窗口与隐私遮帘（[computer-pip-overlay.tsx](apps/mobile/components/computer/computer-pip-overlay.tsx)），以及账号页同义词检索与记忆页（[(settings)/memory.tsx](apps/mobile/app/(settings)/memory.tsx)）分块容错加载（配合服务端恢复 `memory/*` RPC 消除 `MEMORY.md`/`TEAM.md` 上方红字报错）。

## 阶段 31 交付（Build 18）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage31-20261212.patch`（累积二进制补丁，含 Stage 1–30 全部内容与 Stage 31 全套改造，基于上游 `23e38e36`） |
| 基准与构建号 | 官方 `elie222/rakazo` @ `23e38e36`，`ios.buildNumber`: `"17"` → `"18"`，`st31src` tree `54d6a56d8dfb14c7acfd89668ae3a0abcbc30395` |
| 检查与测试 | `biome check` 76 改动文件 **0 错误**（`.tsx` 零硬编码 hex）；`tsrs --noEmit` 五包（`contracts`/`core`/`ui-tokens`/`chat-ui`/`mobile`）**0 错误**；Worklet 守卫 5/5 + 无动态 RN 导入；关联 Vitest **114 文件 / 2,111/2,111 通过**；`expo export:embed` iOS 生产包（4,377 模块，14M）`asyncRequire("react-native") = 0`；干净树补丁回放 `git write-tree` 一致且 `build.sh` 静态门禁全过 |

# 历史：阶段 30 同步说明（2026-12-12）

**阶段 30（本提交，Build 17）把 Bot 气泡与卡片从 Stage 29 的 `87%` 恢复为默认 `96%` 满宽（Stage 29 收窄后右边空出一条，用户明确不喜欢），并在「设置 → 通用 → 聊天外观」面板新增「气泡宽度」三档，选完聊天里的气泡与卡片即时跟着变**：

① **默认列宽恢复 `96%`**：[message-row-layout.ts](apps/mobile/lib/messages/message-row-layout.ts) 的 `MESSAGE_COLUMN_SHARE` 由 `"87%"` 恢复 `"96%"`，Bot 气泡、选择卡/卡片列与文件卡的默认列宽一起回到满宽，不再在右侧留出空白；

② **新增「气泡宽度」外观选项**：新建 [chat-bubble-width.ts](apps/mobile/lib/appearance/chat-bubble-width.ts)，定义 `CHAT_BUBBLE_WIDTHS = [87, 92, 96]`、默认 `96` 与 `bubbleColumnShare()` / `bubbleColumnRatio()`；`ChatAppearance` 增加 `bubbleWidth` 字段并纳入 `normalizeChatAppearance`（旧记录、非法值一律回落 `96`）与 `resetChatAppearance`，`chatBubbleShare()` 供各渲染点读取；[message-row.tsx](apps/mobile/components/thread/message-row.tsx)（气泡与选择卡）、[VoiceChatCard.tsx](apps/mobile/components/calls/VoiceChatCard.tsx)、[failed-send-bubble.tsx](apps/mobile/components/thread/failed-send-bubble.tsx) 都订阅 `useChatAppearance()`，改档立刻重排，无需重进对话；

③ **面板与实时预览**：[appearance.tsx](apps/mobile/app/(settings)/appearance.tsx) 在「字重」下面新增「气泡宽度」分段控件（`87% 留白` / `92% 适中` / `96% 宽`，中文字面量、零硬编码色值），顶部预览里的 Bot 气泡按所选宽度收放，与聊天内的效果一致；

④ **单测**：`chat-appearance.test.ts` 12 → 14 例（默认 `96`、`87/92` 保留、非法值回落、保存与重置、`chatBubbleShare`），`message-row-layout.test.ts` 3 → 6 例（`96%` 默认、`87/92` 收窄、文件卡与菜单宽度同宽、用户气泡恒 `84%`）；`ios.buildNumber` `16` → `17`。

## 阶段 30 交付（本提交）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage30-20261211.patch`（累积二进制补丁，含 Stage 1–29 全部内容与 Stage 30 的气泡宽度改动） |
| 基准 | 官方 `elie222/rakazo` @ `23e38e36` |
| 检查与测试 | `biome check` 改动 9 文件 **0 错误**（新面板零硬编码 hex）；`tsc --noEmit` `apps/mobile` + `packages/chat-ui` **0 错误**；关联 Vitest **63/63**（`chat-appearance` 14、`message-row-layout` 6、`phone-connector-socket` 21、`thread-foreground` 19、`app-font` 3）＋ `packages/chat-ui` **316/316**；补丁回放树 `git write-tree` = 测试树 `78c1a75b` |

# 历史：阶段 29 同步说明（2026-12-11）

# 客户端同步官方 main：阶段 29（Build 16，2026-12-11）

**阶段 29（本提交，Build 16）修好两条真机 Bug——手机连接器切后台后再回前台不重连、5G 唤醒后首次读对话直接弹「无法刷新」——并把全 Bot 的聊天外观统一成 Claude Duet 的一套冷暖配色，新增「设置 → 通用 → 聊天外观」实时调节面板**：

① **手机连接器切回前台强检重连（`PhoneConnectorSocket`）**：根因是 `resumePhoneConnectorSocket()` 只走 `refresh()`，而 `refresh()` 仅在 `this.stopped` 为真时才 `start()`；App 首次连上后 `stopped` 一直是 `false`，iOS 挂起进程杀掉底层 WebSocket 却不会把 close 送到 JS，于是回前台后「看起来连着、实际是死的」，`user_device_connections` 没有在线行，Bot 调 `iphone_connector` 全在 50–100 ms 内报「iPhone 没连上」。现在 [phone-connector-socket.ts](apps/mobile/lib/phone-connector-socket.ts) 增加 `resume({ fromBackground })`、`suspend()` 与连接代次（`generation`）守卫：从后台回来一律丢弃旧 socket / 退避定时器、`attempt` 归零并立刻重拨；其它 resume 遇到「没连上、已死、正在退避」或静默超过服务端 25 s 心跳×3（`SOCKET_STALE_MS = 75 s`）的 socket 也当场重拨，健康的 socket 不动；`AppState` 转入 `background` 时调用 `suspendPhoneConnectorSocket()` 主动交还连接，服务端立刻把手机标成离线而不是留一条死占位。[app/_layout.tsx](apps/mobile/app/_layout.tsx) 在 `useAppForeground` 与 `useAppResume` 两处接上。

② **5G 唤醒后首次读对话自动重试一次（`thread-live.ts`）**：21:33 切回前台打开对话时，休眠后的旧 HTTP/2 连接（`port 27027`）刚被拆掉，`refresh()` 只发一次就 `setError`，弹「无法刷新。正在显示上次加载的消息。」，而 3 秒后新端口（`27254`）建好就正常了。现在进对话/恢复时的首次 `refresh()` 与搜索跳转的 `rpc("threads/get")` 一起走 `openingRead()`：只有 `isRetryableError` 为真且未被取消时，等 `OPENING_RETRY_MS = 600 ms` 再问一次；第一次重试成功不弹黄条，两次都失败才报错，服务端明确答复的 4xx 不再重问。

③ **全 Bot 统一 Duet 配色、400 字重、87% 气泡与底部渐变遮罩（`IMG_3442` / `IMG_3443`）**：
- 用户气泡不再随 Bot 头像/主题变色（开发助理灰、小猪包棕），[thread-screen.tsx](apps/mobile/components/thread/thread-screen.tsx) 统一读新的外观记录 `resolveUserBubble()`，单聊和群聊都用 Claude Duet 的暖赤陶（浅色 `#F5D8C6`、深色 `#4A3328`），自选色时按对比度自动取黑/白字；
- 实时语音键同理由 `resolveVoiceButton()` 取色（默认跟随气泡色），不再按 Bot `tint` 变紫/变黄，[thread-composer.tsx](apps/mobile/components/composer/thread-composer.tsx) 里删掉了 `botColor` 这条取色链；
- 正文字重从 Stage 25 的 `500` Medium 降回 `400` 常规（中文回落 `PingFangSC-Regular`），`ChatProseWeightContext` 默认 `"400"`，并新增 `ChatProseMetricsContext`（字号/行高/文字色）供设置面板实时驱动；
- Bot 气泡列宽 `96%` → `87%`（[message-row-layout.ts](apps/mobile/lib/messages/message-row-layout.ts)），右侧留出与 Duet 一致的呼吸空白；
- 底部 `ThreadEdgeFade` 最后一段改为 `tokens.background` 全不透明，并由 [thread-composer-dock.tsx](apps/mobile/components/thread/thread-composer-dock.tsx) 按整个输入栏 + 工作栏的实测高度铺满，滚动消息在底部干净隐没，不再与三栏胶囊叠字。

④ **新增「设置 → 通用 → 聊天外观」实时面板（`(settings)/appearance.tsx`）**：顶部一段「Bot 气泡 + 你的气泡 + 实时语音键」实时预览；可调 **字号 14/15/16/17/18 pt（默认 16，行高按 3:2 缩放）**、**字重 300 细 / 400 常规 / 500 中等 / 600 半粗 / 700 粗体（默认 400）**、**文字颜色（默认随主题 + 4 个预设 + HEX）**、**你的气泡颜色（默认 Duet 暖赤陶 + 5 个预设 + HEX）**、**语音键颜色（默认跟随气泡色，可关闭后单选或填 HEX）**，以及**恢复默认**；全部存本机 `expo-secure-store`（`rakazo.chat-appearance`），一处改动所有 Bot 立刻同刷。通用页原来的「字体字重」分段升级为同一套 5 档并直接写这条记录（同时把 App 其它界面映射到粗粒度的 细/标准/粗），不会出现两套互相打架的字重状态。

## 阶段 29 交付（本提交）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage29-20261211.patch`（累积二进制补丁，含 Stage 1–28 全部内容与 Stage 29 全部前端/共享层改动） |
| 基准 | 官方 `elie222/rakazo` @ `23e38e36` |
| 检查与测试 | `biome check` 19 文件 **0 错误**（新增面板零硬编码 hex，色值全部来自 `ui-tokens` 语义 token 或用户输入）；`tsc --noEmit` `apps/mobile` + `packages/chat-ui` **0 错误**；关联 Vitest **374/374 通过**（`chat-appearance` 12、`phone-connector-socket` 21、`thread-foreground` 19、`app-font` 3、`message-row-layout` 3、`packages/chat-ui` 316）；`expo export:embed` 生产 Bundle（4369 模块）`asyncRequire("react-native") = 0` |

# 历史：阶段 26 同步说明（2026-12-11）

# 客户端同步官方 main：阶段 26（Build 13，2026-12-11）

**阶段 26（本提交，Build 13）修复深色切换浅色首页残留黑底 Bug（`IMG_3426`），并完整移植 Claude Duet 1.261208.51 的对话任务卡片流（`IMG_3427`）与三栏原生工作台 / 7 类创作工作室（`IMG_3428`），全面对齐服务端 `local-20261211up44`**：
① **修复深色→浅色模式首页黑块 Bug（`IMG_3426`）**：修复 [native-inbox-list.ios.tsx](apps/mobile/components/inbox/native-inbox-list.ios.tsx) 中 `baseRowModifiers` `useMemo` 漏传主题依赖（`appearance`、`tokens.background`）且 `HEADER_KEY` 容器未随外观重刷导致 `小猪包` 顶行仍绘制 `#141414` 黑底的问题，并在 [home-hero-body.tsx](apps/mobile/components/home-hero-body.tsx) 显式绑定 `tokens.background` / `native.page`，补齐 `native-inbox-list.test.tsx` 暗→亮重绘回归单测与全局浅深背景包装器审计（`(settings)/_layout.tsx`）；
② **Duet 对话流、回应胶囊与水平任务推荐轮播（`IMG_3427`）**：更新 [avatar-packs.ts](apps/mobile/lib/bots/avatar-packs.ts) 与 `thread-screen.tsx` 默认用户气泡为暖蜜桃赤陶色系；升级 [reaction-pill.tsx](apps/mobile/components/thread/reaction-pill.tsx) 为气泡右下角 `-7pt` 重叠浮层胶囊（发丝边框与柔影）；重构 [unread-divider.tsx](apps/mobile/components/thread/unread-divider.tsx) 为 `react-native-svg` 赤陶色正弦波浪线 +「新回复」分割线；抽出共享授权 Hook `use-app-connect.ts`，新增水平滑动任务卡片组件 [AppConnectCarousel.tsx](apps/mobile/components/cards/AppConnectCarousel.tsx)（支持未连接 `[连接]` 授权后自动触发 `starterPrompt`，已连接 `[✓ 试试]` 一键直接跑任务）并接入 `message-bubble.tsx`；
③ **原地三栏工作台、任务发现与 7 类「创建」速选菜单（`IMG_3428`）**：升级 [thread-workspace-bar.tsx](apps/mobile/components/thread/thread-workspace-bar.tsx) 在线程内原地切换「对话 / 任务 / 创建」与右侧附件按钮；新增 [thread-tasks-pane.tsx](apps/mobile/components/thread/thread-tasks-pane.tsx)（「有什么工作可以交给我来分担？」→ `[给我看看]` 调用服务端 `onboarding/findStarterTasks` RPC 后平滑切回对话流）；新增 [thread-make-pane.tsx](apps/mobile/components/thread/thread-make-pane.tsx) 与 `make-studio.ts`，展示按 `@rakazo/contracts` `MAKE_ARTIFACT_KINDS` 分类的 Page 画廊、磨砂遮罩右下角 `+`/`×` 展开的 7 项彩色胶囊菜单（`白板 / 设计 / 数据 / 表格 / 演示文稿 / 文档 / 网页`）及带灵感模板的 `MakePromptSheet`；`ios.buildNumber` `12` → `13`。

## 阶段 26 交付（本提交）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage26-20261211.patch`（累积二进制补丁，含 Stage 1–25 全部内容与 Stage 26 全套前端/共享契约更新） |
| 基准 | 官方 `elie222/rakazo` @ `23e38e36` |
| 检查与测试 | `biome check` 30 文件 **0 错误**（`.tsx` 零硬编码 hex 色值）；`tsrs --noEmit` 五包（`contracts`/`core`/`ui-tokens`/`chat-ui`/`mobile`）**0 错误**；11 组关联 Vitest 套件 **170/170 通过**（`appearance` 99、`pages` 7、`provider-ids` 7、`app-connect` 6、`native-inbox-list` 1、`avatar-packs` 5、`unread-divider` 2、`app-connect-carousel` 1、`make-studio` 2、`use-paged-pages` 7、`ask-card` 33）；`expo export:embed` 生产 Bundle（4362 模块）`asyncRequire("react-native") = 0` |

# 历史：阶段 25 同步说明（2026-12-11）

**阶段 25（本提交，Build 12）引入 Claude Duet 级排版阅读体验、深色模式通体融合顶栏、全宽气泡与快捷回复/底部工作栏**：
① **Duet 字体完整移植与中文均衡配重**：从桌面/移动排版基准将 `SansStandIn`（`opsz=16, GRAD=0`）切分为 `XVF-Light/Regular/Medium/Semibold/Bold.ttf` 静态五档字重，并配套 `JetBrainsMono` 等宽体（`XVFMono-Regular/Semibold.ttf`）；通过 `ChatProseWeightContext` 与 `app-font.ts` 将正文字号调为 `16pt / 24pt`、默认 `500` Medium（中文同步回落 `PingFangSC-Medium`，粗体取克制 `600` Semibold）；
② **浅色阅读质感与消除右侧大块留白**：`lightTokens` 改为暖纸米白底（`#F9F8F6`）、柔石气泡（`#EFECE7`）、卡片（`#EAE8E3`）与炭墨文字（`#1A1918`）；收紧 `THREAD_COLUMN_GUTTER = 15`，并将 Bot 气泡与卡片列宽延展至 `96%`（用户气泡保留 `84%` 右对齐胶囊，内边距 `15pt × 11pt`，圆角 `18pt`）；
③ **深色模式顶栏去灰融合**：将 `use-home-header.tsx` 与 `glass-title.ios.tsx` 设为 `headerBlurEffect: "none"` + `headerShadowVisible: false`，并在首页新增纯背景色 `HomeTopBarBand` 渐变与统一 `chat-header-frost.tsx` 纯底色渐变遮罩，消除深色首页小猪包头顶与聊天顶栏的浅灰横带割裂感；
④ **上下文快捷回复胶囊与底部自动隐藏工作栏**：新增 `quick-replies.ts` 与 `QuickReplyPills`（最新已定稿 Bot 提问消息下方自动显示 `↳ 好的 / ↳ 不用了 / ↳ 暂时不用` 等一键回复胶囊，点击直接发出且不清空输入草稿）；新增 `ThreadWorkspaceBar`（键盘收起且非通话态自动挂在输入栏下方，一键切换「对话 / 任务看板 / 页面与文档 / 云电脑或群文件」）；`ios.buildNumber` `11` → `12`。

## 阶段 25 交付（本提交）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage25-20261211.patch`（累积二进制补丁，含 Stage 1–24 全部内容与 Stage 25 XVF/XVFMono 字体资产） |
| 基准 | 官方 `elie222/rakazo` @ `23e38e36` |
| 检查与测试 | `@rakazo/ui-tokens` Vitest **100/100**，`@rakazo/chat-ui` Vitest **316/316**，移动端 8 组关联套件 **84/84**（`quick-replies`、`message-row-layout`、`message-presentation`、`app-font`、`color`、`native-switch-compose`、`chat-header-frost`、`ask-card`）；`tsc --noEmit` 三包 **0 错误**；`biome check` **0 错误**；`expo export:embed` 生产 Bundle（4356 模块）`asyncRequire("react-native") = 0` |

# 历史：阶段 23 / 24 同步说明（2026-12-11）

本分支 `feat/sync-upstream-20261205` 把 iOS 客户端从「官方 2026-11-14 + 本地全量补丁」改为
「官方 main + 分批迁回的补丁」。阶段 2 把全部定制迁完；阶段 3 是服务端三期 `local-20261205up4`
上线后对客户端的 7 项修复；阶段 4 是他装上阶段 3 后逐屏反馈的 6 处打磨；阶段 5 是头栏磨砂与
小笔电；阶段 6 是 `up12` 服务端要手机配合的 6 件事；阶段 7 是装上阶段 6 后仍坏的 5 处；阶段 8
是对 `up16` 服务端的适配（回复默认边写边显示、三个新助手工具在手机上认得、助手推进一步立刻
出现在工作行和后台面板里）；阶段 9 把场景模型槽位补回模型页（`scenario:fast` 快速解答 /
`scenario:code` 代码与分析 / `scenario:heavy` 高难任务，各带自己的思考强度）；阶段 10
把实时语音通话拉到文字聊天同一水准：波形与头像按麦克风自己的 PCM16 包络动，通话卡片按自绘
头栏高度动态停靠、不再被 76 pt 固定高度裁掉，实时字幕固定两行、下面挂可展开滚动的通话记录抽屉，
输入栏空着时拇指区就是静音/挂断，通话中打的纯文字直接注入实时会话而不另起一轮，设备日历在通话
期间保持连着。阶段 10 的内容来自反重力在 114 上完成的分支 `feat/stage8-realtime-voice-ux`
（`da884a7`，对齐服务端 `feat/up19-realtime-voice-ux`），与阶段 9 逐文件三方合并后并存。
**阶段 11 把反重力的卡通头像合进来**：每个 Bot 是一个四态 3D 卡通小人（纯白圆框，
`idle` / `happy` / `think` / `work`，`work` 戴耳机配银色笔电），会呼吸、跳一下、点一下挥手；用户
自己的气泡沾一层头像包的柔和底色；新建 Bot 立刻有头像包，资料页的「换个形象」能当场重画；图标与
启动页换成方案 D（浅色纯白、深色近黑）；设置 → 模型里多一行「头像生成设置」，用来配头像中转的
地址与模型。内容来自反重力的 `feat/stage9-cartoon-avatars`（`6de7faf`，对齐服务端 `up25`/`up26`
的卡通头像），与阶段 10 逐文件三方合并后并存。
**阶段 12 把 up27 的多气泡对话节奏合进来**：Bot 一条已经写完的随口回复，如果由 2–4 段
简短纯文本组成，就画成最多 3 个自然叠放的气泡（内角相接、外侧圆角，像微信里朋友连发几条）；
长段正文、代码块、表格、标题、列表、引用、加粗小标题，以及还在流式输出的回复，仍然是一个气泡。
内容来自反重力同一分支 `feat/stage9-cartoon-avatars` 的最新提交 `5829077`（对齐服务端 `up27` 的
Pickle/Muse 对话节奏），与阶段 11 逐文件三方合并后并存。
**阶段 13 开放相册里的视频**：主人拍板「必须」能直接从系统相册选视频发给 Bot 分析。
「相册」这一项现在同时列出照片与视频（`PHPickerFilter.any(of: [.images, .videos])`）；选中的视频
由原生模块把 provider 的文件原样拷出来——相机写的 HEVC `.mov` 仍是 `.mov`，不转码、不解码、不
经过 `prepareImageAttachment`——再按文件上传，大视频留在磁盘上分片流式发送。Live Photo 仍按照片
发（它同时注册了图片和配对视频，界面显示的一直是那张图）。旧二进制（经 OTA 拿到新 JS）没有
`pickMedia`，会自动退回只选照片，不会报错。
**阶段 14 把 iOS 系统分享菜单（任意文件分享 + 顶部常用 Bot 推荐）接通到客户端**。
**阶段 15 绕开编译期 `Paths.appleSharedContainers` 并放开全类型 `SUBQUERY` 分享激活规则**。
**阶段 16**把单包名证书无 `.appex` / 无 App Group 的「用 Bot 打开（`file://`）」与扩展双通道焊死（原生 `AppDelegateSubscriber` 拦截 + `Documents/Inbox` 扫描 + `_layout.tsx` `Linking` 监听 + 剪贴板兜底），实机已可稳定进入 `/share` 选人页。
**阶段 17**根治了「选人页能进、但附件/文字没有附进输入框」的最后 1 个 Bug（`useIncomingShareImport` 自取消死循环 + 上传上限依赖稳定 + `incoming-share.ts` 竞态加固），真机实测通过。
**阶段 18（本提交，对齐服务端 `up31`）一次解决三件事**：
① **前后台模型与思考度双端统一**：Bot 设置页（`bot-settings.tsx` + `bot-model.tsx`）与聊天输入框模型弹窗（`chat-model.tsx`）现在都支持直接设置**前台模型 + 前台思考度**与**后台模型 + 后台思考度**（聊天框弹窗顶部新增 `前台对话 | 后台任务` 分段切换；Bot 设置页与聊天框弹窗统一展示明确的默认值文案 `默认（中）` 而不是含糊的 `默认`，后台模型选「自动（跟随全局场景）」时回退全局场景路由，显式指定后由服务端 `up31` 严格按该模型/连接/思考度运行，保存后立即同步并失效 React Query `bots/get` 缓存，两处显示与生效完全一致）；
② **输入框占位符与模型芯片防重叠**：`thread-composer.tsx` 外层容器补 `minWidth: 0, overflow: "hidden"`、无已选技能时输入框 `minWidth: 0`、`composer-placeholder` 补 `end: 4`、`MODEL_CHIP_MAX_WIDTH` 收紧至 `168`，根治 `给 影像大` 与模型图标重叠；
③ **iOS 系统分享顶部常用 Bot 头像推荐修复**：根因是 3D 卡通头像为 `.webp`，原生 `UIImage(contentsOfFile:)` 在 iOS 上返回 `nil`（无通讯录条目且 `INImage == nil` 时 iOS 会静默丢弃顶部推荐），且单聊 `INSendMessageIntent` 误带了 `speakableGroupName`。现改用 `ImageIO`（`CGImageSourceCreateWithURL` + `CGImageSourceCreateThumbnailAtIndex`）原生解码 `.webp` 并合成 128×128 白底 PNG（带非空首字圆形兜底），单聊改为 `speakableGroupName: nil` + `forParameterNamed: \.recipients` + `isMe: false` + `groupIdentifier`，并在 `/share` 选人及 `ShareIntoViewController` 扩展侧双向 `donate`。
**阶段 19（本提交）让分享菜单顶部常用 Bot 在主人的重签真机上「看得见原因」**：主人实测 Safari 能分享网页给 Bot（扩展在且能用），
系统顶部也有抖音群等其他 App 的推荐，Bot 的 Siri 设置全开，但 Bot 的 Siri 页没有「共享时显示」开关、顶部从不出现 Bot——说明 iOS
从未收下我们的登记。代码与 CI 产物逐项核对无误（`IntentsSupported`、`NSUserActivityTypes`、原生与 JS 捐赠代码都在、OTA 返回 204
不覆盖），剩下的只能在真机上看 iOS 的回答，因此：
① 登记改用苹果文档《Supporting suggestions in your app's share extension》的会话写法：`speakableGroupName` 用 Bot 名、3D 头像绑定
`\.speakableGroupName`，Bot 同时作为收件人（`serviceName: nil`）；
② 每次登记的结果与 iOS 返回的确切错误（`domain code: 描述`）写进 `UserDefaults`（最近 30 条）；
③ 分享扩展 `Info.plist` 也声明 `NSUserActivityTypes = [INSendMessageIntent]`（扩展点开推荐时的二次登记要求）；
④ `/share` 选人页登记时带上 Bot 的 3D 头像（阶段 18 会把头像覆盖成蓝底首字母）；
⑤ 新增 设置 → 通用 → **分享推荐（顶部常用 Bot）**：逐项显示分享扩展、扩展 `IntentsSupported`、App `NSUserActivityTypes`、
登记结果四个条件，列出主 App 与各扩展**实际被重签工具写入的签名权限**、描述文件（名称/团队/到期/权限）与登记日志，一键「立即登记
全部 Bot」（逐个带 3D 头像登记并回报 iOS 的回答）与「复制诊断信息」；
⑥ `ios.buildNumber` 5 → 6，便于在诊断页确认装的是新包。
**阶段 20（本提交，配套服务端 `up34`）打磨聊天交互质感、3D 头像细节与后台可靠性**：
① **报错卡片重试一致性与发送体验**：报错详情弹窗按 `visibleRetry` 与通知条对齐（可重试报错不再漏按钮）；用户点击发送后 1.8 秒内抑制冗余的“开始思考”二次触感反馈；离线待发队列消息显示温和的`等待网络，恢复后自动发送`状态而非刺眼红字；
② **首帧零闪烁与稳态头栏**：`useAvatarPack` 优先按路由 `botId ?? currentBot?.id` 即刻读取 3D 头像包与用户气泡柔色；`headerLayout` 按布尔工作态依赖记忆，消除状态文案切换时的冗余重算，动态计时刷新由 1s 放宽至 5s；
③ **更丰富的 3D 头像表情与多气泡入场动效**：`avatarPoseForStage` 区分对话与后台运行态（`thinking` 后台用 `work`、前台用 `think`，`listening`/`speaking`/`done` 展示 `happy`，失败保留专注神情，`backgroundOnly` 完成状态保持 2.4s）；实时多气泡连发（`6s` 内、第 2 条起）增加轻量 `180ms` 渐显微上浮节奏；
④ **收件箱实时进度与锁屏灵动岛防残留**：`Inbox` 列表订阅 `mobileLogoAvatarActivity`，后台活跃任务实时显示 `正在思考…` / `正在查资料…` / `正在回复…` / `正在操作电脑…`；`RakazoWorkActivities` 为本地灵动岛卡片写入 30 分钟 `staleDate`，`useWorkActivityCard` 增加 `focused` 护栏并恢复 `endUnfollowedWorkActivity` 防旧请求误关，App 回到前台自动清理超过 20 分钟的残留本地卡片；`ios.buildNumber` 6 → 7。
**阶段 21 把全部 3D 卡通头像升级为 120Hz 全天候灵动酷炫舞台**：
① **告别“静图”——五幕循环自主演绎与错峰律动**：新增 UI 线程纯 worklet 编舞引擎 `apps/mobile/lib/bots/character-choreography.ts`，即使处于 `idle` 静止期，每个头像也在 14 秒五幕周期里丝滑轮播多套 3D 动作与微弹跳（不再卡死在 `idle.webp`），并按 `botId` 自动分配确定性相位偏移（`phaseOffset`），列表与顶栏群像绝不同步齐动；通过 `CHARACTER_IMAGE_ZOOM = 1.14` 与底部锚点约束确保半身袍服旋转跳动时不露平底边；
② **14 个 Bot 专属原型与炫酷 SVG 特效层**：`resolveCharacterProfile` 为现网全部 14 个 Bot（`小猪包`、`开发助理`、`小说写手`、`PPT大师`、`占卜师`、`生活助理`、`刷题教练`、`备忘录`、`运维助理`、`做饭教练`、`中奖大师`、`邮件大师`、`验模员`、`影像大师`）及兜底 Bot 匹配各自专属动作节奏（黑客切屏、`Lissajous` 零重力漂浮、侦探窥探、机械棘轮、颠勺弧线等）；新增 `apps/mobile/components/bots/character-vfx.tsx`（`SvgXml` 绘制，全 UI 线程驱动），为 `>=26pt` 头像配备持续旋转能量环、`>=40pt` 头像配备双侧 2.5D 视差漂浮招牌道具徽章（避开顶部未读红点与底部名字胶囊）；
③ **全链路信号打通与三段式点击连招**：`avatar-packs.ts` 在本地 `index.json` 持久化 `character` 描述；`AnimatedBotAvatar` 与 `BotAvatar` 完整透传 `name`、`chief`、`stageState`、`backgroundOnly`、`level` 与 `live={motion !== "static"}`，覆盖聊天顶栏、语音通话卡、收件箱列表、置顶磁贴、资料页（支持 3 段式点击连招炫技：`happy` 双连跳 → `work` 戴耳机搓碟 → `think→happy` 灵光乍现缩放）、搜索与设置；`ios.buildNumber` 7 → 8。
**阶段 22（本提交，对齐服务端 `up40` + `up41`）安全合入官方 `#8021..#8485` 增量升级同时 100% 完整保留 Stage 1–21 全部本地定制与 `23e38e36` 原生锁文件基座**：
① **MCP 直连预设与技能工坊双端对齐 `up41`**：合入 `contracts`/`core`（`#7961`/`#8048`/`#8336`/`#8337`/`#8359`/`#8400`/`#8453`/`#8483`，保留 `savedPluginParts` 与 `FEATURED_CJK_ALIASES`）及移动端 `integrations.tsx`、`skills.tsx`、`mcp-server`、`plugin`、`AppConnectCard`，将官方远程 MCP 预设/OAuth 检查/自定义认证输入/插件图标无缝融入 Stage 16–20 自定义分组布局（完整保留 `IphoneConnectorGroup`、`integrations-cache`、`ConnectAppRow`、`BottomFade`）；
② **A 类界面/键盘/布局与顶栏保存统一**：合入 `#8391`（新增原生 `RakazoSheetLayoutSubscriber.swift` 与表单避让）、`#8401`（`model-connection` / `model-settings` / `bot-settings` / `group-settings` 统一 `useScreenHeader` 顶栏保存，同时保留 Stage 18 后台模型与思考度控制及 Stage 11 无 Icon set 约束）、`#8374`（空输入栏高度重置，保留 `ModelChip` 与 `useKeyboardLift`）、`#7832` 消息菜单补 `Copy id`（保留「这轮用到的记忆」）、`#7986`/`#8113`/`#8120`/`#8181`/`#8206`/`#8335`/`#8362`；
③ **B 类性能优化、断点续传、语音倍速与测试补强**：合入 `#7714`/`#7843`（`core` + `CallCard` 语音播放倍速 `SpeechRateButton` + `voice.ts` `CLIP_START_MS = 3_000` 看门狗）、`#8039` 流式字节上限、`#8071` 消息渠道、`#8445` 会话令牌与连接层简化、`#8458`/`#8468` 热路径渲染保留（`thread-rows` `retainThreadItem`、`thread-live` `progressFrame` 节流与 `unsubscribeNetwork` 重连）、`#8485` 本地存档游标断点续传（`savedReady` 等待与 `awayMs` 校准并存）；补齐 `addedMcpEndpoints(sources, mcpServers)` 调用与 `useCallback` 导入，并递增 `ios.buildNumber` 8 → 9。
**阶段 23（本提交，对齐服务端 `up42`）全面修复推送锁屏老头像 Bug（`IMG_3419`），并彻底打磨群聊全链路体验与 P0 Bug**：
① **推送锁屏 3D 卡通头像修复**：`NotificationService.swift` 扩展 `maxAvatarCharacters = 4096` 并按 `App Group Cache -> payload["sender"]["avatarLarge"] ?? avatar` 优先级加载 3D 头像（通过 `intent.setImage(image, forParameterNamed: \.sender)` 注入通讯通知）；`RakazoShareBridge.swift`、`avatar-packs.ts` 与 `RakazoIncomingCalls.swift` 同步将本地 3D 头像缓存到 App Group `Library/Caches/rakazo-push-avatars/<safeBotId>.png`，即使服务端不附带头像也能优先呈现高分辨率 3D 头像；配套 `up42` 服务端使用 `sharp` 将 `BotAvatarPack.idle` WebP 合成为白底圆角 mozjpeg 随推送下发；
② **8 项群聊 P0 问题彻底根治**：多 Bot 并发流式气泡严格保序（`thread.progress` 就地更新且正式消息始终落在 `progress:*` 之上）、群组 `@` 选择器完整透传 `groupMemberBotIds` / `groupMemberNames` / `description` 与主理人/成员标签、群聊后台助手卡片支持 `groupId` 一键停止、`handoff` 不再吞并同消息其他内容块并升级为双 3D 头像交接卡片 `HandoffRelayCard`、群聊灵动岛初始化标题不再为空、群 `threadSnapshot` 通过 `failedRuns` 保留各成员报错而不被兄弟成员完成覆盖、修复 `ActivityMark` 标签与头像错位并放开群内 `botComposing` 写作态；
③ **灵动 3D 群聊舞台与极简高效协作交互**：群头栏 `GroupSeats` 在雕刻槽位中直接渲染动态 3D 头像与工作态绿色激活环，群内开放 `LedgerPanel` 与 `TaskStepsSheet`；消息行渲染 `24pt` 3D 头像（点击直达单聊、长按快捷 `@提及`）与 3 分钟说话人气泡聚类；composer 上方新增横向快捷 `@成员` / `@所有人` 胶囊条与 `@` 选择器 `24` 行可滚动展开、发送预览栏精准提示「仅唤醒 @BotName」；`new-group.tsx` 与 `group-settings.tsx` 支持 `智能协作` / `主理人统筹` / `全员圆桌`（`replyPolicy`）、`完成时推送通知`（`notifyOnFinish`）、`设为主理人`、`清空群聊记录`、`复制群聊` 与 `归档群聊`；系统分享页 `/share` 与收件箱 `GroupRow` 同步补齐群协作摘要与静音标识；`ios.buildNumber` `9` → `10`。
`build.sh` 只应用 `client-stage23-20261211.patch` 一个补丁（阶段 22 的补丁文件随之删除，内容已并入）。

## 阶段 23 交付（本提交）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage23-20261211.patch`（8.9 MB；阶段 22 全部内容 + 阶段 23 群聊极致体验与 3D 推送头像） |
| 基准 | 官方 `elie222/rakazo` @ `23e38e36`（`apps/mobile/package.json`、`pnpm-lock.yaml` 与 stage22 相比 0 字节变化） |
| 配套服务端 | `up42`（`local-20261211up42r2` @ `a5f6dbc0e`：智能群聊路由、`replyPolicy`/`notifyOnFinish`、`failedRuns`/`compactionNotice` 群快照、WebP->mozjpeg 3D 推送头像） |
| 改动文件 | 41 个（相对 stage 22，+1,658 / -227 行，`ios.buildNumber` `"9"` -> `"10"`） |
| 检查与测试 | **19 组核心 Vitest 套件（538/538 用例）全过**（含 `thread-snapshot-events` 103/103、`group-mentions` 104/104、`composer-mentions` 32/32、`ledger-tasks` 29/29、`thread-composer` 94/94、`group-seats-view` 5/5、`group-settings` 8/8、`new-group` 24/24、`bot-member-picker` 12/12、`inbox-render` 35/35、`inbox-swipe` 21/21、`use-inbox-chat-actions` 38/38、`share-route` 9/9、`thread-warmup` 6/6、`with-agent-notifications` 3/3、`avatar-packs` 5/5、`character-choreography` 4/4、`character-avatar` 4/4、`chat-header-hero` 2/2）；41 个改动文件 `biome check` 0 新增错误（仅余 Stage 22 原有 `group-seats.tsx:253,259` 与 `ledger-panel.tsx:253` 4 处既有主题色提示），`tsc --noEmit` 对 `@rakazo/contracts`/`@rakazo/core` 0 错误且 `@rakazo/mobile` 本期改动 0 新增错误（仅余 Stage 22 既有 6 处测试错误），5/5 `WORKLET_GATE_OK`，干净 `23e38e36` 树应用补丁后 `git write-tree` 与源树 `92cef46612b10ddd85d6c1703e7833e802d4fb1f` 逐字节一致，`build.sh` 阶段 1–23 全部静态门禁通过 |

## 阶段 22（已并入阶段 23 补丁，保留供对照）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage22-20261211.patch`（8.8 MB；阶段 21 全部内容 + 阶段 22 官方 `#7714..#8485` 增量融合） |
| 基准 | 官方 `elie222/rakazo` @ `23e38e36`（`apps/mobile/package.json`、`packages/chat-ui/package.json`、`pnpm-lock.yaml`、`pnpm-workspace.yaml`、`patches/` 与 stage21 相比 0 字节变化） |
| 配套服务端 | `up40`（`local-20261211up40` @ `970afa422`）+ `up41`（`local-20261211up41r2` @ `23f57b11b`） |
| 改动/新增文件 | 127 个（相对 stage 21）：同步 `#7714`、`#7832`、`#7843`、`#7961`、`#7986`、`#8037`、`#8039`、`#8048`、`#8071`、`#8113`、`#8120`、`#8162`、`#8165`、`#8181`、`#8206`、`#8335`、`#8336`、`#8337`、`#8359`、`#8362`、`#8374`、`#8391`、`#8400`、`#8401`、`#8445`、`#8453`、`#8458`、`#8468`、`#8483`、`#8485`，并保持 Stage 1–21 定制零回退（`ios.buildNumber` `"8"` -> `"9"`） |
| 检查与测试 | **40 组 Vitest 套件（595/595 用例）全过**：含全部 6 组改动 `@rakazo/core` 套件（`speech-rate` 13/13、`integration-catalog` 7/7、`mcp-app-logos` 6/6、`mcp-oauth-issuers` 2/2、`messaging-providers` 10/10、`response-bytes` 14/14）、全部 13 组 Stage 21 回归套件（`character-choreography`、`character-avatar`、`avatar-packs`、`avatar-stage`、`call-card-keep-awake`、`activity-pacing`、`chat-header-hero`、`inbox-render`、`conversational-bubbles`、`share-suggestions`、`incoming-share-import`、`work-activity`、`thread-attachments`）及 21 组 Stage 22 移动端套件（`voice.test.ts` 72/72、`saved-chats.test.ts` 14/14、`audio-attachment.test.tsx` 7/7、`thread-foreground.test.ts` 15/15、`thread-composer.test.tsx` 94/94、`ask-card` 33/33、`message-context-menu` 8/8、`native-inbox-list` 10/10、`bot-member-picker`、`group-settings` 8/8、`device-preference` 1/1、`attachment-audio` 6/6、`api-live` 19/19、`api` 54/54、`mcp-server-screen` 21/21、`plugin-screen` 8/8、`page-share-screen` 6/6、`pages-screen` 4/4、`messaging-screen`、`team-conversation-screen`、`space-members`）；126 个改动/新增文件 `biome check` 0 错误（仅 1 处上游既有 `vitest.config.ts:46` warning），`tsc --noEmit` 对 `contracts`/`core`/`chat-ui` 0 错误且 `@rakazo/mobile` 本期改动 0 新增错误，5 项 `check-worklet-calls.py` 全过 `WORKLET_GATE_OK`；干净 `23e38e36` 树应用补丁后 `git write-tree` 与源树 `bd6804a9c3111ce8695b1fed6a2a9e233cae6ba5` 逐字节一致，`build.sh` 阶段 1–22 全部静态门禁通过 |

## 阶段 21（已并入阶段 22 补丁，保留供对照）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage21-20261210.patch`（8.5 MB；阶段 20 全部内容 + 阶段 21 全天候 120Hz 14 原型 3D 头像舞台） |
| 基准 | 官方 `elie222/rakazo` @ `23e38e36` |
| 配套服务端 | 无需改动（`up37` 照常） |
| 改动/新增文件 | 10 个（相对 stage 20）：`apps/mobile/app.json`、`apps/mobile/lib/bots/avatar-packs.ts`、`apps/mobile/lib/bots/avatar-packs.test.ts`、`apps/mobile/lib/bots/character-choreography.ts`（新增）、`apps/mobile/lib/bots/character-choreography.test.ts`（新增）、`apps/mobile/components/bots/character-vfx.tsx`（新增）、`apps/mobile/components/bots/character-avatar.tsx`、`apps/mobile/components/bots/character-avatar.test.tsx`、`apps/mobile/components/animated-bot-avatar.tsx`、`apps/mobile/components/bots/bot-avatar.tsx` |
| 检查与测试 | 13 个可运行核心测试集 **108/108 全过**（`character-choreography.test.ts` 4/4 实测 14 现网 Bot 独立原型/相位错峰/五幕动作边界/3 段连招、`character-avatar.test.tsx` 4/4、`avatar-packs.test.ts` 5/5、`avatar-stage.test.tsx` 4/4、`call-card-keep-awake.test.tsx` 7/7、`activity-pacing.test.ts` 10/10、`chat-header-hero.test.tsx` 2/2、`inbox-render.test.tsx` 35/35、`conversational-bubbles.test.ts` 4/4、`share-suggestions.test.ts` 8/8、`incoming-share-import.test.tsx` 3/3、`work-activity.test.ts` 11/11、`thread-attachments.test.tsx` 11/11）；8 个改动/新增 TS/TSX 文件 `biome check` 0 错误（`animated-bot-avatar.tsx` format 0 错误），`@rakazo/mobile` `tsrs --noEmit` 本期改动/新增文件 0 错误（仅余 6 处既有测试错误），5 个 `useAnimatedStyle` worklet 块全部 `WORKLET_GATE_OK`；干净 `23e38e36` 树应用补丁后 `git write-tree` 与源树一致，`build.sh` 阶段 1–21 全部静态门禁通过 |

## 阶段 20（已并入阶段 21 补丁，保留供对照）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage20-20261210.patch`（8.4 MB；阶段 19 全部内容 + 阶段 20 交互打磨与灵动岛/收件箱增强） |
| 基准 | 官方 `elie222/rakazo` @ `23e38e36` |
| 配套服务端 | `up34`（`feat/up34-smarter-humane` @ `9243f04f0`：人格语音锚点、时间/记忆自然化、FrontDesk 单次快搜、模型冷却故障切换、个人专线回退主备、后台心跳保活） |
| 改动文件 | 18 个（相对 stage 19）：`apps/mobile/app.json`、`apps/mobile/app/_layout.tsx`、`apps/mobile/components/animated-bot-avatar.tsx`、`apps/mobile/components/inbox/inbox-rows.tsx`、`apps/mobile/components/inbox/inbox-render.test.tsx`、`apps/mobile/components/thread/failed-send-bubble.tsx`、`apps/mobile/components/thread/header/chat-header-bar.tsx`、`apps/mobile/components/thread/header/chat-header-hero.tsx`、`apps/mobile/components/thread/message-bubble.tsx`、`apps/mobile/components/thread/thread-screen.tsx`、`apps/mobile/lib/activity-pacing.ts`、`apps/mobile/lib/avatar-stage.ts`、`apps/mobile/lib/avatar-stage.test.tsx`、`apps/mobile/lib/bots/avatar-packs.ts`、`apps/mobile/lib/bots/avatar-packs.test.ts`、`apps/mobile/lib/notifications/work-activity.ts`、`apps/mobile/lib/notifications/work-activity.test.ts`、`apps/mobile/modules/rakazo-notifications/ios/RakazoWorkActivities.swift` |
| 检查与测试 | 10 个核心测试集 **92/92 全过**（`conversational-bubbles.test.ts` 4/4、`share-suggestions.test.ts` 8/8、`avatar-packs.test.ts` 4/4、`activity-pacing.test.ts` 10/10、`avatar-stage.test.tsx` 4/4、`incoming-share-import.test.tsx` 3/3、`work-activity.test.ts` 11/11 含恢复 `endUnfollowedWorkActivity`、`thread-attachments.test.tsx` 11/11、`chat-header-hero.test.tsx` 2/2、`inbox-render.test.tsx` 35/35）；9 个纯逻辑/新单测文件 `biome check` 0 错误、`@rakazo/mobile` `tsrs --noEmit` 本期改动文件 0 新增错误（仅余 6 处既有测试错误）；干净 `23e38e36` 树应用补丁后 `git write-tree` 与源树完全一致；`build.sh` 阶段 1–20 全部静态门禁通过 |

## 阶段 19（已并入阶段 20 补丁，保留供对照）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage19-20261210.patch`（阶段 18 全部内容 + 分享推荐诊断与登记修正） |
| 基准 | 官方 `elie222/rakazo` @ `23e38e36` |
| 配套服务端 | 无需改动（`up33` 照常） |
| 改动文件 | 14 个（含 1 个新增）：`apps/mobile/modules/rakazo-notifications/ios/RakazoShareBridge.swift`、`apps/mobile/modules/rakazo-notifications/ios/RakazoIncomingCalls.swift`、`apps/mobile/plugins/with-share-extension.js`、`apps/mobile/plugins/with-share-extension.test.js`、`apps/mobile/lib/composer/share-suggestions.ts`、`apps/mobile/lib/composer/share-suggestions.test.ts`、`apps/mobile/lib/bots/avatar-packs.ts`、`apps/mobile/app/share.tsx`、`apps/mobile/lib/navigation/share-route.test.tsx`、`apps/mobile/app/(settings)/share-suggestions.tsx`（新增）、`apps/mobile/app/(settings)/_layout.tsx`、`apps/mobile/app/(settings)/general.tsx`、`apps/mobile/lib/settings/settings-sheet.ts`、`apps/mobile/app.json` |
| 检查与测试 | 8 个测试集 **96/96 全过**（`share-suggestions.test.ts` 8/8、`share-route.test.tsx` 9/9、`settings-sheet.test.ts` 15/15、`with-share-extension.test.js` 9/9、`incoming-share.test.ts` 31/31、`incoming-share-import.test.tsx` 3/3、`thread-attachments.test.tsx` 11/11、`app-config.test.ts` 10/10）；11 个改动 JS/TS 文件 `biome check` 0 错误；`@rakazo/mobile` `tsrs --noEmit` 本期改动文件 0 错误（仅余 6 处既有测试文件错误，与本期无关）；干净 `23e38e36` 树应用补丁后 `git write-tree` 与源树一致（`35a4f25f`）；`build.sh` 阶段 1–19 全部静态门禁通过 |

## 阶段 18（已并入阶段 19 补丁，保留供对照）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage18-20261209.patch`（702 个文件，含二进制资源；阶段 17 + 前后台模型/思考度双端统一 + 输入框防重叠 + WebP ImageIO 顶部推荐修复） |
| 基准 | 官方 `elie222/rakazo` @ `23e38e36` |
| 配套服务端 | `up31`（`feat/up31-bot-background-model` @ `77dfbc7dc`，新增 `bots.backgroundModelProvider/Id/CredentialId` 并严格尊重显式前后台模型与思考度） |
| 改动文件 | 14 个：`packages/contracts/src/bots/bot.ts`、`packages/core/src/bots/bot-model.ts`、`packages/core/src/bots/bot-model.test.ts`、`apps/mobile/app/bot-model.tsx`、`apps/mobile/app/bot-settings.tsx`、`apps/mobile/app/chat-model.tsx`、`apps/mobile/app/share.tsx`、`apps/mobile/components/composer/composer-model-chip.tsx`、`apps/mobile/components/composer/thread-composer.tsx`、`apps/mobile/lib/navigation/share-route.test.tsx`、`apps/mobile/modules/rakazo-notifications/ios/RakazoNotifications.podspec`、`apps/mobile/modules/rakazo-notifications/ios/RakazoShareBridge.swift`、`apps/mobile/plugins/with-share-extension.js`、`apps/mobile/plugins/with-share-extension.test.js` |
| 检查与测试 | 11 个 JS/TS 文件 `biome check` 0 报错；`@rakazo/contracts` & `@rakazo/core` `tsc --noEmit` 0 报错；`@rakazo/mobile` `tsrs --noEmit` 对本期全部改动文件 0 报错；9 个测试集 **100/100 全过**（`bot-model.test.ts` 14/14、`composer-model.test.ts` 5/5、`incoming-share-import.test.tsx` 3/3、`thread-attachments.test.tsx` 11/11、`incoming-share.test.ts` 31/31、`share-suggestions.test.ts` 3/3、`share-route.test.tsx` 9/9、`settings-sheet.test.ts` 15/15、`with-share-extension.test.js` 9/9）；干净 `23e38e36` 树应用补丁与源树逐文件零差异，`build.sh` 阶段 1–18 全部静态门禁通过 |

## 阶段 17（已并入阶段 18 补丁，保留供对照）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage17-20261209.patch`（702 个文件，含二进制资源；阶段 16 + `useIncomingShareImport` 自取消根治与分享状态机加固） |
| 基准 | 官方 `elie222/rakazo` @ `23e38e36` |
| 改动文件 | 4 个（含 1 个新增）：`apps/mobile/lib/thread/send/thread-attachments.ts`、`apps/mobile/lib/thread/send/thread-attachments.test.tsx`、`apps/mobile/lib/thread/send/incoming-share-import.test.tsx`（新增）、`apps/mobile/lib/composer/incoming-share.ts` |
| 检查与测试 | 5 个改动文件 `biome check` 0 报错；7 个测试文件 **81/81 全过**（`incoming-share-import.test.tsx` 3/3、`thread-attachments.test.tsx` 11/11、`incoming-share.test.ts` 31/31、`share-suggestions.test.ts` 3/3、`settings-sheet.test.ts` 15/15、`share-route.test.tsx` 9/9、`with-share-extension.test.js` 9/9）；干净 `23e38e36` 树应用补丁逐字节一致（`77203557`），`build.sh` 阶段 1–17 全部静态门禁通过 |

## 阶段 16（已并入阶段 17 补丁，保留供对照）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage16-20261209.patch`（701 个文件，含二进制资源；阶段 15 + 原生 `openURL` / `Documents/Inbox` 扫描 / `Linking` 监听 / 无 App Group 剪贴板兜底） |
| 基准 | 官方 `elie222/rakazo` @ `23e38e36` |
| 改动文件 | 8 个：`RakazoShareBridge.swift`、`RakazoIncomingCalls.swift`、`RakazoNotifications.podspec`、`with-share-extension.js`、`with-share-extension.test.js`、`incoming-share.ts`、`incoming-share.test.ts`、`_layout.tsx` |
| 检查与测试 | 11 个 JS/TS 文件 `biome check` 0 报错；5 个测试集 **67/67 全过**；干净 `23e38e36` 树应用补丁逐字节一致（`ddd6f12f`），`build.sh` 阶段 1–16 全部静态门禁通过 |

## 阶段 15（已并入阶段 16 补丁，保留供对照）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage15-20261209.patch`（701 个文件，含二进制资源；阶段 14 + 自签分享全链路根治） |
| 基准 | 官方 `elie222/rakazo` @ `23e38e36` |
| 改动文件 | 10 个：`RakazoShareBridge.swift`、`RakazoIncomingCalls.swift`、`with-share-extension.js`、`with-share-extension.test.js`、`incoming-share.ts`、`incoming-share.test.ts`、`+native-intent.tsx`、`_layout.tsx`、`thread-attachments.ts`、`settings-sheet.test.ts` |
| 检查与测试 | 11 个 JS/TS 文件 `biome check` 0 报错；5 个测试集 **66/66 全过**（新增实测 `Paths.appleSharedContainers = {}` 的重签场景、前台自动捡取、2 分钟冷启动保护、无 App Group 内联 `?text=` 兜底与 `file://` 原生暂存）；干净 `23e38e36` 树应用补丁逐字节一致（`9c2e980c`），`build.sh` 阶段 1–15 全部静态门禁通过 |

## 阶段 14（已并入阶段 15 补丁，保留供对照）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage14-20261209.patch`（701 个文件，含二进制资源；阶段 13 + iOS 分享扩展任意文件与常用 Bot 推荐） |
| 基准 | 官方 `elie222/rakazo` @ `23e38e36`（与阶段 2–13 同一个基准） |
| 改动文件 | 客户端 15 个（含 3 个新增）：`apps/mobile/modules/rakazo-notifications/ios/RakazoShareBridge.swift`（新增）、`apps/mobile/modules/rakazo-notifications/ios/RakazoIncomingCalls.swift`、`apps/mobile/modules/rakazo-notifications/ios/RakazoNotifications.podspec`、`apps/mobile/plugins/with-share-extension.js`、`apps/mobile/plugins/with-share-extension.test.js`、`apps/mobile/app.json`、`apps/mobile/app/share.tsx`、`apps/mobile/app/+native-intent.tsx`、`apps/mobile/lib/composer/incoming-share.ts`、`apps/mobile/lib/composer/incoming-share.test.ts`、`apps/mobile/lib/composer/share-suggestions.ts`（新增）、`apps/mobile/lib/composer/share-suggestions.test.ts`（新增）、`apps/mobile/components/thread/thread-screen.tsx`、`apps/mobile/lib/settings/settings-sheet.ts`、`apps/mobile/lib/settings/settings-sheet.test.ts` |
| 配套服务端 | `up30`（`6585529a2`，槽 B；本阶段只改客户端） |
| 代码检查与类型 | 11 个改动 JS/TS 文件 `biome check` 全 0；`apps/mobile` `tsrs --noEmit` 对本期全部改动/新增文件 0 报错 |
| 测试 | 5 个测试文件 **62/62 全过**：`share-suggestions.test.ts`（3/3）、`incoming-share.test.ts`（26/26，含重签 App Group 解析、顶部推荐 `targetBotId` 直达、`file://` Inbox 直接打开与清理）、`with-share-extension.test.js`（9/9，含实测钉死版本 `expo-sharing@58.0.23` 模板的 `ShareIntoViewController.swift` 补丁及幂等性、`Info.plist` 配置、`rakazobot` 与 `CFBundleDocumentTypes`）、`settings-sheet.test.ts`（15/15）、`share-route.test.tsx`（9/9） |
| 门禁与离线核对 | 补丁在干净 `23e38e36` 树上 `git apply --check --binary` 与实际应用均通过，应用后 `git write-tree` 与源树逐字节一致（`dfbc1ff4`）；`build.sh` 阶段 1–14 全部静态门禁（492 行）一次性通过；并新增 prebuild 后及 `.ipa` 产物级门禁（校验内嵌 `.appex`、`rakazobot`、`public.item`、`IntentsSupported` 与扩展 Swift 补丁） |

## 阶段 13（已并入阶段 14 补丁，保留供对照）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage13-20261209.patch`（692 个文件，含二进制资源；阶段 12 + 相册视频） |
| 基准 | 官方 `elie222/rakazo` @ `23e38e36`（与阶段 2–12 同一个基准） |
| 改动文件 | 客户端 5 个：`apps/mobile/modules/photo-picker/ios/PhotoPickerModule.swift`、`apps/mobile/lib/photo-picker.ts`、`apps/mobile/lib/composer/pick-attachments.ts`、`apps/mobile/lib/composer/pick-attachments-image.test.ts`、`apps/mobile/lib/thread/send/thread-attachments.ts` |
| 配套服务端 | `up28`（`418850935`，槽 B；本阶段只改客户端）。服务端对 `video/mp4`、`video/quicktime` 不拦截：两者都在 `ATTACHMENT_FILE_MIME_TYPES` 里，`validateAttachmentMimeType` 放行；单文件上限取 `MAX_UPLOAD_SIZE_MB`，114 未设置（空）时是硬上限 300 MiB，客户端从 `me/bootstrap` 拿到的就是它；单条附件数默认 4（移动端） |
| 类型检查 | `packages/contracts`、`packages/core`、`packages/i18n` 各 `tsc --noEmit -p` 全 0；`apps/mobile` 本次 3 个改动源码文件及其依赖子图 0（TypeScript 6.0.3，与阶段 9–12 同口径） |
| 测试 | `pick-attachments-image.test.ts` **54/54 全过**（含新增视频 7 例：视频跳过图片准备、60 MiB 视频留盘流式、无文件名按 MIME 命名、app picker 请求视频、旧二进制退回照片、系统相册请求视频；同时修好该文件原有的 6 个陈旧断言：文件名回退按 MIME、keep-original 的 mock 路径、HEIC 转换失败仍保留原文件）；`pick-attachments`、`pick-attachments-drop`、`pick-attachments-native`、`shared-files`、`share-preview`、`thread-attachments` 6 个相关文件 **13 例失败与阶段 12 基线逐条相同**（基线树同样 13 例，本机 `node_modules` 环境既有问题，非本期回归） |
| 门禁 | `build.sh` 阶段 1–13 全部门禁在干净 `23e38e36` + 本补丁的树上通过；新增 8 条视频门禁（`pickMedia`、`.any(of: [.images, .videos])`、`readVideoFile`/`landVideo`/`videoFileTimeout`、`pickPhotos(…, true)`、`mediaTypes: ["images", "videos"]`、`videoExportPreset: Passthrough`、视频分支不调 `prepareImageAttachment`、中文提示含「照片或视频」），7 条反向实测都会拦 |
| 离线核对 | 补丁在干净 `23e38e36` 树上 `git apply --check --binary` 与实际应用均通过，应用后的树与合并树 `git write-tree` 同为 `ca67b645` |

## 阶段 12（已并入阶段 13 补丁，保留供对照）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage12-20261208.patch`（692 个文件，含二进制资源；阶段 11 + 多气泡合并） |
| 基准 | 官方 `elie222/rakazo` @ `23e38e36`（与阶段 2–11 同一个基准） |
| 合并来源 | 反重力 `feat/stage9-cartoon-avatars` @ `5829077`（114 `/root/workspace-rakazo/ios`，父提交 `6de7faf`）；以阶段 11 用的头像树（`23e38e36` + `6de7faf` 补丁 = `da71a36`）为共同祖先做三方合并。相对该祖先，`5829077` 只改 `apps/mobile/components/thread/message-bubble.tsx` 并新增 `apps/mobile/lib/messages/conversational-bubbles.ts` 与其测试；阶段 11 没碰过 `message-bubble.tsx`（两侧同一个 blob `9372495`），所以合并是精确的，没有取舍 |
| 配套服务端 | `up27`（`feat/up27-pickle-soul-and-proactivity` @ `6433176cb`，反重力记录；本阶段只改客户端） |
| 类型检查 | `packages/contracts`、`packages/core`、`packages/i18n` 各 `tsc --noEmit -p` 全 0；`apps/mobile` 本次 3 个改动/新增文件及其依赖子图 0（TypeScript 6.0.3；本机 TypeScript 7 原生编译器在容器 256 线程上限下会崩 `newosproc`，整包 `apps/mobile` 又会被内存上限打断，所以按改动文件子图检查，与阶段 9/10/11 同口径） |
| 测试 | 多气泡 `conversational-bubbles` 4 例全过；头像 4 个文件 8 例仍全过（连同多气泡 4 文件 12 例）；i18n 13 个文件 98 例全过；回归 33 个文件 313 例中 **309 过、4 失败**（`logo-avatar-clock` 4 例计时），另有 8 个文件本机 `node_modules` 缺模块/语法不符而起不来（`expo`、`react-native-reanimated`、RN mock 的 `findNodeHandle`），其中 4 个线程组件测试已在阶段 11 树上单独复跑，**逐条同样失败**；模型页 UI `model-settings` 43/49，失败 6 例与阶段 9–11 记录的既有失败相同 |
| 离线核对 | 补丁在干净 `23e38e36` 树上 `git apply --check --binary` 与实际应用均通过，应用后的树与合并树逐字节一致（`git write-tree` 同为 `d24e0465`）；该树跑 `build.sh` 阶段 1–12 全部门禁通过；本轮新增的 8 条反向实测都会拦（去掉结构化守卫、上限改成 4、单段也拆、流式也拆、用户消息也拆、内角相接删掉、叠放气泡丢动作） |

唯一一处改动（`build.sh` 里每条都有门禁）：

1. **多气泡拆分（纯函数）**：`apps/mobile/lib/messages/conversational-bubbles.ts` 的
   `splitConversationalBubbles(text)`：先按空行切段并去掉全角首行缩进，只有「2–4 段、每段 ≤180 字、
   全文 ≤420 字、且不含结构化 Markdown（代码围栏、表格、标题、引用、列表、分隔线、加粗小标题）」
   才拆；超过 3 段时第 4 段起并入第 3 个气泡；其余情况原样返回单个气泡。
2. **气泡卡接入**：`message-bubble.tsx` 的 `MessageTextCard` 只对「不是自己发的、Bot 的、已经写完
   （`message.id` 不是 `progress:` 流式）」消息拆；拆出多个时逐个画成 `tokens.muted` 圆气泡，
   `gap: 5` 竖排，首个保留左上圆角、末个保留左下圆角（`isFirst/isLast ? 20 : 8`），说话人名字只在
   第一个气泡上；每个气泡都带整条消息的长按菜单与无障碍动作，长按复制、快捷操作、@ 打开 Bot 都还在。

## 阶段 11（已并入阶段 12 补丁，保留供对照）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage11-20261208.patch`（690 个文件，含二进制资源；阶段 10 + 卡通头像合并） |
| 基准 | 官方 `elie222/rakazo` @ `23e38e36`（与阶段 2–10 同一个基准） |
| 合并来源 | 反重力本地分支 `feat/stage9-cartoon-avatars` @ `6de7faf`（114 `/root/workspace-rakazo/ios`，父提交是语音线的 `da884a7`）；仍以阶段 7 的补丁树为共同祖先做逐文件三方合并 |
| 配套服务端 | `up25` / `up26` 卡通头像（反重力记录；本阶段只改客户端） |
| 类型检查 | `packages/contracts`、`packages/core`、`packages/i18n` 各 `tsc --noEmit -p` 全 0；`apps/mobile` 本次 11 个改动/新增文件及其依赖子图 0（TypeScript 6.0.3；本机 TypeScript 7 原生编译器在容器 256 线程上限下会崩，整包 `apps/mobile` 又会被内存上限打断，所以按改动文件子图检查，与阶段 9/10 同口径） |
| 测试 | 头像 4 个文件 8 例全过（`avatar-packs` 4、`avatar-config` 2、`character-avatar` 2）；i18n 13 个文件 98 例全过；回归 28 个文件 333 例中 323 过、10 失败，失败与阶段 10 树逐条一致（本机 4 个文件 import `expo` 失败、`logo-avatar-clock` 4 例计时、`model-settings` 6 例既有） |
| 离线核对 | 补丁在干净 `23e38e36` 树上 `git apply --check --binary` 与实际应用均通过，应用后的树与合并树逐字节一致（`git write-tree` 同为 `a47608ce`）；该树跑 `build.sh` 阶段 1–11 全部门禁通过；新增/加强的门禁反向实测都会拦（去掉头像生成行、头像白底改色、气泡底色断开、几何停靠删掉、头像中转读改回会挡住整页） |

五处改动（`build.sh` 里每条都有门禁）：

1. **四态 3D 卡通头像**：新增 `apps/mobile/lib/bots/avatar-packs.ts`（本地缓存一份 pack，
   `idle`/`happy`/`think`/`work` 四张，`useAvatarPack` 读取、`regenerateAvatarPack` 重画、
   `refreshAvatarPacks` 新建 Bot 后立刻拉一次，未生成完时轮询）与
   `components/bots/character-avatar.tsx`（纯白 `rgb(255, 255, 255)` 圆框、四态交叉淡入、呼吸与
   跳一下、点一下挥手）。`bot-avatar.tsx` 与 `animated-bot-avatar.tsx` 都改成画 `CharacterAvatar`，
   顶栏、列表、卡片是同一张脸。
2. **用户气泡随头像包染色**：`thread-screen.tsx` 用 `avatarPackUserBubble(characterPack.background, darkAppearance)`
   给自己发的气泡加一层柔和底色（明暗两套），群聊里（没有单一 Bot 的脸色）保持原样。
3. **新建即有、可重画**：`app/new-bot.tsx` 在 Bot 建好后 `refreshAvatarPacks`；`app/bot-profile.tsx`
   加「换个形象」按钮，调 `regenerateAvatarPack` 排队重画并显示进度。
4. **方案 D 图标与启动页**：`app.json` 浅色启动屏底改 `#FFFFFF`、深色改 `#0A0C10`，
   `assets/` 下 `bot-icon` / `app-mark` / `splash-icon` / `splash-icon-dark` / `adaptive-icon` /
   `monochrome-icon` / `notification-icon` / `favicon` / `app-icons/default` 一套换新，
   iOS 工程里的 `Assets.xcassets/AppMark.imageset` 同步。
5. **设置 → 模型 → 头像生成设置**：`app/(settings)/models.tsx` 在「Bot」分组加一行
   `testID="models-avatar-generation-row"`（值显示当前头像模型或「未配置」），
   `app/(settings)/avatar-generation.tsx` 是配置页：中转地址、密钥（只显示尾号）、生图模型、
   描述模型，能「测试并拉取中转模型」，也能「恢复服务端默认」，写入 `/api/bot-avatars/config`
   （`lib/bots/avatar-config.ts` 的 `fetch` / `save` / `probeAvatarRelayModels`）。

两处本轮额外修掉的问题（合流时实测发现，都属于「东西在但没接上」）：

1. **模型页不再被头像中转拖住**：反重力把 `/api/bot-avatars/config` 的读取放进了模型页
   `Promise.all` 里 `await`，中转慢或打不通时整页（主模型、场景槽位、连接列表）会一起等它。
   现在这条读改成 `void bestEffort(...)`，页面照常先画，值到了再填；
   `build.sh` 新增一条门禁，把「读又变回会挡页面」拦下来。改完模型页 UI 测试从 41/49 回到
   43/49（只余阶段 9 就记录的 6 例既有失败）。
2. **中文界面不再把英文服务端句子原样显示**：`packages/i18n/src/user-error.test.ts` 早就编译不过
   （`authErrorText`/`errorText` 重复 import、`afterEach` 没导入、还 import 了不存在的
   `loadFailureKind`），所以里面那两条约定从没跑过；修好 import 后暴露出 `errorText` 没接上：
   超时该说「请求超时」（`isClientTimeout` 写了却没人用），非英文界面该用调用方自己的文案
   （`inUiLanguage` 只用在 `authErrorText` 上）。现在两处都接上，i18n 13 个文件 98 例全过。

## 阶段 10（上一提交，保留供对照）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage10-20261208.patch`（681 个文件，含二进制资源；阶段 9 + 阶段 10 合并） |
| 基准 | 官方 `elie222/rakazo` @ `23e38e36`（与阶段 2–9 同一个基准） |
| 合并来源 | 反重力本地分支 `feat/stage8-realtime-voice-ux` @ `da884a7`（114 `/root/workspace-rakazo/ios`，基于阶段 7 `d8ebfca`）；以阶段 7 的补丁树为共同祖先做三方合并，两侧唯一同时改过的文件是 `components/thread/thread-screen.tsx`，改动区域互不相交，自动合并后两段都在 |
| 配套服务端 | `feat/up19-realtime-voice-ux`（`5140cf5f7`，反重力记录；本阶段只改客户端） |
| 类型检查 | `packages/contracts`、`packages/core` 各自 `tsc --noEmit -p` 全 0；`apps/mobile`（TypeScript 5.9.3）对 20 个改动/新增文件及其依赖子图检查，唯一报错是仓库既有的 `components/thread/ask-block.tsx(294,13)` TS2783（`autoComplete` 写了两遍，上游 `23e38e36` 原样如此，本补丁没碰它；阶段 8 的记录里也已注明） |
| 测试 | 6 个文件 128 例全过：`realtime-pcm-level` 2、`realtime-call` 14、`thread-send` 8、`call-card-keep-awake` 7、`thread-composer` 93、`models/scenario-slots` 4；i18n 2 个文件 47 例全过；模型页 UI `model-settings.test.tsx` 43/49，其余 6 例是阶段 9 就记录过的既有失败（Ollama 预设、模型上下限、模型搜索、密钥遮蔽），与本阶段无关 |
| 离线核对 | 补丁在干净 `23e38e36` 树上 `git apply --check --binary` 与实际应用均通过，应用后的树与合并树逐字节一致（`git write-tree` 同为 `7bd84f01`）；该树跑 `build.sh` 阶段 1–10 全部门禁通过 |

五处改动（`build.sh` 里每条都有门禁）：

1. **波形和头像跟着真实音量动**：新增 `apps/mobile/lib/realtime-pcm-level.ts` 的 `pcm16AudioLevel`，
   把麦克风与助手各自的 PCM16 mono 字节算成 0..1 的 RMS 包络（4 倍增益 + 0.45/0.55 平滑，安静房间
   与抬高的声音不再看起来一样），通话界面用它驱动头像与声波；同一文件里的 `realtimeToolKind` 把
   服务端实时工具名（`dispatch_backoffice`、`task_progress`、`steer_task`、`cancel_task`、
   `send_to_chat`、`web_search`、`schedule_create`、`remember`、`end_call` 等）归成十一类，
   给工作行本地化文案用。
2. **通话卡片按头栏停靠**：`apps/mobile/lib/call-level.ts` 新增 `CALL_CARD_REST_CLEARANCE = 116` 与
   `CALL_CARD_DOCK_GAP`，`thread-screen.tsx` 用 `headerLayout.clearance + (call ? CALL_CARD_REST_CLEARANCE : 0)`
   作为顶部留白，卡片跟着自绘头栏走，不再被固定 76 pt 的裁切框切掉。
3. **两行实时字幕 + 通话记录抽屉**：`CallCard.tsx` 的实时字幕固定两行（`testID="call-live-subtitle"`），
   下面是 `testID="call-transcript-toggle"` 的抽屉手柄与 `testID="call-transcript-drawer"` 的可滚动
   通话记录，整场对话能回看而不挤占主界面。
4. **拇指区的静音/挂断**：新增 `components/composer/composer-call-controls.tsx`（`composer-call-mute` /
   `composer-call-hangup`，玻璃胶囊，静音时染主色），`thread-composer.tsx` 在「通话中且草稿为空」时
   用它占住发送键的位置，要打字时让位给发送键。
5. **通话中打字直接进会话、日历不断**：`lib/call-level.ts` 加 `registerRealtimeCallTextSender` /
   `sendRealtimeCallText`，`lib/calls/call-session.ts` 提供 `sendTextToActiveRealtimeCall` 并在会话
   就绪时注册；`lib/thread/send/thread-send.ts` 在「有 bot、无附件、无引用、非群聊改道」时先把它交给
   通话发送，成功就清草稿、跟到最新一条并返回，不再另起一轮。`thread-screen.tsx` 的
   `useDeviceCalendar` 去掉 `!onCall` 条件：up19 在实时会话里也要日历，通话中 bridge 不能断。

6. **通话界面的话也是中文**：反重力的补丁只写了 `t` 宏没跑 `intl:extract`，通话里 11 条工具状态
   （「正在搜索网页…」「正在安排后台任务…」「正在收尾通话…」等）和接通时那句「已接通，请讲。」
   在三个目录里都没有条目，中文界面会在通话中途冒英文。本提交把 12 条一并补进 `en` / `zh-CN` /
   `zh-TW` 的 `messages.po`（繁体按繁体用字），`lingui compile` 逐语言编译通过，`build.sh` 里
   有一条门禁盯着中文/繁体这两条最常出现的文案。

## 阶段 9（更早提交，保留供对照）

阶段 9 的补丁内容已经并入 `client-stage10-20261208.patch`，下表保留原记录以便对照。

### 阶段 9 交付

| 项 | 值 |
|---|---|
| 补丁 | `client-stage9-20261207.patch`（678 个文件，含二进制资源；阶段 8 + 阶段 9 合并） |
| 基准 | 官方 `elie222/rakazo` @ `23e38e36`（与阶段 2–8 同一个基准） |
| 对照服务端 | `/root/workspace-rakazo/server` @ `feat/up16-async-frontdesk` `c6ad6f834`（只读查看 `packages/contracts/src/models/scenario-models.ts`、`packages/db/src/models/scenario-slots.ts`、`apps/api/src/routes/models.ts`，未改 `server` 任何文件或分支） |
| 类型检查 | `packages/contracts`、`packages/core` 各自 `tsc --noEmit -p` 全 0；`apps/mobile` 本次改动的 4 个文件（模型页、场景组件、两个 lib 文件）及其依赖子图 0（TypeScript 5.9.3 同配置） |
| 测试 | 新增 `lib/models/scenario-slots` 4 例全过；模型页 UI 新增 1 例全过（三个场景渲染、思考档位、点「跟随主模型」写入 `models/setScenario`）；契约 `scenario-models` 5、契约 `model-backups` 28、core `model-role-settings` 11 全过。`model-settings.test.tsx` 43/49：其余 6 例是本期没碰过的既有失败（Ollama 预设、上下文窗口占位、模型搜索），把新增的场景段整段摘掉同样失败 |
| 离线核对 | 补丁在干净 `23e38e36` 树上 `git apply --check --binary` 通过；打完补丁的树跑 `build.sh` 全部门禁（含阶段 9 新增 1 组）全过；新增反向门禁实测会拦（模型页去掉场景槽位、场景组件混入生图/生视频槽位） |

三处改动（`build.sh` 里每条都有门禁）：

1. **模型设置页重新有「三个场景」**：`apps/mobile/app/(settings)/models.tsx` 在主模型列表之后、
   Bot 模型说明之前读一次 `models/scenarios`（`bestEffort`，老服务端没有这组 RPC 时整段不出现，
   不影响页面其它部分），并把 `view` 交给新的 `ScenarioModelSlots`。顺序是主模型 → 快速解答 →
   代码与分析 → 高难任务 → 审批模型 → 电脑操作模型 → 生图/生视频 → 连接。
2. **每个槽位能看、能改、能清空**：`apps/mobile/components/models/scenario-model-slots.tsx` 给每个
   场景一个 `SettingsGroup`（标题就是场景名，页脚是该场景的用途），首行显示当前模型与连接，点按
   打开现有的模型选择页；列表第一项是「跟随主模型」，选中即 `primary: null`，并把该场景的备用
   模型一并清掉；选择其它模型时写入 `provider` / `modelId` / `credentialId`（或
   `creditOfferingId`），同一模型再选一次保留原来的思考强度。备用模型的增删、上下移与主模型
   列表一致（长按菜单或点按移除，最多 `MAX_MODEL_BACKUPS` 个）。
3. **思考强度跟着场景走**：首行下面多一行「思考」（`MenuPicker`），选项是「默认（场景自己的默认：
   快速解答 最低、代码与分析 中、高难任务 高）」加该模型支持的档位（`modelThinkingLevels`，去掉
   「关闭」）；选择「默认」写 `thinkingLevel: null`，由服务端按 `SCENARIO_DEFAULT_THINKING` 填。
   不支持思考的模型不显示这一行。生图、生视频没有思考，继续留在上面的媒体模型行里，场景组件
   只认 `fast` / `code` / `heavy` 三个槽位。

三处改动（`build.sh` 里每条都有门禁）：

1. **回复默认边写边显示**：`2cb4c57db` 把流式响应的默认值在 core / web / mobile 全部翻成「开」，
   手机这边的四处随之对齐——`packages/core/src/messages/events.ts` 的
   `normalizeResponseStreamingPreference` 只把显式 `off` 当关闭（缺失、空串、无法识别都算开），
   `responseStreamingEnabled` 的默认参数改为 `"on"`；`apps/mobile/lib/preferences/response-streaming.ts`
   的内存默认与 SecureStore 读取失败的回退都改成 `"on"`；`thread-history.ts` 与
   `app/(settings)/general.tsx` 的 `useSyncExternalStore` 服务端快照从 `() => false` 改为
   `() => true`，免得聊天第一帧先按「不流式」画再翻过来。用户自己关掉的（保存了 `off`）仍然关着。
2. **前台新给的助手工具在手机上认得**：`d04f85275` 给内置工具加了 `cancel_helper`、`steer_helper`、
   `helper_progress`（前两个分别来自 up13 / up16，`helper_progress` 来自 up14，此前一直没同步到
   客户端）。`packages/contracts/src/bots/builtin-tools.ts` 的 `BUILTIN_TOOL_NAMES` 补齐这三个名字，
   审批规则选择器与 `DisabledBuiltinToolsSchema` 才不会把服务端下发的工具名当成未知；
   `apps/mobile/lib/activity-label.ts` 给它们各配一句工作行文案（「正在给后台任务补充要求」
   「正在停下后台任务」「正在看后台进度」），否则工作行只会显示 humanize 后的英文名字。
3. **助手每推进一步，聊天立刻看到**：`d04f85275` 新增的 `publishHelperLiveStep` 把助手的每一步写进
   父会话里那张 `subagent` 卡片（`progress` + `steps`，最快 350 ms 一次），并发一条
   `thread.message.updated`。手机端的事件解析（`thread-snapshot-events` 的 reduce）和卡片的实时步数
   展示（`special-message-card` 的 `TaskStatusLine`）本来就支持，缺的是「谁来把这条推送用到面板上」：
   后台面板和工作行读的是快照里的 ledger 行，而 ledger 行只能靠 4 秒一次的快照轮询更新。现在
   `apps/mobile/lib/ledger-tasks.ts` 新增 `withLiveHelperSteps`——按 `cardMessageId` 把正在运行的卡片里
   已经推到的 `progress` 覆盖到对应 ledger 行（不动已结束的行，也不在没有推送时改动引用），
   `thread-screen.tsx` 让后台面板与工作行都用它，于是推送的步数在下一次轮询之前就显示出来。

不需要改的项（都以 up16 的实际代码核实过）：`thread.message.updated` 的解析与合并、
`subagent` 卡片的 `style: "line"` / `steps` 渲染、`threads/warmup` 契约（up16 的 `f1921f1ab` 只调整了
warmup 的组装与格式，入参/出参没变）、`984c0377f` 的「分发后回合立即结束」（只是服务端 run 的生命
周期，事件与消息形状不变）、`c6ad6f834`（只在 `run_subagent` 的 wire 参数里暴露 `lane`/`join_policy`
两个 enum，手机不读工具 schema）。

## 阶段 8（上一提交，保留供对照）

阶段 8 的补丁内容已经并入 `client-stage9-20261207.patch`，下表保留原记录以便对照。

| 项 | 值 |
|---|---|
| 补丁 | `client-stage8-20261207.patch`（675 个文件，含二进制资源，已并入阶段 9） |
| 类型检查 | `packages/contracts`、`packages/core` 各自 `tsc --noEmit -p` 全 0；`apps/mobile` 6 个改动文件及其依赖子图除仓库既有的 `ask-block.tsx` TS2783 外全 0 |
| 测试 | 7 个文件 291 例全过 |
| 离线核对 | 干净 `23e38e36` 上 `git apply --check --binary` 通过；`build.sh` 含阶段 8 门禁全过 |

## 阶段 7（更早提交，保留供对照）

| 项 | 值 |
|---|---|
| 补丁 | `client-stage7-20261206.patch`（669 个文件，已并入 `client-stage8-20261207.patch`） |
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

阶段 8（2026-12-07）：

- `client-stage8-20261207.patch` 在干净 `23e38e36` 树上 `git apply --check --binary` 通过；
  打完补丁的树跑 `build.sh` 全部门禁 exit 0；两条反向门禁实测会拦（把流式默认改回「只认 on」、
  把工作行改回只读 `serverTasks`）。
- `vitest`：上述 7 个文件 291 例全过。
- 顺手修正一个**本来就失败**的单测：`packages/contracts/src/bots/bot-avatar.test.ts` 还在期待
  `resolveBotAvatarSet("rakazo") === "rakazo"`，而实现从阶段 5 起只画参考应用的 bodies、对任何
  存储值都返回 `organic`（已改为期待 `organic`）。
- **未验证**：真机上的流式手感与助手实时步数的观感（要装机构建后人工看），以及 `skip_ui_e2e`
  的原因仍与阶段 6/7 相同（仓库自带的 Maestro harness 锚的是旧树路径，属独立的维护活）。

更早的轮次：

- 两个补丁在干净 `23e38e36` 树上 `git apply --check --binary` 通过（`work/apply-test`）。
- `vitest`：`apps/mobile/components/thread/header` 7 个文件 45 例全过（含重写的
  `chat-route-header.test.tsx` 4 例），`packages/core/src/threads/chat-header-layout.test.ts` 33 例全过。
- TypeScript：整包 `tsc` 在本沙箱因内存上限跑不完（3 GB / CommitLimit 1.5 GB）；
  改为对改动文件及其依赖子图做 `tsc --noEmit`（7 个头栏文件 + `thread-screen.tsx`），除上游既有的
  `ask-block.tsx` 一处 `autoComplete` 重复属性外无报错。
- **未验证**：真机/模拟器上的实际手感（tap/长按）、iOS 26 磨砂材质、分屏下的侧栏按钮、
  键盘避让；这些要等 CI 的模拟器启动检查与人工装机。

## 阶段 24（2026-12-11，Build 11）

- 补丁切换为 `client-stage24-20261211.patch`（移除 `client-stage23-20261211.patch`），`ios.buildNumber` 升至 `11`。
- 修复 Build 10 模拟器启动即闪退根因：`avatar-packs.ts` 去除动态 `import("react-native")`，改用顶层命名空间导入，消除 Metro 产出的 `asyncRequire("react-native") -> NativeEventEmitter` 崩溃，并在 `build.sh` 加入静态禁用门禁。
- 协同服务端 `up43` 落地群聊深度体验优化（群章程 `instructions`、归档群恢复与清空同步、`stopBotId` 单成员停止、消息置顶与横幅、群推送 `speakableGroupName` 3D 头像、快捷模式药丸与主理人汇总、群语音顺序播报、Share Sheet 群目标推荐）以及全客户端界面对比度/深色适配/简繁双语词条补齐。

## 阶段 64（2026-12-18，Build 53）

- 补丁追加 `client-stage64.patch`（在阶段 63 打完的树上 `git apply --check --binary` 通过，产物树与本轮合流树逐字节相同），`ios.buildNumber` 升至 `53`，应用显示名与权限文案改为 `Pig Duet`。
- 合流四条原生线：A 的 UIKit 气泡/Markdown/卡片/手绘/音效/字体/Metal 与 14 个 `Assets.car` 解出的原图；B 的 UIKit 会话抽屉/设置/任务/Widget·灵动岛/Intent/去 CarPlay 之外的系统表面；C 的本地 SQLite 消息库与 URLSession SSE 断点续传；D 的通话/语音球/触感/TTS/PiP/CarPlay/分享/浏览器卡/浮窗。
- `app.json` 新增 `./plugins/with-carplay`（`category: communication`）与 `NSFaceIDUsageDescription`；`thread-drawer.tsx` 去掉 Reanimated（iOS 走原生抽屉，该文件只服务旧 RN 路径）。
- `build.sh` 里随阶段 53–62 建立的断言中，凡指向已被原生取代的 RN 组件（`message-row`、`message-bubble`、`reply-line`、`special-message-card`、`work-mark`、`duet-status-line`、`failed-send-bubble` 等）已改为检查对应的原生文件，并新增阶段 64 的模块断言；`Pig Bot` → `Pig Duet`、`buildNumber` 52 → 53 同步。
- 本地门禁：合流树七步 `gates failed=0`、`swift-parse` 156 文件 0 问题、`native-purity.sh` 两套范围均 0、`expo config --type prebuild` rc=0；`build.sh` 的 556 条断言在阶段 64 树上 544 条通过，其余 12 条只在预构建/打包后才有对象（`ios/Rakazo/Info.plist`、分享扩展、IPA payload）。

**Build 54（同日，2026-12-18）**：同一份 `client-stage64.patch` 更新，`ios.buildNumber` 升至 `55`（Build 54 因 `ShellAvatarView` 的 mini 头像存储属性在 `mini: true` 时也递归创建自身、启动即栈溢出，已改为可选属性并只在非 mini 初始化里创建；其余修复同下），修掉 Build 53 真机暴露的原生壳问题——

- 原生壳的通道快照带上每个 Bot 的颜色、上传头像 URL（相对路径按 API base 补全）与群成员；首页、抽屉、会话顶栏改画带内存缓存和颜色/首字母兜底的圆形头像，群聊叠放成员小头像。
- 抽屉：去掉底部浮动的 `.searchable`，改为顶部固定内嵌搜索框；抽屉面板补上不透明页面底色、投影与右缘细线并加深遮罩（不再透出背后的首页按钮）；每行带最近消息摘要与红色未读徽章（遵循角标设置：数字/圆点/关闭）。
- 首页：去掉每行占宽的 `(i)` 按钮；工作摘要 `GlanceSummary` 把定时任务的原始提示词折叠成「定时任务「名称」」，过长文本截断。
- 会话页：顶栏标题改为头像+名称，缩小按钮换用必定存在的系统符号（修掉 iOS 26 上超宽空白玻璃胶囊）；`rakazo-native-shell/transcript.ts` 补传 `contentInsets`（左右 16pt 栏距），修掉左侧被屏幕边缘裁掉一半的 `task-left` 连接弧（`v 公开查询 · 已完成` 行）以及气泡贴左边缘的问题。
- 输入框：对齐 Aibo 的圆角胶囊输入栏（亮/暗双模式、1...6 行自增高），左侧 `+` 接入照片/拍照/文件选择（`attach.pick`/`attach.remove`），选中的附件以胶囊显示，发送时上传并随消息带 `artifactIds`。
- 启动等待室：暗色「重试」按钮显式设置前景与强调色，不再白底白字。
- 本地门禁（提交 `3fb2dca`，树 `3bca12c7`）：七步 `gates failed=0`（mobile vitest 527 文件 / 5,860 测试、ui-tokens 115、biome 0、tsrs 0、lingui 0）、`swift-parse` 157 文件 0 问题、`native-purity.sh` 0；新 `client-stage64.patch`（835 文件）打在 Build 52 source 上树哈希与合流树一致。
- **未验证**：Swift 编译、CocoaPods 链接、预构建产物、模拟器启动与真机手感，全部由本次 CI 出包验证。

**Build 56（同日，2026-12-18）**：同一份 `client-stage64.patch` 更新，`ios.buildNumber` 升至 `56`，按 Build 52（`wt-stage64-base`）的 Claude Duet 实现还原原生壳界面并修复真机截图的空白占高——

- Bot 头像：`ShellAvatar.swift` 保留真实上传照片加载与群聊成员叠放；没有照片的 Bot 改画原生管线绘制的 Claude Duet 线稿小人徽章（瓷盘、5 种颜料身体、会呼吸/工作摆动的墨线波纹、6 种配饰），解析 `#RRGGBB::shape_1XX`、`duet:…` 与旧色板名；「小猪包」固定为陶土石形；未读圆点与弱动效开关沿用。
- 首页 / 抽屉 / 创建页：摆脱系统 `List(.insetGrouped)` 设置页观感，改为 Duet 暖色卡片（白卡片、发丝描边、圆角 20）、52pt 行头像、置顶/最近分组标题、双列彩色图标入口卡片、底部 108pt 留白避开 TabBar；抽屉加搜索框、工作区切换卡片、底部定时任务/会议/已归档入口。
- 设置 / 任务 / 文件 / 搜索 / 欢迎 / 设备页：统一暖色页面底 `#F6F5F1`（暗 `#141414`）、卡片行 `#FFFFFF`（暗 `#21201F`）、彩色图标徽章、账号头部卡片；导航栏透明透出页面底色；设置搜索与设备/通知子页同步换装。
- 聊天页输入区对齐 Build 52 胶囊：`+` 收进胶囊内（点按弹转 45°）、附件改为胶囊内 64pt 缩略卡片并带弹簧增删动画、发送/语音按钮弹簧切换、无键盘时底部留 16pt；气泡上方新增左下角「正在处理 / 等待你的输入」工作胶囊（旋转工作弧 + 会动的线稿头像 + 三点跳动），由当前会话活动工作驱动，点按打开一眼看；`transcript.ts` 补接 `sendFlight`（待发消息 450ms 内标记，缺失起点时从会话列表底缘起飞）。
- 气泡空白占高根因修复（IMG_3758）：`RakazoLineDrawingPlayer.sizeThatFits` 在资源键缺失（`clip == nil`）时改为返回 `.zero` 并隐藏，`RakazoMarkdownView` 排版跳过零高度块及其间距，未知 `drawing:` 不再在文字上方留下 ~84pt 空灰框。
- 本地门禁（提交 `a77ad5fb`，树 `790e7555`）：七步 `gates failed=0`（mobile vitest 527 文件 / 5,860 测试、ui-tokens 115、biome 0、tsrs 0、lingui 0）、`swift-parse` 158 文件 0 问题、`native-purity.sh` 两套范围 0；新 `client-stage64.patch`（836 文件）打在 Build 52 source 上 `git write-tree` 与合流树一致（`790e7555…`）。
- **未验证**：Swift 编译、CocoaPods 链接、预构建产物、模拟器启动与真机手感，全部由本次 CI 出包验证。

## 下一步（按 build.sh 里补丁顺序往后加）

1. 头像六态表演（`avatar-pose`/`avatar-face-*` + `CallCard`）— 头栏已经留好 `size/state` 接口。
2. 字体注入 + 提示音。
3. `client-ux`（SSE 错误、中文文案）→ `client-smooth`（UI 线程翻页/键盘）。
4. 文档扫描、文件预览、实时音频、连接器、照片选择器、预载/启动预热（各自单独一个补丁 + 门禁）。
5. 每加一片都在 CI 上跑一次；`avatar_e2e=true` 留给头像表演回迁之后。
