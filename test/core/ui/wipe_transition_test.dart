import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/core/ui/transitions/wipe_transition.dart';

void main() {
  test('the iris closes, holds shut, then opens', () {
    expect(WipeTransition.apertureAt(0), 1);
    expect(WipeTransition.apertureAt(0.2), inExclusiveRange(0, 1));
    expect(WipeTransition.apertureAt(0.5), 0);
    expect(WipeTransition.apertureAt(0.8), inExclusiveRange(0, 1));
    expect(WipeTransition.apertureAt(1), 1);
  });

  for (final shape in WipeShape.values) {
    testWidgets('$shape keeps the incoming page mounted once', (tester) async {
      final controller = AnimationController(
        vsync: tester,
        duration: const Duration(seconds: 1),
      );
      addTearDown(controller.dispose);
      var created = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: WipeTransition(
            animation: controller,
            shape: shape,
            child: _Probe(onCreate: () => created++),
          ),
        ),
      );
      final opacity = find.descendant(
        of: find.byType(WipeTransition),
        matching: find.byType(Opacity),
      );
      expect(tester.widget<Opacity>(opacity).opacity, 0);

      // Driven by pumping frames; awaiting the ticker would never resolve.
      unawaited(controller.forward());
      await tester.pumpAndSettle();

      expect(created, 1);
      expect(tester.widget<Opacity>(opacity).opacity, 1);
      expect(tester.takeException(), isNull);
    });
  }
}

class _Probe extends StatefulWidget {
  const _Probe({required this.onCreate});

  final VoidCallback onCreate;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  @override
  void initState() {
    super.initState();
    widget.onCreate();
  }

  @override
  Widget build(BuildContext context) => const Text('page');
}
