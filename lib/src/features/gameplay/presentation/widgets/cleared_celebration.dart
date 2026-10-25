import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/branding/app_brand.dart';
import '../../../../core/ui/theme/rhythm_theme.dart';
import '../../../../core/ui/widgets/onion_mascot.dart';
import '../../../../core/ui/widgets/outlined_text.dart';

/// End-of-level card: a puffy burst, cheering vegetables, and confetti.
///
/// It enters once and then loops until the results replace it (they fade in
/// from a white flash). Only transforms and one confetti painter change per
/// frame; the mascots and text are laid out once.
final class ClearedCelebration extends StatefulWidget {
  const ClearedCelebration({super.key, required this.perfect});

  final bool perfect;

  @override
  State<ClearedCelebration> createState() => _ClearedCelebrationState();
}

class _ClearedCelebrationState extends State<ClearedCelebration>
    with TickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  /// Drives the hops and the confetti; one cycle is four hops.
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  late final Animation<double> _burst = CurvedAnimation(
    parent: _entrance,
    curve: const Interval(0, 0.72, curve: Curves.elasticOut),
  );
  late final Animation<double> _title = CurvedAnimation(
    parent: _entrance,
    curve: const Interval(0.24, 1, curve: Curves.elasticOut),
  );

  @override
  void dispose() {
    _entrance.dispose();
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    final brand = AppBrand.of(context);
    final height = MediaQuery.sizeOf(context).height;
    final cloudHeight = height * 0.78;
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: ScaleTransition(
              scale: _burst,
              child: SizedBox(
                width: cloudHeight * 1.35,
                height: cloudHeight,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Positioned.fill(
                      child: RepaintBoundary(
                        child: CustomPaint(painter: _PuffPainter()),
                      ),
                    ),
                    Align(
                      alignment: const Alignment(0, -0.3),
                      child: _CheeringVegetables(
                        bounce: _loop,
                        size: cloudHeight * 0.3,
                      ),
                    ),
                    Align(
                      alignment: const Alignment(0, 0.52),
                      child: ScaleTransition(
                        scale: _title,
                        child: Transform.rotate(
                          angle: -0.04,
                          child: OutlinedText(
                            widget.perfect
                                ? brand.ranks.perfect
                                : brand.menu.cleared,
                            style: RhythmType.display(cloudHeight * 0.2),
                            fill: widget.perfect
                                ? palette.rankPerfect
                                : const Color(0xFFFFE14D),
                            stroke: palette.ink,
                            strokeWidth: cloudHeight * 0.028,
                            halo: palette.surface,
                            haloWidth: cloudHeight * 0.012,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          RepaintBoundary(child: CustomPaint(painter: _ConfettiPainter(_loop))),
        ],
      ),
    );
  }
}

final class _CheeringVegetables extends StatelessWidget {
  const _CheeringVegetables({required this.bounce, required this.size});

  final Animation<double> bounce;
  final double size;

  static const _bulbs = [onionMascotBulb, Color(0xFFF8C5DA), Color(0xFFE6C08A)];

  @override
  Widget build(BuildContext context) {
    final halo = RhythmPalette.of(context).surface;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var index = 0; index < _bulbs.length; index++)
          AnimatedBuilder(
            animation: bounce,
            child: OnionMascot(size: size, bulb: _bulbs[index], halo: halo),
            builder: (context, child) {
              // Four hops across the card, each vegetable a little behind.
              final phase = bounce.value * 4 * math.pi * 2 - index * 0.9;
              final hop = math.sin(phase).abs();
              return Transform.translate(
                offset: Offset(0, -hop * size * 0.16),
                child: Transform.rotate(
                  angle: math.sin(phase * 0.5) * 0.08,
                  child: child,
                ),
              );
            },
          ),
      ],
    );
  }
}

/// Scalloped burst drawn once.
final class _PuffPainter extends CustomPainter {
  const _PuffPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final rx = size.width * 0.4;
    final ry = size.height * 0.38;
    const bumps = 14;
    final bumpRadius = size.height * 0.13;
    final puff = Path()
      ..addOval(Rect.fromCenter(center: center, width: rx * 2, height: ry * 2));
    for (var index = 0; index < bumps; index++) {
      final angle = index / bumps * math.pi * 2;
      puff.addOval(
        Rect.fromCircle(
          center: center + Offset(math.cos(angle) * rx, math.sin(angle) * ry),
          radius: bumpRadius,
        ),
      );
    }
    canvas
      ..drawPath(
        puff,
        Paint()
          ..color = const Color(0x99FFF3A6)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22),
      )
      ..drawPath(puff, Paint()..color = const Color(0xFFFFF6C4))
      ..drawOval(
        Rect.fromCenter(center: center, width: rx * 1.5, height: ry * 1.4),
        Paint()
          ..shader = RadialGradient(
            colors: const [Color(0xCCFFFFFF), Color(0x00FFFFFF)],
          ).createShader(Rect.fromCircle(center: center, radius: rx)),
      );
  }

  @override
  bool shouldRepaint(_PuffPainter oldDelegate) => false;
}

/// Endlessly falling confetti. Pieces are generated once and repainted from
/// the looping controller without rebuilding any widget; each piece wraps from
/// the bottom back to the top so the loop has no visible seam.
final class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.progress) : super(repaint: progress);

  final Animation<double> progress;

  static const _colors = [
    Color(0xFFFF6FA3),
    Color(0xFFFFD23F),
    Color(0xFF5DD39E),
    Color(0xFF5BA8FF),
    Color(0xFFFF9A3C),
    Color(0xFFB58CFF),
  ];
  static final List<_Piece> _pieces = () {
    final random = math.Random(3);
    return List<_Piece>.unmodifiable([
      for (var index = 0; index < 64; index++)
        _Piece(
          x: random.nextDouble(),
          delay: random.nextDouble(),
          fall: 0.9 + random.nextDouble() * 0.7,
          sway: 0.02 + random.nextDouble() * 0.04,
          spin: (random.nextDouble() - 0.5) * 18,
          width: 7 + random.nextDouble() * 6,
          color: _colors[index % _colors.length],
        ),
    ]);
  }();

  final Paint _paint = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    for (final piece in _pieces) {
      final local = (t * piece.fall + piece.delay) % 1.0;
      final y = -0.08 + local * 1.16;
      final x =
          piece.x + math.sin(local * math.pi * 3 + piece.x * 9) * piece.sway;
      _paint.color = piece.color;
      canvas
        ..save()
        ..translate(x * size.width, y * size.height)
        ..rotate(local * piece.spin)
        ..drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: piece.width,
            height: piece.width * 0.55,
          ),
          _paint,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

final class _Piece {
  const _Piece({
    required this.x,
    required this.delay,
    required this.fall,
    required this.sway,
    required this.spin,
    required this.width,
    required this.color,
  });

  final double x;
  final double delay;
  final double fall;
  final double sway;
  final double spin;
  final double width;
  final Color color;
}
