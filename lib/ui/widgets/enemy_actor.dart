import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../../l10n/app_strings.dart';
import '../theme/arena_style.dart';
import '../theme/guardian_theme.dart';
import 'battlefield_art.dart';
import 'guardian_sprites.dart';

class EnemyActor extends StatelessWidget {
  const EnemyActor({
    super.key,
    required this.threat,
    required this.health,
    required this.stride,
    required this.hit,
    required this.labelShift,
    this.impact = 0,
    this.labelAbove = false,
    this.scale = 1,
    this.mirror = false,
  });

  final ThreatSnapshot threat;
  final int health;
  final double stride;
  final bool hit;
  final double impact;
  final double labelShift;
  final bool labelAbove;
  final double scale;
  final bool mirror;

  @override
  Widget build(BuildContext context) {
    final strings = GuardianLocale.of(context);
    final villainName = threat.isBoss
        ? strings.bossLabel
        : strings.villainTitle(threat.villain);
    final label = Transform.translate(
      offset: Offset(labelShift, 0),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Color.lerp(panel, threat.kind.tint, .12),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Text(
              villainName,
              maxLines: 1,
              style: TextStyle(
                color: threat.kind.tint,
                fontSize: 9,
                height: 1.2,
                fontWeight: FontWeight.w800,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
    return Semantics(
      label: villainName,
      child: Tooltip(
        message: strings.en
            ? '$villainName · HP $health'
            : '${threat.name} · 체력 $health',
        child: SizedBox(
          width: LaneGeometry.actorWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (labelAbove && !threat.isBoss) label,
              SizedBox(
                key: Key('enemy-health-${threat.id}'),
                width: 25,
                height: 4,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xff36493e),
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: health / threat.maxHealth,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Color.lerp(threat.kind.tint, Colors.white, .35),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Transform.translate(
                offset: Offset(
                  (mirror ? 1 : -1) * impact * 4 * scale,
                  -math.sin(stride * math.pi * 2).abs() * 3.0,
                ),
                child: Transform.scale(
                  scaleX: 1 + impact * .16,
                  scaleY: 1 - impact * .18,
                  alignment: Alignment.bottomCenter,
                  child: VillainSprite(
                    villain: threat.villain,
                    size: 40 * scale * (threat.isBoss ? 1.35 : 1),
                    hit: hit,
                    mirror: mirror,
                  ),
                ),
              ),
              if (!labelAbove && !threat.isBoss) label,
            ],
          ),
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
    this.villain,
    this.mirror = false,
  });

  final ThreatKind kind;
  final double stride;
  final bool hit;
  final Villain? villain;
  final bool mirror;

  @override
  void paint(Canvas canvas, Size size) {
    final bug = villain ?? Villain.values[kind.index];
    final color = switch (bug) {
      Villain.stutter => const Color(0xffeb7065),
      Villain.loop => const Color(0xffa955bf),
      Villain.overflow => const Color(0xffe8a33e),
      Villain.cursor => const Color(0xff4ca9ad),
      Villain.swap => const Color(0xfff28c59),
      Villain.key => const Color(0xff536fb3),
      Villain.residue => const Color(0xff7fb45a),
      Villain.shield => const Color(0xff5b99b4),
      Villain.ink => const Color(0xffbb63a7),
      Villain.blank => const Color(0xffebf3dd),
      Villain.cache => const Color(0xffc48859),
      Villain.fold => const Color(0xffd3685c),
    };
    canvas.save();
    canvas.scale(size.width / 40, size.height / 36);
    final step = math.sin(stride * math.pi * 2);
    final fill = Paint();
    if (mirror) {
      canvas.translate(40, 0);
      canvas.scale(-1, 1);
    }
    canvas.translate(0, -math.sin(stride * math.pi * 2).abs() * 2);
    final shade = Color.lerp(color, const Color(0xff312f47), .33)!;
    if (bug != Villain.blank) {
      for (final side in [-1.0, 1.0]) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(20 + side * 7.8, 27 + side * step * 2),
            width: 8,
            height: 8,
          ),
          fill..color = shade,
        );
      }
    }
    final body = switch (bug) {
      Villain.cursor => const Rect.fromLTWH(12, 1, 16, 26),
      Villain.overflow => const Rect.fromLTWH(1, 9, 38, 16),
      Villain.key ||
      Villain.blank ||
      Villain.cache => const Rect.fromLTWH(5, 6, 30, 22),
      Villain.fold => const Rect.fromLTWH(4, 3, 32, 25),
      _ => const Rect.fromLTWH(7, 6, 26, 22),
    };
    final radius = switch (bug) {
      Villain.key || Villain.cache || Villain.fold => 5.0,
      Villain.blank || Villain.cursor => 7.0,
      _ => 12.0,
    };
    if (bug == Villain.stutter || bug == Villain.swap || bug == Villain.ink) {
      for (final side in [-1.0, 1.0]) {
        final tip = Offset(20 + side * 10, 3);
        canvas.drawLine(
          Offset(20 + side * 7, 9),
          tip,
          Paint()
            ..color = shade
            ..strokeWidth = 2
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(tip, 2.4, fill..color = shade);
      }
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, Radius.circular(radius)),
      fill
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            hit ? Colors.white : Color.lerp(color, Colors.white, .40)!,
            color,
            shade,
          ],
        ).createShader(body),
    );
    fill.shader = null;
    _detail(canvas, bug, color, shade, fill);
    final spread = bug == Villain.cursor ? 3.6 : 5.2;
    for (final side in [-1.0, 1.0]) {
      final eye = Offset(20 + side * spread, 17);
      canvas.drawOval(
        Rect.fromCenter(center: eye, width: 6, height: 7),
        fill..color = Colors.white,
      );
      canvas.drawCircle(
        eye.translate(.7, .5),
        2.0,
        fill..color = const Color(0xff313539),
      );
      canvas.drawCircle(
        eye.translate(.5, -.35),
        .56,
        fill..color = Colors.white,
      );
    }
    canvas.drawArc(
      const Rect.fromLTWH(17, 20, 6, 4),
      0,
      math.pi,
      false,
      Paint()
        ..color = shade
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
    canvas.restore();
  }

  void _detail(
    Canvas canvas,
    Villain bug,
    Color color,
    Color shade,
    Paint fill,
  ) {
    switch (bug) {
      case Villain.loop:
      case Villain.shield:
        final oval = Rect.fromCenter(
          center: Offset(20, bug == Villain.loop ? 16 : 22),
          width: 36,
          height: bug == Villain.loop ? 23 : 13,
        );
        canvas.drawArc(
          oval,
          -.4,
          math.pi * 1.75,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.8
            ..strokeCap = StrokeCap.round
            ..color = Color.lerp(color, Colors.white, .37)!,
        );
      case Villain.overflow:
        for (final x in [3.0, 33.0]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(x, 10, 4, 13),
              const Radius.circular(2),
            ),
            fill..color = shade,
          );
        }
      case Villain.cursor:
        for (final y in [2.0, 24.0]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(9, y, 22, 4),
              const Radius.circular(2),
            ),
            fill..color = color,
          );
        }
      case Villain.residue:
        canvas.drawCircle(
          const Offset(30, 9),
          5,
          fill..color = const Color(0xffbcf4b5),
        );
        canvas.drawCircle(const Offset(29, 8), 1.7, fill..color = Colors.white);
      case Villain.cache:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(9, 9, 22, 16),
            const Radius.circular(3),
          ),
          fill..color = const Color(0xffe9bd7b),
        );
      case Villain.fold:
        canvas.drawLine(
          const Offset(9, 11),
          const Offset(31, 11),
          Paint()
            ..color = const Color(0xfff8c78f)
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round,
        );
      case Villain.ink:
        canvas.drawCircle(
          const Offset(32, 10),
          5,
          fill..color = const Color(0xffe5d371),
        );
      case Villain.blank:
        canvas.drawLine(
          const Offset(9, 10),
          const Offset(31, 10),
          Paint()
            ..color = const Color(0xff57aca2)
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round,
        );
      case Villain.key:
        canvas.drawLine(
          const Offset(12, 10),
          const Offset(28, 10),
          Paint()
            ..color = const Color(0xffa9d4f2)
            ..strokeWidth = 2
            ..strokeCap = StrokeCap.round,
        );
      case Villain.stutter:
      case Villain.swap:
        break;
    }
  }

  @override
  bool shouldRepaint(EnemyPainter oldDelegate) =>
      oldDelegate.kind != kind ||
      oldDelegate.villain != villain ||
      oldDelegate.stride != stride ||
      oldDelegate.hit != hit ||
      oldDelegate.mirror != mirror;
}
