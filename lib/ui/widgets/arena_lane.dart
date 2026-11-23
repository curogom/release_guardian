import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../../state/guard_controller.dart';
import '../battle_effects.dart';
import '../theme/arena_style.dart';
import '../theme/guardian_theme.dart';
import 'battlefield_art.dart';
import 'combat_fx.dart';
import 'enemy_actor.dart';

class ArenaLane extends StatelessWidget {
  const ArenaLane({
    super.key,
    required this.controller,
    required this.lane,
    required this.frame,
    required this.animate,
    required this.effects,
  });

  final GuardController controller;
  final int lane;
  final double frame;
  final bool animate;
  final List<EffectFrame> effects;

  @override
  Widget build(BuildContext context) {
    final threats = controller.game.threats.where((t) => t.lane == lane);
    final turretDefense = controller.game.defenseAt(lane);
    final tool = turretDefense?.tool;
    final slowed = controller.game.laneSlowed(lane);
    final shots = controller.shots.where((shot) => shot.lane == lane);
    final shot = animate && frame < 1 ? shots.firstOrNull : null;
    final target = shot == null
        ? null
        : threats.where((threat) => threat.id == shot.threatId).firstOrNull;
    final arrivals = [
      if (animate && frame < BattlefieldTiming.gateArrival)
        for (final leak in controller.leaks)
          if (leak.lane == lane) leak.target,
    ];
    final nearingGate = arrivals
        .where((threat) => threat.id == shot?.threatId)
        .firstOrNull;
    final flight =
        shot != null && (target != null || shot.killed || nearingGate != null)
        ? shot
        : null;
    final flying = flight != null && frame < BattlefieldTiming.flightEnd;
    final tint = (tool ?? controller.selected).tint;
    final canDeploy =
        !controller.finished && controller.tutorial != TutorialStep.route;
    final count =
        threats.length + arrivals.length + (flying && flight.killed ? 1 : 0);

    return Semantics(
      container: true,
      label: '${laneNames[lane]} 방어 경로',
      value:
          '${tool == null ? '포탑 미배치' : '${tool.title} 레벨 ${turretDefense!.level}'} · 위협 $count',
      hint: canDeploy ? '선택한 ${controller.selected.title} 배치' : null,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: Key('lane-$lane'),
          onTap: canDeploy ? () => controller.deploy(lane) : null,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final geometry = LaneGeometry(constraints.biggest);
              final turret = geometry.turret;
              final targetPoint = flight == null
                  ? null
                  : geometry.route(
                      target != null
                          ? _progress(target)
                          : nearingGate != null
                          ? _approachGate(nearingGate)
                          : flight.target.progress,
                    );
              final latestHit = effects
                  .where((sample) {
                    final effect = sample.effect;
                    return effect is HitEffect && effect.shot.lane == lane;
                  })
                  .lastOrNull
                  ?.effect;

              return Stack(
                children: [
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        key: Key('road-$lane'),
                        painter: RoutePainter(
                          lane: lane,
                          breach:
                              controller.leaks.any(
                                (leak) => leak.lane == lane,
                              ) &&
                              arrivals.isEmpty,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 10,
                    top: 6,
                    child: Text(
                      slowed ? '${laneNames[lane]} · 핫픽스' : laneNames[lane],
                      style: const TextStyle(
                        color: ink,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Positioned(
                    right: 8,
                    top: 7,
                    child: Text(
                      count == 0 ? 'CLEAR' : '위협 $count',
                      style: TextStyle(
                        color: count == 0 ? muted : red,
                        fontSize: 9,
                      ),
                    ),
                  ),
                  Positioned(
                    left: turret.dx - 25,
                    top: turret.dy - 24,
                    child: CustomPaint(
                      key: Key('turret-$lane'),
                      size: const Size(50, 48),
                      painter: TurretPainter(
                        tool: tool,
                        selected: controller.selected,
                        aim: targetPoint == null ? null : targetPoint - turret,
                      ),
                    ),
                  ),
                  Positioned(
                    left: turret.dx - 34,
                    top: turret.dy + 16,
                    width: 68,
                    child: Text(
                      key: Key('defense-label-$lane'),
                      controller.game.tactical && turretDefense != null
                          ? '${turretDefense.tool.title} Lv.${turretDefense.level}'
                          : tool?.title ?? '배치',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: tint,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  for (final threat in threats)
                    _actor(
                      geometry,
                      threat.snapshot,
                      _progress(threat),
                      health: flying && flight.threatId == threat.id
                          ? flight.target.health
                          : threat.health,
                      hit:
                          flight?.threatId == threat.id &&
                          !flying &&
                          frame < BattlefieldTiming.flashEnd,
                    ),
                  if (flying && flight.killed)
                    _actor(
                      geometry,
                      flight.target,
                      flight.target.progress,
                      health: flight.target.health,
                    ),
                  for (final arrival in arrivals)
                    _actor(
                      geometry,
                      arrival,
                      _approachGate(arrival),
                      health: flying && flight.threatId == arrival.id
                          ? flight.target.health
                          : arrival.health,
                    ),
                  if (flying && targetPoint != null)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: ProjectilePainter(
                            origin: geometry.muzzle(targetPoint),
                            target: targetPoint,
                            progress: frame / BattlefieldTiming.flightEnd,
                            tool: flight.tool,
                            matched: flight.matched,
                          ),
                        ),
                      ),
                    ),
                  if (!flying && flight != null && targetPoint != null)
                    Positioned(
                      left: targetPoint.dx - 24,
                      top: targetPoint.dy - 24,
                      child: IgnorePointer(
                        child: CustomPaint(
                          size: const Size.square(48),
                          painter: ImpactPainter(
                            (frame - BattlefieldTiming.flightEnd) /
                                (1 - BattlefieldTiming.flightEnd),
                            flight.tool.tint,
                            killed: flight.killed,
                          ),
                        ),
                      ),
                    ),
                  for (final sample in effects)
                    ..._showEffect(sample, geometry, tint, latestHit),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  double _progress(Threat threat) => lerpDouble(
    threat.previousProgress,
    threat.progress,
    BattlefieldTiming.travelProgress(frame),
  )!;

  double _approachGate(ThreatSnapshot arrival) =>
      lerpDouble(arrival.progress, 1, frame / BattlefieldTiming.gateArrival)!;

  Iterable<Widget> _showEffect(
    EffectFrame sample,
    LaneGeometry geometry,
    Color tint,
    BattleEffect? latestHit,
  ) sync* {
    final (:effect, :age) = sample;
    if (effect is DeploymentEffect && effect.lane == lane) {
      final turret = geometry.turret;
      yield Positioned(
        left: turret.dx - 28,
        top: turret.dy - 28,
        child: IgnorePointer(
          child: CustomPaint(
            size: const Size.square(56),
            painter: DeploymentPainter(age, tint),
          ),
        ),
      );
    }
    if (effect is HitEffect && effect.shot.lane == lane) {
      final contact = geometry.route(effect.roadProgress);
      if (effect.shot.killed) {
        yield Positioned(
          left: contact.dx - 32,
          top: contact.dy - 32,
          child: IgnorePointer(
            child: CustomPaint(
              size: const Size.square(64),
              painter: DestructionPainter(
                age,
                effect.shot.target.kind.tint,
                effect.shot.threatId,
              ),
            ),
          ),
        );
      }
      if (identical(effect, latestHit)) {
        yield Positioned(
          left: (contact.dx - DamagePopup.width / 2).clamp(
            2,
            math.max(2.0, geometry.size.width - DamagePopup.width - 2),
          ),
          top: math.max(18, contact.dy - 18 - 13 * age),
          child: IgnorePointer(
            child: DamagePopup(hit: effect, age: age),
          ),
        );
      }
    }
  }

  Widget _actor(
    LaneGeometry geometry,
    ThreatSnapshot threat,
    double progress, {
    required int health,
    bool hit = false,
  }) {
    final location = geometry.route(progress);
    final actorLeft = location.dx - LaneGeometry.actorWidth / 2;
    const labelInset = 4.0;
    final labelLeft = actorLeft.clamp(
      labelInset,
      math.max(
        labelInset,
        geometry.size.width - LaneGeometry.actorWidth - labelInset,
      ),
    );
    return Positioned(
      key: ValueKey(threat.id),
      left: actorLeft,
      top: location.dy - 24,
      child: EnemyActor(
        threat: threat,
        health: health,
        stride: animate ? progress * 9 : 0,
        hit: hit,
        labelShift: labelLeft - actorLeft,
      ),
    );
  }
}
