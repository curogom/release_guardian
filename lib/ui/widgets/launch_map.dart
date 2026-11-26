import 'dart:math' as math;
import 'dart:ui' show PathMetric, lerpDouble;

import 'package:material_ui/material_ui.dart';

import 'guardian_sprites.dart';

/// Six entrances share three approaches, each calibrated 1:1 to the painted
/// 2.5D campus base maps (`battlefield-map-wide.webp` and `battlefield-map-portrait.webp`).
class LaunchMap {
  LaunchMap(this.size) {
    camera = LaunchCamera(size);
    portrait = size.width < size.height;
    final assetSize = portrait ? const Size(768, 1376) : const Size(1376, 832);
    final scale = math.max(
      size.width / assetSize.width,
      size.height / assetSize.height,
    );
    _imageRect = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: assetSize.width * scale,
      height: assetSize.height * scale,
    );

    if (portrait) {
      center = _img(.500, .502);
      coreRadius = (_imageRect.width * .165).clamp(32.0, 74.0);
      routes = [
        // Route A (top Y-road)
        LaunchRoute.waypoints(
          entrances: [_img(.280, .085), _img(.770, .085)],
          junction: _img(.500, .175),
          gate: _img(.500, .430),
          socket: _img(.735, .193),
          entryPaths: [
            [
              _img(.280, .085),
              _img(.390, .125),
              _img(.492, .165),
              _img(.500, .205),
              _img(.500, .430),
            ],
            [
              _img(.770, .085),
              _img(.630, .125),
              _img(.510, .165),
              _img(.500, .205),
              _img(.500, .430),
            ],
          ],
        ),
        // Route B (mid-left and bottom-left roads flanking Socket B)
        LaunchRoute.waypoints(
          entrances: [_img(.095, .392), _img(.115, .752)],
          junction: _img(.330, .510),
          gate: _img(.365, .510),
          socket: _img(.145, .502),
          entryPaths: [
            [
              _img(.095, .392),
              _img(.195, .410),
              _img(.290, .448),
              _img(.355, .475),
            ],
            [
              _img(.115, .752),
              _img(.245, .722),
              _img(.305, .670),
              _img(.288, .615),
              _img(.372, .560),
            ],
          ],
        ),
        // Route C (right Y-road)
        LaunchRoute.waypoints(
          entrances: [_img(.905, .562), _img(.885, .752)],
          junction: _img(.715, .635),
          gate: _img(.625, .562),
          socket: _img(.842, .652),
          entryPaths: [
            [
              _img(.905, .562),
              _img(.795, .590),
              _img(.715, .635),
              _img(.670, .595),
              _img(.625, .562),
            ],
            [
              _img(.885, .752),
              _img(.745, .712),
              _img(.685, .668),
              _img(.715, .635),
              _img(.625, .562),
            ],
          ],
        ),
      ];
    } else {
      center = _img(.495, .505);
      coreRadius = (_imageRect.height * .096).clamp(28.0, 72.0);
      routes = [
        // Route A (top Y-road)
        LaunchRoute.waypoints(
          entrances: [_img(.195, .092), _img(.805, .092)],
          junction: _img(.495, .225),
          gate: _img(.495, .415),
          socket: _img(.630, .258),
          entryPaths: [
            [
              _img(.195, .092),
              _img(.295, .110),
              _img(.395, .165),
              _img(.495, .225),
              _img(.495, .415),
            ],
            [
              _img(.805, .092),
              _img(.705, .110),
              _img(.605, .165),
              _img(.495, .225),
              _img(.495, .415),
            ],
          ],
        ),
        // Route B (lower-left Y-road)
        LaunchRoute.waypoints(
          entrances: [_img(.048, .562), _img(.055, .865)],
          junction: _img(.225, .705),
          gate: _img(.445, .555),
          socket: _img(.300, .605),
          entryPaths: [
            [
              _img(.048, .562),
              _img(.135, .595),
              _img(.205, .675),
              _img(.225, .705),
              _img(.445, .555),
            ],
            [
              _img(.055, .865),
              _img(.145, .815),
              _img(.210, .725),
              _img(.225, .705),
              _img(.445, .555),
            ],
          ],
        ),
        // Route C (lower-right Y-road)
        LaunchRoute.waypoints(
          entrances: [_img(.952, .562), _img(.945, .865)],
          junction: _img(.768, .705),
          gate: _img(.545, .555),
          socket: _img(.715, .605),
          entryPaths: [
            [
              _img(.952, .562),
              _img(.860, .595),
              _img(.790, .675),
              _img(.768, .705),
              _img(.545, .555),
            ],
            [
              _img(.945, .865),
              _img(.850, .815),
              _img(.785, .725),
              _img(.768, .705),
              _img(.545, .555),
            ],
          ],
        ),
      ];
    }
  }

  final Size size;
  late final LaunchCamera camera;
  late final bool portrait;
  late final Rect _imageRect;
  late final Offset center;
  late final double coreRadius;
  late final List<LaunchRoute> routes;

  String get mapAsset =>
      portrait ? portraitBattlefieldAsset : wideBattlefieldAsset;

  double get roadWidth => (size.shortestSide * .068).clamp(18.0, 44.0);

  double unitScale(Offset ground) =>
      (size.shortestSide / 430).clamp(.90, 1.38) *
      lerpDouble(.90, 1.12, camera.depthAt(ground))!;

  Rect get capsuleBounds => Rect.fromLTRB(
    center.dx - coreRadius * 1.12,
    center.dy - coreRadius * 1.48,
    center.dx + coreRadius * 1.12,
    center.dy + coreRadius * .78,
  );

  Offset _img(double nx, double ny) {
    final mappedY = portrait ? ny : (64.0 + ny * 768.0) / 832.0;
    return Offset(
      _imageRect.left + nx * _imageRect.width,
      _imageRect.top + mappedY * _imageRect.height,
    );
  }

  Offset laneLabelAnchor(int lane) {
    final socket = routes[lane].socket;
    final scale = unitScale(socket);
    if (portrait) {
      return switch (lane) {
        1 => socket.translate(0, 22 * scale + 25),
        2 => socket.translate(-42 * scale, -22 * scale - 12),
        _ => socket.translate(0, -22 * scale - 16),
      };
    }
    return switch (lane) {
      1 when size.height < 390 => socket.translate(0, -22 * scale - 16),
      1 => socket.translate(0, 22 * scale + 25),
      2 => socket.translate(0, -22 * scale - 16),
      _ => socket.translate(0, -22 * scale - 16),
    };
  }

  Iterable<Rect> socketAreas(int lane) sync* {
    final socket = routes[lane].socket;
    final scale = unitScale(socket);
    final halfTurret = 22 * scale;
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

  /// Start units just clear of the painted portal arch so their HP bar is always legible.
  Offset actorGround(LaunchRoute route, int entry, double progress) =>
      route.point(
        entry,
        progress,
        entranceGap: (portrait ? 50 : 48) * unitScale(route.entrances[entry]),
      );
}

/// Depth projection helper for scaling and shadow sorting.
class LaunchCamera {
  const LaunchCamera(this.size);

  final Size size;

  Offset project(double x, double depth, {double height = 0}) => Offset(
    size.width * (.5 + (x - .5) * (.74 + .26 * depth) + (depth - .5) * .045),
    size.height * (.09 + .84 * depth + (x - .5) * .045) - height,
  );

  double depthAt(Offset point) =>
      ((point.dy / math.max(1, size.height) - .06) / .88).clamp(0.0, 1.0);
}

class LaunchRoute {
  LaunchRoute.waypoints({
    required this.entrances,
    required this.junction,
    required this.gate,
    required this.socket,
    required List<List<Offset>> entryPaths,
  }) {
    branches = [for (final pts in entryPaths) _smoothPath(pts)];
    approach = _smoothPath([junction, gate]);
    _entryMetrics = branches
        .map((path) => path.computeMetrics().single)
        .toList(growable: false);
  }

  static const jointProgress = .68;
  final List<Offset> entrances;
  final Offset junction;
  final Offset gate;
  final Offset socket;
  late final List<Path> branches;
  late final Path approach;
  late final List<PathMetric> _entryMetrics;

  static Path _smoothPath(List<Offset> pts) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    if (pts.length == 2) {
      path.lineTo(pts.last.dx, pts.last.dy);
      return path;
    }
    for (var i = 1; i < pts.length - 1; i++) {
      final mid = Offset.lerp(pts[i], pts[i + 1], .5)!;
      path.quadraticBezierTo(pts[i].dx, pts[i].dy, mid.dx, mid.dy);
    }
    path.lineTo(pts.last.dx, pts.last.dy);
    return path;
  }

  Offset point(int entry, double progress, {double entranceGap = 0}) {
    final metric = _entryMetrics[entry.clamp(0, _entryMetrics.length - 1)];
    final start = math.min(entranceGap, metric.length * .24);
    final distance =
        start + (metric.length - start) * progress.clamp(0.0, 1.0);
    return metric.getTangentForOffset(distance)!.position;
  }

  Offset muzzle(Offset target, {required double scale}) {
    final pivot = socket.translate(0, -10 * scale);
    final vector = target - pivot;
    final distance = vector.distance;
    return distance < 1
        ? pivot
        : pivot + vector * (math.min(18 * scale, distance) / distance);
  }
}

/// Draws ONLY a translucent glowing ribbon over the painted 3D roads when a lane
/// is slowed by Hotfix or highlighted for Hotfix targeting.
class LaunchRoadPainter extends CustomPainter {
  const LaunchRoadPainter(this.route, {required this.width, this.highlight});

  final LaunchRoute route;
  final double width;
  final Color? highlight;

  @override
  void paint(Canvas canvas, Size size) {
    final color = highlight;
    if (color == null) return;
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = width * .82
      ..color = color.withValues(alpha: .32);
    final core = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = width * .26
      ..color = const Color(0xd0eafffa);
    for (final path in route.branches) {
      canvas.drawPath(path, glow);
      canvas.drawPath(path, core);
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

/// Subtle energy glow over the painted 3D portal when threats are queued on it.
class LaunchPortalPainter extends CustomPainter {
  const LaunchPortalPainter({required this.active, required this.accent});

  final bool active;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    if (!active) return;
    final center = size.center(Offset.zero);
    final radius = size.width * .38;
    final halo = Paint()
      ..shader = RadialGradient(
        colors: [
          Color.lerp(accent, const Color(0xffb8fff7), .70)!.withValues(alpha: .55),
          accent.withValues(alpha: .0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, halo);
  }

  @override
  bool shouldRepaint(LaunchPortalPainter oldDelegate) =>
      oldDelegate.active != active || oldDelegate.accent != accent;
}

/// Compact glowing integrity segment strip anchored to the front of the Release Core pedestal.
class LaunchCapsulePainter extends CustomPainter {
  const LaunchCapsulePainter({
    required this.integrity,
    required this.maxIntegrity,
  });

  final int integrity;
  final int maxIntegrity;

  @override
  void paint(Canvas canvas, Size size) {
    final barW = size.width * .62;
    final barH = (size.height * .085).clamp(6.0, 11.0);
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height - barH * .65),
      width: barW,
      height: barH,
    );
    final paint = Paint();
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(4)),
      paint..color = const Color(0xe0253a34),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(4)),
      paint
        ..color = const Color(0x99f5e6bd)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    paint.style = PaintingStyle.fill;
    final pad = 3.0;
    final step = (barW - pad * 2) / math.max(1, maxIntegrity);
    final activeColor = integrity <= 2
        ? const Color(0xffff756b)
        : const Color(0xff7ef2b8);
    for (var i = 0; i < maxIntegrity; i++) {
      final seg = Rect.fromLTWH(
        rect.left + pad + i * step + .6,
        rect.top + 2.0,
        math.max(1.5, step - 1.4),
        barH - 4.0,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(seg, const Radius.circular(1.5)),
        paint..color = i < integrity ? activeColor : const Color(0xff4a5b54),
      );
    }
  }

  @override
  bool shouldRepaint(LaunchCapsulePainter oldDelegate) =>
      oldDelegate.integrity != integrity ||
      oldDelegate.maxIntegrity != maxIntegrity;
}
