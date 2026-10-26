import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'src/app/navigation/app_router.dart';
import 'src/app/rhythm_tweezers_app.dart';
import 'src/bootstrap/app_composition.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  final composition = AppComposition.production();
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    composition.logger.error(
      'Uncaught Flutter framework error',
      error: details.exception,
      stackTrace: details.stack,
    );
  };
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    composition.logger.error(
      'Uncaught platform error',
      error: error,
      stackTrace: stackTrace,
    );
    return true;
  };
  final appRouter = AppRouter(
    startup: composition.startup,
    createLevelSelectViewModel: composition.createLevelSelectViewModel,
    createGameplayViewModel: composition.createGameplayViewModel,
    stageSprites: composition.skin.stage,
    isLevelPlayable: composition.isLevelPlayable,
    shouldOnboard: composition.shouldOnboard,
    onOnboardingFinished: composition.onboarding.complete,
  );
  runApp(
    RhythmTweezersApp(
      router: appRouter.router,
      brand: composition.brand,
      uiAudio: composition.uiAudio,
      stageArt: composition.stageArt,
    ),
  );
}
