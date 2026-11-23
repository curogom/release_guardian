import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../theme/arena_style.dart';
import '../theme/guardian_theme.dart';
import 'battlefield_art.dart';

class EnemyActor extends StatelessWidget {
  const EnemyActor({
    super.key,
    required this.threat,
    required this.health,
    required this.stride,
    required this.hit,
    required this.labelShift,
  });

  final ThreatSnapshot threat;
  final int health;
  final double stride;
  final bool hit;
  final double labelShift;

  @override
  Widget build(BuildContext context) {
    final tint = threat.kind.tint;
    return Tooltip(
      message: '${threat.name} · 체력 $health',
      child: SizedBox(
        width: LaneGeometry.actorWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 27,
              height: 4,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xff0d1821),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: health / threat.maxHealth,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: tint,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 2),
            CustomPaint(
              size: const Size(40, 36),
              painter: EnemyPainter(
                kind: threat.kind,
                stride: stride,
                hit: hit,
              ),
            ),
            Transform.translate(
              offset: Offset(labelShift, 0),
              child: Text(
                threat.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: ink,
                  fontSize: 10,
                  height: 1.12,
                  shadows: [Shadow(color: Color(0xff060e16), blurRadius: 4)],
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EnemyPainter extends CustomPainter {
  const EnemyPainter({
    required this.kind,
    required this.stride,
    required this.hit,
  });

  final ThreatKind kind;
  final double stride;
  final bool hit;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = true;
    final tint = hit ? Colors.white : kind.tint;
    final shell = Color.lerp(const Color(0xff442b37), tint, .38)!;
    final step = math.sin(stride * 2 * math.pi);
    final bounce = math.cos(stride * 4 * math.pi) * 1.4;
    canvas.drawOval(
      const Rect.fromLTWH(1, 23, 37, 10),
      paint..color = const Color(0x990d1520),
    );
    canvas.save();
    canvas.translate(0, bounce);
    final limb = Paint()
      ..color = tint
      ..strokeWidth = 2.3
      ..strokeCap = StrokeCap.round;

    switch (kind) {
      case ThreatKind.regression:
        for (var i = 0; i < 3; i++) {
          final x = 9.0 + i * 7;
          final shift = (i.isEven ? step : -step) * 3;
          canvas.drawLine(Offset(x, 22), Offset(x - 4 + shift, 30), limb);
          canvas.drawLine(Offset(x, 13), Offset(x - 4 - shift, 8), limb);
        }
        _shell(
          canvas,
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(5, 9, 25, 18),
            const Radius.circular(9),
          ),
          shell,
          tint,
          paint,
        );
        canvas.drawCircle(const Offset(29, 16), 6, paint..color = shell);
        canvas.drawOval(
          const Rect.fromLTWH(8, 11, 12, 5),
          paint..color = tint.withValues(alpha: .26),
        );
        canvas.drawLine(const Offset(12, 12), const Offset(19, 24), limb);
        canvas.drawCircle(const Offset(32, 15), 1.8, paint..color = tint);
        canvas.drawLine(const Offset(31, 10), const Offset(36, 6), limb);
      case ThreatKind.logic:
        canvas.drawLine(const Offset(15, 21), Offset(11 + step * 5, 31), limb);
        canvas.drawLine(const Offset(24, 21), Offset(26 - step * 5, 31), limb);
        canvas.drawRect(
          Rect.fromLTWH(8 + step * 5, 29, 7, 3),
          paint..color = tint,
        );
        canvas.drawRect(Rect.fromLTWH(23 - step * 5, 29, 7, 3), paint);
        _shell(
          canvas,
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(10, 9, 23, 15),
            const Radius.circular(3),
          ),
          shell,
          tint,
          paint,
        );
        canvas.drawLine(const Offset(14, 10), const Offset(10, 5), limb);
        canvas.drawLine(const Offset(28, 10), const Offset(34, 5), limb);
        canvas.drawRect(
          const Rect.fromLTWH(13, 13, 8, 6),
          paint..color = const Color(0xff263241),
        );
        canvas.drawLine(const Offset(15, 16), const Offset(19, 16), limb);
        canvas.drawRect(const Rect.fromLTWH(24, 13, 6, 3), paint..color = tint);
      case ThreatKind.configuration:
        for (final direction in [-1, 1]) {
          final y = 18 + direction * 4.0;
          final shift = step * direction * 3;
          canvas.drawLine(
            Offset(11, y),
            Offset(5 + shift, y + direction * 9),
            limb,
          );
          canvas.drawLine(
            Offset(25, y),
            Offset(32 - shift, y + direction * 8),
            limb,
          );
        }
        final shellPath = Path()
          ..moveTo(5, 17)
          ..lineTo(15, 7)
          ..lineTo(27, 9)
          ..lineTo(35, 17)
          ..lineTo(25, 27)
          ..lineTo(13, 27)
          ..close();
        canvas.drawPath(shellPath, paint..color = shell);
        canvas.drawPath(
          Path()
            ..moveTo(5, 17)
            ..lineTo(15, 7)
            ..lineTo(27, 9)
            ..lineTo(19, 17)
            ..close(),
          paint..color = tint.withValues(alpha: .28),
        );
        canvas.drawPath(
          shellPath,
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = tint,
        );
        paint.style = PaintingStyle.fill;
        canvas.drawCircle(const Offset(29, 16), 2.4, paint..color = tint);
        canvas.drawLine(const Offset(17, 11), const Offset(21, 22), limb);
    }
    canvas.restore();
  }

  void _shell(
    Canvas canvas,
    RRect rect,
    Color fill,
    Color outline,
    Paint paint,
  ) {
    canvas.drawRRect(
      rect,
      paint
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [fill, Color.lerp(fill, const Color(0xff152534), .70)!],
        ).createShader(rect.outerRect)
        ..color = Colors.white,
    );
    canvas.drawRRect(
      rect,
      paint
        ..shader = null
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    paint.style = PaintingStyle.fill;
  }

  @override
  bool shouldRepaint(covariant EnemyPainter oldDelegate) =>
      oldDelegate.kind != kind ||
      oldDelegate.stride != stride ||
      oldDelegate.hit != hit;
}
