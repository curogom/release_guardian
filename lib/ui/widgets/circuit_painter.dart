import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/guardian_theme.dart';

/// Procedural circuit arena: no downloaded art or runtime assets.
class CircuitPainter extends CustomPainter {
  const CircuitPainter({
    required this.tint,
    required this.occupied,
    required this.breach,
    required this.shots,
  });
  final Color tint;
  final bool occupied, breach;
  final List<double> shots;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final w = size.width;
    final h = size.height;
    p.color = tint.withValues(alpha: .08);
    for (double x = -h; x < w; x += 28) {
      canvas.drawLine(Offset(x, h), Offset(x + h, 0), p);
    }
    final center = Offset(w - 64, 57);
    p.color = tint.withValues(alpha: .22);
    for (final y in [40.0, 62.0, 84.0]) {
      final path = Path()
        ..moveTo(0, y)
        ..lineTo(w * .45, y)
        ..lineTo(w * .6, 62)
        ..lineTo(w - 26, 62);
      canvas.drawPath(path, p);
    }
    p
      ..color = breach ? red : tint
      ..strokeWidth = 2;
    final hex = Path();
    for (var i = 0; i < 6; i++) {
      final angle = math.pi / 3 * i;
      final x = center.dx + 22 * math.cos(angle);
      final y = center.dy + 22 * math.sin(angle);
      if (i == 0) {
        hex.moveTo(x, y);
      } else {
        hex.lineTo(x, y);
      }
    }
    hex.close();
    canvas.drawPath(hex, p);
    canvas.drawCircle(
      const Offset(3, 62),
      20,
      p..color = red.withValues(alpha: .5),
    );
    if (occupied) {
      canvas.drawCircle(center, 28, p..color = tint.withValues(alpha: .2));
    }
    p
      ..color = breach ? red : mint
      ..strokeWidth = 1.5;
    final rack = RRect.fromRectAndRadius(
      Rect.fromLTWH(w - 28, 33, 23, 39),
      const Radius.circular(4),
    );
    canvas.drawRRect(rack, Paint()..color = const Color(0xff153e42));
    canvas.drawRRect(rack, p);
    for (var row = 0; row < 3; row++) {
      final y = 42.0 + row * 10;
      canvas.drawLine(Offset(w - 23, y), Offset(w - 10, y), p);
      canvas.drawCircle(Offset(w - 10, y), 1.5, Paint()..color = p.color);
    }
    canvas.drawLine(Offset(w - 40, 57), Offset(w - 29, 57), p);
    for (final progress in shots) {
      final target = Offset(
        58 + (w - 200).clamp(0, double.infinity) * progress,
        52,
      );
      canvas.drawLine(
        center,
        target,
        p
          ..color = tint.withValues(alpha: .24)
          ..strokeWidth = 7,
      );
      canvas.drawLine(
        center,
        target,
        p
          ..color = tint
          ..strokeWidth = 1.5,
      );
      canvas.drawCircle(target, 10, p);
      canvas.drawLine(
        target - const Offset(0, 15),
        target + const Offset(0, 15),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CircuitPainter oldDelegate) => true;
}
