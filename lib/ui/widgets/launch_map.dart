import 'dart:math' as math;
import 'dart:ui' show PathMetric, lerpDouble;

import 'package:material_ui/material_ui.dart';

/// Six entrances share three approaches, each with its own defense socket.
class LaunchMap {
  LaunchMap(this.size) {
    camera = LaunchCamera(size);
    final compact = size.width < 440;
    coreRadius = (size.shortestSide * .125).clamp(27.0, 70.0);
    center = camera.project(.5, .56);
    routes = [
      LaunchRoute(
        entrances: [_at(.15, .17), _at(.85, .17)],
        junction: _at(.50, compact ? .32 : .34),
        gate: center.translate(0, -coreRadius * .51),
        socket: _at(compact ? .72 : .66, .37),
      ),
      LaunchRoute(
        entrances: [_at(.075, .45), _at(.15, .89)],
        junction: _at(.26, .68),
        gate: center.translate(-coreRadius * .85, coreRadius * .31),
        socket: _at(.25, .49),
      ),
      LaunchRoute(
        entrances: [_at(.925, .45), _at(.85, .89)],
        junction: _at(.74, .68),
        gate: center.translate(coreRadius * .85, coreRadius * .31),
        socket: _at(.75, .82),
      ),
    ];
  }

  final Size size;
  late final LaunchCamera camera;
  late final Offset center;
  late final double coreRadius;
  late final List<LaunchRoute> routes;

  double get roadWidth => (size.shortestSide * .074).clamp(20.0, 46.0);

  double unitScale(Offset ground) =>
      (size.shortestSide / 410).clamp(1.0, 1.45) *
      lerpDouble(.87, 1.15, camera.depthAt(ground))!;

  Rect get capsuleBounds => Rect.fromLTRB(
    center.dx - coreRadius * 1.24,
    center.dy - coreRadius * 1.53,
    center.dx + coreRadius * 1.24,
    center.dy + coreRadius * .73,
  );

  Offset _at(double x, double y) => camera.project(x, y);

  Offset laneLabelAnchor(int lane) {
    final socket = routes[lane].socket;
    final scale = unitScale(socket);
    return switch (lane) {
      1 when size.height < 390 => socket.translate(53 * scale, -23 * scale),
      1 => socket.translate(0, 21.5 * scale + 25),
      2 => socket.translate(-48 * scale, 5 * scale),
      _ => socket.translate(0, -21.5 * scale - 17),
    };
  }

  Iterable<Rect> socketAreas(int lane) sync* {
    final socket = routes[lane].socket;
    final scale = unitScale(socket);
    final halfTurret = 21.5 * scale;
    final halfWidth = 37 * scale;
    yield Rect.fromLTRB(
      socket.dx - halfWidth,
      socket.dy - halfTurret,
      socket.dx + halfWidth,
      socket.dy + halfTurret + 23,
    );
    final label = laneLabelAnchor(lane);
    yield Rect.fromLTWH(label.dx - 38, label.dy, 76, 15);
  }

  /// The portal occupies the first pixels of the path. Render the unit on the
  /// road just outside it, then converge to the unchanged shared approach.
  Offset actorGround(LaunchRoute route, int entry, double progress) =>
      route.point(
        entry,
        progress,
        entranceGap: 48 * unitScale(route.entrances[entry]),
      );
}

/// Elevated pieces use a screen-space vertical axis above a shared ground plane.
class LaunchCamera {
  const LaunchCamera(this.size);

  final Size size;

  Offset project(double x, double depth, {double height = 0}) => Offset(
    size.width * (.5 + (x - .5) * (.74 + .26 * depth) + (depth - .5) * .045),
    size.height * (.09 + .84 * depth + (x - .5) * .045) - height,
  );

  double depthAt(Offset point) =>
      ((point.dy / size.height - .09) / .84).clamp(0.0, 1.0);
}

class LaunchRoute {
  LaunchRoute({
    required this.entrances,
    required this.junction,
    required this.gate,
    required this.socket,
  }) {
    branches = [
      for (final entrance in entrances)
        _curve(entrance, junction, junction - gate),
    ];
    approach = _curve(junction, gate, junction - gate);
    _branchMetrics = branches
        .map((branch) => branch.computeMetrics().single)
        .toList(growable: false);
    _approachMetric = approach.computeMetrics().single;
  }

  static const jointProgress = .68;
  final List<Offset> entrances;
  final Offset junction;
  final Offset gate;
  final Offset socket;
  late final List<Path> branches;
  late final Path approach;
  late final List<PathMetric> _branchMetrics;
  late final PathMetric _approachMetric;

  static Path _curve(Offset from, Offset to, Offset direction) {
    final bend = Offset.lerp(from, to, .55)!;
    final control = Offset.lerp(to, to + direction, .24)!;
    return Path()
      ..moveTo(from.dx, from.dy)
      ..cubicTo(
        bend.dx,
        bend.dy * .44 + from.dy * .56,
        control.dx,
        control.dy,
        to.dx,
        to.dy,
      );
  }

  Offset point(int entry, double progress, {double entranceGap = 0}) {
    final beforeJoin = progress < jointProgress;
    final metric = beforeJoin ? _branchMetrics[entry] : _approachMetric;
    final fraction = beforeJoin
        ? progress / jointProgress
        : (progress - jointProgress) / (1 - jointProgress);
    final start = beforeJoin ? math.min(entranceGap, metric.length * .45) : 0.0;
    return metric
        .getTangentForOffset(
          start + (metric.length - start) * fraction.clamp(0.0, 1.0),
        )!
        .position;
  }

  Offset muzzle(Offset target, {required double scale}) {
    final pivot = socket.translate(0, -9 * scale);
    final vector = target - pivot;
    final distance = vector.distance;
    return distance < 1
        ? pivot
        : pivot + vector * (math.min(16 * scale, distance) / distance);
  }
}

Path campusStream(LaunchCamera camera) {
  final p = camera.project;
  final start = p(-.25, .04);
  final inlet = p(.24, .10);
  final firstBend = p(.20, .23);
  final bend = p(.28, .36);
  final outerBend = p(.32, .44);
  final outlet = p(.04, .56);
  final finish = p(-.24, .62);
  return Path()
    ..moveTo(start.dx, start.dy)
    ..cubicTo(inlet.dx, inlet.dy, firstBend.dx, firstBend.dy, bend.dx, bend.dy)
    ..cubicTo(
      outerBend.dx,
      outerBend.dy,
      outlet.dx,
      outlet.dy,
      finish.dx,
      finish.dy,
    );
}

class LaunchStreamPainter extends CustomPainter {
  const LaunchStreamPainter(this.camera);

  final LaunchCamera camera;

  @override
  void paint(Canvas canvas, Size size) {
    final water = campusStream(camera);
    final bank = Paint()
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final (width, color, offset) in [
      (23.0, const Color(0xff77a379), const Offset(2, 2)),
      (19.0, const Color(0xffc8dc9f), Offset.zero),
      (15.0, const Color(0xff6bb9b5), const Offset(0, -1)),
      (9.0, const Color(0xff97d8ca), const Offset(0, -1)),
      (1.2, const Color(0x94dcfff0), const Offset(2, -2)),
    ]) {
      canvas.drawPath(
        water.shift(offset),
        bank
          ..strokeWidth = width
          ..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(LaunchStreamPainter oldDelegate) =>
      oldDelegate.camera.size != camera.size;
}

class LaunchRoadPainter extends CustomPainter {
  const LaunchRoadPainter(this.route, {required this.width, this.highlight});

  final LaunchRoute route;
  final double width;
  final Color? highlight;

  @override
  void paint(Canvas canvas, Size size) {
    final camera = LaunchCamera(size);
    final meshes = [...route.branches, route.approach];
    Path road(double border) {
      var surface = Path();
      for (final strip in meshes) {
        final metric = strip.computeMetrics().single;
        final sides = [<Offset>[], <Offset>[]];
        final samples = (metric.length / 8).ceil().clamp(6, 90);
        for (var index = 0; index <= samples; index++) {
          final step = metric.getTangentForOffset(
            metric.length * index / samples,
          )!;
          final radius =
              (width + border) * (.37 + .20 * camera.depthAt(step.position));
          final normal = Offset(-step.vector.dy, step.vector.dx * .66) * radius;
          sides[0].add(step.position + normal);
          sides[1].add(step.position - normal);
        }
        surface = Path.combine(
          PathOperation.union,
          surface,
          Path()..addPolygon([...sides[0], ...sides[1].reversed], true),
        );
      }
      for (final joint in [...route.entrances, route.junction, route.gate]) {
        final radius = (width + border) * (.37 + .20 * camera.depthAt(joint));
        surface = Path.combine(
          PathOperation.union,
          surface,
          Path()..addOval(
            Rect.fromCenter(
              center: joint,
              width: radius * 2,
              height: radius * 1.32,
            ),
          ),
        );
      }
      return surface;
    }

    final edge = road(3);
    final top = road(-1);
    final face = Paint();
    canvas.drawPath(
      edge.shift(const Offset(1, 3)),
      face..color = const Color(0x3d7b713a),
    );
    canvas.drawPath(
      edge.shift(const Offset(0, 2)),
      face..color = const Color(0xffb08d5e),
    );
    canvas.drawPath(edge, face..color = highlight ?? const Color(0xffdbb78a));
    canvas.drawPath(
      top,
      face
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xfffff2d1), Color(0xfff0cf97), Color(0xfff9e0b4)],
        ).createShader(Offset.zero & size),
    );
    final arrows = Paint()
      ..color = const Color(0xffba975c)
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    for (var entry = 0; entry < 2; entry++) {
      for (final progress in [.28, .52, if (entry == 0) .84]) {
        final p = route.point(entry, progress);
        final d = route.point(entry, progress + .015) - p;
        final rotation = math.atan2(d.dy, d.dx);
        canvas.save();
        canvas.translate(p.dx, p.dy);
        canvas.rotate(rotation);
        canvas.drawLine(const Offset(-3, -3), const Offset(1, 0), arrows);
        canvas.drawLine(const Offset(1, 0), const Offset(-3, 3), arrows);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(LaunchRoadPainter oldDelegate) =>
      oldDelegate.route.entrances[0] != route.entrances[0] ||
      oldDelegate.route.entrances[1] != route.entrances[1] ||
      oldDelegate.route.junction != route.junction ||
      oldDelegate.route.gate != route.gate ||
      oldDelegate.width != width ||
      oldDelegate.highlight != highlight;
}

class LaunchPortalPainter extends CustomPainter {
  const LaunchPortalPainter({required this.active, required this.accent});

  final bool active;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final center = size.center(Offset.zero);
    canvas.translate(center.dx, center.dy);
    canvas.scale(size.width / 48);
    final fill = Paint();
    canvas.drawOval(
      const Rect.fromLTWH(-18, -9, 36, 18),
      fill..color = const Color(0xffb5925e),
    );
    canvas.drawOval(
      const Rect.fromLTWH(-18, -12, 36, 17),
      fill..color = const Color(0xfff5e6bd),
    );
    Path arch(double radius, double height) => Path()
      ..moveTo(-radius, 0)
      ..lineTo(-radius, -height + radius)
      ..quadraticBezierTo(-radius, -height, 0, -height)
      ..quadraticBezierTo(radius, -height, radius, -height + radius)
      ..lineTo(radius, 0)
      ..close();
    final shell = arch(15, 25);
    canvas.drawPath(
      shell.shift(const Offset(4, -2)),
      fill..color = const Color(0xffb38755),
    );
    canvas.drawPath(shell, fill..color = const Color(0xfffcdfac));
    final interior = arch(9.7, 18).shift(const Offset(0, -1));
    canvas.drawPath(
      interior,
      fill
        ..shader = RadialGradient(
          colors: [
            active
                ? Color.lerp(accent, const Color(0xffc9fff1), .85)!
                : const Color(0xff84a398),
            active ? const Color(0xff218a91) : const Color(0xff405b58),
          ],
        ).createShader(const Rect.fromLTWH(-10, -19, 20, 20)),
    );
    fill.shader = null;
    canvas.drawOval(
      const Rect.fromLTWH(-6, -11, 12, 8),
      Paint()
        ..color = active ? const Color(0xffb7fff4) : const Color(0xff77918b)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
    canvas.drawLine(
      const Offset(-11, -19),
      const Offset(-4, -22),
      Paint()
        ..color = const Color(0xfffff5dd)
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(LaunchPortalPainter oldDelegate) =>
      oldDelegate.active != active || oldDelegate.accent != accent;
}

class LaunchCapsulePainter extends CustomPainter {
  const LaunchCapsulePainter({
    required this.integrity,
    required this.maxIntegrity,
  });

  final int integrity;
  final int maxIntegrity;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.width / 2.48;
    final c = Offset(size.width / 2, radius * 1.53);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(radius);
    final fill = Paint();

    void ellipse(double x, double y, double width, double height, Color color) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: width, height: height),
        fill..color = color,
      );
    }

    void box(Rect rect, double corner, Color color) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(corner)),
        fill..color = color,
      );
    }

    ellipse(0, .15, 2.02, 1.12, const Color(0xffac8054));
    ellipse(0, .02, 2.02, 1.13, const Color(0xffd8aa78));
    ellipse(0, -.08, 2.02, 1.09, const Color(0xfff7dfb5));
    ellipse(0, -.14, 1.68, .91, const Color(0xff638077));
    ellipse(0, -.10, 1.49, .77, const Color(0xff77988a));
    ellipse(0, -.12, 1.18, .56, const Color(0xff486f65));
    ellipse(0, -.22, 1.13, .50, const Color(0xff83a99a));
    for (final sign in [-1.0, 1.0]) {
      final rib = Path()
        ..moveTo(.53 * sign, -.22)
        ..quadraticBezierTo(.67 * sign, -.23, .73 * sign, .07)
        ..lineTo(.92 * sign, .02)
        ..lineTo(.86 * sign, -.25)
        ..lineTo(.65 * sign, -.39)
        ..close();
      canvas.drawPath(
        rib.shift(const Offset(0, .08)),
        fill..color = const Color(0xffa97c51),
      );
      canvas.drawPath(rib, fill..color = const Color(0xfff9e7c4));
    }

    final glass = RRect.fromLTRBR(
      -.42,
      -1.24,
      .42,
      -.26,
      const Radius.circular(.35),
    );
    canvas.drawRRect(
      glass.inflate(.055).shift(const Offset(.04, .025)),
      fill..color = const Color(0xffae8a5a),
    );
    canvas.drawRRect(
      glass.inflate(.037),
      fill..color = const Color(0xfff9dfb6),
    );
    final glassColors = integrity <= 2
        ? const [Color(0xffffc098), Color(0xffe18068), Color(0xff944943)]
        : const [Color(0xffa8eed8), Color(0xff52bbae), Color(0xff18747c)];
    canvas.drawRRect(
      glass,
      fill
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: glassColors,
        ).createShader(glass.outerRect),
    );
    fill.shader = null;
    ellipse(-.22, -.83, .105, .43, const Color(0x96ecfff1));
    ellipse(
      .02,
      -.66,
      .29,
      .41,
      integrity <= 2 ? const Color(0xfff6b451) : const Color(0xffd7ffaa),
    );
    ellipse(.02, -.81, .29, .14, const Color(0xfffbffce));
    ellipse(0, -1.21, .77, .31, const Color(0xffffedce));
    ellipse(0, -1.33, .40, .22, const Color(0xffce8044));
    ellipse(0, -1.37, .34, .16, const Color(0xfff5ac58));
    ellipse(0, -.27, .83, .31, const Color(0xff527e78));
    ellipse(0, -.33, .84, .25, const Color(0xff9ab3a3));
    box(
      const Rect.fromLTRB(-.12, -.38, .12, -.20),
      .038,
      const Color(0xffbf6737),
    );
    box(
      const Rect.fromLTRB(-.10, -.40, .10, -.24),
      .030,
      const Color(0xffffad58),
    );

    box(
      const Rect.fromLTRB(-.34, .36, .34, .49),
      .055,
      const Color(0xff95744d),
    );
    final gap = .53 / maxIntegrity;
    for (var index = 0; index < maxIntegrity; index++) {
      ellipse(
        (index - (maxIntegrity - 1) / 2) * gap,
        .425,
        gap * .70,
        .056,
        index < integrity ? const Color(0xff9ee694) : const Color(0xff6a5745),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(LaunchCapsulePainter oldDelegate) =>
      oldDelegate.integrity != integrity ||
      oldDelegate.maxIntegrity != maxIntegrity;
}
