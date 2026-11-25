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

enum _Prop { tree, kiosk, garden }

List<LaunchPiece> launchScenery(LaunchMap map) => [
  for (final (index, (x, depth, kind, base)) in _scenery.indexed)
    _piece(index, map, x, depth, kind, base),
];

const _scenery = [
  (.018, .17, _Prop.tree, 17.0),
  (.33, .08, _Prop.tree, 15.0),
  (.70, .08, _Prop.tree, 16.0),
  (.982, .28, _Prop.tree, 23.0),
  (.855, .315, _Prop.garden, 23.0),
  (.08, .69, _Prop.tree, 14.0),
  (.925, .67, _Prop.tree, 14.0),
  (.34, .87, _Prop.tree, 19.0),
  (.67, .90, _Prop.tree, 16.0),
  (.48, .93, _Prop.kiosk, 23.0),
  (.022, .96, _Prop.tree, 25.0),
  (.982, .96, _Prop.tree, 24.0),
];

LaunchPiece _piece(
  int index,
  LaunchMap map,
  double x,
  double depth,
  _Prop kind,
  double base,
) {
  final anchor = map.camera.project(x, depth);
  final scale = map.unitScale(anchor);
  final radius = base * scale;
  final (width, above, shadow) = switch (kind) {
    _Prop.tree => (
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
      radius * 2.0,
      (
        ground: anchor,
        footprint: Size(radius * 2.05, radius * .80),
        height: radius * 1.7,
      ),
    ),
    _Prop.garden => (
      radius * 3.1,
      radius * .85,
      (
        ground: anchor,
        footprint: Size(radius * 2.75, radius),
        height: radius * .42,
      ),
    ),
  };
  return LaunchPiece(
    depth: anchor.dy,
    shadow: shadow,
    child: Positioned(
      key: ValueKey('scenery-$index'),
      left: anchor.dx - width / 2,
      top: anchor.dy - above,
      width: width,
      height: above + radius * .65,
      child: IgnorePointer(
        child: RepaintBoundary(
          child: CustomPaint(painter: _SceneryPainter(kind, radius, above)),
        ),
      ),
    ),
  );
}

class _SceneryPainter extends CustomPainter {
  const _SceneryPainter(this.kind, this.radius, this.above);

  final _Prop kind;
  final double radius;
  final double above;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, above);
    canvas.scale(radius);
    final paint = Paint();
    switch (kind) {
      case _Prop.tree:
        _tree(canvas, paint);
      case _Prop.kiosk:
        _kiosk(canvas, paint);
      case _Prop.garden:
        _garden(canvas, paint);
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
          ..shader = const RadialGradient(
            center: Alignment(-.44, -.48),
            colors: [Color(0xffd1e58d), Color(0xff91ba5c), Color(0xff497447)],
            stops: [0, .61, 1],
          ).createShader(crown),
      );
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
      (-.62, -.22),
      (-.20, -.43),
      (.31, -.13),
      (.71, -.38),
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

  @override
  bool shouldRepaint(_SceneryPainter oldDelegate) =>
      oldDelegate.kind != kind ||
      oldDelegate.radius != radius ||
      oldDelegate.above != above;
}
