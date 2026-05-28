# AI Compansion

Flutter 客户端（包名 `ai_compansion`）。

## 平台

v1 仅 **iOS、Android、Web**（不做 macOS / Windows / Linux 桌面端）。

## 运行

```bash
flutter pub get
flutter run -d chrome   # 或连接 iOS/Android 设备
```

## 配置 API Key

1. 打开应用后进入「设置」页面。
2. 在 `OpenAI API Key` 输入框填写你的 Key（如 `sk-...`）。
3. 点击「保存 API Key」。

Web 端会把 Key 仅保存在当前浏览器本地存储；清理站点数据后会丢失。

## Web 语音开关

Web 语音默认关闭，需要显式开启：

```bash
flutter run -d chrome --dart-define=WEB_VOICE=true
```

若 Realtime 连接失败，当前会话会自动隐藏麦克风入口并给出提示。

## 测试

```bash
flutter test
```

适配器测试使用脱敏 fixtures：
- `test/fixtures/chat_stream.txt`
- `test/fixtures/realtime_events.jsonl`

## 设计文档

见 [docs/superpowers/specs/2026-05-27-ai-compansion-design.md](docs/superpowers/specs/2026-05-27-ai-compansion-design.md)。
