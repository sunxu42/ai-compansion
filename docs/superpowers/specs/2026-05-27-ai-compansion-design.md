# AI Compansion — 设计规格

**日期**: 2026-05-27  
**状态**: 已批准  
**仓库**: ai-compansion（绿场项目）

---

## 1. 产品定位

### 1.1 核心定位

- **主**: 语音优先 AI 伴侣 — 全双工、低延迟、可随时打断，体验接近通话。
- **辅**: 个人 AI 助手 — 多轮对话、可配置人格/系统提示、跨会话长期记忆。

### 1.2 目标平台

| 平台 | v1 范围 |
|------|---------|
| iOS | 全功能（语音 + 文字 + 记忆） |
| Android | 全功能（语音 + 文字 + 记忆） |
| Web | 文字 + 记忆 + 人格 + 设置；语音在浏览器验证通过后通过功能开关开启 |
| macOS / Windows | **不做** |

### 1.3 非目标（v1）

- 多 Provider（首发仅 OpenAI，架构可插拔）
- 云同步 / 账号体系
- Web 数据导出/导入
- 本地数据库加密
- Agent 工具调用（搜索、文件、插件等）
- 原始音频长期存储（仅保存转写文本）
- 官方托管代理或后端

---

## 2. 需求摘要

| 维度 | 决策 |
|------|------|
| 语音交互 | 全双工，用户可随时打断（barge-in） |
| LLM | 抽象层 + 首发 OpenAI（Realtime + Chat Completions） |
| Web API Key | 纯客户端存储与直连；用户自担泄露风险 |
| 本地数据 | 全量会话历史、多会话、人格模板、长期记忆；不加密 |
| 多设备 | v1 单设备；Repository 层预留 `SyncPort` |
| 记忆 | 全自动抽取（会话空闲/结束/App 后台）；用户可删改 |
| 会话模型 | 统一 thread；消息标记 `source: voice \| text`，UI 可筛选 |

---

## 3. 架构

### 3.1 分层

```
Presentation (Flutter UI)
    ↓
Domain (SessionManager, VoiceSessionController, MemoryService, PersonaService)
    ↓
Data (Drift repositories, CredentialStore)
    ↓
Infrastructure (OpenAI adapters, AudioIODevice impls, MemoryExtractionWorker)
```

### 3.2 模块职责

| 模块 | 职责 |
|------|------|
| **SessionManager** | 会话 CRUD、消息追加、统一时间线、文字流式发送 |
| **VoiceSessionController** | 全双工状态机；驱动 Audio I/O 与 Realtime 事件 |
| **OpenAIRealtimeAdapter** | 实现 `VoiceTransport`：WS、音频上下行、打断、转写落库 |
| **OpenAIChatAdapter** | 文字流式回复；记忆抽取；共用模型配置与 Key |
| **MemoryService** | 记忆 CRUD、注入上下文组装 |
| **MemoryExtractionWorker** | 后台任务：transcript → 结构化记忆条目 |
| **PersonaService** | 人格模板与默认人格 |
| **CredentialStore** | 按平台读写 API Key（iOS/Android 安全存储，Web 本地存储） |
| **LlmProviderRegistry** | 注册 `VoiceTransport` + `ChatClient`；v2 扩展其他 Provider |

### 3.3 Provider 扩展点

```dart
// 概念接口
abstract class VoiceTransport { /* connect, sendAudio, cancel, events */ }
abstract class ChatClient { /* streamCompletion */ }
```

v1 仅注册 `OpenAIRealtimeAdapter` + `OpenAIChatAdapter`。

### 3.4 实现顺序

1. iOS / Android：Realtime 全双工 + 统一会话 + 记忆
2. Web：文字与数据层先行；语音通过功能开关在验证后开启

---

## 4. 数据模型（Drift）

### 4.1 ER 概览

- `personas` 1 — N `sessions`
- `sessions` 1 — N `messages`
- `memory_entries` 可选关联 `source_session_id`
- `extraction_jobs` 跟踪记忆抽取任务

### 4.2 表定义

#### settings

| 字段 | 类型 | 说明 |
|------|------|------|
| key | TEXT PK | |
| value | TEXT | 默认模型、音色、记忆开关、空闲间隔等 |

#### credentials

| 字段 | 类型 | 说明 |
|------|------|------|
| provider | TEXT PK | 如 `openai` |
| api_key | TEXT | iOS/Android 可与 secure storage 双写或仅存 secure |
| updated_at | DATETIME | |

#### personas

| 字段 | 类型 | 说明 |
|------|------|------|
| id | TEXT PK | UUID |
| name | TEXT | |
| system_prompt | TEXT | |
| is_default | BOOL | |

#### sessions

| 字段 | 类型 | 说明 |
|------|------|------|
| id | TEXT PK | |
| title | TEXT | 可自动生成 |
| persona_id | TEXT FK | |
| created_at | DATETIME | |
| updated_at | DATETIME | |
| last_active_at | DATETIME | |

#### messages

| 字段 | 类型 | 说明 |
|------|------|------|
| id | TEXT PK | |
| session_id | TEXT FK | |
| role | TEXT | `user` \| `assistant` \| `system` |
| source | TEXT | `voice` \| `text` |
| content | TEXT | 转写或文字内容 |
| audio_ref | TEXT NULL | v1 不使用 |
| created_at | DATETIME | |

#### memory_entries

| 字段 | 类型 | 说明 |
|------|------|------|
| id | TEXT PK | |
| kind | TEXT | `fact` \| `preference` \| `summary` |
| content | TEXT | |
| importance | REAL | 0–1 或 1–10 |
| source_session_id | TEXT NULL | |
| created_at | DATETIME | |
| updated_at | DATETIME | |
| user_edited | BOOL | 用户编辑后抽取勿覆盖 |

#### extraction_jobs

| 字段 | 类型 | 说明 |
|------|------|------|
| id | TEXT PK | |
| session_id | TEXT FK | |
| status | TEXT | `pending` \| `running` \| `done` \| `failed` |
| scheduled_at | DATETIME | |
| completed_at | DATETIME NULL | |
| error | TEXT NULL | |

### 4.3 索引

- `messages(session_id, created_at)`
- `messages(session_id, source)`
- `memory_entries(importance DESC, updated_at DESC)`
- `sessions(last_active_at DESC)`

### 4.4 记忆注入（读）

每次文字发送或 Realtime 建连前：

1. 加载 `persona.system_prompt`
2. 从 `memory_entries` 取 top-K（importance + 新近度，总 token 预算约 800–1200）
3. 格式化为 `[User memory]` 块
4. 追加最近 N 轮 `messages`（按剩余 token 动态裁剪）

### 4.5 记忆抽取（写）

**触发**: 空闲 ≥ 5 分钟（可配置）| 结束语音 | App 进后台

**流程**:

1. 取自上次成功 job 以来的新 messages
2. Chat Completions + 结构化 JSON prompt
3. 去重/合并后写入 `memory_entries`
4. 失败写入 `extraction_jobs` 并指数退避重试

### 4.6 同步预留

- 表含 `updated_at`；未来可加 `sync_version`、`deleted_at`
- `SyncPort` 接口 v1 空实现

### 4.7 Web 存储

- Drift + wasm/sql.js，底层 IndexedDB
- **仅存储，不提供导出/导入**
- 设置页提示：清除站点数据将丢失本地记录
- API Key 与 DB 分离；任何未来导出均默认不含 credentials

---

## 5. 全双工语音链路

### 5.1 音频参数

| 项 | 值 |
|----|-----|
| 格式 | PCM16 |
| 采样率 | 24000 Hz |
| 声道 | mono |
| 块大小 | 20–40 ms/块 |

### 5.2 VoiceSessionController 状态机

| 状态 | 说明 |
|------|------|
| idle | 未连接 |
| connecting | WS 握手、session.update |
| active | 采集 + 播放并行 |
| assistantSpeaking | 播放队列非空 |
| interrupted | 已 cancel + flush，回到 active |

### 5.3 打断（barge-in）

1. **主**: Realtime `server_vad` → `input_audio_buffer.speech_started` 时若正在播放 → `response.cancel` + `flushPlayback()`
2. **兜底**: 播放期间麦克风能量超阈值 ~200ms → 同上

### 5.4 OpenAIRealtimeAdapter

- WebSocket + Bearer API Key
- `session.update`: persona + 记忆块 + modalities
- 上行: `input_audio_buffer.append` (base64 PCM)
- 下行: `response.audio.delta` → 播放；转写事件 → `Message(source=voice)`
- 断开时排队 MemoryExtractionWorker

### 5.5 AudioIODevice 实现

| 平台 | 采集 | 播放 |
|------|------|------|
| iOS | AVAudioSession 语音模式 | 低延迟队列 |
| Android | AudioRecord + VOICE_COMMUNICATION | AudioTrack |
| Web | AudioWorklet → PCM16 24k | AudioContext 队列 |

```dart
abstract class AudioIODevice {
  Stream<Uint8List> capturePcmStream();
  Future<void> start({required int sampleRate});
  Future<void> stop();
  Future<void> enqueuePlayback(Uint8List pcm);
  Future<void> flushPlayback();
}
```

### 5.6 文字与语音共存

- 同一 `sessionId`；`messages.source` 区分
- 切到文字时默认暂停语音（disconnect 或 mute capture），避免双通道抢上下文
- 文字走 Chat Completions 流式

### 5.7 错误与降级

| 场景 | 处理 |
|------|------|
| WS 断开 / 401 | 回 idle；401 引导检查 Key |
| Web 无法直连 Realtime | 禁用或隐藏语音入口；文字与记忆仍可用 |
| 麦克风拒绝 | 仅文字 |
| 记忆抽取失败 | job 标记 failed，退避重试；不阻塞对话 |

---

## 6. UI 信息架构

### 6.1 导航

| Tab | 内容 |
|-----|------|
| 对话 | 会话列表 → 会话详情（语音+文字） |
| 记忆 | 列表 / 编辑 / 删除 |
| 人格 | 模板 CRUD |
| 设置 | Key、模型、语音参数、Web 风险提示 |

Web 用侧边栏实现等价导航。

### 6.2 会话详情

- 顶部: 标题、人格切换、筛选 `全部 | 语音 | 文字`
- 中部: 消息时间线（来源图标）
- 底部: 主麦克风（全双工）、文字输入
- 语音中: 通话浮层 — 状态、挂断、可选静音（v1 可选）

### 6.3 v1 功能清单

**In**: 见 §1.2、§1.3 反义  
**Out**: 桌面端、多 Provider、同步、Web 导出、加密、Agent 工具、音频文件存储  
**v1.1 缓冲**: 会话标题自动生成、静音/扬声器、移动端导出（不含 Web）

---

## 7. 技术栈

| 用途 | 包/技术 |
|------|---------|
| UI / 跨端 | Flutter |
| 状态 | flutter_riverpod |
| 路由 | go_router |
| 本地 DB | drift + sqlite3（移动）；wasm（Web） |
| Key 存储 | flutter_secure_storage（iOS/Android）；Web 本地存储 |
| 实时 | web_socket_channel |
| LLM | OpenAI Realtime API + Chat Completions |

---

## 8. 项目结构

```text
lib/
  main.dart
  app/                 # 路由、主题
  features/
    chat/              # 列表、详情、文字
    voice/               # 通话 UI、VoiceSessionController
    memory/
    persona/
    settings/
  domain/
  data/                # drift, repos
  infrastructure/
    audio/             # ios, android, web
    llm/               # openai, registry
```

---

## 9. 测试策略

### 9.1 单元测试

- Domain: SessionManager、MemoryService（注入/抽取 prompt 组装，mock ChatClient）
- MemoryExtractionWorker: JSON 解析、去重逻辑、job 状态机
- VoiceSessionController: 状态转换、打断触发条件（mock Transport + Audio）

### 9.2 集成测试

- Drift: 迁移、CRUD、索引查询
- OpenAI adapters: 使用 recorded WS/HTTP fixtures（不依赖 live API 的 CI）

### 9.3 手动 / 设备测试矩阵

| 场景 | iOS | Android | Web |
|------|-----|---------|-----|
| 全双工 + 打断 | ✓ | ✓ | ✓ |
| 蓝牙耳机 | ✓ | ✓ | N/A |
| 来电中断 | ✓ | ✓ | N/A |
| 后台 → 记忆抽取 | ✓ | ✓ | visibility API |
| 长时间会话 token 裁剪 | ✓ | ✓ | ✓ |
| 清除站点数据 | N/A | N/A | ✓ |
| Safari / Chrome 语音 | N/A | N/A | ✓ |

### 9.4 非功能需求

| 项 | 目标 |
|----|------|
| 语音端到端延迟 | 主观「可对话」；移动端优先优化首包与播放缓冲（<300ms 播放启动为努力目标，非硬性 SLA） |
| 稳定性 | 语音会话中断可恢复文字；WS 异常不崩溃 |
| 隐私 | 数据不出设备（除调用 OpenAI）；Web 明示 Key 与站点数据风险 |
| 可访问性 | 文字模式全平台可用；语音控件具备语义标签 |
| 国际化 | v1 中文 UI 为主，字符串外置便于后续 i18n |

---

## 10. 风险与对策

| 风险 | 对策 |
|------|------|
| Web Realtime CORS/连接限制 | 功能开关；失败时仅文字 |
| Web 音频延迟与 Safari 差异 | 单独验收；Worklet 优先 |
| 记忆抽取 token 成本 | 仅增量 transcript；可关闭记忆 |
| 全自动记忆错误 | 用户可删改；`user_edited` 保护 |
| OpenAI API 变更 | Adapter 隔离；契约测试 fixtures |

---

## 11. 修订记录

| 日期 | 变更 |
|------|------|
| 2026-05-27 | 初稿：brainstorming 定稿；平台收窄为 iOS/Android/Web；Web 不导出 |
