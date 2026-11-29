import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../theme/knightly_palette.dart';

/// The Classic theme's page background: deep ink fading down into the page,
/// a lamp-warm glow that breathes very slowly, a scatter of faint stars that
/// twinkle. Nothing
/// sweeps or flies; one gradient, one glow and a few dozen dots per frame.
class ClassicScenePainter extends CustomPainter {
  ClassicScenePainter({required this.palette, required this.time, this.scroll})
    : super(repaint: Listenable.merge([time, if (scroll != null) scroll]));

  final KnightlyPalette palette;
  final ValueListenable<double> time;
  final ValueListenable<double>? scroll;

  /// Star positions as fractions of the scene, with a phase each. Fixed, so
  /// every page shows the same quiet sky.
  static final List<(double, double, double, double)> _stars = () {
    final r = math.Random(1907);
    return [
      for (var i = 0; i < 34; i++)
        (r.nextDouble(), r.nextDouble() * 0.62, r.nextDouble() * 6.28, 0.6 + r.nextDouble()),
    ];
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final p = palette;
    final t = time.value;
    final lift = math.min((scroll?.value ?? 0) * 0.08, 40.0);
    final all = Offset.zero & size;
    canvas.clipRect(all);

    // Ink sky: a touch lighter at the top, settling into the page canvas.
    canvas.drawRect(
      all,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.alphaBlend(p.ambient, p.surfaceRaised), p.surface, p.canvas],
          stops: const [0, 0.45, 1],
        ).createShader(all),
    );

    // A distant lamp: warm, low and slow (period 14 s).
    final breathe = 0.5 + 0.5 * math.sin(t * 2 * math.pi / 14);
    final lamp = Rect.fromCircle(
      center: Offset(size.width * 0.78, size.height * 0.18 - lift),
      radius: size.width * (0.42 + 0.03 * breathe),
    );
    canvas.drawOval(
      lamp,
      Paint()
        ..shader = RadialGradient(
          colors: [
            p.accent.withValues(alpha: 0.10 + 0.04 * breathe),
            p.accent.withValues(alpha: 0),
          ],
        ).createShader(lamp),
    );

    // Stars: tiny and faint; each twinkles on its own slow beat.
    final star = Paint();
    for (final (x, y, phase, speed) in _stars) {
      final twinkle = 0.5 + 0.5 * math.sin(t * speed * 0.9 + phase);
      star.color = p.signal.withValues(alpha: 0.10 + 0.32 * twinkle);
      canvas.drawCircle(Offset(x * size.width, y * size.height - lift * 0.6), 0.6 + 0.5 * speed, star);
    }
  }

  @override
  bool shouldRepaint(ClassicScenePainter old) => old.palette != palette || old.time != time;
}

/// A still, engraved panel header for Classic: an ink gradient and a
/// hairline inset frame. Painted once; no images.
class ClassicHeaderPainter extends CustomPainter {
  ClassicHeaderPainter(this.palette);

  final KnightlyPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final p = palette;
    final all = Offset.zero & size;
    canvas.drawRect(
      all,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.alphaBlend(p.ambient, p.surfaceRaised), p.surface],
        ).createShader(all),
    );
    final frame = all.deflate(6);
    canvas.drawRRect(
      RRect.fromRectAndRadius(frame, const Radius.circular(6)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = p.accent.withValues(alpha: 0.22),
    );
  }

  @override
  bool shouldRepaint(ClassicHeaderPainter old) => old.palette != palette;
}
