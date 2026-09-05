import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

final class RhythmTweezersApp extends StatelessWidget {
  const RhythmTweezersApp({super.key, required this.router});

  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Rhythm Tweezers',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFFF8CB8)),
        useMaterial3: true,
      ),
      routerConfig: router,
    );
  }
}
