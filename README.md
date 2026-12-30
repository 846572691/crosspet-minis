# CrossPet Minis

给 [Minis（OpenMinis）](https://github.com/OpenMinis/OpenMinis) 的 iOS 悬浮桌宠 dylib：识别当前聊天会话用的模型，自动换成对应角色，会动、会撒娇、会陪你玩，还能帮你改提示词。

> 一个 **Minis 插件**：不越狱可注入 IPA，越狱可直接装 deb；只注入 `com.openminis.app`。

> 非官方同人项目，与 OpenMinis 及 Anthropic / OpenAI / Google / DeepSeek / 智谱 / 阿里 / Moonshot / xAI / 字节 / MiniMax 官方无关。

![preview](docs/preview.png)

## 关于 Minis

[Minis（OpenMinis）](https://github.com/OpenMinis/OpenMinis) 是一款 iOS 上的 AI 聊天 App，可以在里面接自己的模型 provider 开会话。本插件通过 Theos dylib 注入挂在 Minis 进程里（过滤器只匹配 `com.openminis.app`），**不改动 Minis 本身**：

- 读 Minis 的会话模型绑定、`provider-config.json` / `provider-config.db`、`minis.db` 的 token 用量 → 驱动桌宠换角色和升级
- 用 Minis 里已配置好的模型/Key 来做「优化提示词」「聊两句」，不额外要求你填 API key
- 悬浮窗挂在 Minis 的 `UIWindowScene` 上（`windowLevel` 高于键盘），不抢键盘焦点；长按菜单 / 气泡都是自绘，风格跟 Minis 对齐
- 卸载（删 deb / 删 dylib）即完全恢复，不残留

如果你还没装 Minis，先装它；这个仓库只是给 Minis 用的桌宠插件。

## 它是什么

- **跟随模型**：读 Minis 的 `provider-config.json` / `minis.db`，按 CrossPet 的映射规则把 10 家模型换成 10 个角色（Claude / GPT / DeepSeek / Gemini / GLM / 千问 / Kimi / Grok / 豆包 / MiniMax），也能在菜单里手动锁定。
- **13 套皮肤**：驯鹿暖冬 / Claude 卫衣 / 魔术师 / 圣诞领航员 / 圣诞奇迹 / 降智龙崽 / 圣女 / 送礼小鲸 / 毛衣 / 睡衣 / 冬装 / 反重力 / 群星，随角色自动换，也可在「换装」里点选。
- **手势**：摸头（连摸 3 下鼓脸、5 下背过身、再摸哄好）、分部位点击（头 / 身 / 脚）、双击、摇一摇、抛一下、双指划圈、单指四连击改体型（50%–250%）、拖动、贴边探头。
- **养成**：5000 token = 1 XP（读 `minis.db` 的 token 用量），按角色独立升级 / 进化形态 / 14 项成就 / 陪伴天数；饥饿 · 心情 · 精力三维状态；喂食、情绪打卡、每日 3 委托、小游戏（猜拳 / 骰子 / 硬币）、金币掉落。
- **一起玩**：放烟花 🎆（元旦 / 春节当天自动大烟花 + 换装）、跳舞模式、漫游、晚安休眠、跳绳、打滚、伸懒腰……不理它 100 秒会睡着，点一下叫醒；按时段问候。
- **提示词工具**：把桌宠拖到输入框双击 → 用 Minis 里已配置的模型优化提示词（只增不删、截断检测 + 重试、写回输入框，再双击还原原文）；打字时给出实时建议气泡；也能「聊两句」。
- **全本地**：数据只存 `NSUserDefaults`（`crosspet.*`），`minis.db` 只读；除提示词功能走你已配置的模型外，插件自身不联网。

## 安装

从 Releases 下载（版本 `1.31.2`）：

| 文件 | 用途 |
|---|---|
| `com.crosspet.minis_1.31.2_iphoneos-arm64.deb` | 越狱 rootless（Dopamine / palera1n rootless / ElleKit），装到 `/var/jb` |
| `com.crosspet.minis_1.31.2_iphoneos-arm.deb` | 越狱 rootful（checkra1n / unc0ver 等） |
| `CrossPetMinis.dylib` | 单文件（立绘已内嵌），给注入工具 / IPA 注入用 |

```sh
dpkg -i com.crosspet.minis_1.31.2_iphoneos-arm64.deb    # rootless
dpkg -i com.crosspet.minis_1.31.2_iphoneos-arm.deb      # rootful
killall -9 Minis
```

不越狱可以用 `tools/inject_ipa.py` 注入已解密的 IPA（TrollStore / ESign / Sideloadly 重签安装）：

```sh
python3 tools/inject_ipa.py Minis.ipa Minis-CrossPet.ipa --dylib dist/CrossPetMinis.dylib
```

过滤器 `CrossPetMinis.plist` 只注入 `com.openminis.app`。系统要求：arm64，iOS 15+。

## 从源码构建

需要 Theos（Linux 即可）、Python 3 + Pillow + pngquant。

```sh
export THEOS=/opt/theos
export PATH=$THEOS/toolchain/linux/iphone/bin:$PATH
make package FINALPACKAGE=1 TARGET_CODESIGN_FLAGS="-S -Cadhoc" \
     ADDITIONAL_LDFLAGS="-fuse-ld=lld --ld-path=/usr/bin/ld64.lld"
python3 tools/verify_blob.py .theos/obj/arm64/CrossPetMinis.dylib   # 应输出 VERIFY OK: 754/754 entries
```

仓库已带 `build/assets.bin`（754 条目 / 15.58 MB，沿用 v1.25.2 素材）。想从 CrossPet 原始素材重建：

```sh
git clone --depth 1 --filter=blob:none --sparse https://github.com/lokicorvus/crosspet
cd crosspet && git sparse-checkout set characters/<角色目录>...
python3 tools/build_assets.py --chars-dir ../crosspet/characters
python3 tools/add_skins.py                      # 追加皮肤帧（按需）
python3 tools/normalize_width.py build/assets.bin
python3 tools/requantize_assets.py              # 96 色 / pngquant 重压
python3 tools/verify_blob.py build/assets.bin
```

## 目录

```
Makefile / control / CrossPetMinis.plist   Theos 工程（rootless scheme）
Sources/
  CPPet.h                 公共声明（模型信息 / 角色目录 / 通知名）
  CPPetBootstrap.m        constructor 入口 + bundle 校验
  CPPetModel.m            provider-config.json / minis.db 解析 + 通知监听 + 模型→角色
  CPPetAssets.m           内嵌资源读取（CPMA blob）+ 皮肤解析 + 姿态帧回退链
  CPPetAssetIndex.{h,m}   生成的资源表（754 条）
  CPPetWindow.m           悬浮窗、手势、状态机、皮肤、烟花（CAEmitterLayer）、气泡
  CPPetBubble.{h,m}       气泡（打字机 + 弹簧）
  CPPetMenu.{h,m}         Minis 风格长按菜单（Hero 状态卡 / 宫格 / 角色条 / 二级子卡）
  CPPetProgress.{h,m}     经验等级、进化形态、成就、陪伴 / 连续天数、成长档案
  CPPetExtras.{h,m}       三维状态、情绪打卡、每日委托、小游戏、主题色
  CPPetAI.{h,m}           复用 Minis 已配置的模型（openai / responses / anthropic / gemini 协议兼容）
  CPPetPersona.{h,m}      10 个角色的人设、口癖、台词
tools/
  build_assets.py         CrossPet 立绘 → PNG8 → CPMA blob + 资源表 + 报告
  add_skins.py            追加换装皮肤帧 + meta/skins
  normalize_width.py      姿态宽度归一化（等高 + 收到中位宽）
  requantize_assets.py    全量 96 色重压
  verify_blob.py          校验 blob / Mach-O __cpassets 段
  check_assets.py         素材尺度体检
  inject_ipa.py           解密 IPA 注入 dylib
  mkdeb.py                打 deb（rootless / rootful）
  character_lines.json    角色台词            extra_lines.json  通用台词
build/                    assets.bin + assets_report.txt
docs/                     preview.png、CHANGELOG.md
```

## 许可与致谢

- **代码**：MIT（见 `LICENSE`）
- **立绘、角色设定、台词**：来自 [CrossPet](https://github.com/lokicorvus/crosspet)，采用 **CC BY-NC-SA 4.0**（署名-非商业-相同方式共享，见 `LICENSE-ART.md`），禁止商用。角色原作者：上善无形、ZipZipPipe 等，详见 CrossPet 仓库 `characters/LICENSE.md`。
- 同类开源项目借鉴（机制 / 状态分类 / 文案风格，未拷贝代码与素材）：openpets、Coopanion、LingChat、DyberPet、Mate-Engine、agentpet、clawd-on-desk、HachimoDock、KuroCat。
- 宿主数据结构与实现参考：OpenMinis（读取其 provider 配置 / `minis.db`、输入框 undo 清理）。

完整更新记录见 [docs/CHANGELOG.md](docs/CHANGELOG.md)。
