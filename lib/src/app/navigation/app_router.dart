import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/skin/game_skin.dart';
import '../../core/ui/transitions/wipe_transition.dart';
import '../../features/gameplay/presentation/gameplay_screen.dart';
import '../../features/gameplay/presentation/gameplay_view_model.dart';
import '../../features/level_select/presentation/level_select_screen.dart';
import '../../features/levels/domain/game_mode.dart';
import '../../features/levels/domain/level_id.dart';
import '../../features/menu/presentation/main_menu_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/startup/application/app_startup.dart';
import '../../features/startup/presentation/splash_screen.dart';

abstract final class AppRoutes {
  static const splash = '/';
  static const menu = '/menu';
  static const levels = '/levels';
  static const onboarding = '/onboarding';

  /// The onboarding on the way to the level list; it replaces itself with
  /// the list when done instead of returning to the menu.
  static const onboardingThenLevels = '$onboarding?$_next=levels';

  static const _next = 'next';
  static const _mode = 'mode';

  /// Normal is the default and keeps the plain path.
  static String play(LevelId id, {GameMode mode = GameMode.normal}) {
    final path = '/play/${Uri.encodeComponent(id.value)}';
    return mode == GameMode.normal ? path : '$path?$_mode=${mode.name}';
  }
}

final class AppRouter {
  AppRouter({
    required AppStartup startup,
    required LevelSelectViewModelFactory createLevelSelectViewModel,
    required GameplayViewModelFactory createGameplayViewModel,
    required StageSpriteSet stageSprites,
    required bool Function(LevelId id, GameMode mode) isLevelPlayable,
    required bool Function() shouldOnboard,
    required VoidCallback onOnboardingFinished,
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
               MainMenuScreen(
                 onPlay: () => context.push(
                   shouldOnboard()
                       ? AppRoutes.onboardingThenLevels
                       : AppRoutes.levels,
                 ),
                 onHowToPlay: () => context.push(AppRoutes.onboarding),
               ),
             ),
           ),
           GoRoute(
             path: AppRoutes.onboarding,
             pageBuilder: (context, state) {
               final toLevels =
                   state.uri.queryParameters[AppRoutes._next] == 'levels';
               return _fade(
                 state,
                 OnboardingScreen(
                   sprites: stageSprites,
                   skipLeadsToLevels: toLevels,
                   // "Let's go!" always heads for the levels. The screen has
                   // already faded into their backdrop, so they just appear.
                   onFinished: () {
                     onOnboardingFinished();
                     context.pushReplacement(
                       AppRoutes.levels,
                       extra: const _ArrivesInPlace(),
                     );
                   },
                   // A skip returns wherever the player was heading.
                   onSkipped: () {
                     onOnboardingFinished();
                     if (toLevels) {
                       context.pushReplacement(
                         AppRoutes.levels,
                         extra: const _ArrivesInPlace(),
                       );
                     } else {
                       _leave(context, AppRoutes.menu);
                     }
                   },
                 ),
               );
             },
           ),
           GoRoute(
             path: AppRoutes.levels,
             pageBuilder: (context, state) => _inPlaceOrFade(
               state,
               LevelSelectScreen(
                 createViewModel: createLevelSelectViewModel,
                 onSelect: (id, mode) => context.push(
                   AppRoutes.play(id, mode: mode),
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
               return id != null && isLevelPlayable(id, _modeOf(state))
                   ? null
                   : AppRoutes.levels;
             },
             pageBuilder: (context, state) => _wipe(
               state,
               GameplayScreen(
                 levelId: _levelIdOf(state)!,
                 mode: _modeOf(state),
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

  static GameMode _modeOf(GoRouterState state) =>
      GameMode.parse(state.uri.queryParameters[AppRoutes._mode]);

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

  /// A page whose predecessor already faded into its backdrop appears
  /// without a transition of its own; it still leaves with a fade. Otherwise
  /// it simply fades in.
  static CustomTransitionPage<void> _inPlaceOrFade(
    GoRouterState state,
    Widget child,
  ) {
    if (state.extra is! _ArrivesInPlace) return _fade(state, child);
    return CustomTransitionPage(
      key: state.pageKey,
      child: child,
      transitionDuration: Duration.zero,
      reverseTransitionDuration: const Duration(milliseconds: 220),
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          FadeTransition(opacity: animation, child: child),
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

/// Navigation extra: the previous screen already looks like the destination.
final class _ArrivesInPlace {
  const _ArrivesInPlace();
}
