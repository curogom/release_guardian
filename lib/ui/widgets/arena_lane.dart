import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../../l10n/app_strings.dart';
import '../../state/guard_controller.dart';
import '../battle_effects.dart';
import '../theme/arena_style.dart';
import '../theme/guardian_theme.dart';
import 'battlefield_art.dart';
import 'combat_fx.dart';
import 'enemy_actor.dart';
import 'guardian_sprites.dart';
import 'launch_map.dart';
import 'launch_scenery.dart';

class ArenaLane {
  const ArenaLane({
    required this.controller,
    required this.strings,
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
  final AppStrings strings;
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
    final threats = {
      for (final threat in game.threats)
        if (threat.lane == lane) threat.id: threat,
    };
    final throughTick = controller.previewThroughTick;
    // Show one clear preview badge per active portal (first upcoming threat on each entry).
    final upcoming = <({int entry, ThreatKind kind})>[];
    final seenEntries = <int>{};
    for (final item in game.upcomingIn(lane, throughTick: throughTick)) {
      if (seenEntries.add(item.entry)) {
        upcoming.add(item);
        if (upcoming.length == 2) break;
      }
    }
    final defense = game.defenseAt(lane);
    final tint = (defense?.tool ?? controller.selected).tint;
    ThreatShot? shot;
    if (animate && frame < 1) {
      for (final candidate in controller.shots) {
        if (candidate.lane == lane) {
          shot = candidate;
          break;
        }
      }
    }
    final targetId = shot?.threatId;
    final target = threats[targetId];
    final arrivals = {
      if (animate && frame < BattlefieldTiming.gateArrival)
        for (final leak in controller.leaks)
          if (leak.lane == lane) leak.threatId: leak.target,
    };
    final nearingGate = arrivals[targetId];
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
    HitEffect? latestHit;
    for (final sample in effects.reversed) {
      if (sample.effect case final HitEffect hit when hit.lane == lane) {
        latestHit = hit;
        break;
      }
    }
    final count =
        threats.length + arrivals.length + (flying && flight.killed ? 1 : 0);
    final lesson = controller.visibleTutorial;
    final placement = lesson?.placement;
    final canAct =
        !game.finished &&
        lesson != TutorialStep.route &&
        (placement == null || placement.lane == lane) &&
        (lesson != TutorialStep.tools || lane == 0) &&
        (!hotfixTargeting || game.canHotfix(lane));
    final scale = map.unitScale(route.socket);
    final turretSize = map.turretSize;
    final portalSize = map.portalSize;

    final kind = upcoming.firstOrNull?.kind;
    final highlight =
        focused ||
        placement?.lane == lane ||
        (lesson == TutorialStep.tools && lane == 0) ||
        (hotfixTargeting && game.canHotfix(lane));
    final preview = placement?.lane == lane
        ? placement!.tool
        : kind == null
        ? GuardTool.test
        : AppStrings.counterTool(kind);
    final danger =
        count > 0 &&
        (defense == null ||
            threats.values.any((enemy) => enemy.progress >= .65));
    final slowed = game.laneSlowed(lane);
    final caption = slowed
        ? strings.laneSlowedName(lane)
        : danger
        ? '${"ABC"[lane]} · ${strings.threatCount(count)}'
        : 'ABC'[lane];

    for (final (entry, point) in route.entrances.indexed) {
      yield LaunchPiece(
        depth: point.dy,
        child: Positioned(
          key: Key('portal-$lane-$entry'),
          left: point.dx - portalSize / 2,
          top: point.dy - portalSize / 2,
          child: Tooltip(
            message: strings.en
                ? '${strings.laneName(lane)} Portal ${entry + 1}'
                : '${strings.laneName(lane)} 진입구 ${entry + 1}',
            child: CustomPaint(
              key: Key('entrance-$lane-$entry'),
              size: Size.square(portalSize),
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
        child: _incoming(index, item.entry, item.kind, game.stage),
      );
    }
    for (final threat in threats.values) {
      yield _actor(
        threat.snapshot,
        _progress(threat),
        health: flying && flight.threatId == threat.id
            ? flight.target.health
            : threat.health,
        impact: animate && flight?.threatId == threat.id && !flying
            ? (1 -
                      (frame - BattlefieldTiming.flightEnd) /
                          (BattlefieldTiming.flashEnd -
                              BattlefieldTiming.flightEnd))
                  .clamp(0.0, 1.0)
            : 0,
      );
    }
    if (flying && flight.killed) {
      yield _actor(
        flight.target,
        flight.target.progress,
        health: flight.target.health,
      );
    }
    for (final arrival in arrivals.values) {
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
      for (final item in _showEffect(sample, tint, latestHit, threats)) {
        yield LaunchPiece(depth: double.infinity, child: item);
      }
    }
    final halfW = math.max(38.0, turretSize * .58);
    final socketTop = route.socket.dy - turretSize * .66;
    final captionAnchor = map.laneLabelAnchor(lane);
    final sideChip = map.portrait && lane == 2;
    final captionTop = captionAnchor.dy;
    final chipAbove = !sideChip && captionTop < socketTop;
    yield LaunchPiece(
      depth: route.socket.dy,
      shadow: (
        ground: route.socket,
        footprint: Size(turretSize * .72, turretSize * .32),
        height: defense == null ? turretSize * .06 : turretSize * .34,
      ),
      child: Positioned(
        key: Key('socket-$lane'),
        left: route.socket.dx - halfW,
        top: chipAbove ? captionTop : socketTop,
        width: halfW * 2,
        height: turretSize + LaunchMap.socketCaptionHeight,
        child: Semantics(
          label: strings.en
              ? '${strings.laneName(lane)} defense lane'
              : '${strings.laneName(lane)} 방어 경로',
          value:
              '${defense != null ? '${strings.toolTitle(defense.tool)} Lv.${defense.level}' : (strings.en ? 'Empty' : '포탑 미배치')} · ${strings.threatCount(count)}',
          enabled: canAct,
          hint: hotfixTargeting
              ? strings.hotfixLabel
              : defense == null
              ? strings.deployHere
              : (strings.en ? 'Manage turret' : '포탑 관리'),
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
                verticalDirection: chipAbove
                    ? VerticalDirection.up
                    : VerticalDirection.down,
                children: [
                  SizedBox(
                    height: turretSize,
                    child: Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: [
                        if (highlight)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: DecoratedBox(
                                key: Key(
                                  lesson == TutorialStep.tools
                                      ? 'tutorial-pointer-upgrade'
                                      : 'focus-$lane',
                                ),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: (defense?.tool ?? preview).tint
                                          .withValues(alpha: .55),
                                      blurRadius: 8,
                                      spreadRadius: 2,
                                      blurStyle: BlurStyle.outer,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        TurretSprite(
                          key: Key('turret-$lane'),
                          tool: defense?.tool,
                          selected: preview,
                          size: turretSize,
                          level: defense?.level ?? 1,
                          recommended: highlight,
                          recoil: flying ? (1 - frame / .22).clamp(0, 1) : 0,
                          aim: targetPoint == null
                              ? null
                              : targetPoint -
                                    route.socket.translate(
                                      0,
                                      -turretSize * .18,
                                    ),
                        ),
                      ],
                    ),
                  ),
                  // Anchor the compact chip to the pad, never to the incoming road.
                  Transform.translate(
                    offset: sideChip
                        ? captionAnchor -
                              Offset(route.socket.dx, socketTop + turretSize)
                        : Offset.zero,
                    child: SizedBox(
                      width: sideChip ? 24 : null,
                      height: LaunchMap.socketCaptionHeight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: danger
                                ? red
                                : slowed
                                ? mint
                                : highlight
                                ? (defense?.tool ?? preview).tint
                                : panel,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            sideChip ? 'C' : caption,
                            key: Key('lane-heading-$lane'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: danger || highlight || slowed
                                  ? Colors.white
                                  : ink,
                            ),
                          ),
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

  Widget _incoming(int index, int entry, ThreatKind kind, GuardStage stage) {
    final point = route.entrances[entry];
    final villain = Villain.roster(stage)[kind.index];
    final badgeScale = map.mapScale.clamp(.55, 1.25);
    final spriteSize = (24.0 * badgeScale).clamp(16.0, 26.0);
    final pillW = spriteSize + 21;
    final pillH = spriteSize + 6;
    final dxShift = map.portrait && lane == 0 && entry == 1
        ? -map.portalSize * .34
        : 0.0;
    final dyShift = map.portrait && lane == 0 && entry == 1
        ? map.portalSize * .06
        : map.portalSize * .24;
    return Positioned(
      left: (point.dx + dxShift - pillW / 2).clamp(
        2.0,
        math.max(2.0, map.size.width - pillW - 2),
      ),
      top: (point.dy + dyShift).clamp(
        0.0,
        math.max(0.0, map.size.height - pillH - 2),
      ),
      child: Tooltip(
        message: strings.incomingTooltip(kind),
        child: DecoratedBox(
          key: Key(index == 0 ? 'incoming-$lane' : 'incoming-$lane-$entry'),
          decoration: BoxDecoration(
            color: Color.lerp(panel, kind.tint, .12),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: kind.tint, width: 1.6),
            boxShadow: const [
              BoxShadow(
                color: Color(0x3b2c3b20),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                VillainSprite(villain: villain, size: spriteSize),
                Icon(kind.counterIcon, size: 11, color: kind.tint),
              ],
            ),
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

  double _actorTop(Offset point, {bool boss = false}) =>
      point.dy -
      (!boss && _behindCapsule(point) ? 13 : 0) -
      (4 + (boss ? 38 : 28) * map.unitScale(point));

  Iterable<Widget> _showEffect(
    EffectFrame sample,
    Color tint,
    HitEffect? latestHit,
    Map<int, Threat> threats,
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
    if (effect is HitEffect && effect.lane == lane) {
      final shot = effect.shot;
      final contact = _contact(shot.target.entry, effect.roadProgress);
      if (shot.killed) {
        yield Positioned(
          left: contact.dx - 32,
          top: contact.dy - 32,
          child: IgnorePointer(
            child: CustomPaint(
              size: const Size.square(64),
              painter: DestructionPainter(
                age,
                shot.target.kind.tint,
                shot.threatId,
              ),
            ),
          ),
        );
      }
      if (identical(effect, latestHit)) {
        final hitGround = map.actorGround(
          route,
          shot.target.entry,
          effect.roadProgress,
        );
        final active = threats[shot.threatId];
        final visibleGround = active == null
            ? hitGround
            : map.actorGround(route, active.entry, _progress(active));
        yield Positioned(
          left: (visibleGround.dx - DamagePopup.width / 2).clamp(
            2,
            math.max(2.0, map.size.width - DamagePopup.width - 2),
          ),
          top: math.max(
            2.0,
            math.min(
                  _actorTop(hitGround, boss: shot.target.isBoss),
                  _actorTop(visibleGround, boss: shot.target.isBoss),
                ) -
                DamagePopup.height -
                5 -
                6 * age,
          ),
          child: IgnorePointer(
            child: DamagePopup(
              key: Key('damage-${shot.threatId}'),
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
    double impact = 0,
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
        top: _actorTop(location, boss: threat.isBoss),
        child: EnemyActor(
          threat: threat,
          health: health,
          stride: animate ? progress * 9 : 0,
          hit: impact > 0,
          impact: impact,
          labelShift: labelLeft - left,
          labelAbove: behindCapsule,
          scale: scale,
          mirror: facing.dx < -.5,
        ),
      ),
    );
  }
}
