import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:bubbleshooter/domain/models/bubble.dart';

class BalloonRenderer {
  static bool showPatterns = false;

  static void renderBalloon({
    required Canvas canvas,
    required Offset center,
    required double radius,
    required BubbleColor color,
    Color? customColor,
    double opacity = 1.0,
    double scale = 1.0,
    BubbleKind kind = BubbleKind.normal,
    PowerShotType power = PowerShotType.none,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    if (scale != 1.0) {
      canvas.scale(scale, scale);
    }

    final r = radius;

    if (power == PowerShotType.rainbow) {
      _renderRainbow(canvas, r, opacity);
      canvas.restore();
      return;
    }

    if (power == PowerShotType.bomb || kind == BubbleKind.bomb) {
      _renderBomb(canvas, r, color, opacity, isGridBomb: kind == BubbleKind.bomb && power == PowerShotType.none);
      canvas.restore();
      return;
    }

    if (kind == BubbleKind.stone) {
      _renderStone(canvas, r, opacity);
      canvas.restore();
      return;
    }
    final base = customColor ?? color.color;
    final dark = customColor != null
        ? HSLColor.fromColor(customColor)
            .withLightness(
              (HSLColor.fromColor(customColor).lightness * 0.62).clamp(0.0, 1.0),
            )
            .toColor()
        : color.darkColor;
    final light = customColor != null
        ? HSLColor.fromColor(customColor)
            .withLightness(
              (HSLColor.fromColor(customColor).lightness +
                      (1.0 - HSLColor.fromColor(customColor).lightness) * 0.5)
                  .clamp(0.0, 1.0),
            )
            .toColor()
        : color.lightColor;

    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.28 * opacity)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0);
    canvas.drawCircle(Offset(0, r * 0.14), r * 0.94, shadowPaint);

    final bodyPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.32, -0.36),
        radius: 1.05,
        colors: [
          Color.lerp(light, Colors.white, 0.25)!.withValues(alpha: opacity),
          base.withValues(alpha: opacity),
          dark.withValues(alpha: opacity),
          Color.lerp(dark, Colors.black, 0.28)!.withValues(alpha: opacity),
        ],
        stops: const [0.0, 0.42, 0.82, 1.0],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: r));
    canvas.drawCircle(Offset.zero, r, bodyPaint);

    final innerRimPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: 0.45 * opacity),
          light.withValues(alpha: 0.12 * opacity),
          light.withValues(alpha: 0.35 * opacity),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: r))
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, r * 0.08);
    canvas.drawCircle(Offset.zero, r * 0.92, innerRimPaint);

    final outerStrokePaint = Paint()
      ..color = Color.lerp(dark, Colors.black, 0.35)!.withValues(alpha: 0.55 * opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.8, r * 0.045);
    canvas.drawCircle(Offset.zero, r, outerStrokePaint);

    final arcPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.72 * opacity)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(1.4, r * 0.13);
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: r * 0.68),
      -math.pi * 0.84,
      math.pi * 0.34,
      false,
      arcPaint,
    );

    final glintPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.5 * opacity)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(-r * 0.14, -r * 0.66),
      r * 0.065,
      glintPaint,
    );

    if (kind == BubbleKind.iced) {
      _renderIceOverlay(canvas, r, opacity);
    } else if (showPatterns) {
      _renderPattern(canvas, r, color, opacity);
    }

    canvas.restore();
  }

  static void _renderStone(Canvas canvas, double r, double opacity) {
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.35 * opacity)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0);
    canvas.drawCircle(Offset(0, r * 0.14), r * 0.94, shadowPaint);

    final bodyPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.3, -0.35),
        radius: 1.0,
        colors: [
          const Color(0xFF94A3B8).withValues(alpha: opacity),
          const Color(0xFF475569).withValues(alpha: opacity),
          const Color(0xFF1E293B).withValues(alpha: opacity),
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: r));
    canvas.drawCircle(Offset.zero, r, bodyPaint);

    final rimPaint = Paint()
      ..color = const Color(0xFFCBD5E1).withValues(alpha: 0.35 * opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, r * 0.08);
    canvas.drawCircle(Offset.zero, r * 0.9, rimPaint);

    final crackPaint = Paint()
      ..color = const Color(0xFF0F172A).withValues(alpha: 0.65 * opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.1, r * 0.07)
      ..strokeCap = StrokeCap.round;
    final crack = Path()
      ..moveTo(-r * 0.42, -r * 0.18)
      ..lineTo(-r * 0.08, r * 0.05)
      ..lineTo(r * 0.32, -r * 0.12)
      ..moveTo(-r * 0.08, r * 0.05)
      ..lineTo(r * 0.08, r * 0.42);
    canvas.drawPath(crack, crackPaint);
  }

  static void _renderIceOverlay(Canvas canvas, double r, double opacity) {
    final iceFill = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.25, -0.3),
        radius: 1.0,
        colors: [
          Colors.white.withValues(alpha: 0.45 * opacity),
          const Color(0xFFBAE6FD).withValues(alpha: 0.25 * opacity),
          const Color(0xFF38BDF8).withValues(alpha: 0.45 * opacity),
        ],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: r));
    canvas.drawCircle(Offset.zero, r, iceFill);

    final iceRim = Paint()
      ..color = const Color(0xFFE0F2FE).withValues(alpha: 0.85 * opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.4, r * 0.11);
    canvas.drawCircle(Offset.zero, r * 0.92, iceRim);

    final crystal = Paint()
      ..color = Colors.white.withValues(alpha: 0.8 * opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.1, r * 0.07)
      ..strokeCap = StrokeCap.round;
    final s = r * 0.42;
    canvas.drawLine(Offset(-s, 0), Offset(s, 0), crystal);
    canvas.drawLine(Offset(0, -s), Offset(0, s), crystal);
    canvas.drawLine(Offset(-s * 0.65, -s * 0.65), Offset(s * 0.65, s * 0.65), crystal);
  }

  static void _renderBomb(
    Canvas canvas,
    double r,
    BubbleColor color,
    double opacity, {
    required bool isGridBomb,
  }) {
    final coreColor = isGridBomb ? color.color : const Color(0xFFF97316);
    final bodyPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.3, -0.3),
        radius: 1.0,
        colors: [
          const Color(0xFF475569).withValues(alpha: opacity),
          const Color(0xFF18181B).withValues(alpha: opacity),
          const Color(0xFF09090B).withValues(alpha: opacity),
        ],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: r));
    canvas.drawCircle(Offset.zero, r, bodyPaint);

    final ringPaint = Paint()
      ..color = coreColor.withValues(alpha: 0.9 * opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.5, r * 0.11);
    canvas.drawCircle(Offset.zero, r * 0.88, ringPaint);

    final sparkPaint = Paint()
      ..color = const Color(0xFFFACC15).withValues(alpha: opacity)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset.zero, r * 0.28, sparkPaint);

    final glowPaint = Paint()
      ..color = const Color(0xFFEF4444).withValues(alpha: 0.6 * opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, r * 0.08);
    canvas.drawCircle(Offset.zero, r * 0.48, glowPaint);
  }

  static void _renderRainbow(Canvas canvas, double r, double opacity) {
    final bodyPaint = Paint()
      ..shader = const SweepGradient(
        colors: [
          Color(0xFFEF4444),
          Color(0xFFF59E0B),
          Color(0xFF22C55E),
          Color(0xFF06B6D4),
          Color(0xFF6366F1),
          Color(0xFFEC4899),
          Color(0xFFEF4444),
        ],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: r));
    canvas.drawCircle(Offset.zero, r, bodyPaint);

    final rimPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85 * opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.4, r * 0.1);
    canvas.drawCircle(Offset.zero, r * 0.9, rimPaint);

    canvas.drawCircle(
      Offset.zero,
      r * 0.28,
      Paint()..color = Colors.white.withValues(alpha: 0.9 * opacity),
    );
  }

  static void _renderPattern(
    Canvas canvas,
    double r,
    BubbleColor color,
    double opacity,
  ) {
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.85 * opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, r * 0.11)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final s = r * 0.32;
    switch (color) {
      case BubbleColor.red:
        canvas.drawCircle(Offset.zero, s, p);
      case BubbleColor.blue:
        final path = Path()
          ..moveTo(0, -s)
          ..lineTo(s * 0.9, s * 0.75)
          ..lineTo(-s * 0.9, s * 0.75)
          ..close();
        canvas.drawPath(path, p);
      case BubbleColor.green:
        final path = Path()
          ..moveTo(0, -s)
          ..lineTo(s, 0)
          ..lineTo(0, s)
          ..lineTo(-s, 0)
          ..close();
        canvas.drawPath(path, p);
      case BubbleColor.yellow:
        canvas.drawLine(Offset(-s, 0), Offset(s, 0), p);
        canvas.drawLine(Offset(0, -s), Offset(0, s), p);
      case BubbleColor.purple:
        canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: s * 1.5, height: s * 1.5),
          p,
        );
      case BubbleColor.orange:
        canvas.drawLine(Offset(-s * 0.85, -s * 0.85), Offset(s * 0.85, s * 0.85), p);
        canvas.drawLine(Offset(s * 0.85, -s * 0.85), Offset(-s * 0.85, s * 0.85), p);
      case BubbleColor.cyan:
        canvas.drawLine(Offset(-s, 0), Offset(s, 0), p);
      case BubbleColor.pink:
        final path = Path()
          ..moveTo(-s * 0.9, -s * 0.75)
          ..lineTo(s * 0.9, -s * 0.75)
          ..lineTo(0, s)
          ..close();
        canvas.drawPath(path, p);
    }
  }
}
