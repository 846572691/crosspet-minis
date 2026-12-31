## v1.31.4（智能避让图标修复）

- 修复设置里「智能避让」图标缺失：SF Symbol 名少写一段 `arrow`，改为 `arrow.up.left.and.arrow.down.right`，并加 `arrow.up.and.down` 备用图标。开关状态、布局与避让逻辑不变。
- 复查记录（隐藏后仍可能自动评审、四击截断五击、旧动作回调打断新动作、遮挡时丢工作姿态、旋转后避让回位越界）见 [REVIEW-1314.md](REVIEW-1314.md)，未在本版修改。

## v1.31.3（稳定性修复）

- 编辑上下文与提示词：过滤安全输入、敏感内容类型、系统搜索及弹窗输入；要求当前窗口可见、仍在编辑且没有输入法组合；关闭实时建议时取消评审计时器与网络任务，延迟重试和回调都核对原请求；优化/撤销绑定会话、控件、代理、文本存储与编辑代次，写回后核对文本再报成功。详见 [STABILITY-1313.md](STABILITY-1313.md)。
- 会话与结算：冷启动与绑定变化统一筛选根会话；模型变更先通知再发工作阶段；按 SQLite 提交版本复查在用会话并限制失败重试；对本次运行内已结算的旧消息补查用量差额，只补欠额不重复回合奖励。
- 专注陪伴：开始下一轮前先结算已到期的计时器。

## v1.31.2（移除额度计算）

- 移除菜单里的额度卡，不再扫 `minis.db` 汇总本月/七日 Token，存档也不再携带已废弃的月预算字段，桌宠调用不再记录 Token 账单。
- 额度告警、重置倒计时、原生额度快照读取整套下线；桌宠升级用的会话 Token 结算仍由轻量消息账本独立处理。

## v1.31.1（额度卡精简）

- 额度卡改为单行主数字：只突出「已用」，不再把总额、已用、剩余三列并排显示成表格。
- 删除七日趋势上方重复的数字与横杠，只保留细柱和日期；今日用量并入一行说明。
- 未设预算时直接显示「未设预算」，不再显示一堆破折号；标题与右上预算按钮不再互相挤压。

## v1.31.0（专注陪伴、智能避让、统计与本地迁移）

- 实时提示词建议保持原输入通知、默认开启与 2.2 秒防抖。建议、优化回写和撤销绑定输入对象与当前会话；过期结果丢弃。手动拖动优先于自动避让。
- 恢复放烟花、Lv.5 自由漫步、Lv.10 一直跳舞、晚安模式入口。猜拳、骰子和硬币均计入玩耍。成长档案并入成就列表，情绪按自然日展示最近七天，修复隔日小记与状态衰减。
- 投喂 → 金币兑换：小饼干 5、快乐奶茶 10、能量罐 15、幸运礼盒 30。状态已满的普通物品不扣币。礼盒随机获得 30–70 XP。
- 养成 / 工具 → 专注陪伴：25、45、自定 1–180 分钟。结束时间保存在本机；离开应用后在恢复前台、桌宠可见且菜单关闭时结算。提前结束不加经验。按开始专注时的角色发放 1–30 XP。
- 设置 → 智能避让、导出存档、导入存档。聊天、凭据和用量流水不进存档。导入前请保留当前存档副本。
- 额度卡片显示本机七日趋势，未归属用量单列，缺失数据不假定为零。完整数据达到 80% / 95% 按周期提醒，只有已知重置时间才倒计时。没有总额度的服务可自设月预算，不限制 API 请求。
- 按实际会话结算与去重，区分已知工作事件与通用思考姿态；不同 Minis 版本能提供的状态可能不同。详见 [真机验收清单](TEST-131.md)。

## v1.30.0

- 每日委托达标发经验、摸头与情绪计数分离，新增双指横划接球和今日 Token 汇总。

## v1.29.0

- 原生额度快照及按服务实例设置的本地月度预算，不要求专用服务端。

## v1.28.0（投喂修好 + 半透明模式 + 模型名去版本号 + 换装去重）

- 投喂没效果修好：选食物只播动画，没调 `applyFeedForCharacter`（饱食度一直 0），且经验没走 `recordMealForCharacter` → 现在吃 / 喝奶茶 / 吃点心 / 喝水都会：饱食 +24（心情 +6，喝水再 +精力 25，喝水计入喝水成就）、投喂次数 +1、经验 +10、每日委托「投喂 1 次」+1，并随机说一句。
- 玩耍菜单 4 个动作（跳舞/跳绳/打滚/伸懒腰）也会计「陪我玩 2 次」委托和心情/精力（之前 `activity` 分支没调 `applyPlayForCharacter`）。
- 「透明穿透」改名「半透明模式」，从 养成/工具 挪进 **设置**，带 开/关 状态；开启后整个桌宠 0.5 alpha，再点即恢复 1.0（开关值持久化，重启后保留）。
- 模型名不再显示版本号/日期/备注：`CPPetModelInfo.shortLabel` 会去掉 provider 前缀、括号备注、纯版本号与日期 token（`preview/latest/exp/beta…`），例如 `Claude Sonnet 4.5` → `Claude Sonnet`、`Gemini 2.5 Pro (Preview)` → `Gemini Pro`。
- 换装入口去重：主菜单删掉重复的「换装」行（宫格里已有），主菜单卡片从 3 行缩到 2 行（角色 / 体型）。
- dylib 16,426,560（md5 233e4f756e0a97b91ef9e2e025f765db）；deb 15,830,362 / 15,830,284；verify 754/754。

## v1.27.0（玩耍菜单精简 + 语气感知 + 入口去重）

- 玩耍子菜单：删掉「放烟花 🎆」；只留 4 项（跳舞 / 跳绳 / 打滚 / 伸懒腰）；其余动作和 3 个模式不再列菜单，改为 idle 每 2–4 分钟随机做（自动活动池补 stretch / yawn / daydream / sulk / puffed）。
- 新功能「语气感知」：读 minis.db 最新一条 `role=user` 消息 → 关键词判断语气 → 夸奖/感谢→happy、生气/吐槽→sulk、累/难过→coaxed、着急→running、加油→proud、疑问→thinking；没听出→50% 随机小动作，否则不动。同一条消息只反应一次，启动记基线不追旧消息。
- 入口去重：2×2 宫格「互动」（= 单击摸头）删掉换「换装」；「聊两句」改为 AI 说一句（用当前模型，失败回退本地台词）；「养成/工具」里的「AI 说一句」合并删除。
- CPPetModel 新增 `latestUserMessageForSession:outId:` + parts_json 文本提取。
- dylib 16,424,192（md5 743b1957f453886df6a3e63508706471）；deb 15,828,046 / 15,828,092；verify 754/754。

## v1.26.1（提示词优化结果不再堆【待补充】清单）

- 截图反馈：原稿「帮我改一下这个文件里的bug。」被优化成原文 + 3 条【待补充：…】清单。
- prompt：第 3 条改为「补成具体可执行的 1–3 句（先定位原因再动手 / 给出修改后的完整文件 / 说明改了哪里）」；第 5 条「禁止输出【待补充】清单，最多 1 个且只在原稿完全没说做什么时」；第 7 条「长度贴着原稿，一句话原稿 → 1–3 句，≤2–3 倍」。
- 代码：`cp_cleanOptimizerOutput:` 最多保留 1 行【待补充】；新增 `cp_stripPlaceholderLines:`；删掉占位后若与原文相同则不写回，气泡提示「这句已经够清晰啦，先不动～」。
- dylib 16,404,352（md5 284aff4755d68717e9ccdba3b6de03a3）；deb 15,825,460 / 15,825,420；verify 754/754。

## v1.26.0（精简菜单 + 提示词优化防「加无关内容」）

- 删掉 5 个用处不大的入口：25 分钟专注（pomodoro）、魔法 8 球（magic8）、心情趋势（mood_trend）、再抽一签（fortune_redraw）、我是谁（whoami）；连带删 `CPPetProgress.redrawFortune / magic8BallAnswer / last8BallAnswer`、`CPPetExtras.moodTrendTextDays / recentMoodHistoryDays`。
- 每日委托「完成 1 次专注」→「摸摸头 3 次」（`applyPatForCharacter` 里记 `pat` 进度）。
- 提示词优化：prompt 重写为 8 条硬约束（严禁加原稿没涉及的背景/角色/客套/示例/虚构数据/库名/免责；语言人称跟随原稿；寒暄原样返回）；新增 `cp_cleanOptimizerOutput:` 剥掉 ``` 围栏和「以下是优化后的提示词」这类前言；实时建议也限制只针对原稿。
- 菜单：「养成 / 工具」副标题「档案 · 每日 · 工具」；玩耍 tile 副标题「烟花 · 动作 · 模式」。
- dylib 16,387,504（md5 81866a22700f3442531f500089ccb413）；deb 15,824,606 / 15,824,598；blob 754 条目 15.58MB 未变。

## v1.25.2（功能隐患修复 + 体积瘦身 -31%）

- 素材：引入 pngquant 3.0（感知量化）替换 Pillow 量化，13 套皮肤补做宽度归一化（等高 360 + 横向收到中位宽）；blob 22.72 MB → **15.58 MB（-31.4%）**，754/754 校验通过。
- 代码：
  - `CPPetAssets.m`：资源索引 `CPEntryForName` 由线性 `strcmp` 改为 `dispatch_once` 建 `NSDictionary` 的 O(1) 查表；NSCache 改用 `setObject:forKey:cost:` 按解码字节记账，`totalCostLimit 16MB` 真正生效。
  - `CPPetWindow.m`：`setPose:` 皮肤缺帧时回退到基础角色对应姿态（不再直接掉回 idle）；节庆烟花去重改为「节日_日期」存 `crosspet.festival.lastDay`（一天只放一次，不再每时段重播）；每日小结延后 4s 再弹，不会被烟花气泡盖掉。
  - `CPPetMenu.m`：皮肤列表去掉最后一行多余分割线。
- 体积：dylib 23.59 → **16.40 MB**，deb 23.02 → **15.83 MB**。

## v1.25.1（烟花挪到「玩耍」+ 其余 7 套皮肤）

- 烟花：从「互动（摸头）/doPat」移到 **玩法 → 一起玩 → 「放烟花 🎆」**（action fireworks），摸头恢复原台词气泡；节日烟花不变。
- 皮肤补齐 7 套：claude-saint 圣女 / deepseek-gift 送礼小鲸 / deepseek-knit 毛衣 / deepseek-pajamas 睡衣 / deepseek-winter 冬装 / gemini-antigravity 反重力 / gpt-astra 群星 → 共 13 套 393 帧，entries 754，blob 22.72 MB。
- 体积：dylib 23.59 MB / deb 23.02 MB（+6.3 MB，来自 7 套皮肤 ~11.7 MB 帧素材的 96 色压缩）。

## v1.25.0（换装皮肤 + 烟花 + 体积/内存优化）

- 换装：加入 crosspet 6 套皮肤（claude-antlers 驯鹿暖冬 / deepseek-hoodie Claude 卫衣 / gemini-magician 魔术师 / gemini-navigator 圣诞领航员 / gpt-miracle 圣诞奇迹 / gpt-onesie 降智龙崽），共 185 帧，命名 `<skinId>/<pose>`；meta 增加 `skins`（id/char/name）。
  - 菜单「换装」→ 皮肤列表（原版+该角色皮肤），点选即时生效（`crosspet.skin.<charId>` 持久化）；切角色自动载入该角色皮肤。
  - `CPCharacterCatalog skinsForCharacter:`；`assetCharId` 皮肤优先、缺帧回落基础角色。
- 节日烟花：`cp_playFireworksLarge:text:`（CAEmitterLayer 粒子）；元旦/春节 `maybeGreetByTimeOfDay` 触发大烟花 + 文字。
- 互动烟花：摸头（`doPat`）与菜单「互动」触发小烟花 + 随机烟花台词（`cp_fireworksLine` 5 条）。
- 体积优化：新增 `tools/add_skins.py`、`tools/requantize_assets.py`；全部 546 帧统一 96 色 PNG8：blob 19.51 MB → 16.44 MB。
- 内存优化：`CPAssetImage` 的 NSCache 96 → 24 张 + totalCostLimit 16 MB + 收到内存警告清空（估计常驻解码图占用 ~48 MB → ~12 MB）。

## v1.24.4（键盘弹起时开面板自动收键盘）

- `showMenu` 发现键盘还在（_activeInput 是第一响应者）→ 先 `resignFirstResponder`，把 `_keyboardVisible/_keyboardHeight` 清零，再按 bottomInset=0 弹完整面板；关掉面板后点输入框键盘会照常回来。

## v1.24.3（功能与 UI 一批优化）

功能：
- 低电量提醒：<20% 时打哈欠冒泡提醒充电（每小时最多一次，`UIDevice.batteryLevel`）。
- 打字节奏：`onTextChanged` 节流 180ms 触发 `_animContainer` 2–4% 轻弹（BongoCat 式键击反馈）。
- 成就墙（`__sub_ach`，13 项，已解锁/未解锁）+ 心情趋势 7 天（`mood_trend` 气泡）；`CPPetProgress.achievementWallForCharacter:`、`CPPetExtras.moodTrendTextDays:`。
- 每晚 20 点后首次互动弹「今日小结」（委托完成 / 状态 / 今日 token，`crosspet.summary.day` 一天一次）。
- 节庆自动换装：1/1 元旦 `fest_newyear`、正月初一 `fest_spring`（`festivalPoseForToday`）。
- 模型交接台词：角色切换时 `旧 → 新：新角色问候` 气泡（2.4s 后）。

UI：
- 一级菜单「设置」收成一行 → 二级（震动/自动贴边/实时提示词建议/话痨程度/回默认/隐藏30/诊断）。
- 「养成 / 工具」二级分三组（数据 / 每日 / 工具）小标题（sub-sheet 支持字符串分组行）。
- Hero 副标题加 `经验 x/y`。
- 选中头像弹一下（spring 1.05），未选中 0.88 透明。
- 体型编辑器加滑块（与输入框/预设联动）。
- prompt_autotip / chatter_level 在菜单内就地切换并即时刷新 detail。

## v1.24.2（「自动」头像改版）

- 「自动」项不再是细线 sparkles：改成主题色渐变圆 + 白色 `wand.and.stars`（纯代码绘制 CPAutoAvatarImage），保持圆形；选中描边/对勾逻辑不变。

## v1.24.1（「选择桌宠」界面优化）

- 角色选择从横滑一条改成 **6 列圆头像宫格（2 行 11 个，全部可见不用滑）**；新增标题行「选择桌宠」+ 右侧当前状态（跟随模型 / 手动角色名）。
- 头像仍为圆形：44pt、未选中 0.5pt 分隔描边，选中 2.5pt 主题色描边 + 淡色圆角底 + 右下角对勾徽标；名字 11pt，自动缩字号 + 截断，不再挤在一起。
- 取消原来的底部小圆点（改用对勾徽标）。

## v1.23.3 素材修正（等高 + 宽度归一）

- v1.23 的按面积缩放让不同姿态**高度也变了**（±16%），撤回；
- 改为：**高度全部保持 360**（等高），只做**横向**缩放 sx = 角色中位宽/该帧宽，clamp 0.85–1.20（宽度收敛，如 claude 275–396 → 319–336，gpt 264–409 → 314–347）；meta 不再写 canvasScale（客户端 cs=1）。
- 结果：所有角色/姿态 高 357–358，宽都在中位数附近（±10% 内），不再忽胖忽瘦。

## v1.23.1 修复（提示词优化闪退 / 优化失败真因）

- **真因**：`NSMutableURLRequest` 上用 `setValue:forKey:` 设 HTTP 头（Content-Type / User-Agent / Authorization…）会抛 `NSUnknownKeyException`；v1.22 的 `@try` 把它吞成「优化失败」，v1.23 去掉 @try 后直接闪退。全部改为 `setValue:forHTTPHeaderField:`。
- 请求构造与响应解析重新包回 `@try/@catch`（失败会正常显示「优化失败：请求构造失败」而不是崩）。
- 写回输入框时：先 `unmarkText()` 结束 IME、设光标到末尾、调用 delegate + 通知后按 OpenMinis `applyProgrammaticText` 的做法清掉旧 undo 记录（防撤销越界崩溃），整体 @try 保护。

## v1.23.0 更新（提示词优化修复 + 素材尺度归一化）

- **提示词优化修复（CPPetAI 重写）**：
  - 实例配置先读 provider-config.json，找不到再查 provider-config.db（v3 SQLite）的 provider_instances；
  - 尊重 `appendV1Suffix`、`customUserAgent`、`azureMode`（api-key 头）；OAuth 手动 token 兜底（manual-oauth-token）；
  - 新增 OpenAI Responses（/responses）协议、content 数组 / output_text 解析；超时 25s→45s、max_tokens 160→512；
  - 失败时气泡直接显示原因（优化失败：HTTP 404 · …），方便排查。
- **实时提示词建议默认开启**（菜单里可关）；改完字会丢弃过期建议；只随冷却显示不刷屏。
- **双击桌宠不在输入框上时给提示**（把我拖到输入框上再双击）。
- **素材尺度归一化**：`tools/renormalize_assets.py` 按不透明面积把同一角色各姿态缩放到同一视觉大小（f 0.85~1.20），统一画布高度 H=368~419，H/360 写入 meta 的 canvasScale；客户端按 canvasScale 调回原尺寸（不再时胖时瘦）。

## v1.22.0 更新（倒立/胖瘦根治 + 提示词优化 + 气泡降频）

- **倒立修复**：新增 `_flipContainer` 专门做左右镜像；`_animContainer` 不再承受负缩放，旋转/呼吸/弹性全隔离。`roll` 改为大幅左右晃、`spin` 改绕 Y 轴翻面，绝不再卡 180°。
- **胖瘦修复**：姿态宽度统一到 172×148 画布框，宽姿态（411×360）不再被压矮；落地弹性改等比缩放。
- **气泡降频**：`showBubble:duration:force:` 加全局冷却，自动气泡最短停留随字数加长；`daydream` 只换动作不出声；`Listening`/`Working` 说话改独立 18–35s 限流；新增「话痨程度」档位（安静/适中/话痨）。
- **提示词优化（新功能）**：输入框内打字停顿 2.2s，实时给一句「小建议」（可在菜单开/关）；把桌宠拖进输入框范围后双击 → 调本机 API 润色并写回输入框；不满意度再双击还原原文（若手动改过则保留用户版本）。
- 菜单新增：实时提示词建议（开/关）、话痨程度；`昨日小记` 入口保留。

## v1.20.0 更新（界面重构 + 玩法补全）

- **全新一级菜单**：Hero 状态卡（环形经验弧头像 + 等级/形态 + 饱食/心情/精力三格状态胶囊）→ 2×2 彩色快捷宫格（互动 / 投喂 / 玩耍 / 聊两句）→ 紧凑角色头像快切条（选中带主题色描边+圆点）→ 两组 Inset Grouped 卡片（养成/工具、体型、震动、自动贴边、回默认位置、隐藏 30 分钟、关于/诊断）。
- **角色主题色**：10 个角色各自配色（Claude 陶橙、GPT 翡翠绿、DeepSeek 深海蓝、Gemini 靛紫…），菜单强调色/经验环/气泡随角色切换。
- **气泡升级**：弹簧缩放入场 + 打字机吐字动画（25ms/字，长文自动加速）。
- **新增 CPPetExtras 模块**（纯本地 NSUserDefaults）：
  - 三维状态：饱食 / 心情 / 精力，随时间衰减恢复，喂食/玩耍/摸头/休息联动
  - 情绪打卡：5 档心情，7 天历史，对应安慰/庆祝台词
  - 每日 3 个小委托：投喂 1 次 / 玩耍 2 次 / 完成 1 次专注
  - 小游戏：猜拳（石头/剪刀/布）、投骰子、抛硬币
- **持续模式**：一直跳舞 / 自由漫步（自动漫游冷却缩短到 8–20 秒）/ 晚安休眠（点一下醒来）
- **物理与反馈**：脚底椭圆投影跟随；1 秒内连戳 ≥5 次触发「晕乎乎」抖动彩蛋；按钮按压缩放 + 触感反馈。


# CrossPet Minis · iOS Dylib 桌宠（给 OpenMinis 的 Minis App）

浮在 Minis 界面最上层的桌宠：识别**当前聊天会话正在用哪个模型**，自动换成对应角色形象
（Claude / GPT / DeepSeek / Gemini / GLM / 千问 / Kimi / Grok / 豆包 / MiniMax）。
立绘来自开源项目 [CrossPet](https://github.com/lokicorvus/crosspet)（CC BY-NC-SA 4.0）。

![preview](dist/preview.png)

## 交付物 `dist/`

| 文件 | 说明 |
|---|---|
| `dist/CrossPetMinis.dylib` | 注入用 dylib，arm64，iOS 15+，约 13.6 MB，**立绘已内嵌**（361 个条目）（`__DATA,__cpassets`），不需要额外资源目录 |
| `dist/com.crosspet.minis_2.0.0_iphoneos-arm64.deb` | 越狱 rootless（Dopamine / palera1n rootless / ElleKit） |
| `dist/com.crosspet.minis_2.0.0_iphoneos-arm.deb` | 越狱 rootful（checkra1n / unc0ver 等） |
| `tools/inject_ipa.py` | 把 dylib 注入**已解密** IPA 的纯 Python 工具（自动加 `LC_LOAD_DYLIB`、删旧签名、可选 ldid 重签） |

## 安装

### A. 越狱设备

```sh
dpkg -i com.crosspet.minis_2.0.0_iphoneos-arm64.deb    # rootless
dpkg -i com.crosspet.minis_2.0.0_iphoneos-arm.deb      # rootful
```
dylib 装到 `…/Library/MobileSubstrate/DynamicLibraries/CrossPetMinis.dylib`，
过滤器 `CrossPetMinis.plist` 只注入 `com.openminis.app`（主 App，以及同前缀扩展）。
重启 App 即出现；`killall -9 Minis` 后再打开也可以。

### B. 不越狱：注入 IPA（TrollStore / ESign / Sideloadly / 自签）

```sh
# 输入必须是已解密的 IPA（App Store 下载的带 FairPlay 加密，注入后无法运行）
python3 tools/inject_ipa.py Minis.ipa Minis-CrossPet.ipa --dylib dist/CrossPetMinis.dylib
# 输出 IPA 已把 dylib 放进 Payload/Minis.app/Frameworks/ 并加了 LC_LOAD_DYLIB；
# 沿用 ESign / Sideloadly / TrollStore 重新签名安装即可（签名工具会重签整个 bundle）
```
若 IPA 里有 `ldid`，脚本会自动对主二进制做 ad-hoc 重签；没有时用你的签名工具重签。

### C. 已有 dylib 注入工具（TrollFools / 巨魔注入 / Sideloadly 的 dylib 选项）

直接选 `dist/CrossPetMinis.dylib` 注入到 Minis 即可（dylib 自带全部立绘，单文件 4.2 MB）。

## 它怎么知道当前是哪个模型

dylib 不 hook 任何 Swift 符号（版本更新也不会失效），只从 Minis 自己落盘的状态 + 它自己发的通知读：

1. **`~/Library/MinisChat/provider-config.json`** —— App 每次改模型/分组都会同步重写的降级镜像
   （1.5 s 轮询 mtime + 事件触发即读）。解析 `modelEntries[]`、`modelGroups[]`、`sessionBindings{}`、
   `defaultPrimaryGroupId`、`instances[]`。
2. **`~/Library/MinisChat/minis.db`**（只读 SQLite）—— `sessions.model_id` / `sessions.model_binding`，
   以及 `ORDER BY updated_at DESC LIMIT 1` 的最近会话。
3. **App 通知**（`NSNotificationCenter`，按字符串名监听）：
   - `sessionModelBindingChanged`（userInfo.sessionId）→ 用户刚在会话里切了模型，立刻切角色
   - `sessionDidUpdate` / `sessionDidCreate`（object = sessionId）→ 更新 active 会话；AI 干活中 → thinking 姿态
   - `sessionAgentLoopDidEnd` → happy 姿态 + 说一句
4. **解析顺序**（镜像 App 的 `resolveCurrentEntryUncached`）：
   1. `sessionBindings[sid].primarySource.directEntry`（`compositeKey` 优先，其次 `modelEntryId`）
   2. `sessionBindings[sid].primarySource.group.resolvedEntryId`（空则取该组 `memberEntryIds` 第一个有效 entry）
   3. `sessions.model_binding`（JSON，同上结构）
   4. `sessions.model_id` → 匹配 `model.id` 的 entry
   5. `defaultPrimaryGroupId` 的组成员 → 第一个有效 entry
5. **模型 → 角色**：规则与 crosspet `character_for_model()` 一致（glm/zhipu → glm，qwen/dashscope → qwen，
   kimi/moonshot → kimi，doubao → doubao，minimax/abab → minimax，grok → grok，deepseek → deepseek，
   claude/anthropic(/sonnet/opus/haiku) → claude，gemini → gemini，gpt/o1..o5/codex/openai → gpt），
   再按 `LLMModel.provider` / `ProviderInstance.providerType` 兜底；仍认不出 → 显示 `?` 占位并提示
   “当前模型 xxx 还没有专属形象”，不瞎猜。

> 已知边界：在会话列表里**切到另一个旧会话但既不发消息也不换模型**时，Minis 不落任何可观察的状态，
> 宠物要等该会话的下一条消息（`sessionDidUpdate`，会顺带更新 `updated_at`）或切换模型才跟着变。

## v2.0.0 更新（CrossPet Minis + MinisPip「小橘」合并版）

把 MinisPip 2.0.6（`local.minispip`，一只贴在输入框上方的像素小猫「小橘」）整套并进了同一个 dylib：

- **两套宠物同屏**：CrossPet 的 10 个模型角色（自由悬浮） + 小橘（像素猫，贴在 composer 上方）各自独立运行。
- **小橘的功能全部可用**：48 个动作（上新/日常/玩耍 3 页 ×16）、小家/家具/花园/全景/小猫「小墨」、邮局 6 封信、星愿馆 6 张星图、今日小事、文字雨、捣乱、借字、爬上去玩字、6 个全屏世界特效（星雨/烟花/流星/萤火/心云/自动星愿）。
- **互通入口**：CrossPet 的「养成 / 工具」子菜单里新增一行「小橘面板（48 动作 · 小家）」，点开即可打开小橘的 5-tab 设置面板（`MPPipTogglePanel()`）。

### 冲突排查与处理（合并时已解决）

| 冲突点 | 处理 |
|---|---|
| 两个启动入口 | `CPPetBootstrap`（CrossPet）与 `MPPipBootstrap`（小橘）两个 constructor 在同一 dylib 并行运行 |
| 窗口层级 | 我们的悬浮窗 level 10000100、从不 makeKeyWindow（hitTest 只放行宠物区域，其他穿透）；小橘挂在宿主 key window 上，`search:` 只认 `windowLevel==UIWindowLevelNormal` 的 key window，互不干扰；小橘的全屏特效窗在 `UIWindowLevelAlert-1`，在我们下面也不碍事 |
| 手势/菜单 | 各自动作在各自的视图上，互不抢；长按我们 → CrossPet 菜单，长按小橘 → 小橘面板 |
| 通知监听 | 都听 `UITextViewTextDidChangeNotification`，分别只做自己的事（我们设 typing 状态，它做打字动画标记） |
| 存档 | 我们用 `crosspet.*`，它用 `local.minispip.*`，互不覆盖 |
| 符号 | 全部 `MP*` / `CP*` 前缀，链接通过无重名 |
| 要避免 | **先把独立安装的 `local.minispip` 卸掉**，否则会跑两只小橘（两个 dylib 各自 launch 一次） |

## v1.19 更新（自主漫游 + 9 个新动作）

- **自由漫步**：空闲时每 25–70 秒自己挑个屏幕内的目标点，用 `running` 姿态慢慢走过去（速度约 130pt/s，时距 0.9–5.2s），上下左右都走；走到后自动切回 idle 并保存位置。
  - 拖动时若正在走动，会先抓取 presentationLayer 的当前位置再接管，不会瞬移。
  - 贴边/探头状态不乱走。
- **一起玩 新增 9 个动作**（共 22 种）：
  - 蹦蹦跳 `jump` / 转圈圈 `spin` / 挥挥手 `wave` / 骄傲 `proud` / 气鼓鼓 `puffed` / 委屈 `sulk` / 头晕 `dizzy` / 思考 `think` / 躺平 `lie`
  - 各自配了 CAKeyframeAnimation（弹跳、旋转、左右摇摆、抖动…），姿态用 `happy/proud/puffed/sulk/dizzy/thinking/sleeping` 现有帧。
- 自动活动池（每 2–4 分钟）也混入了这些新动作。

## v1.18 更新（修「一会儿胖一会儿瘦」：统一所有姿态的缩放基准）

- 原因：立绘素材高度统一 360 像素但宽度差很多（例如 GPT 的 idle 320、sulk 268、delegating 411）。`UIViewContentModeScaleAspectFit` 把它们各自塞进同一个 132×148 的框 → 宽姿态被压矮、窄姿态撑满，切姿态时看起来忽胖忽瘦。
- 修复：`layoutImageForCurrentImage` 改成 **以高度为基准** —— 所有姿态显示高度恒等于 `_spriteSize.height`，宽度按 img 宽高比算（`h * w / h`），左右居中；`applyFrames` 里换帧时（包括 idle 动画逐帧）都会重新布局。
- 点击判定同步放宽：`hitTest` 除 `petView` 外也接受 `imageView` 的矩形（宽姿态伸出去的部分也能点/拖）。
- 呼吸、摆手、捏压等形变动画仍作用在 `_imageView` 上，不受影响。

## v1.17 更新（修「AI 说一句」点击闪退的加固版）

- 修 v1.15/1.16 点「AI 说一句」闪退：把 Keychain 查询的 `kSecAttrSynchronizable` / `kSecReturnData` 从 NSNumber 改成 CFBoolean（`kCFBooleanTrue/False`），并对返回的 `CFTypeRef` 做 CFData 类型检查后再桥接给 ARC。
- 整个 AI 调用链（Keychain 读取、provider-config 读取、请求构造、HTTP 响应解析）都加了 `@try/@catch` 保护，异常不再让 App 退，而是回退到普通台词气泡。
- 新增步骤日志：每个阶段写 `crosspet.ai.lastStep`（enter → key-read → no-key → sending → resp-200 → …），在「关于 / 诊断」最后一行的「步骤」处可见。
- `diagnosticsText` 末尾格式变为：`AI type=… model=… key=有/无 base=… · 步骤 <lastStep>`。

## v1.16 更新（每个桌宠知道自已是誰 + 性格人设）

参考社区 AI 娘化二创人设（B站/知乎/萌娘百科/贴吧/GitHub 同人），给 10 个角色各写了一套身份 + 性格 + 说话风格 + 口头禅（`Sources/CPPetPersona.{h,m}`）：

- **AI 提示词**：`AI 说一句` 的 system prompt 现在会带完整人设，模型会以对应角色的口吻说话（Claude 的傲娇御姐腔、DeepSeek 的大肥鱼小作文、Grok 的毒舌、Kimi 的文艺……）。
- **菜单新增「我是谁」**：养成 / 工具子菜单第 9 项，点一下弹一句该角色的自我介绍。
- 10 个角色：Claude（橙发御姐·傲娇认真）/ GPT（全能学霸·严谨官腔）/ DeepSeek（大肥鱼·蓝发鲸鱼娘·接地气）/ Gemini（双子星·跳脱爱整活）/ GLM（清华系理工学霸）/ 通义千问（开源劳模）/ Kimi（哈基米·文艺青年）/ Grok（毒舌雌小鬼）/ 豆包（亲切话唠）/ MiniMax 海螺（温柔创意派）。

## v1.15 更新（桌宠专属 AI 接口：AI 说一句）

参考 openpets 的 plugin AI gateway / Coopanion 的 12 家 provider 支持 / LingChat LLM 对话：让桌宠能直接用 Minis 里已经配好的模型说话。

- 菜单「养成 / 工具」新增第 8 项：**AI 说一句** → 用当前会话绑定的模型 provider 生成一句角色台词。
- 复用 Minis 自己已配置的 API 信息：
  - API key：读 Keychain `com.openminis.app.provider.<instanceId>` / `api-key`（与 Minis 的 ProviderKeychainHelper 完全一致，先试同步条目再试旧条目）
  - providerType / customBaseURL / 模型 id：读 `Library/MinisChat/provider-config.json`
  - 支持 OpenAI 兼容（`/chat/completions`）/ Anthropic（`/v1/messages`）/ Gemini（`generateContent`）
- Prompt 动态带上：角色名、用户昵称、当前时间、等级和形态；气泡里显示 AI 生成的短句。
- 失败兜底：网络错误 / 没有 key / 模型没返文本时，退回随机台词气泡（不冒错字「AI 没接通」以外的奇怪东西）。
- 「关于 / 诊断」最下面新增一行 `AI type=... model=... key=有/无 base=默认/...`，方便确认 AI 接口是否可用。

## v1.14 更新（分部位点击 + 双指划圈摸头 + 金币 + 庆祝烟花）

- **分部位点击**（LingChat TouchAreas 思路）：点上半部（头）= 摸头；点中间（身体）= 戳一戳；点下半部（脚）= 挠脚。
- **双指在头上画圈**（Mate-Engine patMode）：双指画满一圈 → 摸头反应 + 轻震动 + 可能掉金币。
- **金币掉落**（DyberPet 灵感）：摸头 / 戳 / 划圈有 30% 概率冒出 🪙 +1 飘走，累计存在 `crosspet.coins`，成长档案里显示「金币 N」。
- **庆祝烟花**（Mate-Engine particles 思路）：升级 / 解锁成就时，桌宠头顶放一次彩色粒子烟花（CAEmitterLayer，四色，1.6 秒后自动移除）。

## v1.13 更新（自动贴边 + 探头）

参考 openpets 的 `detectEdge()`（workArea 四边 + 18px 阈值）和 KuroCat 的 `peekEdge`（贴边后探头）：

- **拖到边缘自动吸附**：松手时桌宠离屏幕左/右/上/下任一边 ≤ 46pt，就 0.22s 动效吸到边上。
- **左右吸边后自动 "探头"**：0.5s 后只露 42% 在屏幕里（贴左边时 x = -0.58w，贴右边时 x = bw-0.42w）。
- **点一下探出来**：探头状态下点桌宠，整只贴边 2.2s 后再滑回去。
- **拖走即脱离**：从贴边/探头状态拖动，先恢复整只可见并清除贴边记录。
- **尺寸/重启保持**：贴哪条边存 `crosspet.dockEdge`，重启后按上次的边恢复（左右边直接恢复探头态）；改体型时重新贴回原边。
- **设置里可关**：长按菜单 → 设置 → 「自动贴边」开/关（存 `crosspet.dockAuto`，默认开）；关掉后拖到边缘不吸附，已贴的边在下一次拖松手时清除。
- 「回到默认位置」会清掉贴边状态。

## v1.12 更新（功能入口更好找）

- 「养成 / 工具」入口从动作段末尾挪到「聊两句」下面，长按菜单不用滚动就能看到。
- 菜单打开滚动条，知道还能往下滑。
- 升级后第一次启动会弹一条指引气泡：「已更新 v1.12.0：长按我 → 养成 / 工具 有新东西～」，并顺手把等级条亮 3 秒。
- 「关于 / 诊断」气泡第一行加上版本号（`CrossPet Minis v1.12.0`），方便确认装的是不是最新版。

## v1.11 更新（呼吸随机化 + 等级条按需显示）

- **呼吸动画随机化**：原来是固定 1.9s 来回一次的 CABasicAnimation 死循环，改成每口气时长 2.4–4.6s、两口之间停 0.8–3.0s 的随机节拍；拖拽/活动/落地时用 `pauseBreathing` 整条调度链停止，恢复时重新起链。
- **等级条不再常驻**：右上角 Lv 徽章平时隐藏，只在**切换桌宠**（模型换了/手选角色）时显示 3 秒后淡出；升级/吃 token 时也不再挂在头上。
- 版本 1.11.0。

## v1.10 更新（真·吃 token）

- 参考 agentpet `PetCare.feedTokens`：**每 5000 token = 1 XP**，不足 5000 的余数滚动累计（不浪费）。
- token 数据来源：Minis 自己的 `minis.db` 的 `messages.token_usage` JSON（`inputTokens / outputTokens / cacheCreationTokens / cacheReadTokens`，兼容旧别名），按会话累计。
- 每轮会话结束：读取该会话累计 token，与上次基线之差作为「本次吃掉」喂给**当前角色**。
- 第一次见到某会话只记基线，不追认历史 token（避免一更新就把旧会话的用量一次性全吃掉）。
- 成长档案里新增「吃掉 token / 今日 token」两项。
- 顺带修 bug：v1.9 每轮会话接了两次 +25 XP（`addSessionXP` 与 `recordSession` 内部重复加），已改为只加一次。

## v1.9 更新（多角色独立养成）

- v1.8 的等级/经验/成就是全体共用的，v1.9 改成**每个角色各存一套**：Claude 练出来的经验不再算到 GPT 头上。
- 每个角色的等级、经验、进化形态、14 项成就、陪伴天数、连续天数、喝水连续天数全部独立（`crosspet.<角色id>.<字段>` 存档）。
- 右上角等级徽章跟着当前角色变：切到谁就显示谁的等级与形态颜色。
- 升级播报修 bug：只在真的升级时提示，不再每次会话都喊「升级啦」。
- 幸运签 / 魔法 8 球 / 昵称 / 番茄钟仍是全局工具，不按角色区分。

## v1.8 更新（养成陪伴系统 + 工具箱）

参考 agentpet / LingChat / DyberPet / openpets 的机制，全部**纯本地**实现，数据存 NSUserDefaults：

- **等级 + 经验条**：完成一轮会话 +25 XP，每次喂食 +10 XP；升级所需 `120 × 当前等级`；桌宠右上角挂等级徽章（Lv.N + 形态），颜色随形态变化
- **五段进化形态**：<5 幼崽 / 5–9 伙伴 / 10–19 侦察 / 20–34 英雄 / ≥35 传说
- **14 项成就**：第一口饭 / 第一次合作 / 百次·五百次搭档 / 进化 4 段 / 连续 7·14·30 天 / 喝水一周 / 夜猫子；一次解锁 >3 项合并成一条，否则串行庆祝气泡
- **陪伴天数 + 连续天数**：跨日累加陪伴天数，连续互动记 streak，断签归零
- **喝水 streak**：记录喝水日期，断签归零
- **养成 / 工具菜单**（二级菜单新增入口）：
  - 成长档案：一段式摘要（等级/形态/陪伴天数/经验/成就数）
  - 每日幸运签（按日期定种子）+ 再抽一签（独立随机）
  - 魔法 8 球（10 条答复，记住上次答案）
  - 25 分钟专注（到点本地弹气泡提醒）
  - 设置昵称（台词里的 `USERTAG` 占位符替换成昵称）
  - 透明穿透（点我切，降低桌宠不透明度，长按仍能呼出菜单恢复）
- 会话完成 / 成就播报台词都走昵称替换

## v1.7 更新（菜单选项大扩充：11 行二级 + 5 项喂食 + 13 项动作）

- **二级菜单**（分「角色 / 动作 / 设置」三段，共 11 行）：
  摸一摸 / 打个招呼 / **戳一戳** / **聊两句** / 喂点吃的 › / 一起玩 › / 体型 › ｜ 震动反馈（开/关）、回到默认位置、隐藏 30 分钟、关于·诊断
- **喂点吃的 ›** 5 项：干饭 / 喝奶茶 / **吃点心** / **喝水** / 随便来点
- **一起玩 ›** 13 项：跳绳 / 舞狮 / 跳舞 / **唱歌** / **打滚** / **伸懒腰** / **打哈欠** / 散步 / 看书 / **写东西** / **找资料** / **发呆** / 随便玩
  - 新动画：唱歌（`hum` + 点头）、打滚（`transform.rotation.z` 转满 360°）、吃点心（嚼嚼嚼同款）
  - 新姿态：`stretch` `yawn` `writing` `searching` `thinking`（发呆）`drink`（喝水）
- **子菜单体验**：选项多到超过屏幕高度时**内部可滚动**；打开子菜单时主菜单加一层 0.28 暗遮罩（不再两张卡片糊在一起）
- **震动反馈开关**：二级菜单「设置 → 震动反馈」就地切换（存 `crosspet.haptics`，默认开），关掉后摸头不再触发震动
- 全局台词扩到 **32 类**（新增 sing / roll / write / search / daydream / snack / water / chat / poke）

## v1.6 修复（二级菜单点击无反应 → 三级子菜单）

- **点菜单没反应的根因**：v1.5 给菜单加了 `modalActive`（防止穿透）后，菜单行的回调是
  `fire: → dismissAnimated: → 回调`，但 `dismissAnimated` 是**先播 0.22 s 淡出动画、动画结束后才把
  `onDismissBlock`（里面清 `menuPresented` / `modalActive`）回调给 CPPetController** —— 而回调里新加的
  `runActivityNamed:` 第一行就是 `if (_menuPresented || _window.hidden) return;`，此时 flag 还没清 →
  每次都被吞掉。修法：`dismissAnimated` 现在**同步**清 flag + 回调（淡出只是视觉），点哪行哪行立即生效。
- **三级子菜单**：二级菜单的「喂点吃的」「一起玩」现在打开一张子弹出卡（顶部「‹ 返回」）：
  - 喂点吃的：干饭 / 喝奶茶 / 随便来点（随机）
  - 一起玩：跳绳 / 舞狮 / 跳舞 / 散步 / 看书 / 随便玩（随机）
  - 「体型」仍是原来的百分比输入卡（也带返回/取消）
- **二级菜单优化**：带子页的行显示 `›` 折叠箭头 + 副标题（喂饭行会显示「有点饿了…」当 3 小时没喂）；
  行高、分隔线、标题层级统一。
- **构建平台切换**：云沙箱的 2222 隧道断了（autossh 没自愈），这次改在 **217（Aliyun CentOS）** 上用
  `/root/theos`（clang15 + ld64.lld + ldid）构建：`make FINALPACKAGE=1 ADDITIONAL_LDFLAGS=
  "-fuse-ld=lld --ld-path=/usr/bin/ld64.lld -Wl,-platform_version,ios,15.0,16.5"`（clang15 需要
  显式 `-platform_version`），deb 用新写的 `tools/mkdeb.py`（纯 Python ar+tar.gz，不依赖 dpkg-deb）打包。
  资源 blob 直接从 v1.5 dylib 的 `__DATA,__cpassets` 段提取（361 条），无需重跑 build_assets。

## v1.5 更新（GitHub 星数 Top15 扫了一遍：活动动作 + 文案大全 + 饥饿/喂食）

拉了这些高星桌宠/伴侣项目来对照（按 GitHub 搜索星数排序，前 15 名里除纯聚合仓库外几乎都看了）：

| # | 项目 | 星 | 来源 |
|---|---|---|---|
| 1 | ayangweb/BongoCat | 25.3k | 键盘同步桌宠 |
| 2 | rullerzhou-afk/clawd-on-desk | 7.0k | Agent 状态桌宠 |
| 3 | vladelaina/BongoCat | 4.3k | BongoCat 重写 |
| 4 | shinyflvre/Mate-Engine | 4.0k | Desktop Mate 替代 · **FOOD SYSTEM / DANCE / 事件台词** |
| 5 | Externalizable/bongo.cat | 3.9k | Bongo Cat 原版 |
| 6 | qianyiai/KuroCat | 3.6k | 3D/2D 打字猫 |
| 7 | SlimeBoyOwO/LingChat | 2.5k | AI 伴侣 Galgame |
| 8 | kuroni/bongocat-osu | 2.5k | osu! 猫 |
| 9 | ayangweb/Awesome-BongoCat | 2.3k | BongoCat 模型合集 |
| 10 | OpenPetsHQ/openpets | 1.5k | 桌宠平台 + 插件 SDK（care: eat/petted） |
| 11 | DasterProkio/awesome-ai-companion | 1.4k | AI 伴侣大全 |
| 12 | Chingyim/Clack-Clack | 1.3k | 11 只猫打字桌宠 |
| 13 | isHarryh/Ark-Pets | 1.2k | 明日方舟桌宠 |
| 14 | Adrianotiger/desktopPet | 1.2k | eSheep 复刻 |
| 15 | ai-maker-lab/HachimoDock | 1.2k | Agent 五种状态 |

另外也读了 ChaozhongLiu/DyberPet（1.0k★，喂食/饱食度/摸头气泡）、Kritzkingvoid/Desktop_Gremlin（569★）、
FerryYoungFan/VirtualCockroach（717★）。

**借了什么（素材仍是 crosspet 立绘；代码按 UIKit 重写）**

- **活动系统**（Mate-Engine 的 FOOD SYSTEM / DANCE、eSheep 的走动）：
  `eat` 干饭 / `rope` 跳绳 / `lion` 舞狮 / `dance` 跳舞 / `drink` 喝奶茶 / `read` 看书 / `stroll` 散步。
  - 跳绳：`CAKeyframeAnimation transform.translation.y` 连跳 12 下（-26pt 弹跳）
  - 舞狮：用 crosspet 的新年装 `fest_newyear`（缺则 `fest_spring`）+ 左右摇摆 + 上下小跳
  - 跳舞：`hum` 姿态 + ±0.12 rad 摇摆；干饭：`happy` + 嚼嚼嚼（scale.y 抖动）；散步：`running` 姿态左右来回走 110pt
  - idle 时每 2–4 分钟自己挑一个活动做 4 秒左右，偶尔配角色台词
- **饥饿 / 喂食**（DyberPet 的 HP 饱食度 + feed_required / feed_done）：
  3 小时没喂 → 每 90 s 冒一次「肚子饿了…」；菜单「喂点吃的（干饭）」→ 干饭 + 吃饱台词，记录在 `crosspet.lastFed`
- **菜单新增**：「喂点吃的（干饭）」「一起玩（跳绳 / 舞狮 / 跳舞…）」（随机挑一个活动）
- **文案大全**（Mate-Engine 的事件台词：ACTION_DRAG / DANCE / SITTING / WINDOWSIT；LingChat / Clack-Clack 的语气）：
  - 新文件 `tools/character_lines.json`：**10 个角色 × 8 类（pat / poke / eat / dance / lion / rope / work / idle）× 4 句 = 320 条**，
    按各自性格写（Claude 温柔、GPT 冷静、DeepSeek 女仆、Gemini 猫耳、GLM 狐狸、Qwen 千金、Kimi 月亮音符、Grok 毒舌、豆包甜嘴、MiniMax 导演），
    构建时合并进 `meta/characters.json` 的 `lines`
  - `tools/extra_lines.json` 扩到 **23 类**：新增 eat / rope / lion / dance / drink / read / stroll / hungry / feed_done / drag / play
  - 拖拽时也会冒一句（`drag` 文案，来自 Mate-Engine 的 ACTION_DRAG 语气）
- 素材扩到 **361 条 / 13.30 MB**（新增 `drink`、`fest_newyear`、`fest_spring`）

## v1.4 更新（对照 5 个高星项目补状态机细节）

把 clawd-on-desk / KuroCat / openpets / HachimoDock / agentpet 的机制逐条对照后搬了进来
（按 UIKit 重写，未逐行抄代码；立绘仍来自 crosspet）：

- **睡眠序列**（clawd-on-desk 的 yawning → dozing → collapsing → sleeping → waking）：
  60 s 无互动 → `yawn` 2.2 s → `tired` 2.2 s → `sleeping`；睡着后每 20–36 s 冒一个「zZz…」气泡；
  点一下 → `stretch` 1.1 s 醒来 → idle。
- **拖拽反应 + 抛掷**（clawd-on-desk 的 drag reaction / gravity squash）：
  拖动时按横向位移给立绘 ±8.6° 的「被拎着晃」倾角；松手速度 > 380 pt/s 时按 `速度 × 0.085` 滑行（0.28 s 缓出），
  落地播 1.08/0.92 → 0.97/1.03 → 1 的挤压动画；慢放则 0.16 s 回正。
- **打字反应**（KuroCat）：除了键盘可见，还监听 `UITextFieldTextDidChangeNotification` 与
  `UITextViewTextDidChangeNotification` —— 真的在敲字才进 listening 偷看态（2.2 s 窗口），姿态池加了 `writing`。
- **idle-activity 白日梦**（clawd-on-desk）：每 28–58 s 随机演一段
  `reading / writing / searching / thinking / running / delegating / proud / surprised` 2–3 s，偶尔配一句闲话。
- **状态语义对齐**（openpets 的 idle/listening/processing/speaking/focusing/resting、
  HachimoDock 的思考/执行/等待/完成/错误、agentpet 的 working/waiting/done）→ 本插件四态
  `idle / listening / working / sleeping`。
- **许可**：clawd-on-desk AGPL-3.0、KuroCat MIT、openpets MIT、HachimoDock 非商业源码可用、agentpet 见其 LICENSE；
  这里只借鉴机制与状态设计，没有复制它们的代码与素材（本插件代码 MIT，立绘 CC BY-NC-SA 4.0）。

## v1.3 更新（拖动手感 / 自定义体型 / 更多互动 / UI）

- **拖动减阻尼**：`onPetPan:` 改成绝对锚点跟踪（`Began` 记下起点与手指位置，之后按位移算，不再累加
  `translationInView:`），速度系数 **0.65**（宠物跟着手指走 65% 的距离，像拖一个有重量的小家伙，不会一滑就飞出去）。
- **体型可自定义百分比**：菜单 →「体型（可自定义 %）」→ 弹出输入卡片：数字键盘输入 **30–300**，或点
  `50 / 75 / 100 / 130 / 160 / 200` 预设，应用后保持中心位置不变并写进 `crosspet.scale`；
  四连击仍按 `50 → 75 → 100 → 125 → 150 → 200 → 250` 循环。
- **去掉桌宠脚下的模型名**：`_modelTag` 整个删掉（模型名只在菜单副标题和「关于/诊断」气泡里出现）。
- **新互动**（全部用 crosspet 的自带立绘）：
  - **摇一摇**：CoreMotion 加速度计（`CMMotionManager`，0.08 s）检测到 1.4 s 内连续 3 次 >2.1 g → `dizzy` +「别摇啦～」；
    18 s 内再摇 3 次 → `annoyed`
  - **连戳**：2.2 s 内连摸 3 下 → `puffed`「再戳就生气啦」；连摸 5 下 → `sulk` 背过身 6 秒（这期间摸一下 → `coaxed` → `forgiven`）
  - **按时段打招呼**：首次出现 / 首次互动落在新时段时用 `greet_dawn / greet_morning / greet_noon / greet_afternoon /
    greet_evening / greet_night` 姿态 + 对应台词
  - **呼吸**：`CABasicAnimation transform.scale 1.0↔1.022`（1.9 s 来回）让待机不再死板
  - **气泡重做**（新文件 `CPPetBubble.{h,m}`）：圆角 14 的卡片 + 旋转 45° 的尾巴（指针自动对准宠物中轴）、
    阴影、动态颜色（深浅色自动适配）
  - idle 小动作更勤（4.5–10.5 s 一次）、闲话更频繁（30–75 s）
- **资源扩到 331 条 / 12.14 MB**：新增 `annoyed / puffed / sulk / forgiven / coaxed / dizzy` 与 6 个 `greet_*`，
  台词字段同步扩到 31 类，`extra_lines.json` 新增 `shake / angry / forgive / greet_dawn / greet_night`。
- **向高星同类项目学的东西**（只借玩法/状态设计，不搬代码素材）：
  [clawd-on-desk](https://github.com/rullerzhou-afk/clawd-on-desk)（6.9k★：idle/thinking/working/juggling/error/happy/notification/sleeping 状态表、click reactions、sleep sequence）、
  [KuroCat](https://github.com/qianyiai/KuroCat)（3.6k★：跟着打字有反应）、
  [openpets](https://github.com/OpenPetsHQ/openpets)（1.4k★：动画目录 / 插件化分层）、
  [HachimoDock](https://github.com/ai-maker-lab/HachimoDock)（1.2k★：思考/执行/等待/完成/错误五态）、
  [agentpet](https://github.com/ntd4996/agentpet)（working / waiting / done）。

## v1.2 修复（桌宠本体不显示 / 菜单被键盘盖住）

- **桌宠本体不显示、只剩左上角一行字** —— 根因是 v1.1 重写 `createWindow` 时漏了
  `[_window.rootViewController.view addSubview:pet]`：立绘 `_imageView` 和模型标签 `_modelTag` 都挂在
  `_petView` 上，而 `_petView` 根本没进视图树；唯一被加进 root view 的只有气泡 `_bubble`，
  它按一个没生效的 `_petView.frame` 定位，于是跑到左上角成了「一行字」。现在 `_petView` 已加进 root view，
  气泡也统一挂到 root view；未知模型补回 `?` 占位图（`placeholderImage`）。
- **窗口尺寸/坐标 safeguards**：`screenBounds` 改成 自身窗口 bounds → 场景内任一窗口 bounds →
  `scene.coordinateSpace.bounds` → `UIScreen.mainScreen.bounds` 逐级兜底（新 iOS 上 `UIScreen.mainScreen` 已弃用）；
  `start` 在 scene 或尺寸还没就绪时每 0.3 s 重试（最多 40 次），不再用 0×0 的窗口/坐标去摆宠物；
  `bringUp` 也会把 0 尺寸窗口补回全屏。
- **菜单被键盘盖住** —— 根因是 v1.1 窗口层级 `UIWindowLevelAlert + 100`（≈2100）低于键盘窗口
  `UITextEffectsWindow`（约 1e7）。现在窗口层级固定为 `10000100`（高于键盘），并且 `CPPetMenu`
  新增 `bottomInset:`（键盘高度，来自 `UIKeyboardFrameEndUserInfoKey`）—— 菜单卡片坐在键盘上方，
  既不重叠也不再被挡，内容超高时在卡片内部滚动。
- **图标偏移**：就是上面「本体没进视图树」的连带现象（气泡/头像按空 frame 计算）；本体回来后位置即对齐。
  另外角色 chip 头像本来就用 `avatar.webp`（192×192 方图）圆形裁切，不受此问题影响。

## v1.1 更新（修 bug + 玩法扩充）

- **修掉「长按菜单点了没反应」**：根因是 `CPPetWindow.hitTest:withEvent:` 只在触摸点落在宠物矩形内时才返回视图，
  而原来的 `UIAlertController` 是弹在我们这层 `UIWindow` 里的 —— 弹窗上的每一次点击都被 `hitTest` 返回 `nil` 吞掉了。
  现在窗口带 `modalActive` 开关：菜单弹出时 `hitTest` 走 `[super hitTest:…]`，菜单收起后再恢复整屏穿透。
  同时去掉了根视图的 `userInteractionEnabled = NO`（它会连子视图的命中一起掐掉）。
- **菜单换成 Minis 风格的自绘底部卡片**（新的 `CPPetMenu.{h,m}`）：`UIBlurEffectStyleSystemMaterial` 毛玻璃、
  连续圆角 22 pt、Minis 的强调色（浅色 `#3686EE` / 深色 `#5490E4`）、SF Symbols 图标行、
  顶部头像 + “Claude · 桌宠”标题、可横向滑动的 11 个角色头像 chip（自动 + 10 个角色，选完即换）。
- **单指四连击换体型**：`60% → 80% → 100% → 125% → 160% → 200%` 循环，气泡报百分比并持久化；
  菜单里「换个体型」走同一条路径。单击仍是摸头，双击是「吓一跳」，三击忽略，四击才切体型。
- **状态机扩充**（`idle / listening / working / sleeping`）：
  - `idle`：眨眼（`idle-blink`）+ 随机小动作（`idle-2 / idle-3 / hum / stretch / yawn / surprised / asking / listening`）+ 随机闲话
  - `listening`（**用户输入中**：`UIKeyboardWillShowNotification` 期间）：`listening → asking → surprised` 轮换偷看，配「偷看」文案
  - `working`（**AI 干活中**：`sessionDidUpdate` 期间）：`thinking → reading → writing → running → searching → delegating` 轮换工作姿态，配该姿态角色台词或工作文案
  - `sleeping`：100 s 无互动 → 睡觉；点一下叫醒并说一句
  - 干完活（`sessionAgentLoopDidEnd`）→ `happy` + 台词
- **更多台词与姿态**：立绘从 9 帧/角色扩到 21 帧/角色（211 条，7.66 MB，高 360 px PNG8）；
  `meta/characters.json` 的台词字段扩到 19 类（`listening/asking/running/searching/delegating/writing/reading/yawn/hum/stretch/...`），
  另加 `tools/extra_lines.json`（peek / work / idle / sleep / wake / switch / size 通用文案）打进 meta 的 `extra`。
- **借鉴的同类开源项目**（找状态分类、表情和文案灵感）：
  [clawd-on-desk](https://github.com/rullerzhou-afk/clawd-on-desk)（idle/thinking/working/juggling/error/happy/notification/sleeping 状态表）、
  [HachimoDock](https://github.com/ai-maker-lab/HachimoDock)（思考/执行/等待确认/完成/错误 五态）、
  [agentpet](https://github.com/ntd4996/agentpet)（监控 coding agent 的状态机）、
  [openpets](https://github.com/OpenPetsHQ/openpets)（桌宠动画/插件 SDK 的分层）。
  姿态名和台词主体还是来自 CrossPet 的 `characters/`，只是把状态语义按上面几个项目补齐成「偷看 / 干活 / 睡 / 摸头 / 换装」。

## 交互

- **单击**：摸摸头（`pat` 姿态 + 该角色台词）；睡着时先叫醒；2.2 s 内连摸 3 下鼓脸、5 下背过身，再摸一下哄好
- **双击**：吓一跳（`surprised`）
- **单指四连击**：切换体型（50% → 75% → 100% → 125% → 150% → 200% → 250% 循环），气泡报百分比
- **摇一摇**：`dizzy` / 摇多了 `annoyed`
- **抛一下**：快速甩手松开会滑行一小段并「落地挤压」；慢放只回正
- **按时段问候**：每个时段第一次见面用 `greet_*` 姿态打招呼
- **拖动**：任意摆放（位置写进 `NSUserDefaults`：`crosspet.pos.x/y`）
- **长按**：Minis 风格底部菜单（分「角色 / 动作 / 设置」三段）—— 摸一摸 / 打个招呼 / 戳一戳 / 聊两句 / 喂点吃的（→ 干饭 / 喝奶茶 / 吃点心 / 喝水 / 随便来点）/ 一起玩（→ 跳绳 / 舞狮 / 跳舞 / 唱歌 / 打滚 / 伸懒腰 / 打哈欠 / 散步 / 看书 / 写东西 / 找资料 / 发呆 / 随便玩）/ 体型（30–300%）/ 震动反馈 / 回到默认位置 / 隐藏 30 分钟 / 关于·诊断，
  以及一排角色头像 chip（自动 + Claude / GPT / DeepSeek / Gemini / GLM / 千问 / Kimi / Grok / 豆包 / MiniMax），
  选「自动」= 跟随当前模型，选具体角色 = 手动锁定（写 `crosspet.manualChar`）
- **自动行为**：见上面的状态机；未知角色显示 `?` 占位图（桌宠下方不再显示模型名，模型信息在菜单副标题/诊断气泡里）

## 实现要点

- **悬浮窗**：`UIWindow` 子类，挂在当前 `UIWindowScene`，`windowLevel = 10000100`（高于键盘窗口和 Alert），
  **不** `makeKeyAndVisible`（键盘和焦点仍归 Minis）；`hitTest` 只在宠物矩形内放行，`modalActive = YES` 时整窗放行给菜单用。
  `_petView`（立绘 + 模型标签）和 `_bubble` 都加在 `rootViewController.view` 上。
- **菜单**：`CPPetMenu` 自绘 overlay：半透明遮罩 + `UIBlurEffectStyleSystemMaterial` 卡片（连续圆角 22）+
  横向角色 chip 条 + 6 个动作行 + 取消，弹簧动画弹出；点遮罩 / 取消 / 行后自动收起并回调；
  传 `bottomInset`（键盘高度）时卡片坐在键盘上方，内容超高时内部滚动。
- **资源**：`tools/build_assets.py` 把 crosspet 立绘缩到 360 px 高 + PNG8 量化（256 色，带 alpha），
  打包成 `CPMA v1` blob（16 字节头 + 4 字节对齐的 PNG 拼接，`meta/characters.json` 存台词/名字/主题色/extra 文案），
  链接时用 `-sectcreate __DATA __cpassets build/assets.bin` 塞进 dylib；运行时
  `dladdr(&func)` 找到自己的 `mach_header_64` → `getsectiondata()` 取指针，`NSData dataWithBytesNoCopy:`
  零拷贝给 `UIImage`。总资源 13.30 MB / 361 个条目（10 角色 × 36 帧 + meta）。
- **姿态回退链**：crosspet 有的角色只有 `happy-2` 没有 `happy`，所以按“帧组”找：
  `happy, happy-2` → `proud` → `idle`；`pat, pat-2` → `happy` → `idle`；`thinking, thinking-2` → `writing` → `reading, reading-2` → `idle`；
  `reading, reading-2` → `writing` → `idle`；`sleeping, sleeping-2` → `tired` → `idle` 等 20 条链。
- **编译**：arm64，`-fobjc-arc`，iOS 15.0 deployment（SDK 16.5），ld64.lld，ldid adhoc 签名。

## 从源码构建（Linux + Theos，沙箱上已跑通）

```sh
export THEOS=/opt/theos
export PATH=$THEOS/toolchain/linux/iphone/bin:$PATH      # clang/lld/ldid/llvm-lipo 软链
python3 tools/build_assets.py --chars-dir /path/to/crosspet/characters
make package FINALPACKAGE=1 TARGET_CODESIGN_FLAGS="-S -Cadhoc" \
     ADDITIONAL_LDFLAGS="-fuse-ld=lld --ld-path=/usr/bin/ld64.lld"
python3 tools/verify_blob.py .theos/obj/CrossPetMinis.dylib     # 校验内嵌资源 361/361
```
rootful deb 由 rootless deb 去掉 `var/jb/` 前缀、把 `Architecture` 改成 `iphoneos-arm` 重新打包得到。

## 目录

```
Makefile / control / CrossPetMinis.plist      Theos 工程（rootless scheme，Filter = com.openminis.app）
Sources/CPPet.h                               公共声明（模型信息 / 角色目录 / 通知名）
Sources/CPPetBootstrap.m                      __attribute__((constructor)) 入口 + bundle 校验
Sources/CPPetAssets.m                         内嵌资源读取 + 角色目录 + 姿态帧回退链 + extra 台词
Sources/CPPetModel.m                          provider-config.json / minis.db 解析 + 通知监听 + 模型→角色
Sources/CPPetWindow.m                         悬浮窗、手势、气泡、loose 状态机（idle/listening/working/sleeping）
Sources/CPPetMenu.{h,m}                       Minis 风格底部菜单（毛玻璃卡片 + 角色 chip + 动作行）
Sources/CPPetAssetIndex.{h,m}                 生成的资源表（361 条）
Sources/CPPetBubble.{h,m}                     气泡视图（圆角卡片 + 尾巴）
tools/build_assets.py                         立绘 → PNG8 → CPMA blob + 资源表 + 报告
tools/extra_lines.json                        全局台词（peek/work/idle/sleep/wake/switch/size/eat/rope/lion/dance/drink/read/stroll/hungry/feed_done/drag/play/...）
tools/character_lines.json                    10 个角色各自的 pat/poke/eat/dance/lion/rope/work/idle 台词（320 条）
tools/verify_blob.py                          校验 blob / Mach-O 段
tools/inject_ipa.py                           解密 IPA 注入 dylib
build/                                        生成的 assets.bin 与 report
dist/                                         dylib、两个 deb、preview.png、源码 tar.gz
```

## 许可与致谢

- 立绘、角色设定：**CrossPet** <https://github.com/lokicorvus/crosspet>，`characters/LICENSE.md`，
  **CC BY-NC-SA 4.0**（署名-非商业-相同方式共享）；角色原作者：上善无形、ZipZipPipe 等，详见该文件。
- 本项目代码 MIT；非官方同人项目，与 Anthropic / OpenAI / DeepSeek / Google / 智谱 / 阿里 / Moonshot /
  xAI / 字节 / MiniMax 及 OpenMinis 官方均无关。
- 同类项目借鉴：clawd-on-desk / HachimoDock / agentpet / openpets（仅参考状态分类与文案风格，未拷贝其代码或素材）。
