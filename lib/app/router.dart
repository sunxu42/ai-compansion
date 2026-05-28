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
          const destinations = <NavigationDestination>[
            NavigationDestination(icon: Icon(Icons.chat), label: '对话'),
            NavigationDestination(icon: Icon(Icons.psychology), label: '记忆'),
            NavigationDestination(icon: Icon(Icons.face), label: '人格'),
            NavigationDestination(icon: Icon(Icons.settings), label: '设置'),
          ];
          final wide = MediaQuery.sizeOf(context).width > 800;

          if (wide) {
            return Scaffold(
              body: Row(
                children: [
                  NavigationRail(
                    selectedIndex: navigationShell.currentIndex,
                    onDestinationSelected: navigationShell.goBranch,
                    labelType: NavigationRailLabelType.all,
                    destinations: destinations
                        .map(
                          (d) => NavigationRailDestination(
                            icon: d.icon,
                            label: Text(d.label),
                          ),
                        )
                        .toList(),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: navigationShell),
                ],
              ),
            );
          }

          return Scaffold(
            body: navigationShell,
            bottomNavigationBar: NavigationBar(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: navigationShell.goBranch,
              destinations: destinations,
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
