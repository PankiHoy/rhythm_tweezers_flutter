import 'package:flutter/material.dart';

import 'bootstrap/app_composition.dart';
import 'presentation/game/game_screen.dart';

class RhythmTweezersApp extends StatelessWidget {
  const RhythmTweezersApp({super.key, required this.createGameController});

  final GameControllerFactory createGameController;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rhythm Tweezers',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFFF8CB8)),
        useMaterial3: true,
      ),
      home: GameScreen(createController: createGameController),
    );
  }
}
