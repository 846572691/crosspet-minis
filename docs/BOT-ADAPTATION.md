# Minis Bot 1.17 IPA 解析与主版差异

解析对象：`shared-527E486B_Minis Bot_1.17_TF.ipa`，SHA256 `dcbe3b11f6fee3a0fc9cb4f6ea92c93e567597b12397df1a84d121a5e95b989a`，在隧道云沙箱 `/root/crosspet-bot/inspect` 解压分析。

## 1. 宿主元数据

- `CFBundleIdentifier` = `app.openminis.bot`；`CFBundleDisplayName` = `Minis Bot`；`CFBundleName` = `Minis`；`CFBundleExecutable` = `Minis`
- `CFBundleShortVersionString` = `1.17`；`CFBundleVersion` = `9`；`MinimumOSVersion` = `18.0`；`DTSDKName` = `iphoneos27.2`
- `LC_BUILD_VERSION` platform=2 (iOS)，minos=16.0，sdk=27.2.0；Mach-O arm64 EXECUTE，85 MB
- URL schemes：`app.openminis.bot` / `minisbot` / `minisbot-mcp`
- 嵌入框架：`FFmpeg`、`RealTimeCutVADCXXLibrary`、`libavcodec`、`libavfilter`、`libavformat`、`libavutil`、`libswresample`、`libswscale`
- 扩展：`AgentWidgetExtension.appex`、`MinisFileProvider.appex`、`MinisShare.appex`
- 系统链接：UIKit 等常规框架 + `/usr/lib/libsqlite3.dylib`

## 2. 与现有主版的相同点（为什么复用核心逻辑）

| 层 | Bot 实测字符串 | 现有插件依赖 |
|---|---|---|
| 数据目录 | `MinisChat/minis.db`、`MinisChat/provider-config.json`、`provider-config.db` | 一致 |
| SQLite | `messages.token_usage`、`sort_order`、`error_info`、`model_id`、`model_display_name`、`provider_type`、`provider_instance_id`、`sessions.parent_session_id` | 一致 |
| provider 配置 | `sessionBindings`、`instances`、`customBaseURL`、`appendV1Suffix`、`customUserAgent`、`azureMode`、`credentialType`、`providerType`、`provider_instances` | 一致 |
| Keychain | `com.openminis.app.provider.`、`manual-oauth-token`、`api-key` | 一致 |
| App Group | `group.com.openminis.app` | 一致 |
| 通知 | `sessionDidUpdate`、`sessionDidCreate`、`sessionAgentLoopDidEnd`、`sessionModelBindingChanged`、`newChatRequested`、`moveInputToSession`、`sessionsDeletedElsewhere`、`chatInputAppendRequested` | 一致 |
| 输入框 | `PastableTextView`、`PastableUITextView`、`ComposerActionChannel`、`UITextViewTextDidChangeNotification` | 一致 |

## 3. 必须隔离的差异

1. Bundle ID 从 `com.openminis.app` 变为 `app.openminis.bot`，现有 plist 过滤器和 `CPShouldRunHere`（含 `com.openminis.` 前缀放行）都无法匹配 Bot。
2. Bot 最低系统 18.0，主版插件 control 写 `firmware (>= 15.0)`；Bot 包写 `firmware (>= 18.0)`。
3. 安装包名、dylib、plist、调试开关、文档全部独立，避免两个 App 同时安装时相互覆盖或误注入。
4. Bot 版额外 FFmpeg / libav* 框架与三个 appex 与主程序绑定，插件不链接、不注入 appex。

## 4. 适配清单

- `CrossPetMinisBot.plist`：`Filter.Bundles = (app.openminis.bot)`
- `Sources/CPPetBootstrap.m`：只放行 `app.openminis.bot`；移除 `com.openminis.` 前缀放行；调试键 `CROSSPET_BOT_FORCE` / `crosspetbot.debugForce`
- `Makefile`：`TWEAK_NAME = CrossPetMinisBot`，`PACKAGE_VERSION = 1.0.0`
- `control`：`Package: com.crosspet.minisbot`，`Depends: firmware (>= 18.0), mobilesubstrate`
- `Sources/CPPetWindow.m`：`kPetVersion = @"1.0.0-bot"`
- `tools/inject_ipa.py`：安装名 `@executable_path/Frameworks/CrossPetMinisBot.dylib`
- `README.md`、本文件、测试：独立目录与独立发布产物

## 5. 解析与验证边界

字符串与 Mach-O 头解析确认了上述字段存在于 Bot 二进制；未运行 Bot App、未读取真实用户数据、未验证 iOS 18 真机运行。Swift 内部状态 `AIChatViewModel.activeSessionId` 与主线一样没有确认的公开切页通知，沿用 `CPVisibleSessionChanged` 可选入口；同模型同稿静默复用输入框的边界仍待 Bot 真机验证。
