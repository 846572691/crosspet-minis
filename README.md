# CrossPet Minis Bot

给 **Minis Bot 1.17**（`app.openminis.bot`，iOS 18.0+）的 iOS 悬浮桌宠 dylib。基于 CrossPet Minis 1.31.4 源码独立适配，独立包名 `com.crosspet.minisbot`、独立 dylib `CrossPetMinisBot.dylib`、独立过滤器 `CrossPetMinisBot.plist`，与主版 `com.crosspet.minis` / `com.openminis.app` 完全隔离，可同时安装。

> 不越狱可注入已解密的 Minis Bot IPA；越狱装 rootless deb。只注入 `app.openminis.bot`；不注入主版 Minis、不注入扩展。

## 与现有主版的区分

| 项目 | 现有主版 | Bot 版 |
|---|---|---|
| Bundle ID | `com.openminis.app` | `app.openminis.bot` |
| App 显示名 | Minis | Minis Bot |
| 分析版本 | 主线（iOS 15+） | 1.17 / build 9，MinimumOSVersion 18.0，SDK 27.2 |
| deb 包名 | `com.crosspet.minis` | `com.crosspet.minisbot` |
| dylib / plist | `CrossPetMinis.{dylib,plist}` | `CrossPetMinisBot.{dylib,plist}` |
| 过滤器 | `com.openminis.app` | `app.openminis.bot` |
| 启动校验 | `com.openminis.app` / `com.openminis.` 前缀 | 仅 `app.openminis.bot` |
| 调试强制开关 | `CROSSPET_FORCE` / `crosspet.debugForce` | `CROSSPET_BOT_FORCE` / `crosspetbot.debugForce` |
| 偏好 / 存档 | `crosspet.*` | `crosspet.*`（不同 bundle id 沙盒隔离） |

Bot 版主程序仍沿用 `~/Library/MinisChat/{minis.db,provider-config.json,provider-config.db}`、Keychain `com.openminis.app.provider.<id>`、App Group `group.com.openminis.app`、通知 `sessionDidUpdate` / `sessionDidCreate` / `sessionModelBindingChanged` / `sessionAgentLoopDidEnd` / `newChatRequested` / `moveInputToSession`、输入框 `PastableTextView` / `PastableUITextView` 与 `messages.token_usage` / `sessions.parent_session_id` 结构。因此插件的数据读取、模型映射、账本、提示词工具逻辑无需另写一套；仅宿主标识、包名、过滤器、版本与文档独立。

额外依赖仅属于 Bot 主程序本身（FFmpeg / libav* / RealTimeCutVADCXXLibrary 与 3 个 appex），插件不链接它们。

## 安装

```sh
dpkg -i com.crosspet.minisbot_1.0.6_iphoneos-arm64.deb   # rootless
dpkg -i com.crosspet.minisbot_1.0.6_iphoneos-arm.deb     # rootful
killall -9 Minis
```

不越狱注入已解密 IPA：

```sh
python3 tools/inject_ipa.py MinisBot.ipa MinisBot-CrossPet.ipa --dylib CrossPetMinisBot.dylib
```

## 构建与验证

```sh
make -j4 FINALPACKAGE=1 TARGET_CODESIGN_FLAGS='-S -Cadhoc' ADDITIONAL_LDFLAGS='-fuse-ld=lld'
ldid -S -Cadhoc .theos/obj/arm64/CrossPetMinisBot.dylib
python3 tools/verify_blob.py .theos/obj/arm64/CrossPetMinisBot.dylib   # 754/754
python3 -m unittest discover -s tests -p '*.py'
```

详见 [BOT-ADAPTATION.md](docs/BOT-ADAPTATION.md)。源码基于 CrossPet Minis 1.31.4（含 v1.31.3 稳定性修复和智能避让图标修复）。未推送 GitHub、未安装到手机。

## 已知问题（v1.0.6）

- 新对话草稿阶段（sessionId 为 nil、未发第一条消息）选模型：宿主只写 ViewModel 内存，不落库也不发通知；1.0.6 用顶部标题栏文本识别模型作为兜底，依赖 SwiftUI accessibility 文本，需真机确认。
- 隐藏桌宠后仍可能触发实时提示词评审请求。
- 连续五击被四击换体型逻辑截断（计数分支已复现）。
- 旧活动结束回调可能打断新活动。
- 菜单 / 专注 / 睡眠遮挡时可能丢工作姿态。
- 避让期间旋转后回位可能出界。
- 切页信号依赖可选的 `CPVisibleSessionChanged`，宿主未提供公开通知。

更多细节和修复记录见 [docs/BOT-REVIEW.md](docs/BOT-REVIEW.md)。
