import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/onboarding/presentation/onboarding_step.dart';
import 'package:rhythm_tweezers/src/infrastructure/skins/placeholder_skin.dart';

void main() {
  final ui = placeholderSkin.ui;

  test('every sprite and menu sound the skin names is bundled', () {
    final paths = [...placeholderSkin.stage.all, ...ui.all];
    final missing = paths.where((path) => !File(path).existsSync());
    expect(missing, isEmpty);
  });

  test('menu sounds never share a file', () {
    expect(ui.all.toSet(), hasLength(ui.all.length));
  });

  test('the step ladder has a rung for every onboarding Next', () {
    // The last card has Let's go instead of Next.
    expect(
      ui.steps.length,
      greaterThanOrEqualTo(OnboardingStep.values.length - 1),
    );
  });
}
