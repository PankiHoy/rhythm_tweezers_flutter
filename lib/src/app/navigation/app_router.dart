import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/skin/game_skin.dart';
import '../../core/ui/transitions/wipe_transition.dart';
import '../../features/gameplay/presentation/gameplay_screen.dart';
import '../../features/gameplay/presentation/gameplay_view_model.dart';
import '../../features/level_select/presentation/level_select_screen.dart';
import '../../features/levels/domain/level_id.dart';
import '../../features/menu/presentation/main_menu_screen.dart';
import '../../features/startup/application/app_startup.dart';
import '../../features/startup/presentation/splash_screen.dart';

abstract final class AppRoutes {
  static const splash = '/';
  static const menu = '/menu';
  static const levels = '/levels';

  static String play(LevelId id) => '/play/${Uri.encodeComponent(id.value)}';
}

final class AppRouter {
  AppRouter({
    required AppStartup startup,
    required LevelSelectViewModelFactory createLevelSelectViewModel,
    required GameplayViewModelFactory createGameplayViewModel,
    required StageSpriteSet stageSprites,
    required bool Function(LevelId id) isLevelPlayable,
    String initialLocation = AppRoutes.splash,
  }) : router = GoRouter(
         initialLocation: initialLocation,
         routes: [
           GoRoute(
             path: AppRoutes.splash,
             pageBuilder: (context, state) => _fade(
               state,
               SplashScreen(
                 startup: startup,
                 onFinished: () => context.go(AppRoutes.menu),
               ),
             ),
           ),
           GoRoute(
             path: AppRoutes.menu,
             pageBuilder: (context, state) => _fade(
               state,
               MainMenuScreen(onPlay: () => context.push(AppRoutes.levels)),
             ),
           ),
           GoRoute(
             path: AppRoutes.levels,
             pageBuilder: (context, state) => _fade(
               state,
               LevelSelectScreen(
                 createViewModel: createLevelSelectViewModel,
                 onSelect: (id) => context.push(
                   AppRoutes.play(id),
                   extra: WipeShape.random(),
                 ),
                 onBack: () => _leave(context, AppRoutes.menu),
               ),
             ),
           ),
           GoRoute(
             path: '/play/:levelId',
             name: 'gameplay',
             redirect: (context, state) {
               final id = _levelIdOf(state);
               return id != null && isLevelPlayable(id)
                   ? null
                   : AppRoutes.levels;
             },
             pageBuilder: (context, state) => _wipe(
               state,
               GameplayScreen(
                 levelId: _levelIdOf(state)!,
                 createViewModel: createGameplayViewModel,
                 sprites: stageSprites,
                 onExit: () => _leave(context, AppRoutes.levels),
               ),
             ),
           ),
         ],
         errorBuilder: (context, state) =>
             _UnknownRouteScreen(message: state.error?.toString()),
       );

  final GoRouter router;

  static LevelId? _levelIdOf(GoRouterState state) {
    final raw = state.pathParameters['levelId'];
    return raw == null || raw.trim().isEmpty ? null : LevelId(raw);
  }

  static void _leave(BuildContext context, String fallback) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(fallback);
    }
  }

  /// Entering and leaving a level closes an iris over the screen and opens it
  /// on the other side. The shape arrives with the navigation so rebuilding
  /// the page never swaps it mid-transition.
  static CustomTransitionPage<void> _wipe(GoRouterState state, Widget child) {
    final shape = state.extra is WipeShape
        ? state.extra! as WipeShape
        : WipeShape.circle;
    return CustomTransitionPage(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 1100),
      reverseTransitionDuration: const Duration(milliseconds: 900),
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          WipeTransition(animation: animation, shape: shape, child: child),
    );
  }

  static CustomTransitionPage<void> _fade(GoRouterState state, Widget child) =>
      CustomTransitionPage(
        key: state.pageKey,
        child: child,
        transitionDuration: const Duration(milliseconds: 280),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(
              opacity: CurvedAnimation(
                parent: animation,
                curve: Curves.easeOut,
              ),
              child: child,
            ),
      );
}

final class _UnknownRouteScreen extends StatelessWidget {
  const _UnknownRouteScreen({this.message});

  final String? message;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Text(message ?? 'Page not found', textAlign: TextAlign.center),
    ),
  );
}
