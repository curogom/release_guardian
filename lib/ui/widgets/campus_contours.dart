import 'package:material_ui/material_ui.dart';

class CampusContoursPainter extends CustomPainter {
  const CampusContoursPainter(this.accent, {this.faint = false});

  final Color accent;
  final bool faint;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = Color.lerp(
        const Color(0xff56844a),
        accent,
        .20,
      )!.withValues(alpha: faint ? .14 : .17);
    for (final (x, y, flip) in [
      (.12, .31, 1.0),
      (.93, .28, -1.0),
      (.20, .94, 1.0),
      (.88, .91, -1.0),
    ]) {
      canvas.save();
      canvas.translate(size.width * x, size.height * y);
      canvas.scale(flip, 1);
      final extent = size.shortestSide.clamp(290.0, 760.0);
      for (var index = 0; index < 7; index++) {
        final radius = extent * (.085 + index * .025);
        final path = Path()
          ..moveTo(-radius * 1.20, -radius * .32)
          ..cubicTo(
            -radius * .76,
            -radius * .90,
            -radius * .26,
            -radius * .90,
            radius * .16,
            -radius * .41,
          )
          ..cubicTo(
            radius * .48,
            -radius * .04,
            radius * 1.02,
            -radius * .11,
            radius * 1.12,
            radius * .32,
          )
          ..cubicTo(
            radius * 1.20,
            radius * .64,
            radius * .09,
            radius * .62,
            -radius * .26,
            radius * .51,
          )
          ..cubicTo(
            -radius * .70,
            radius * .34,
            -radius * 1.22,
            radius * .31,
            -radius * 1.20,
            -radius * .32,
          )
          ..close();
        canvas.drawPath(path, paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(CampusContoursPainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.faint != faint;
}
