import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../theme/arena_style.dart';
import '../theme/guardian_theme.dart';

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

class LaneGeometry {
  const LaneGeometry(this.size);

  final Size size;
  static const actorWidth = 72.0;
  static const turretRadius = 14.0;

  double get entryX => 29;
  Offset get turret => Offset(size.width * .58, size.height - 31);

  Offset route(double progress) => Offset(
    lerpDouble(entryX, size.width, progress)!,
    size.height * .42 + 7 * math.sin(progress * 2 * math.pi),
  );

  Offset muzzle(Offset target) {
    final aim = target - turret;
    return turret + aim * ((turretRadius + 7) / aim.distance);
  }
}

const _roadEdge = Color(0xff40606b);
const _roadBed = Color(0xff263c4a);
const _steel = Color(0xff416073);
const _platform = Color(0xff283e4a);
const _shadow = Color(0xff101c28);

class RoutePainter extends CustomPainter {
  const RoutePainter({required this.lane, required this.breach});

  final int lane;
  final bool breach;

  @override
  void paint(Canvas canvas, Size size) {
    final g = LaneGeometry(size);
    final paint = Paint()..isAntiAlias = true;
    canvas.drawRect(
      Offset.zero & size,
      paint
        ..color = lane.isEven
            ? const Color(0xff152b33)
            : const Color(0xff172e36),
    );
    // Sections of the ground run under the roadway and the mounting pad.
    for (double x = 12; x < size.width; x += 39) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x - 36, size.height),
        paint..color = const Color(0x123c6974),
      );
    }
    if (lane > 0) {
      canvas.drawLine(
        Offset.zero,
        Offset(size.width, 0),
        paint..color = const Color(0xff354b53),
      );
    }

    final start = g.route(0);
    final road = Path()
      ..moveTo(0, start.dy)
      ..lineTo(start.dx, start.dy);
    for (var i = 1; i <= 24; i++) {
      final p = g.route(i / 24);
      road.lineTo(p.dx, p.dy);
    }
    paint
      ..style = PaintingStyle.stroke
      ..color = _shadow
      ..strokeWidth = 39;
    canvas.drawPath(road, paint);
    paint
      ..color = _roadEdge
      ..strokeWidth = 33;
    canvas.drawPath(road, paint);
    paint
      ..color = _roadBed
      ..strokeWidth = 29;
    canvas.drawPath(road, paint);
    paint
      ..color = const Color(0xff6a8993)
      ..strokeWidth = 1.5;
    for (var i = 1; i < 10; i++) {
      final from = g.route(i * .1);
      final to = g.route(i * .1 + .03);
      canvas.drawLine(from, to, paint);
    }
    paint.style = PaintingStyle.fill;

    // A lit entry gate at the edge of the road.
    final arch = RRect.fromRectAndRadius(
      Rect.fromCenter(center: start.translate(-13, 0), width: 19, height: 39),
      const Radius.circular(4),
    );
    canvas.drawRRect(arch, paint..color = _shadow);
    canvas.drawRRect(
      arch,
      paint
        ..color = red.withValues(alpha: .62)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    paint.style = PaintingStyle.fill;
    for (final direction in [-1, 1]) {
      canvas.drawRect(
        Rect.fromCenter(
          center: start.translate(-13, direction * 14.0),
          width: 9,
          height: 3,
        ),
        paint..color = red,
      );
    }

    if (breach) {
      final end = g.route(1);
      canvas.drawRect(
        Rect.fromLTRB(end.dx - 18, end.dy - 14, end.dx, end.dy + 14),
        paint..color = red.withValues(alpha: .22),
      );
    }
  }

  @override
  bool shouldRepaint(covariant RoutePainter oldDelegate) =>
      oldDelegate.lane != lane || oldDelegate.breach != breach;
}

class TurretPainter extends CustomPainter {
  const TurretPainter({required this.tool, required this.selected, this.aim});

  final GuardTool? tool;
  final GuardTool selected;
  final Offset? aim;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final tint = (tool ?? selected).tint;
    final paint = Paint()..isAntiAlias = true;
    final pad = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: 32, height: 29),
      const Radius.circular(6),
    );
    canvas.drawRRect(pad.shift(const Offset(0, 1)), paint..color = _shadow);
    canvas.drawRRect(pad, paint..color = _platform);
    canvas.drawRRect(
      pad,
      paint
        ..color = tint.withValues(alpha: tool == null ? .50 : .85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
    paint.style = PaintingStyle.fill;

    if (tool == null) {
      canvas.drawLine(center.translate(-5, 0), center.translate(5, 0), paint);
      canvas.drawLine(center.translate(0, -5), center.translate(0, 5), paint);
      for (final corner in [-1, 1]) {
        canvas.drawCircle(center.translate(corner * 11.0, 10), 1.25, paint);
      }
      return;
    }

    final facing = aim ?? const Offset(-.72, -.69);
    final detail = Paint()
      ..color = tint.withValues(alpha: .38)
      ..strokeWidth = 1;
    for (final corner in [-1, 1]) {
      canvas.drawLine(
        center.translate(-11, corner * 9.5),
        center.translate(-7, corner * 9.5),
        detail,
      );
      canvas.drawCircle(center.translate(11, corner * 9.5), 1, detail);
    }
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(math.atan2(facing.dy, facing.dx));
    canvas.drawRect(const Rect.fromLTWH(3, -5, 17, 10), paint..color = _shadow);
    final GuardTool mounted = tool!;
    switch (mounted) {
      case GuardTool.test:
        for (final y in [-4.0, 1.0]) {
          canvas.drawRect(Rect.fromLTWH(3, y, 17, 3), paint..color = tint);
        }
      case GuardTool.review:
        canvas.drawRect(const Rect.fromLTWH(2, -4, 17, 8), paint..color = tint);
        canvas.drawRect(const Rect.fromLTWH(15, -2, 8, 4), paint..color = tint);
      case GuardTool.sandbox:
        final launcher = Path()
          ..moveTo(1, -8)
          ..lineTo(18, -6)
          ..lineTo(21, 0)
          ..lineTo(18, 6)
          ..lineTo(1, 8)
          ..close();
        canvas.drawPath(launcher, paint..color = tint);
        canvas.drawCircle(const Offset(16, 0), 3, paint..color = _shadow);
    }
    canvas.drawCircle(Offset.zero, 9, paint..color = _steel);
    canvas.drawCircle(Offset.zero, 5.5, paint..color = tint);
    canvas.drawCircle(Offset.zero, 2.5, paint..color = _shadow);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant TurretPainter oldDelegate) =>
      oldDelegate.tool != tool ||
      oldDelegate.selected != selected ||
      oldDelegate.aim != aim;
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

  Offset get position => Offset.lerp(origin, target, progress)!;

  @override
  void paint(Canvas canvas, Size size) {
    final tint = tool.tint;
    final tip = position;
    final tail = Offset.lerp(origin, target, (progress - .16).clamp(0, 1))!;
    final paint = Paint()..isAntiAlias = true;
    canvas.drawLine(
      tail,
      tip,
      paint
        ..color = tint.withValues(alpha: .42 - .23 * progress)
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(tip, matched ? 4.5 : 3.5, paint..color = tint);
    canvas.drawCircle(tip, 2, paint..color = Colors.white);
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

class HeadquartersPainter extends CustomPainter {
  const HeadquartersPainter({
    required this.laneHeight,
    required this.integrity,
    required this.maxIntegrity,
  });

  final double laneHeight;
  final int integrity;
  final int maxIntegrity;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()..isAntiAlias = true;
    final source = integrity == 0
        ? red
        : integrity <= 2
        ? amber
        : mint;

    canvas.drawRect(Offset.zero & size, paint..color = const Color(0xff213946));
    // The three gates feed a single fortified building.
    for (var lane = 0; lane < GuardGame.laneCount; lane++) {
      final y = lane * laneHeight + laneHeight * .42;
      canvas.drawRect(
        Rect.fromLTRB(0, y - 16, w * .67, y + 16),
        paint..color = _roadEdge,
      );
      canvas.drawRect(
        Rect.fromLTRB(0, y - 13, w * .67, y + 13),
        paint..color = _roadBed,
      );
      canvas.drawRect(
        Rect.fromLTRB(w * .19, y - 13, w * .27, y + 13),
        paint..color = source.withValues(alpha: .55),
      );
    }

    final building = Path()
      ..moveTo(w * .28, 20)
      ..lineTo(w * .77, 20)
      ..lineTo(w - 5, 34)
      ..lineTo(w - 5, h - 29)
      ..lineTo(w * .78, h - 17)
      ..lineTo(w * .24, h - 17)
      ..lineTo(w * .25, 34)
      ..close();
    canvas.drawPath(building.shift(const Offset(2, 4)), paint..color = _shadow);
    canvas.drawPath(
      building,
      paint
        ..shader = const LinearGradient(
          colors: [Color(0xff53798a), Color(0xff263e50)],
        ).createShader(building.getBounds())
        ..color = Colors.white,
    );
    canvas.drawPath(
      building,
      paint
        ..shader = null
        ..color = const Color(0xff759aab)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    paint.style = PaintingStyle.fill;

    final window = Rect.fromLTRB(w * .41, 31, w - 10, h - 28);
    canvas.drawRRect(
      RRect.fromRectAndRadius(window, const Radius.circular(5)),
      paint..color = const Color(0xff182e3d),
    );
    final totalSegments = maxIntegrity;
    for (var i = 0; i < totalSegments; i++) {
      final y = window.bottom - (i + 1) * window.height / (totalSegments + 1);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(window.center.dx, y),
            width: window.width * .68,
            height: 6,
          ),
          const Radius.circular(2),
        ),
        paint..color = i < integrity ? mint : const Color(0xff374650),
      );
    }

    final core = window.center;
    final radius = math.min(14.0, w * .22);
    canvas.drawCircle(core, radius + 4, paint..color = _shadow);
    canvas.drawCircle(
      core,
      radius,
      paint..color = source.withValues(alpha: .26),
    );
    final diamond = Path()
      ..moveTo(core.dx, core.dy - radius + 2)
      ..lineTo(core.dx + radius - 3, core.dy)
      ..lineTo(core.dx, core.dy + radius - 2)
      ..lineTo(core.dx - radius + 3, core.dy)
      ..close();
    canvas.drawPath(diamond, paint..color = source);
    canvas.drawCircle(core, 2.5, paint..color = _shadow);
    final vent = Paint()
      ..color = source.withValues(alpha: .36)
      ..strokeWidth = 1;
    for (final end in [window.top + 6, window.bottom - 6]) {
      canvas.drawLine(
        Offset(window.left + 4, end),
        Offset(window.right - 4, end),
        vent,
      );
    }

    for (var lane = 0; lane < GuardGame.laneCount; lane++) {
      final y = lane * laneHeight + laneHeight * .42;
      final gate = Path()
        ..moveTo(3, y - 13)
        ..lineTo(w * .33, y - 17)
        ..lineTo(w * .46, y - 12)
        ..lineTo(w * .46, y + 12)
        ..lineTo(w * .33, y + 17)
        ..lineTo(3, y + 13)
        ..close();
      canvas.drawPath(gate.shift(const Offset(1, 3)), paint..color = _shadow);
      canvas.drawPath(gate, paint..color = _steel);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(4, y - 9, w * .28, y + 9),
          const Radius.circular(2),
        ),
        paint..color = _shadow,
      );
      for (final side in [-1, 1]) {
        final edgeY = y + side * 10;
        canvas.drawLine(
          Offset(4, edgeY),
          Offset(w * .25, edgeY),
          paint
            ..color = source
            ..strokeWidth = 1.4,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant HeadquartersPainter oldDelegate) =>
      oldDelegate.laneHeight != laneHeight ||
      oldDelegate.integrity != integrity ||
      oldDelegate.maxIntegrity != maxIntegrity;
}
