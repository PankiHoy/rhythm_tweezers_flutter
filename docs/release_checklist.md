# Store release checklist

## Verified in this branch

- Flutter 3.47.2 static analysis completes with no issues.
- All automated tests pass, including timing, calibration, lifecycle, chart
  parsing, audio scheduling, and renderer smoke coverage.
- An unsigned iOS release build completes successfully. The generated Runner
  app includes the Flutter and `shared_preferences` privacy manifests.
- The pinned Flutter toolchain supplies Android compile/target SDK 36, matching
  the Google Play requirement in effect from August 31, 2026.
- Android release builds use R8/resource shrinking and never fall back to the
  debug signing key.
- Dependency versions are locked. `flutter_soloud` 5.x is intentionally deferred
  because it is a new major audio-engine migration and requires physical-device
  latency/regression testing before adoption.

## Required external work

- Replace Nintendo-derived music, samples, sprites, names, and branding with
  assets licensed for commercial redistribution. Public availability is not a
  license.
- Confirm the final iOS bundle ID, Android application ID, display name, icons,
  screenshots, privacy policy, age rating, and store metadata.
- Select the Apple Developer team/distribution profile in Xcode and archive a
  release build.
- Install a Java 17 runtime on the Android build machine, then compile the final
  AAB. Android Gradle configuration cannot be release-verified on this machine
  until Java is available.
- Create a Play upload keystore, copy `android/key.properties.example` to
  `android/key.properties`, and fill in secrets locally. Neither the properties
  file nor keystore is committed.
- Choose a crash-reporting provider and bind its adapter to `AppLogger` in the
  composition root. No vendor or data collection is enabled by default.

## Verification before submission

- Run `dart format --output=none --set-exit-if-changed lib test`.
- Run `flutter analyze` and `flutter test --coverage`.
- Test profile and release builds on representative 60 Hz and 120 Hz phones and
  at least one tablet; debug timing is not representative.
- Measure and save input calibration on physical Bluetooth, speaker, and wired
  audio paths where supported.
- Verify interruption recovery for calls, alarms, headphones, Control Center,
  Android audio focus, backgrounding, and screen lock.
- Load malformed, empty, very large, variable-tempo, and dense custom charts.
- Inspect release binary size, R8 output, startup time, frame timings, memory,
  thermal behavior, and audio voice limits.
- Confirm accessibility labels for every future menu/settings control and test
  text scaling outside the fixed gameplay canvas.
