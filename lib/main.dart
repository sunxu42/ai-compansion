import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ai_compansion/app/router.dart';
import 'package:ai_compansion/app/theme.dart';
import 'package:ai_compansion/app/visibility_listener.dart';
import 'package:ai_compansion/core/providers.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: AiCompansionApp()));
}

class AiCompansionApp extends ConsumerStatefulWidget {
  const AiCompansionApp({super.key});

  @override
  ConsumerState<AiCompansionApp> createState() => _AiCompansionAppState();
}

class _AiCompansionAppState extends ConsumerState<AiCompansionApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    registerVisibilityListener(_flushExtraction);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden) {
      _flushExtraction();
    }
  }

  void _flushExtraction() {
    ref.read(memoryExtractionSchedulerProvider).flushAll();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: 'AI Compansion',
      theme: buildAppTheme(),
      routerConfig: router,
    );
  }
}
