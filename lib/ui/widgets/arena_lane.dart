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
import 'launch_map.dart';
import 'launch_scenery.dart';
import 'tactical_kit.dart';

class ArenaLane {
  const ArenaLane({
    required this.controller,
    required this.lane,
    required this.map,
    required this.frame,
    required this.animate,
    required this.effects,
    required this.onTap,
    this.hotfixTargeting = false,
    this.focused = false,
  });

  final GuardController controller;
  final int lane;
  final LaunchMap map;
  final double frame;
  final bool animate;
  final List<EffectFrame> effects;
  final VoidCallback onTap;
  final bool hotfixTargeting;
  final bool focused;

  LaunchRoute get route => map.routes[lane];

  Iterable<LaunchPiece> pieces() sync* {
    final game = controller.game;
    final threats = game.threats.where((threat) => threat.lane == lane);
    final upcoming = game.upcomingIn(lane).take(2).toList();
    final defense = game.defenseAt(lane);
    final tint = (defense?.tool ?? controller.selected).tint;
    final shot = animate && frame < 1
        ? controller.shots.where((shot) => shot.lane == lane).firstOrNull
        : null;
    final target = threats
        .where((threat) => threat.id == shot?.threatId)
        .firstOrNull;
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
    final targetPoint = flight == null
        ? null
        : _contact(
            flight.target.entry,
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
    final count =
        threats.length + arrivals.length + (flying && flight.killed ? 1 : 0);
    final canAct = !game.finished && controller.tutorial != TutorialStep.route;
    final scale = map.unitScale(route.socket);
    final turretHeight = 43 * scale;

    for (final (entry, point) in route.entrances.indexed) {
      final size = 53 * map.unitScale(point);
      yield LaunchPiece(
        depth: point.dy,
        shadow: (
          ground: point,
          footprint: Size(size * .72, size * .33),
          height: size * .48,
        ),
        child: Positioned(
          key: Key('portal-$lane-$entry'),
          left: point.dx - size / 2,
          top: point.dy - size / 2,
          child: Tooltip(
            message: '${laneNames[lane]} 진입구 ${entry + 1}',
            child: CustomPaint(
              key: Key('entrance-$lane-$entry'),
              size: Size.square(size),
              painter: LaunchPortalPainter(
                active: upcoming.any((item) => item.entry == entry),
                accent: game.stage.accent,
              ),
            ),
          ),
        ),
      );
    }
    for (final (index, item) in upcoming.indexed) {
      yield LaunchPiece(
        depth: double.infinity,
        child: _incoming(index, item.entry, item.kind),
      );
    }
    for (final threat in threats) {
      yield _actor(
        threat.snapshot,
        _progress(threat),
        health: flying && flight.threatId == threat.id
            ? flight.target.health
            : threat.health,
        hit:
            flight?.threatId == threat.id &&
            !flying &&
            frame < BattlefieldTiming.flashEnd,
      );
    }
    if (flying && flight.killed) {
      yield _actor(
        flight.target,
        flight.target.progress,
        health: flight.target.health,
      );
    }
    for (final arrival in arrivals) {
      yield _actor(
        arrival,
        _approachGate(arrival),
        health: flying && flight.threatId == arrival.id
            ? flight.target.health
            : arrival.health,
      );
    }
    if (flying && targetPoint != null) {
      yield LaunchPiece(
        depth: double.infinity,
        child: Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: ProjectilePainter(
                origin: route.muzzle(targetPoint, scale: scale),
                target: targetPoint,
                progress: frame / BattlefieldTiming.flightEnd,
                tool: flight.tool,
                matched: flight.matched,
              ),
            ),
          ),
        ),
      );
    }
    if (!flying && flight != null && targetPoint != null) {
      yield LaunchPiece(
        depth: double.infinity,
        child: Positioned(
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
      );
    }
    for (final sample in effects) {
      for (final item in _showEffect(sample, tint, latestHit)) {
        yield LaunchPiece(depth: double.infinity, child: item);
      }
    }
    final heading = map.laneLabelAnchor(lane);
    yield LaunchPiece(
      depth: double.infinity,
      child: Positioned(
        left: heading.dx - 50,
        top: heading.dy,
        width: 100,
        height: 15,
        child: IgnorePointer(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: panel,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Text(
                  game.laneSlowed(lane)
                      ? '${laneNames[lane]} · 핫픽스'
                      : laneNames[lane],
                  key: Key('lane-heading-$lane'),
                  style: const TextStyle(
                    color: ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    yield LaunchPiece(
      depth: route.socket.dy,
      shadow: (
        ground: route.socket,
        footprint: Size(38 * scale, 18 * scale),
        height: (defense == null ? 3 : 20) * scale,
      ),
      child: Positioned(
        key: Key('socket-$lane'),
        left: route.socket.dx - 37 * scale,
        top: route.socket.dy - turretHeight / 2,
        width: 74 * scale,
        height: turretHeight + 23,
        child: Semantics(
          label: '${laneNames[lane]} 방어 경로',
          value: '${defense?.tool.title ?? '포탑 미배치'} · 위협 $count',
          hint: hotfixTargeting
              ? '핫픽스 대상'
              : defense == null
              ? '포탑 배치'
              : '포탑 관리',
          button: true,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: Key('lane-$lane'),
              borderRadius: BorderRadius.circular(14),
              splashFactory: NoSplash.splashFactory,
              hoverColor: Colors.white.withValues(alpha: .10),
              onTap: canAct ? onTap : null,
              child: Column(
                children: [
                  SizedBox(
                    height: turretHeight,
                    child: Center(
                      child: Transform.scale(
                        scale: scale,
                        child: CustomPaint(
                          key: Key('turret-$lane'),
                          size: const Size(50, 43),
                          painter: TurretPainter(
                            tool: defense?.tool,
                            selected: controller.selected,
                            level: defense?.level ?? 1,
                            recoil: flying ? (1 - frame / .22).clamp(0, 1) : 0,
                            aim: targetPoint == null
                                ? null
                                : targetPoint -
                                      route.socket.translate(0, -9 * scale),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 23,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: focused ? const Color(0xffffdf9b) : panel,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        child: Column(
                          children: [
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  key: Key('defense-label-$lane'),
                                  game.tactical && defense != null
                                      ? '${defense.tool.title} Lv.${defense.level}'
                                      : defense?.tool.title ?? '배치',
                                  style: TextStyle(
                                    color: tint,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  count == 0 ? 'CLEAR' : '위협 $count',
                                  style: TextStyle(
                                    color: count == 0 ? muted : red,
                                    fontSize: 8,
                                    fontFeatures: tacticalNumbers,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _incoming(int index, int entry, ThreatKind kind) {
    final point = route.entrances[entry];
    return Positioned(
      left: (point.dx - 10).clamp(2.0, map.size.width - 23),
      top: (point.dy + 12).clamp(0.0, map.size.height - 18),
      child: IgnorePointer(
        child: Tooltip(
          message: '진입 예고 · ${kind.title}',
          child: TacticalPanel(
            key: Key(index == 0 ? 'incoming-$lane' : 'incoming-$lane-$entry'),
            accent: amber,
            cut: 6,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Icon(Icons.bolt, size: 13, color: kind.tint),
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

  Offset _contact(int entry, double progress) {
    final ground = map.actorGround(route, entry, progress);
    return ground.translate(0, -9 * map.unitScale(ground));
  }

  bool _behindCapsule(Offset point) =>
      lane == 0 && map.capsuleBounds.contains(point.translate(0, -20));

  double _actorTop(Offset point) =>
      point.dy -
      (_behindCapsule(point) ? 13 : 0) -
      (6 + 30 * map.unitScale(point));

  Iterable<Widget> _showEffect(
    EffectFrame sample,
    Color tint,
    BattleEffect? latestHit,
  ) sync* {
    final (:effect, :age) = sample;
    if (effect is DeploymentEffect && effect.lane == lane) {
      final turret = route.socket;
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
      final contact = _contact(effect.shot.target.entry, effect.roadProgress);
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
        final hitGround = map.actorGround(
          route,
          effect.shot.target.entry,
          effect.roadProgress,
        );
        final active = controller.game.threats
            .where((threat) => threat.id == effect.shot.threatId)
            .firstOrNull;
        final visibleGround = active == null
            ? hitGround
            : map.actorGround(route, active.entry, _progress(active));
        yield Positioned(
          left: (visibleGround.dx - DamagePopup.width / 2).clamp(
            2,
            math.max(2.0, map.size.width - DamagePopup.width - 2),
          ),
          top: math.max(
            4.0,
            math.min(_actorTop(hitGround), _actorTop(visibleGround)) -
                DamagePopup.height -
                8 -
                7 * age,
          ),
          child: IgnorePointer(
            child: DamagePopup(
              key: Key('damage-${effect.shot.threatId}'),
              hit: effect,
              age: age,
            ),
          ),
        );
      }
    }
  }

  LaunchPiece _actor(
    ThreatSnapshot threat,
    double progress, {
    required int health,
    bool hit = false,
  }) {
    final location = map.actorGround(route, threat.entry, progress);
    final scale = map.unitScale(location);
    final width = LaneGeometry.actorWidth;
    final left = location.dx - width / 2;
    final behindCapsule = _behindCapsule(location);
    final labelLeft =
        (behindCapsule ? map.capsuleBounds.left - width - 5 : left).clamp(
          4.0,
          math.max(4.0, map.size.width - width - 4),
        );
    final facing =
        route.point(threat.entry, (progress + .012).clamp(0.0, 1.0)) -
        route.point(threat.entry, (progress - .012).clamp(0.0, 1.0));
    final portal = route.entrances[threat.entry];
    final nearEntrance = (location - portal).distance < 59 * scale;
    return LaunchPiece(
      depth: nearEntrance ? math.max(location.dy, portal.dy + .1) : location.dy,
      shadow: (
        ground: location,
        footprint: Size(26 * scale, 10 * scale),
        height: 21 * scale,
      ),
      child: Positioned(
        key: ValueKey(threat.id),
        left: left,
        top: _actorTop(location),
        child: EnemyActor(
          threat: threat,
          health: health,
          stride: animate ? progress * 9 : 0,
          hit: hit,
          labelShift: labelLeft - left,
          labelAbove: behindCapsule,
          scale: scale,
          mirror: facing.dx < -.5,
        ),
      ),
    );
  }
}
