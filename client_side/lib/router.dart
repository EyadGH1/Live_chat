import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:namer_app/screens/chat_screen.dart';
import 'package:namer_app/screens/home_screen.dart';
import 'package:namer_app/screens/login_screen.dart';
import 'package:namer_app/screens/main_screen.dart';
import 'package:namer_app/screens/settings_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorChatsKey = GlobalKey<NavigatorState>(debugLabel: 'home');
final _shellNavigatorSettingsKey = GlobalKey<NavigatorState>(debugLabel: 'settings');

final router = GoRouter (
  initialLocation: '/login',
  navigatorKey: _rootNavigatorKey,
  routes: [
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return MainScreen(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(
          navigatorKey: _shellNavigatorChatsKey,
          routes: [
            GoRoute(
              path: '/home',
              builder: (context, state) => const HomeScreen(),
              routes: [
                GoRoute(path: '/chat',
                parentNavigatorKey: _rootNavigatorKey,
                builder: (context, state) => const ChatScreen()
                )
              ]
            ),
          ],
        ),
        StatefulShellBranch(
          navigatorKey: _shellNavigatorSettingsKey,
          routes: [
            GoRoute(
              path: '/settings',
              builder: (context, state) => const SettingsScreen()
            ),
          ],
        ),
      ],
    ),
  ],
);