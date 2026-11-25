import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../theme/arena_style.dart';

class BattlefieldTiming {
  static const _frameMillis = 395;
  static const frameDuration = Duration(milliseconds: _frameMillis);
  static const flightDuration = Duration(milliseconds: 235);
  static const flightEnd = 235 / _frameMillis;
  static const flashEnd = 310 / _frameMillis;
  static const gateDuration = Duration(milliseconds: 292);
  static const gateArrival = 292 / _frameMillis;

  static double travelProgress(double frame) =>
      (frame * _frameMillis / 340).clamp(0.0, 1.0);
}

abstract final class LaneGeometry {
  static const actorWidth = 72.0;
  static const turretRadius = 14.0;
}

class TurretPainter extends CustomPainter {
  const TurretPainter({
    required this.tool,
    required this.selected,
    this.aim,
    this.level = 1,
    this.recoil = 0,
  });

  final GuardTool? tool;
  final GuardTool selected;
  final Offset? aim;
  final int level;
  final double recoil;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final scale = math.min(size.width / 50, size.height / 43);
    final tint = (tool ?? selected).tint;
    final paint = Paint();
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);

    void ellipse(double x, double y, double w, double h, Color color) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: w, height: h),
        paint..color = color,
      );
    }

    void rounded(Rect rect, double radius, Color color) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(radius)),
        paint..color = color,
      );
    }

    ellipse(0, 2, 39, 21, const Color(0xffac895a));
    ellipse(0, -1, 39, 20, const Color(0xfff7e0ad));
    ellipse(0, -2, 31, 15, const Color(0xffa5a88b));
    ellipse(
      0,
      -3,
      26,
      11,
      tool == null ? const Color(0xff577668) : const Color(0xff83938a),
    );

    if (tool == null) {
      ellipse(0, -3, 20, 8, Color.lerp(tint, const Color(0xffd6ead3), .42)!);
      paint
        ..color = const Color(0xffeff4d8)
        ..strokeWidth = 1.45
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(-3, -3), const Offset(3, -3), paint);
      canvas.drawLine(const Offset(0, -6), const Offset(0, 0), paint);
      canvas.restore();
      return;
    }

    ellipse(0, -4, 25 + level * 2.0, 13, const Color(0xff38564f));
    ellipse(0, -7, 24 + level * 2.0, 13, const Color(0xff8ba396));
    ellipse(
      0,
      -10,
      21 + level * 2.0,
      12,
      Color.lerp(tint, const Color(0xff558276), .40)!,
    );
    if (level > 1) {
      for (var i = 0; i < level; i++) {
        ellipse(
          (i - (level - 1) / 2) * 4.2,
          4,
          2.5,
          2.6,
          const Color(0xfff39543),
        );
      }
    }

    final facing = aim ?? const Offset(-.8, -.42);
    canvas.translate(0, -9);
    canvas.rotate(math.atan2(facing.dy, facing.dx));
    canvas.translate(-recoil * 3, 0);
    final shade = Color.lerp(tint, const Color(0xff223d40), .38)!;
    final highlight = Color.lerp(tint, const Color(0xfffff0c6), .32)!;
    rounded(const Rect.fromLTRB(-11, -7, 9, 8), 4, shade);
    rounded(const Rect.fromLTRB(-11, -9, 8, 5), 4, tint);
    rounded(const Rect.fromLTRB(-8, -9, 6, -6), 1.4, highlight);
    if (tool == GuardTool.test) {
      for (final y in [-5.0, 3.5]) {
        rounded(Rect.fromLTWH(1, y, 16, 5), 1.7, const Color(0xff405b55));
        rounded(Rect.fromLTWH(3, y - 1, 14, 3.8), 1.2, const Color(0xffd6e9d3));
        ellipse(16.4, y + .9, 2.8, 3.0, const Color(0xff3b655f));
      }
    } else if (tool == GuardTool.review) {
      rounded(const Rect.fromLTRB(4, -5, 17, 5), 2, shade);
      rounded(const Rect.fromLTRB(4, -6, 17, 2.8), 2, const Color(0xffdfebef));
      ellipse(16.0, -.9, 4.0, 5.1, const Color(0xff386579));
      ellipse(16.4, -.9, 1.7, 2.7, const Color(0xffb0f2f5));
    } else {
      ellipse(8, 0, 18, 16, shade);
      ellipse(9, -1, 15, 14, highlight);
      ellipse(11, -1, 8.5, 9, const Color(0xffc7b4e7));
      ellipse(13, -1, 3.5, 4.5, const Color(0xfff5c9fd));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant TurretPainter oldDelegate) =>
      oldDelegate.tool != tool ||
      oldDelegate.selected != selected ||
      oldDelegate.aim != aim ||
      oldDelegate.level != level ||
      oldDelegate.recoil != recoil;
}

class ProjectilePainter extends CustomPainter {
  const ProjectilePainter({
    required this.origin,
    required this.target,
    required this.progress,
    required this.tool,
    required this.matched,
  });

  final Offset origin;
  final Offset target;
  final double progress;
  final GuardTool tool;
  final bool matched;

  Offset get position => Offset.lerp(
    origin,
    target,
    progress,
  )!.translate(0, -math.sin(progress * math.pi) * 10);

  @override
  void paint(Canvas canvas, Size size) {
    final tint = tool.tint;
    final tip = position;
    final delta = target - origin;
    final arcSlope = math.cos(progress * math.pi) * math.pi * 10;
    final angle = math.atan2(delta.dy - arcSlope, delta.dx);
    final tailLength = delta.distance * math.min(.18, progress);
    final trail = Rect.fromLTRB(-math.max(1.0, tailLength), -4, 0, 4);
    final paint = Paint()..isAntiAlias = true;
    canvas.save();
    canvas.translate(tip.dx, tip.dy);
    canvas.rotate(angle);
    paint.shader = LinearGradient(
      colors: [Colors.transparent, tint.withValues(alpha: .58)],
    ).createShader(trail);
    canvas.drawRRect(
      RRect.fromRectAndRadius(trail, const Radius.circular(3)),
      paint,
    );
    paint.shader = null;
    final glow = matched ? 1.0 : .8;
    canvas.scale(glow);
    switch (tool) {
      case GuardTool.test:
        for (final y in [-2.3, 2.3]) {
          canvas.drawLine(
            Offset(-9, y),
            Offset(3, y),
            paint
              ..strokeWidth = 1.8
              ..strokeCap = StrokeCap.round
              ..color = tint,
          );
        }
        canvas.drawCircle(const Offset(2, 0), 2, paint..color = Colors.white);
      case GuardTool.review:
        final shard = Path()
          ..moveTo(6, 0)
          ..lineTo(0, -4)
          ..lineTo(-7, 0)
          ..lineTo(0, 4)
          ..close();
        canvas.drawPath(shard, paint..color = tint);
        canvas.drawLine(
          const Offset(-4, 0),
          const Offset(4, 0),
          paint
            ..color = Colors.white
            ..strokeWidth = 1,
        );
      case GuardTool.sandbox:
        canvas.drawCircle(Offset.zero, 4.4, paint..color = tint);
        canvas.rotate(progress * math.pi * 3);
        canvas.drawOval(
          const Rect.fromLTWH(-7, -4, 14, 8),
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.25
            ..color = tint,
        );
        canvas.drawCircle(
          Offset.zero,
          2,
          paint
            ..style = PaintingStyle.fill
            ..color = Colors.white,
        );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant ProjectilePainter oldDelegate) =>
      oldDelegate.origin != origin ||
      oldDelegate.target != target ||
      oldDelegate.progress != progress ||
      oldDelegate.tool != tool ||
      oldDelegate.matched != matched;
}

class ImpactPainter extends CustomPainter {
  const ImpactPainter(this.progress, this.tint, {required this.killed});

  final double progress;
  final Color tint;
  final bool killed;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final opacity = (1 - Curves.easeIn.transform(progress)) * .95;
    final paint = Paint()..color = tint.withValues(alpha: opacity);
    canvas.drawCircle(
      center,
      5 + progress * 20,
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    if (killed) {
      paint.style = PaintingStyle.fill;
      canvas.drawCircle(center, (1 - progress) * 6, paint);
    }
  }

  @override
  bool shouldRepaint(covariant ImpactPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.tint != tint ||
      oldDelegate.killed != killed;
}
