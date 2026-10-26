/// The onboarding in order: a welcome, how to pluck short and curly hairs,
/// the two modes, the Mystery Leaves, and a send-off.
enum OnboardingStep {
  welcome,
  shortHairs,
  curlyHairs,
  normalMode,
  hardMode,
  remember,
  ready;

  bool get isLast => index == values.length - 1;

  OnboardingStep? get next => isLast ? null : values[index + 1];
}
