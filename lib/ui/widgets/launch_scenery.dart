import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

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
