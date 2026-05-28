# AI Compansion Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a cross-platform (iOS, Android, Web) Flutter voice-first AI companion with OpenAI Realtime duplex voice, unified text/voice chat, local Drift storage, and automatic long-term memory extraction.

**Platforms (v1):** iOS、Android、Web only。与 spec §1.2 一致：**不做** macOS / Windows / Linux 桌面端。仓库仅保留 `android/`、`ios/`、`web/`（`flutter create` 使用 `--platforms=android,ios,web`）；已删除 `macos/`、`windows/`、`linux/`。

**Architecture:** Layered Flutter app — Presentation (`features/*`) → Domain (`domain/*`) → Data (`data/*`) → Infrastructure (`infrastructure/*`). Provider adapters behind `VoiceTransport` / `ChatClient`. Platform-specific `AudioIODevice` for PCM16 24kHz. Mobile voice first; Web text-first with voice behind feature flag.

**Tech Stack:** Flutter 3.x, flutter_riverpod, go_router, drift, flutter_secure_storage, web_socket_channel, http, uuid, record (mobile audio baseline), sqlite3 / drift_flutter / drift_dev

**Spec:** `docs/superpowers/specs/2026-05-27-ai-compansion-design.md`

---

## File map (created across tasks)

| Path | Responsibility |
|------|----------------|
| `pubspec.yaml` | Dependencies |
| `lib/main.dart` | `ProviderScope`, `runApp` |
| `lib/app/router.dart` | `go_router` shell + tabs |
| `lib/app/theme.dart` | Material 3 theme |
| `lib/data/database/app_database.dart` | Drift database + DAOs |
| `lib/data/database/tables/*.dart` | Table definitions |
| `lib/data/repositories/*.dart` | Session, message, memory, persona, settings repos |
| `lib/data/credentials/credential_store.dart` | Platform key storage |
| `lib/domain/models/*.dart` | Immutable domain models |
| `lib/domain/session_manager.dart` | Session + text chat orchestration |
| `lib/domain/memory_service.dart` | Memory CRUD + context assembly |
| `lib/domain/persona_service.dart` | Persona CRUD |
| `lib/domain/voice_session_controller.dart` | Duplex state machine |
| `lib/domain/sync_port.dart` | Empty v1 extension point |
| `lib/infrastructure/llm/llm_provider_registry.dart` | Provider registration |
| `lib/infrastructure/llm/voice_transport.dart` | Interface |
| `lib/infrastructure/llm/chat_client.dart` | Interface |
| `lib/infrastructure/llm/openai/openai_chat_adapter.dart` | Streaming chat + extraction |
| `lib/infrastructure/llm/openai/openai_realtime_adapter.dart` | WebSocket Realtime |
| `lib/infrastructure/llm/openai/realtime_events.dart` | Event parsing |
| `lib/infrastructure/audio/audio_io_device.dart` | Interface |
| `lib/infrastructure/audio/mobile_audio_device.dart` | iOS/Android |
| `lib/infrastructure/audio/web_audio_device.dart` | Web (feature-flagged) |
| `lib/infrastructure/memory/memory_extraction_worker.dart` | Background extraction |
| `lib/features/settings/settings_screen.dart` | API key + prefs |
| `lib/features/persona/persona_list_screen.dart` | Persona CRUD |
| `lib/features/memory/memory_list_screen.dart` | Memory CRUD |
| `lib/features/chat/session_list_screen.dart` | Session list |
| `lib/features/chat/chat_detail_screen.dart` | Timeline + text input |
| `lib/features/voice/voice_overlay.dart` | Call UI |
| `lib/core/providers.dart` | Riverpod wiring |
| `test/domain/session_manager_test.dart` | Unit tests |
| `test/domain/memory_service_test.dart` | Unit tests |
| `test/domain/voice_session_controller_test.dart` | Unit tests |
| `test/infrastructure/openai_chat_adapter_test.dart` | Fixture tests |
| `test/data/app_database_test.dart` | Drift integration |

---

## Phase 0 — Project bootstrap

### Task 1: Initialize Flutter project

**Files:**
- Create: `pubspec.yaml`, `lib/main.dart`, `analysis_options.yaml`, `.gitignore` (merge), `README.md`

- [ ] **Step 1: Create Flutter app**

Run from repo root:

```bash
cd d:/Codes/github/ai-compansion
flutter create . --org com.aicompansion --project-name ai_compansion
```

Expected: `lib/main.dart` and platform folders `android/`, `ios/`, `web/` created（**不含** `macos/`、`windows/`、`linux/`）。

- [ ] **Step 2: Add dependencies to `pubspec.yaml`**

```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_riverpod: ^2.6.1
  go_router: ^14.8.1
  drift: ^2.23.0
  drift_flutter: ^0.2.4
  sqlite3_flutter_libs: ^0.5.28
  path_provider: ^2.1.5
  path: ^1.9.1
  flutter_secure_storage: ^9.2.4
  shared_preferences: ^2.3.5
  web_socket_channel: ^3.0.2
  http: ^1.2.2
  uuid: ^4.5.1
  intl: ^0.20.2
  collection: ^1.19.1

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^5.0.0
  build_runner: ^2.4.14
  drift_dev: ^2.23.0
```

Run: `flutter pub get`

- [ ] **Step 3: Replace `lib/main.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ai_compansion/app/router.dart';
import 'package:ai_compansion/app/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: AiCompansionApp()));
}

class AiCompansionApp extends ConsumerWidget {
  const AiCompansionApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: 'AI Compansion',
      theme: buildAppTheme(),
      routerConfig: router,
    );
  }
}
```

- [ ] **Step 4: Verify**

Run: `flutter analyze`
Expected: No errors (warnings OK on empty router).

---

### Task 2: App shell router + placeholder tabs ✅

**Files:**
- Create: `lib/app/theme.dart`, `lib/app/router.dart`, `lib/features/chat/session_list_screen.dart`, `lib/features/memory/memory_list_screen.dart`, `lib/features/persona/persona_list_screen.dart`, `lib/features/settings/settings_screen.dart`

- [x] **Step 1: `lib/app/theme.dart`**

```dart
import 'package:flutter/material.dart';

ThemeData buildAppTheme() {
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF5B6CFF)),
    useMaterial3: true,
  );
}
```

- [x] **Step 2: `lib/app/router.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ai_compansion/features/chat/session_list_screen.dart';
import 'package:ai_compansion/features/chat/chat_detail_screen.dart';
import 'package:ai_compansion/features/memory/memory_list_screen.dart';
import 'package:ai_compansion/features/persona/persona_list_screen.dart';
import 'package:ai_compansion/features/settings/settings_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return Scaffold(
            body: navigationShell,
            bottomNavigationBar: NavigationBar(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: navigationShell.goBranch,
              destinations: const [
                NavigationDestination(icon: Icon(Icons.chat), label: '对话'),
                NavigationDestination(icon: Icon(Icons.psychology), label: '记忆'),
                NavigationDestination(icon: Icon(Icons.face), label: '人格'),
                NavigationDestination(icon: Icon(Icons.settings), label: '设置'),
              ],
            ),
          );
        },
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/', builder: (_, __) => const SessionListScreen()),
            GoRoute(
              path: '/chat/:sessionId',
              builder: (_, state) => ChatDetailScreen(
                sessionId: state.pathParameters['sessionId']!,
              ),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/memory', builder: (_, __) => const MemoryListScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/persona', builder: (_, __) => const PersonaListScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
          ]),
        ],
      ),
    ],
  );
});
```

- [x] **Step 3: Placeholder screens** (each ~15 lines, `Scaffold` + title)

`session_list_screen.dart`, `memory_list_screen.dart`, `persona_list_screen.dart`, `settings_screen.dart` — `const Center(child: Text('...'))`.

- [x] **Step 4: Stub `chat_detail_screen.dart`**

```dart
import 'package:flutter/material.dart';

class ChatDetailScreen extends StatelessWidget {
  const ChatDetailScreen({super.key, required this.sessionId});
  final String sessionId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('会话 $sessionId')),
      body: const Center(child: Text('Chat detail')),
    );
  }
}
```

- [x] **Step 5: Run app**

`flutter run -d chrome` or device — four tabs visible.

---

## Phase 1 — Data layer (Drift)

### Task 3: Drift tables + database ✅

**Files:**
- Create: `lib/data/database/tables/settings_table.dart`, `personas_table.dart`, `sessions_table.dart`, `messages_table.dart`, `memory_entries_table.dart`, `extraction_jobs_table.dart`, `lib/data/database/app_database.dart`
- Test: `test/data/app_database_test.dart`

- [x] **Step 1: Write failing DB test**

`test/data/app_database_test.dart`:

```dart
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ai_compansion/data/database/app_database.dart';

void main() {
  test('insert default persona and session', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final personaId = await db.seedDefaultPersona();
    final sessionId = await db.insertSession(personaId: personaId, title: '新对话');
    final sessions = await db.watchSessions().first;
    expect(sessions.length, 1);
    expect(sessions.first.id, sessionId);
  });
}
```

- [x] **Step 2: Run test — expect fail**

`flutter test test/data/app_database_test.dart`
Expected: `AppDatabase` not found.

- [x] **Step 3: Implement tables** (`lib/data/database/tables/*.dart`)

```dart
import 'package:drift/drift.dart';

class Sessions extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get personaId => text().named('persona_id')();
  DateTimeColumn get createdAt => dateTime().named('created_at')();
  DateTimeColumn get updatedAt => dateTime().named('updated_at')();
  DateTimeColumn get lastActiveAt => dateTime().named('last_active_at')();
  @override
  Set<Column> get primaryKey => {id};
}
```

Implement analogous tables per spec §4.2: `Settings`, `Personas`, `Messages` (with `role`, `source`), `MemoryEntries`, `ExtractionJobs`.

- [x] **Step 4: `app_database.dart` with `@DriftDatabase` + seed**

```dart
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
// import all tables...

part 'app_database.g.dart';

@DriftDatabase(tables: [Settings, Personas, Sessions, Messages, MemoryEntries, ExtractionJobs])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 1;

  Future<String> seedDefaultPersona() async {
    const id = 'default-persona';
    final existing = await (select(personas)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (existing != null) return id;
    await into(personas).insert(PersonasCompanion.insert(
      id: id,
      name: '默认伙伴',
      systemPrompt: '你是一个温暖、简洁的中文语音助手。',
      isDefault: const Value(true),
    ));
    return id;
  }

  Future<String> insertSession({required String personaId, required String title}) async {
    final id = const Uuid().v4();
    final now = DateTime.now();
    await into(sessions).insert(SessionsCompanion.insert(
      id: id,
      title: title,
      personaId: personaId,
      createdAt: now,
      updatedAt: now,
      lastActiveAt: now,
    ));
    return id;
  }

  Stream<List<Session>> watchSessions() {
    return (select(sessions)..orderBy([(t) => OrderingTerm.desc(t.lastActiveAt)])).watch();
  }
}
```

- [x] **Step 5: Generate code**

```bash
dart run build_runner build --delete-conflicting-outputs
```

- [x] **Step 6: Run test — PASS** (`flutter test test/data/app_database_test.dart`)

---

### Task 4: Repositories + Riverpod database provider ✅

**Files:**
- Create: `lib/data/repositories/session_repository.dart`, `message_repository.dart`, `memory_repository.dart`, `persona_repository.dart`, `settings_repository.dart`, `lib/core/providers.dart`, `lib/domain/models/message.dart`, `session.dart`, `memory_entry.dart`, `persona.dart`

- [x] **Step 1: Domain models** (`lib/domain/models/message.dart`)

```dart
enum MessageRole { user, assistant, system }
enum MessageSource { voice, text }

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.sessionId,
    required this.role,
    required this.source,
    required this.content,
    required this.createdAt,
  });
  final String id;
  final String sessionId;
  final MessageRole role;
  final MessageSource source;
  final String content;
  final DateTime createdAt;
}
```

- [x] **Step 2: `MessageRepository.append` + `watchBySession`**

Map Drift rows ↔ `ChatMessage`; index-friendly queries per spec §4.3.

- [x] **Step 3: `lib/core/providers.dart`**

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:ai_compansion/data/database/app_database.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase(driftDatabase(name: 'ai_compansion'));
  ref.onDispose(db.close);
  return db;
});
```

Wire repos as `Provider`s.

- [x] **Step 4: Integration test** — `test/data/repository_integration_test.dart`

---

### Task 5: CredentialStore (platform keys) ✅

**Files:**
- Create: `lib/data/credentials/credential_store.dart`, `lib/data/credentials/secure_credential_store.dart`, `lib/data/credentials/web_credential_store.dart`

- [x] **Step 1: Abstract store**

```dart
abstract class CredentialStore {
  Future<String?> getApiKey(String provider);
  Future<void> setApiKey(String provider, String key);
  Future<void> deleteApiKey(String provider);
}
```

- [x] **Step 2: Mobile** — `flutter_secure_storage`, key `{provider}_api_key`（如 `openai_api_key`）

- [x] **Step 3: Web** — `shared_preferences`，同名；**不**写入 Drift

- [x] **Step 4: `credentialStoreProvider`** — `kIsWeb` 分支于 `providers.dart`

- [x] **Step 5: Settings screen** — 掩码输入、保存、Web 提示文案

---

## Phase 2 — Text chat + context assembly

### Task 6: LLM interfaces + OpenAI Chat adapter ✅

**Files:**
- Create: `lib/infrastructure/llm/chat_client.dart`, `voice_transport.dart`, `llm_provider_registry.dart`, `openai/openai_chat_adapter.dart`, `openai/chat_models.dart`
- Test: `test/infrastructure/openai_chat_adapter_test.dart`

- [x] **Step 1: `ChatClient` interface**

```dart
abstract class ChatClient {
  Stream<String> streamCompletion({
    required List<ChatTurn> messages,
    required String model,
  });
}

class ChatTurn {
  const ChatTurn({required this.role, required this.content});
  final String role;
  final String content;
}
```

- [x] **Step 2: Test parses streamed SSE** with `MockClient` + `test/fixtures/chat_stream.txt`

- [x] **Step 3: Implement `OpenAIChatAdapter`** — POST `/chat/completions`, SSE `data:` 行解析

- [x] **Step 4: Register in `LlmProviderRegistry`**（`LlmProviderRegistry.openAi`）

---

### Task 7: MemoryService context assembly ✅

**Files:**
- Create: `lib/domain/memory_service.dart`, `lib/domain/context_builder.dart`
- Test: `test/domain/memory_service_test.dart`

- [x] **Step 1: Failing test** — given 3 memory entries + persona, `buildSystemInstructions` contains `[User memory]` and persona text; respects maxChars budget.

- [x] **Step 2: Implement top-K by importance + recency**（默认 `maxSystemChars` 4000）

- [x] **Step 3: PASS**

---

### Task 8: SessionManager (text send) ✅

**Files:**
- Create: `lib/domain/session_manager.dart`
- Test: `test/domain/session_manager_test.dart`
- Modify: `lib/features/chat/chat_detail_screen.dart`, `session_list_screen.dart`

- [x] **Step 1: Test with mock `ChatClient`** — `sendText` appends user message, streams assistant chunks into single assistant message.

- [x] **Step 2: Implement `SessionManager`**

```dart
class SessionManager {
  SessionManager({
    required this.sessions,
    required this.messages,
    required this.memory,
    required this.personas,
    required this.chatClient,
    required this.credentialStore,
  });
  // createSession, watchSessions, watchMessages(sessionId, {MessageSource? filter})
  // sendText(sessionId, text) -> loads context via MemoryService + recent messages
}
```

- [x] **Step 3: Wire UI** — `ChatDetailScreen`: `ListView` of messages, `TextField` + send; filter chips `全部/语音/文字` filter client-side on `MessageSource`.

- [x] **Step 4: `SessionListScreen`** — FAB creates session → `context.push('/chat/$id')`.

- [ ] **Step 5: Manual test** with real API key on device/emulator（需本地运行 `flutter run` 验证）。

---

## Phase 3 — Memory extraction + UI

### Task 9: MemoryExtractionWorker ✅

**Files:**
- Create: `lib/infrastructure/memory/memory_extraction_worker.dart`, `lib/infrastructure/memory/extraction_prompt.dart`
- Test: `test/infrastructure/memory_extraction_worker_test.dart`

- [x] **Step 1: Test JSON parse** from fixture:

```json
[{"kind":"fact","content":"用户喜欢简短回答","importance":0.8}]
```

- [x] **Step 2: Implement worker** — `MemoryExtractionWorker` + `ExtractionJobRepository`

- [x] **Step 3: Idle timer** — `MemoryExtractionScheduler`；`SessionManager.onSessionActivity`；设置键 `memory_idle_minutes`（默认 5）

- [x] **Step 4: App lifecycle** — `WidgetsBindingObserver` + Web `visibilitychange` → `flushAll`

---

### Task 10: Memory + Persona screens ✅

**Files:**
- Modify: `lib/features/memory/memory_list_screen.dart`, `lib/features/persona/persona_list_screen.dart`

- [x] **Step 1: Memory list** — `ListTile` with kind chip; tap edit dialog; swipe delete.

- [x] **Step 2: Persona list** — CRUD; ensure one `is_default`; new sessions use default persona.

- [x] **Step 3: Settings toggles** — memory on/off, idle interval.

---

## Phase 4 — Voice (iOS/Android)

### Task 11: AudioIODevice mobile ✅

**Files:**
- Create: `lib/infrastructure/audio/audio_io_device.dart`, `mobile_audio_device.dart`, `lib/infrastructure/audio/audio_device_provider.dart`

- [x] **Step 1: Interface** (per spec §5.5)

- [x] **Step 2: Mobile impl** — `record` 采集 PCM16 24kHz；`flutter_pcm_sound` 播放队列 + `flushPlayback`

- [x] **Step 3: Permissions** — Android `RECORD_AUDIO`；iOS `NSMicrophoneUsageDescription`

- [x] **Step 4: Debug** — 设置页（Debug）→ `AudioDebugScreen` 麦克风电平

---

### Task 12: OpenAI Realtime adapter ✅

**Files:**
- Create: `lib/infrastructure/llm/openai/openai_realtime_adapter.dart`, `realtime_events.dart`
- Test: `test/infrastructure/openai_realtime_adapter_test.dart` (parse events from fixture JSON lines)

- [x] **Step 1: Connect** `wss://api.openai.com/v1/realtime?model=gpt-4o-realtime-preview`（已实现，可通过 `model` 参数覆盖）

- [x] **Step 2: On connect send `session.update`**

```json
{
  "type": "session.update",
  "session": {
    "modalities": ["audio", "text"],
    "instructions": "<assembled system prompt>",
    "input_audio_format": "pcm16",
    "output_audio_format": "pcm16",
    "turn_detection": { "type": "server_vad" }
  }
}
```

- [x] **Step 3: Stream handlers**

| Event | Action |
|-------|--------|
| `response.audio.delta` | emit `Uint8List` audio to controller |
| `response.audio_transcript.delta` | buffer assistant text |
| `conversation.item.input_audio_transcription.completed` | emit user transcript |
| `input_audio_buffer.speech_started` | emit `userSpeechStarted` |

- [x] **Step 4: `appendAudio` / `cancelResponse`**

---

### Task 13: VoiceSessionController + overlay UI ✅

**Files:**
- Create: `lib/domain/voice_session_controller.dart`, `lib/features/voice/voice_overlay.dart`
- Test: `test/domain/voice_session_controller_test.dart`
- Modify: `lib/features/chat/chat_detail_screen.dart`

- [x] **Step 1: State machine test** — `test/domain/voice_session_controller_test.dart` 已覆盖 `connect`/`speech_started` 中断流程

- [x] **Step 2: Implement controller**

```dart
enum VoiceState { idle, connecting, active, assistantSpeaking, interrupted }

class VoiceSessionController {
  Future<void> start(String sessionId);
  Future<void> stop();
  void onUserSpeechStarted(); // cancel + flush
}
```

- Pipe capture stream → `transport.appendAudio`; transport audio out → `audioDevice.enqueuePlayback`; transcripts → `SessionManager.appendVoiceMessage`.

- [x] **Step 3: `VoiceOverlay`** — 全屏状态 + 挂断

- [x] **Step 4: Chat detail** — 大号 mic FAB；输入框聚焦时若语音激活则停止

- [ ] **Step 5: Device manual test** — duplex + interrupt on iOS/Android（需本地真机验证）

---

## Phase 5 — Web

### Task 14: Drift on Web + responsive shell ✅

**Files:**
- Modify: `lib/core/providers.dart`, `lib/app/router.dart`

- [x] **Step 1: Confirm `drift_flutter` / wasm setup** — `appDatabaseProvider` 使用 `driftDatabase(name: 'ai_compansion')`，Web 运行正常

- [x] **Step 2: Layout** — width > 800: `NavigationRail` + content; else bottom bar

- [x] **Step 3: Run `flutter run -d chrome`**（`--no-resident` smoke run 通过）

---

### Task 15: Web audio + voice feature flag ✅

**Files:**
- Create: `lib/infrastructure/audio/web_audio_device.dart`, `lib/core/feature_flags.dart`

- [x] **Step 1: `feature_flags.dart`**

```dart
class FeatureFlags {
  static bool get webVoiceEnabled => const bool.fromEnvironment('WEB_VOICE', defaultValue: false);
}
```

- [x] **Step 2: `WebAudioDevice`** — 已创建占位实现（接口与队列预留，后续接 AudioWorklet）

- [x] **Step 3: On Realtime connect failure** — `VoiceOverlay.onConnectError` 中 Web 会话自动关闭 mic 入口并提示

- [x] **Step 4: Hide mic FAB when `kIsWeb && !FeatureFlags.webVoiceEnabled`**（并支持失败后会话级关闭）

- [x] **Step 5: Web settings copy** — 已在设置页保留 Web 存储风险提示，且未提供导出 UI

---

## Phase 6 — Polish + hardening

### Task 16: Error handling + empty states

**Files:**
- Modify: chat, settings, voice screens

- [x] **Step 1:** No API key → settings CTA on chat screen.
- [x] **Step 2:** 401 → dialog「请检查 API Key」.
- [x] **Step 3:** Empty session / memory / persona states with Chinese copy.

---

### Task 17: `SyncPort` stub + strings

**Files:**
- Create: `lib/domain/sync_port.dart`, `lib/l10n/app_strings.dart`

```dart
abstract class SyncPort {
  Future<void> push();
  Future<void> pull();
}

class NoopSyncPort implements SyncPort {
  @override
  Future<void> push() async {}
  @override
  Future<void> pull() async {}
}
```

- [x] Extract user-visible Chinese strings to `AppStrings` for future i18n.

---

### Task 18: CI-friendly tests + README

**Files:**
- Create: `test/fixtures/*`, update `README.md`

- [x] **Step 1:** Record anonymized WS/HTTP fixtures; adapter tests use fixtures only.
- [x] **Step 2:** `flutter test` passes locally.
- [x] **Step 3:** README: setup, API key, platforms, Web voice flag `flutter run -d chrome --dart-define=WEB_VOICE=true`.

---

## Spec coverage checklist (self-review)

| Spec requirement | Task(s) |
|------------------|---------|
| iOS/Android full voice+text | 11–13 |
| Web text + memory; voice flagged | 14–15 |
| OpenAI Realtime duplex + barge-in | 12–13 |
| OpenAI Chat text + extraction | 6, 9 |
| Provider abstraction | 6, 12 |
| Unified session + source filter | 3–4, 8 |
| Drift schema | 3–4 |
| Auto memory + user edit | 9–10 |
| No Web export | 15 (no export UI) |
| No encryption | (no encryption tasks) |
| SyncPort reserved | 17 |
| Credential separation Web | 5 |
| Persona CRUD | 10 |
| Settings + Web warnings | 5, 15 |

---

## Suggested execution order

1. Tasks 1–5 (foundation + settings key)
2. Tasks 6–8 (text chat E2E)
3. Tasks 9–10 (memory)
4. Tasks 11–13 (mobile voice)
5. Tasks 14–15 (web)
6. Tasks 16–18 (polish)

**Estimated:** 18 tasks; mobile text MVP after Task 8; full mobile MVP after Task 13.
