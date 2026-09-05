import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/gameplay/presentation/gameplay_screen.dart';
import '../../features/gameplay/presentation/gameplay_view_model.dart';
import '../../features/levels/domain/level_id.dart';

final class AppRouter {
  AppRouter({required GameplayViewModelFactory createGameplayViewModel})
    : router = GoRouter(
        initialLocation: '/play/${LevelId.bundledMvp.value}',
        routes: [
          GoRoute(
            path: '/play/:levelId',
            name: 'gameplay',
            builder: (context, state) => GameplayScreen(
              levelId: LevelId(state.pathParameters['levelId']!),
              createViewModel: createGameplayViewModel,
            ),
          ),
        ],
        errorBuilder: (context, state) =>
            _UnknownRouteScreen(message: state.error?.toString()),
      );

  final GoRouter router;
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
