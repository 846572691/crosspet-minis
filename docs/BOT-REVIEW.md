# CrossPet Minis Bot 1.0.6 · 新对话草稿选模型（标题栏识别兜底）

## 1.0.6 根因与修复（1.0.5 为什么没生效）
宿主主线（Bot 结构相同）：新对话没有 sessionId，选模型走 `SessionModelPicker` → `keepOnDraft` → `AIChatViewModel.chooseModelForDraft`，把 `draftModelSource` / `initialGroupId` 只写进 ViewModel 内存；**不发 `sessionModelBindingChanged` 通知，不写 `provider_session_bindings`，也不写 `provider-config.json`**。所以 1.0.5 的草稿 sid 处理根本收不到信号，DB 里也没有草稿绑定。

1.0.6 修复：
- `CPPetModel.m` 新增 `refreshFromHeaderTitle`：每 1.5s（pollTick）取当前前台 UIWindow，扫描顶部 28% 区域可见文本（UILabel / TextView / accessibilityLabel 与 accessibilityElements，跳过 UIScrollView 聊天内容），与 provider 条目的 `displayName` / `model.displayName` / `model.id` 匹配（标题文本必须近似只含该模型名，长度 ≤ 64），匹配到且与当前不同就切换角色（来源 `title-bar`）。
- `CPPetWindow.m` 诊断气泡新增「标题 xxx」一行，方便确认读到的标题模型。
- 保留 1.0.5 的草稿处理（若宿主将来在草稿阶段发出绑定通知/落库，这套逻辑仍生效）。

## 此前修复（保留）
1.0.5：草稿 sid 识别（CPIsDraftSession）、合并 JSON 草稿绑定、onSessionCreated 草稿转真实 id。
1.0.4：fallback 过滤隐藏/禁用条目；诊断行移到前面。
1.0.3：entryForSession 优先 sessions.model_id；前缀模型 ID 匹配。
1.0.2：data_version 持久连接 + pollTick DB 内容比较。
1.0.1：SQLite 权威读取；CPPetAI DB 优先。

## 仍存在的问题（未在本版改动）
1. 隐藏桌宠后仍可能发起实时评审（高）。
2. 快速五击被四击换体型截断（已复现：size=1 dizzy=0 pending=1）。
3. 旧活动结束回调打断新活动。
4. 菜单 / 专注 / 睡眠遮挡期间丢工作姿态。
5. 避让期间旋转后回位可能出界。
6. 切页信号无宿主公开通知。

## 验证
44 项离线测试、754/754 资源、3940 页签名、两种 deb 与源码包通过；标题栏识别依赖 SwiftUI accessibility 文本，必须在真机确认；未推 GitHub。
