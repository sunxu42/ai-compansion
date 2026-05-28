# AI Compansion 后续验证与待办 Plan

> 用于下次继续开发/验收。聚焦：**当前必须验证** 与 **剩余应做事项**。

**基线状态（截至 2026-05-28）：**
- 主计划 `docs/superpowers/plans/2026-05-27-ai-compansion.md` 的 Task 1–18 已完成代码实现并勾选。
- 自动化测试 `flutter test` 全量通过（23 项）。
- v1 平台范围：`iOS / Android / Web`（不含桌面端）。

---

## A. 当前优先验证（建议按顺序执行）

### A1. Web 文本链路验收（必须）

- [ ] 运行：`flutter run -d chrome`
- [ ] 设置页填写并保存 API Key
- [ ] 新建会话并发送文本消息
- [ ] 验证流式回复正常（无卡死、无重复消息）
- [ ] 验证无 API Key 时，聊天页显示设置引导 CTA
- [ ] 验证无效 API Key 时，出现「请检查 API Key」弹窗

**记录模板：**
- 环境（浏览器/系统）：
- 结果（通过/失败）：
- 失败截图或报错：

---

### A2. Web 语音开关验收（建议）

- [ ] 运行：`flutter run -d chrome --dart-define=WEB_VOICE=true`
- [ ] 聊天页确认 mic 按钮显示
- [ ] 模拟连接失败时，确认 mic 入口自动隐藏并提示
- [ ] 确认默认不开启（不带 `WEB_VOICE=true` 时隐藏 mic）

---

### A3. iOS/Android 真机语音链路验收（高优先）

- [ ] 真机运行（Android 与 iOS 至少各一台）
- [ ] 首次启动触发麦克风权限弹窗且授权成功
- [ ] 进入语音浮层后可连接 Realtime
- [ ] 用户说话 -> 助手回复（全双工主链路）
- [ ] 助手播放中用户说话可打断（barge-in）
- [ ] 文本输入框聚焦时语音自动暂停
- [ ] 语音转写消息正确落到会话时间线（`source=voice`）

**记录模板：**
- 设备型号 / OS：
- 网络环境：
- 通过项：
- 问题项：

---

## B. 剩余应做事项（后续迭代）

### B1. WebAudioDevice 完整实现（重要）

当前 `lib/infrastructure/audio/web_audio_device.dart` 为占位实现，需补齐：
- [ ] AudioWorklet/等价方案：24kHz PCM16 采集
- [ ] Web 播放队列（低延迟、可 `flushPlayback`）
- [ ] 与 `VoiceSessionController` 联调验证
- [ ] 补充对应单测/集成验证

---

### B2. Web 可见性监听 lint 清理（中优先）

当前 `lib/app/visibility_listener_web.dart` 仍有两条提示：
- `dart:html` deprecated
- avoid_web_libraries_in_flutter

待办：
- [ ] 迁移到 `package:web` + `dart:js_interop` 实现
- [ ] 清理该文件相关 analyzer 提示

---

### B3. 语音稳定性与边界场景（建议）

- [ ] Realtime 断线重连策略（超时、网络切换）
- [ ] 音频队列背压与长时间会话稳定性
- [ ] 错误分级提示（网络/鉴权/服务端）

---

## C. 回归命令清单（每次继续前执行）

```bash
flutter pub get
flutter analyze lib/
flutter test
```

Web 专项：

```bash
flutter run -d chrome
flutter run -d chrome --dart-define=WEB_VOICE=true
```

---

## D. 结论建议

下次继续时，建议优先顺序：
1. 完成 A3 真机语音验收（最高优先）
2. 补齐 B1 WebAudioDevice
3. 清理 B2 lint

