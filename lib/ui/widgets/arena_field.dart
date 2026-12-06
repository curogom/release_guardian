import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../../state/guard_controller.dart';
import '../battle_effects.dart';
import '../theme/arena_style.dart';
import '../theme/guardian_theme.dart';
import 'arena_lane.dart';
import 'battlefield_art.dart';
import 'combat_fx.dart';
import 'guardian_sprites.dart';
import 'launch_map.dart';
import 'launch_scenery.dart';

bool approachingGate(GuardController controller, double frame) =>
    controller.breach && frame < BattlefieldTiming.gateArrival;

int visibleIntegrity(GuardController controller, double frame) =>
    approachingGate(controller, frame)
    ? controller.integrityAtStartOfTick
    : controller.game.integrity;

class ArenaField extends StatelessWidget {
  const ArenaField({
    super.key,
    required this.map,
    required this.controller,
    required this.frame,
    required this.animate,
    required this.effects,
    required this.onTurret,
    this.hotfixTargeting = false,
    this.selectedLane,
  });

  final LaunchMap map;
  final GuardController controller;
  final Animation<double> frame;
  final bool animate;
  final BattleEffects effects;
  final ValueChanged<int> onTurret;
  final bool hotfixTargeting;
  final int? selectedLane;

  @override
  Widget build(BuildContext context) {
    final game = controller.game;
    final strings = GuardianLocale.of(context);
    final stageTint = game.stage.accent;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: Color(0xff74ac48)),
                // Softly blurred backdrop fills ultra-wide margins seamlessly around the calibrated map.
                if (map.imageRect.left > 0.5 || map.imageRect.top > 0.5)
                  Positioned.fill(
                    child: ImageFiltered(
                      imageFilter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                      child: Image.asset(
                        map.mapAsset,
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.low,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                Positioned.fromRect(
                  rect: map.imageRect,
                  child: Image.asset(
                    map.mapAsset,
                    key: const Key('battlefield-map'),
                    fit: BoxFit.fill,
                    filterQuality: FilterQuality.medium,
                    excludeFromSemantics: true,
                  ),
                ),
                // Soft vertical edge feathers when letterboxed on ultra-wide viewports.
                if (map.imageRect.left > 1.0) ...[
                  Positioned(
                    left: map.imageRect.left - 14,
                    top: 0,
                    bottom: 0,
                    width: 28,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              const Color(0xff74ac48).withValues(alpha: 0),
                              const Color(0xff74ac48).withValues(alpha: .55),
                              const Color(0xff74ac48).withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: map.imageRect.right - 14,
                    top: 0,
                    bottom: 0,
                    width: 28,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              const Color(0xff74ac48).withValues(alpha: 0),
                              const Color(0xff74ac48).withValues(alpha: .55),
                              const Color(0xff74ac48).withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                // Soft horizontal edge feathers on near-square Fold unfolded & tablet viewports.
                if (map.imageRect.top > 1.0) ...[
                  Positioned(
                    top: map.imageRect.top - 14,
                    left: 0,
                    right: 0,
                    height: 28,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              const Color(0xff74ac48).withValues(alpha: 0),
                              const Color(0xff74ac48).withValues(alpha: .55),
                              const Color(0xff74ac48).withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: map.imageRect.bottom - 14,
                    left: 0,
                    right: 0,
                    height: 28,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              const Color(0xff74ac48).withValues(alpha: 0),
                              const Color(0xff74ac48).withValues(alpha: .55),
                              const Color(0xff74ac48).withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                // Subtle stage mood wash so each campaign stage keeps its own lighting tone.
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          stageTint.withValues(alpha: .06),
                          Colors.transparent,
                          stageTint.withValues(alpha: .10),
                        ],
                      ),
                    ),
                  ),
                ),
                for (final (lane, route) in map.routes.indexed)
                  CustomPaint(
                    key: Key('road-$lane'),
                    painter: LaunchRoadPainter(
                      route,
                      width: map.roadWidth,
                      highlight:
                          game.laneSlowed(lane) ||
                              (hotfixTargeting && game.canHotfix(lane))
                          ? mint
                          : null,
                    ),
                  ),
              ],
            ),
          ),
          AnimatedBuilder(
            animation: Listenable.merge([frame, effects]),
            builder: (context, _) {
              final shown = effects.visible.toList();
              double? age;
              for (final sample in shown.reversed) {
                if (sample.effect is BreachEffect) {
                  age = sample.age;
                  break;
                }
              }
              final shake = age == null
                  ? 0.0
                  : math.sin(age * math.pi * 8) * (1 - age) * 3;
              final integrity = visibleIntegrity(controller, frame.value);
              final pieces = <LaunchPiece>[
                LaunchPiece(
                  depth: map.center.dy,
                  shadow: (
                    ground: map.center.translate(shake, map.coreRadius * .18),
                    footprint: Size(
                      map.coreRadius * 1.65,
                      map.coreRadius * .72,
                    ),
                    height: map.coreRadius * .85,
                  ),
                  child: Positioned.fromRect(
                    key: const Key('capsule-position'),
                    rect: map.capsuleBounds.shift(Offset(shake, 0)),
                    child: IgnorePointer(
                      child: Semantics(
                        label: strings.en
                            ? 'Release Core · Integrity $integrity / ${game.maxIntegrity}'
                            : '릴리스 본부 · 무결성 $integrity / ${game.maxIntegrity}',
                        child: RepaintBoundary(
                          key: const Key('release-headquarters'),
                          child: CoreCapsuleSprite(
                            integrity: integrity,
                            maxIntegrity: game.maxIntegrity,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                for (final (lane, _) in map.routes.indexed)
                  ...ArenaLane(
                    controller: controller,
                    strings: strings,
                    lane: lane,
                    map: map,
                    frame: frame.value,
                    animate: animate,
                    effects: shown,
                    onTap: () => onTurret(lane),
                    hotfixTargeting: hotfixTargeting,
                    focused: selectedLane == lane,
                  ).pieces(),
              ];
              final order = List<int>.generate(pieces.length, (index) => index);
              order.sort((a, b) {
                final depth = pieces[a].depth.compareTo(pieces[b].depth);
                return depth == 0 ? a.compareTo(b) : depth;
              });
              final shadows = [for (final piece in pieces) ?piece.shadow];
              return Stack(
                key: const Key('launch-world'),
                fit: StackFit.expand,
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        key: const Key('ground-shadows'),
                        painter: GroundShadowPainter(shadows),
                      ),
                    ),
                  ),
                  for (final index in order) pieces[index].child,
                  if (age != null)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(painter: BreachPainter(age)),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
