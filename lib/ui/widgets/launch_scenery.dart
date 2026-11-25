import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import 'launch_map.dart';

typedef GroundShadow = ({Offset ground, Size footprint, double height});

class LaunchPiece {
  const LaunchPiece({required this.depth, required this.child, this.shadow});

  final double depth;
  final Widget child;
  final GroundShadow? shadow;
}

/// Shadows are projected onto the ground before any upright object is painted.
class GroundShadowPainter extends CustomPainter {
  const GroundShadowPainter(this.shadows);

  final List<GroundShadow> shadows;

  @override
  void paint(Canvas canvas, Size size) {
    final contact = Paint()
      ..color = const Color(0x4a3b3e29)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.1);
    final cast = Paint()
      ..color = const Color(0x40445033)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.8);
    for (final shadow in shadows) {
      final (:ground, :footprint, :height) = shadow;
      final distance = height * .41;
      canvas.save();
      canvas.translate(ground.dx, ground.dy);
      canvas.rotate(.34);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(distance * .54, 0),
          width: footprint.width * .91 + distance,
          height: footprint.height * .85,
        ),
        cast,
      );
      canvas.restore();
      canvas.drawOval(
        Rect.fromCenter(
          center: ground.translate(0, 1),
          width: footprint.width * .90,
          height: footprint.height * .77,
        ),
        contact,
      );
    }
  }

  @override
  bool shouldRepaint(GroundShadowPainter oldDelegate) =>
      !listEquals(oldDelegate.shadows, shadows);
}

enum _Prop { tree, cherry, kiosk, garden, rocks, bridge }

List<LaunchPiece> launchScenery(LaunchMap map) {
  final blocked = [
    map.capsuleBounds.inflate(4),
    for (var lane = 0; lane < map.routes.length; lane++)
      for (final area in map.socketAreas(lane)) area.inflate(5),
    for (final route in map.routes)
      for (final gate in route.entrances)
        Rect.fromCenter(
          center: gate,
          width: 52 * map.unitScale(gate),
          height: 58 * map.unitScale(gate),
        ),
  ];
  final lanes = [
    for (final route in map.routes)
      for (var entry = 0; entry < route.entrances.length; entry++)
        for (var step = 0; step <= 48; step++) route.point(entry, step / 48),
  ];
  final pieces = <LaunchPiece>[];
  final field = Offset.zero & map.size;
  bool place(
    int index,
    Offset anchor,
    _Prop kind,
    double base, {
    double angle = 0,
  }) {
    final (piece, bounds) = _piece(index, map, anchor, kind, base, angle);
    if (!field.contains(bounds.center) ||
        (kind == _Prop.bridge &&
            !(field.deflate(2).contains(bounds.topLeft) &&
                field.deflate(2).contains(bounds.bottomRight))) ||
        blocked.any((area) => area.overlaps(bounds)) ||
        lanes.any(bounds.inflate(map.roadWidth * .50 + 8).contains)) {
      return false;
    }
    blocked.add(bounds.inflate(2));
    pieces.add(piece);
    return true;
  }

  final stream = campusStream(map.camera).computeMetrics().single;
  for (final fraction in [
    .58,
    .42,
    .67,
    .34,
    .75,
    .27,
    .82,
    .90,
    for (var i = 1; i < 40; i++) i / 40,
  ]) {
    final tangent = stream.getTangentForOffset(stream.length * fraction)!;
    if (place(
      14,
      tangent.position,
      _Prop.bridge,
      12,
      angle: math.atan2(tangent.vector.dy, tangent.vector.dx) + math.pi / 2,
    )) {
      break;
    }
  }
  // Reserve space for the recognizable landmarks before filling the edges.
  for (final index in [9, 4, 1, 12, 13, 0, 2, 3, 5, 6, 7, 8, 10, 11]) {
    final (kind, base, candidates) = _scenery[index];
    for (final (x, depth) in candidates) {
      if (place(index, map.camera.project(x, depth), kind, base)) break;
    }
  }
  return pieces;
}

const _scenery = [
  (_Prop.tree, 17.0, [(.018, .17), (.045, .27), (.03, .10)]),
  (_Prop.tree, 15.0, [(.33, .10), (.38, .08), (.42, .11)]),
  (_Prop.tree, 16.0, [(.65, .085), (.56, .10), (.72, .095)]),
  (_Prop.tree, 22.0, [(.982, .26), (.95, .07), (.945, .22)]),
  (
    _Prop.cherry,
    22.0,
    [
      (.88, .33),
      (.84, .355),
      (.89, .10),
      (.92, .14),
      (.93, .22),
      (.88, .055),
      (.92, .28),
      (.79, .10),
      (.965, .255),
      (.99, .25),
    ],
  ),
  (_Prop.tree, 14.0, [(.055, .69), (.049, .56)]),
  (_Prop.tree, 14.0, [(.95, .65), (.965, .74)]),
  (_Prop.tree, 18.0, [(.32, .88), (.27, .96), (.30, .97)]),
  (_Prop.tree, 13.0, [(.60, .97), (.55, .98), (.65, .98), (.58, .79)]),
  (
    _Prop.kiosk,
    22.0,
    [
      (.44, .93),
      (.41, .94),
      (.44, .98),
      (.39, .98),
      (.35, .97),
      (.44, 1.04),
      (.35, 1.05),
    ],
  ),
  (_Prop.tree, 24.0, [(.025, .94), (.01, .88)]),
  (_Prop.tree, 22.0, [(.984, .96), (.98, .91)]),
  (
    _Prop.garden,
    13.0,
    [(.86, .36), (.82, .47), (.92, .22), (.81, .08), (.49, .13), (.50, .08)],
  ),
  (
    _Prop.rocks,
    16.0,
    [
      (.40, .74),
      (.58, .77),
      (.42, .84),
      (.07, .76),
      (.16, .77),
      (.62, .965),
      (.67, .98),
      (.30, .96),
      (.19, .99),
    ],
  ),
];

(LaunchPiece, Rect) _piece(
  int index,
  LaunchMap map,
  Offset anchor,
  _Prop kind,
  double base,
  double angle,
) {
  final scale = map.unitScale(anchor);
  final radius = base * scale;
  final (width, above, shadow) = switch (kind) {
    _Prop.tree || _Prop.cherry => (
      radius * 2.5,
      radius * 2.5,
      (
        ground: anchor,
        footprint: Size(radius * 1.7, radius * .65),
        height: radius * 2.1,
      ),
    ),
    _Prop.kiosk => (
      radius * 3.05,
      radius * 2.07,
      (
        ground: anchor,
        footprint: Size(radius * 2.05, radius * .80),
        height: radius * 1.7,
      ),
    ),
    _Prop.garden || _Prop.rocks => (
      radius * 3.1,
      radius * .85,
      (
        ground: anchor,
        footprint: Size(radius * 2.75, radius),
        height: radius * .42,
      ),
    ),
    _Prop.bridge => (
      radius * 3.1,
      radius * 1.55,
      (
        ground: anchor,
        footprint: Size(radius * 2.75, radius * .8),
        height: radius * .4,
      ),
    ),
  };
  final bounds = Rect.fromLTWH(
    anchor.dx - width / 2,
    anchor.dy - above,
    width,
    kind == _Prop.bridge ? above * 2 : above + radius * .65,
  );
  return (
    LaunchPiece(
      depth: anchor.dy,
      shadow: shadow,
      child: Positioned.fromRect(
        key: ValueKey('scenery-$index'),
        rect: bounds,
        child: IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _SceneryPainter(kind, radius, above, angle),
            ),
          ),
        ),
      ),
    ),
    bounds,
  );
}

class _SceneryPainter extends CustomPainter {
  const _SceneryPainter(this.kind, this.radius, this.above, this.angle);

  final _Prop kind;
  final double radius;
  final double above;
  final double angle;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, above);
    canvas.scale(radius);
    final paint = Paint();
    switch (kind) {
      case _Prop.tree:
      case _Prop.cherry:
        _tree(canvas, paint);
      case _Prop.kiosk:
        _kiosk(canvas, paint);
      case _Prop.garden:
        _garden(canvas, paint);
      case _Prop.rocks:
        _rocks(canvas, paint);
      case _Prop.bridge:
        _bridge(canvas, paint);
    }
    canvas.restore();
  }

  void _tree(Canvas canvas, Paint paint) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(-.145, -1.01, .145, .01),
        const Radius.circular(.09),
      ),
      paint..color = const Color(0xff966543),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(-.13, -.93, -.035, -.03),
        const Radius.circular(.048),
      ),
      paint..color = const Color(0xffb18351),
    );
    for (final (x, y, radius) in [
      (.37, -1.04, .65),
      (-.37, -1.14, .64),
      (.03, -1.60, .68),
      (.02, -1.01, .63),
    ]) {
      final crown = Rect.fromCircle(center: Offset(x, y), radius: radius);
      canvas.drawOval(
        crown,
        paint
          ..shader = RadialGradient(
            center: const Alignment(-.44, -.48),
            colors: kind == _Prop.cherry
                ? const [
                    Color(0xffffe0e0),
                    Color(0xffeda5bd),
                    Color(0xffac668e),
                  ]
                : const [
                    Color(0xffd1e58d),
                    Color(0xff91ba5c),
                    Color(0xff497447),
                  ],
            stops: const [0, .61, 1],
          ).createShader(crown),
      );
    }
    paint.shader = null;
    if (kind == _Prop.cherry) {
      for (final (x, y) in [
        (-.5, -1.3),
        (.01, -1.87),
        (.40, -1.20),
        (.06, -.93),
      ]) {
        canvas.drawCircle(
          Offset(x, y),
          .075,
          paint..color = const Color(0x99fff3ee),
        );
      }
    }
  }

  void _kiosk(Canvas canvas, Paint paint) {
    final side = Path()
      ..moveTo(1.01, -.06)
      ..lineTo(1.33, -.28)
      ..lineTo(1.33, -1.42)
      ..lineTo(1.02, -1.24)
      ..close();
    canvas.drawPath(side, paint..color = const Color(0xffbb9b71));
    final face = RRect.fromLTRBR(
      -1.02,
      -1.25,
      1.03,
      .03,
      const Radius.circular(.19),
    );
    canvas.drawRRect(face, paint..color = const Color(0xffffe9c0));
    canvas.drawRRect(
      RRect.fromLTRBR(.66, -1.96, .96, -1.48, const Radius.circular(.07)),
      paint..color = const Color(0xffb7765d),
    );
    canvas.drawRRect(
      RRect.fromLTRBR(.60, -2.04, 1.01, -1.91, const Radius.circular(.05)),
      paint..color = const Color(0xfff1ac83),
    );
    final top = Path()
      ..moveTo(-1.14, -1.43)
      ..lineTo(-.86, -1.70)
      ..lineTo(1.27, -1.70)
      ..quadraticBezierTo(1.43, -1.63, 1.39, -1.47)
      ..lineTo(1.13, -1.22)
      ..close();
    canvas.drawPath(top, paint..color = const Color(0xfff4a47d));
    canvas.drawRRect(
      RRect.fromLTRBR(-1.17, -1.48, 1.14, -1.05, const Radius.circular(.14)),
      paint..color = const Color(0xffde7956),
    );
    final door = RRect.fromLTRBR(
      -.53,
      -.92,
      .57,
      .01,
      const Radius.circular(.11),
    );
    canvas.drawRRect(door, paint..color = const Color(0xff638988));
    for (final x in [-.83, .71]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, -.88, .22, .28),
          const Radius.circular(.05),
        ),
        paint..color = const Color(0xff6fa4a8),
      );
      canvas.drawLine(
        Offset(x + .04, -.82),
        Offset(x + .17, -.82),
        paint
          ..color = const Color(0xffdcf5e4)
          ..strokeWidth = .04,
      );
    }
    for (final y in [-.71, -.48, -.25]) {
      canvas.drawLine(
        Offset(-.39, y),
        Offset(.43, y),
        paint
          ..color = const Color(0xffa6c6aa)
          ..strokeWidth = .06,
      );
    }
  }

  void _garden(Canvas canvas, Paint paint) {
    const bed = Rect.fromLTWH(-1.4, -.63, 2.8, 1.12);
    canvas.drawOval(bed, paint..color = const Color(0xffcbb582));
    canvas.drawOval(
      bed.shift(const Offset(0, -.12)),
      paint..color = const Color(0xfff5dfaa),
    );
    canvas.drawOval(
      bed.deflate(.12).shift(const Offset(0, -.13)),
      paint..color = const Color(0xff8daf65),
    );
    for (final (x, y) in [
      (-.92, -.19),
      (-.63, -.39),
      (-.32, -.12),
      (-.12, -.43),
      (.31, -.12),
      (.68, -.39),
      (.92, -.20),
    ]) {
      canvas.drawCircle(
        Offset(x, y),
        .15,
        paint..color = const Color(0xffdb756c),
      );
      canvas.drawCircle(
        Offset(x - .027, y - .018),
        .054,
        paint..color = const Color(0xffffe9a1),
      );
    }
  }

  void _rocks(Canvas canvas, Paint paint) {
    for (final (x, y, r) in [
      (-.85, -.10, .39),
      (.43, -.34, .5),
      (.85, -.08, .35),
    ]) {
      canvas.drawOval(
        Rect.fromCircle(center: Offset(x, y), radius: r),
        paint..color = const Color(0xff82a957),
      );
    }
    for (final (x, y, r) in [(-.43, -.4, .49), (.17, -.30, .34)]) {
      final rock = Path()
        ..moveTo(x - r, y)
        ..lineTo(x - r * .55, y - r * .74)
        ..lineTo(x + r * .35, y - r * .86)
        ..lineTo(x + r, y - r * .24)
        ..lineTo(x + r * .42, y + r * .48)
        ..lineTo(x - r * .50, y + r * .45)
        ..close();
      canvas.drawPath(rock, paint..color = const Color(0xffab9d82));
      canvas.drawPath(
        Path()
          ..moveTo(x - r, y)
          ..lineTo(x - r * .55, y - r * .74)
          ..lineTo(x + r * .35, y - r * .86)
          ..lineTo(x + r, y - r * .24)
          ..lineTo(x + r * .15, y - r * .12)
          ..close(),
        paint..color = const Color(0xffe1cfad),
      );
    }
  }

  void _bridge(Canvas canvas, Paint paint) {
    canvas.rotate(angle);
    final deck = RRect.fromLTRBR(
      -1.36,
      -.51,
      1.36,
      .51,
      const Radius.circular(.16),
    );
    canvas.drawRRect(
      deck.shift(const Offset(0, .13)),
      paint..color = const Color(0xff805c45),
    );
    canvas.drawRRect(deck, paint..color = const Color(0xffd99a69));
    for (var i = -3; i <= 3; i++) {
      canvas.drawLine(
        Offset(i * .31, -.47),
        Offset(i * .31, .47),
        paint
          ..color = const Color(0xffac7751)
          ..strokeWidth = .045,
      );
    }
    for (final side in [-1.0, 1.0]) {
      final rail = Path()
        ..moveTo(-1.34, side * .50)
        ..quadraticBezierTo(0, side * .50 - .35, 1.34, side * .50);
      canvas.drawPath(
        rail,
        Paint()
          ..color = const Color(0xff917055)
          ..style = PaintingStyle.stroke
          ..strokeWidth = .13
          ..strokeCap = StrokeCap.round,
      );
      for (final x in [-1.25, 1.25]) {
        canvas.drawCircle(
          Offset(x, side * .49),
          .13,
          paint..color = const Color(0xffefc694),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_SceneryPainter oldDelegate) =>
      oldDelegate.kind != kind ||
      oldDelegate.radius != radius ||
      oldDelegate.above != above ||
      oldDelegate.angle != angle;
}
