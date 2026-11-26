import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../battle_effects.dart';
import 'battlefield_art.dart';
import 'tactical_kit.dart';

class DamagePopup extends StatelessWidget {
  const DamagePopup({super.key, required this.hit, required this.age});

  static const width = 84.0;
  static const height = 24.0;
  final HitEffect hit;
  final double age;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: width,
      height: height,
      child: Opacity(
        opacity: 1 - ((age - .45) / .55).clamp(0, 1),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xfffffcf2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: hit.shot.matched
                  ? const Color(0xffb47827)
                  : const Color(0xff53718a),
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x37503224),
                blurRadius: 3,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                GuardianLocale.of(
                  context,
                ).damagePopup(hit.shot.damage, hit.shot.matched),
                maxLines: 1,
                style: TextStyle(
                  color: hit.shot.matched
                      ? const Color(0xff713908)
                      : const Color(0xff294a63),
                  fontSize: 13,
                  fontFeatures: tacticalNumbers,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class DestructionPainter extends CustomPainter {
  const DestructionPainter(this.age, this.tint, this.targetId);

  final double age;
  final Color tint;
  final int targetId;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final distance = Curves.easeOut.transform(age);
    final opacity = (1 - age) * .92;
    final paint = Paint()..color = tint.withValues(alpha: opacity);
    for (var index = 0; index < 9; index++) {
      final angle = (index + targetId % 5 * .13) * math.pi * 2 / 9;
      final direction = Offset(math.cos(angle), math.sin(angle));
      final position =
          center + direction * (7 + distance * (13 + index % 3 * 5));
      final side = Offset(-direction.dy, direction.dx) * (2.6 - age);
      canvas.drawPath(
        Path()
          ..moveTo(
            position.dx + direction.dx * 4,
            position.dy + direction.dy * 4,
          )
          ..lineTo(position.dx - side.dx, position.dy - side.dy)
          ..lineTo(
            position.dx - direction.dx * 2,
            position.dy - direction.dy * 2,
          )
          ..lineTo(position.dx + side.dx, position.dy + side.dy)
          ..close(),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant DestructionPainter oldDelegate) =>
      oldDelegate.age != age ||
      oldDelegate.tint != tint ||
      oldDelegate.targetId != targetId;
}

class DeploymentPainter extends CustomPainter {
  const DeploymentPainter(this.age, this.tint);
  final double age;
  final Color tint;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final spread = Curves.easeOut.transform(age);
    final paint = Paint()
      ..color = tint.withValues(alpha: (1 - age) * .72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawCircle(center, 13 + 12 * spread, paint);
    if (age < .65) {
      canvas.drawCircle(center, LaneGeometry.turretRadius + 3 * spread, paint);
    }
  }

  @override
  bool shouldRepaint(covariant DeploymentPainter oldDelegate) =>
      oldDelegate.age != age || oldDelegate.tint != tint;
}

class BreachPainter extends CustomPainter {
  const BreachPainter(this.age);
  final double age;

  @override
  void paint(Canvas canvas, Size size) {
    final opacity = (1 - age) * .54;
    final rect = Offset.zero & size;
    final shader = RadialGradient(
      radius: .8,
      colors: [
        Colors.transparent,
        const Color(0xfffb3655).withValues(alpha: opacity),
      ],
      stops: const [.38, 1],
    ).createShader(rect);
    canvas.drawRect(rect, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant BreachPainter oldDelegate) =>
      oldDelegate.age != age;
}
