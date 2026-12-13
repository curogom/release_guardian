import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:material_ui/material_ui.dart';

import 'guardian_sprites.dart';

/// Six entrances share three approaches, each calibrated 1:1 to the painted
/// 2.5D campus base maps (`battlefield-map-wide.webp` and `battlefield-map-portrait.webp`).
///
/// Every sprite size and anchor derives directly from [imageRect] and [mapScale]
/// so sprites stay locked onto the painted stone sockets, roads, and central
/// pedestal at any browser resolution (360px mobile to 4K widescreen).
class LaunchMap {
  LaunchMap(this.size) {
    camera = LaunchCamera(size);
    portrait = size.width < size.height;
    final assetSize = portrait ? const Size(768, 1376) : const Size(1376, 832);
    // Cover the viewport unless extreme aspect ratios would clip portals/sockets.
    final coverScale = math.max(
      size.width / assetSize.width,
      size.height / assetSize.height,
    );
    final safeMaxScale = math.min(
      size.width / (assetSize.width * (portrait ? .92 : .97)),
      size.height / (assetSize.height * (portrait ? .97 : .92)),
    );
    mapScale = math.min(coverScale, safeMaxScale);
    imageRect = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: assetSize.width * mapScale,
      height: assetSize.height * mapScale,
    );

    if (portrait) {
      center = _img(.500, .502);
      coreRadius = 114.0 * mapScale;
      routes = [
        // Route A (top Y-road)
        LaunchRoute.waypoints(
          entrances: [_img(.280, .085), _img(.770, .085)],
          junction: _img(.500, .175),
          gate: _img(.500, .430),
          socket: _img(.736, .193),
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
          socket: _img(.144, .503),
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
          socket: _img(.844, .652),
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
      coreRadius = 82.0 * mapScale;
      routes = [
        // Route A (top Y-road)
        LaunchRoute.waypoints(
          entrances: [_img(.188, .088), _img(.812, .088)],
          junction: _img(.495, .225),
          gate: _img(.495, .415),
          socket: _img(.631, .256),
          entryPaths: [
            [
              _img(.188, .088),
              _img(.295, .110),
              _img(.395, .165),
              _img(.495, .225),
              _img(.495, .415),
            ],
            [
              _img(.812, .088),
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
          socket: _img(.300, .602),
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
          socket: _img(.715, .602),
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
  late final double mapScale;
  late final Rect imageRect;
  late final Offset center;
  late final double coreRadius;
  late final List<LaunchRoute> routes;

  String get mapAsset =>
      portrait ? portraitBattlefieldAsset : wideBattlefieldAsset;

  /// Exact pixel size of a 3D turret sprite matched 1:1 to the painted stone socket.
  double get turretSize => (portrait ? 96.0 : 84.0) * mapScale;

  /// Exact pixel size of a portal glow/tooltip hit region matched to the painted arch.
  double get portalSize => (portrait ? 100.0 : 90.0) * mapScale;

  double get roadWidth => (portrait ? 54.0 : 46.0) * mapScale;

  /// Scale factor locked directly to the painted map scale (no arbitrary cap on large screens).
  double unitScale(Offset ground) =>
      (portrait ? 1.80 : 1.18) *
      mapScale *
      (.94 + .12 * camera.depthAt(ground));

  /// Positions the 3D glass capsule so its stepped stone base sits dead-center
  /// on the painted circular launch pedestal.
  Rect get capsuleBounds => Rect.fromLTRB(
    center.dx - coreRadius * 1.18,
    center.dy - coreRadius * 1.56,
    center.dx + coreRadius * 1.18,
    center.dy + coreRadius * .76,
  );

  Offset _img(double nx, double ny) {
    final mappedY = portrait ? ny : (64.0 + ny * 768.0) / 832.0;
    return Offset(
      imageRect.left + nx * imageRect.width,
      imageRect.top + mappedY * imageRect.height,
    );
  }

  static const socketCaptionHeight = 24.0;

  Offset laneLabelAnchor(int lane) {
    final socket = routes[lane].socket;
    // The two C entrances flank the socket vertically in portrait.
    if (portrait && lane == 2) {
      return Offset(
        math.min(size.width - 13, socket.dx + turretSize * .5 + 12),
        socket.dy - turretSize * .16 - socketCaptionHeight / 2,
      );
    }
    return Offset(
      socket.dx,
      !portrait && lane != 0
          ? socket.dy - turretSize * .66 - socketCaptionHeight
          : socket.dy + turretSize * .34,
    );
  }

  Iterable<Rect> socketAreas(int lane) sync* {
    final socket = routes[lane].socket;
    final halfW = math.max(38.0, turretSize * .58);
    yield Rect.fromLTRB(
      socket.dx - halfW,
      socket.dy - turretSize * .66,
      socket.dx + halfW,
      socket.dy + turretSize * .34 + socketCaptionHeight,
    );
    final label = laneLabelAnchor(lane);
    final chipWidth = portrait && lane == 2 ? 24.0 : 76.0;
    yield Rect.fromLTWH(
      label.dx - chipWidth / 2,
      label.dy,
      chipWidth,
      socketCaptionHeight,
    );
  }

  /// Start units just clear of the painted portal arch so their HP bar is always legible.
  Offset actorGround(LaunchRoute route, int entry, double progress) =>
      route.point(
        entry,
        progress,
        entranceGap: (portrait ? 54 : 50) * unitScale(route.entrances[entry]),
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
        .map((path) => path.computeMetrics().firstOrNull)
        .toList(growable: false);
  }

  static const jointProgress = .68;
  final List<Offset> entrances;
  final Offset junction;
  final Offset gate;
  final Offset socket;
  late final List<Path> branches;
  late final Path approach;
  late final List<PathMetric?> _entryMetrics;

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
    final index = entry.clamp(0, _entryMetrics.length - 1);
    final metric = _entryMetrics[index];
    // A collapsed path has no contour or tangent during a layout transition.
    if (metric == null) return entrances[index];
    final start = math.min(entranceGap, metric.length * .24);
    final distance = start + (metric.length - start) * progress.clamp(0.0, 1.0);
    return metric.getTangentForOffset(distance)?.position ?? entrances[index];
  }

  Offset muzzle(Offset target, {required double scale}) {
    final pivot = socket.translate(0, -18 * scale);
    final vector = target - pivot;
    final distance = vector.distance;
    return distance < 1
        ? pivot
        : pivot + vector * (math.min(20 * scale, distance) / distance);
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
      ..color = color.withValues(alpha: .34);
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
    final radius = size.width * .36;
    final halo = Paint()
      ..shader = RadialGradient(
        colors: [
          Color.lerp(
            accent,
            const Color(0xffb8fff7),
            .70,
          )!.withValues(alpha: .52),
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
    final barW = size.width * .58;
    final barH = (size.height * .082).clamp(6.5, 12.0);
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
