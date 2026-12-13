import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../../l10n/app_strings.dart';
import '../../state/guard_controller.dart';
import '../battle_effects.dart';
import '../theme/arena_style.dart';
import '../theme/guardian_theme.dart';
import 'arena_field.dart';
import 'launch_map.dart';
import 'mission_brief.dart';
import 'tactical_kit.dart';

class GameBoard extends StatelessWidget {
  const GameBoard({
    super.key,
    required this.controller,
    required this.frame,
    required this.animate,
    required this.effects,
    required this.onTurret,
    required this.onDismiss,
    this.selectedLane,
    this.hotfixTargeting = false,
    this.onResult,
  });

  final GuardController controller;
  final Animation<double> frame;
  final bool animate;
  final BattleEffects effects;
  final ValueChanged<int> onTurret;
  final VoidCallback onDismiss;
  final int? selectedLane;
  final bool hotfixTargeting;
  final VoidCallback? onResult;

  @override
  Widget build(BuildContext context) {
    final game = controller.game;
    final strings = GuardianLocale.of(context);
    final lane = selectedLane;
    final turret = lane == null ? null : game.defenseAt(lane);
    final tutorial =
        controller.tutorial == TutorialStep.startWave &&
            game.stage == GuardStage.drill &&
            game.phase == GamePhase.playing
        ? null
        : controller.tutorial;
    return SizedBox.expand(
      key: const Key('battle-board'),
      child: LayoutBuilder(
        builder: (context, bounds) {
          final width = bounds.maxWidth;
          final height = bounds.maxHeight;
          final map = LaunchMap(Size(width, height));
          final socket = lane == null ? map.center : map.routes[lane].socket;
          final popoverWidth = math.min(262.0, width - 16);
          final rightOfTurret = socket.dx + 36;
          final popoverX = rightOfTurret + popoverWidth < width - 4
              ? rightOfTurret
              : (socket.dx - popoverWidth - 34).clamp(
                  8.0,
                  width - popoverWidth - 4,
                );
          final popoverY = (socket.dy - 67).clamp(
            8.0,
            math.max(8.0, height - 183),
          );
          return Stack(
            fit: StackFit.expand,
            children: [
              ArenaField(
                map: map,
                controller: controller,
                frame: frame,
                animate: animate,
                effects: effects,
                onTurret: onTurret,
                hotfixTargeting: hotfixTargeting,
                selectedLane: selectedLane,
              ),
              if (!controller.finished &&
                  (tutorial != null ||
                      controller.waveStoryVisible ||
                      controller.paused ||
                      hotfixTargeting))
                Positioned(
                  top: 5,
                  left: 8,
                  right: 8,
                  child: TacticalPanel(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    accent: controller.paused || hotfixTargeting
                        ? amber
                        : tacticalAccent,
                    surface: panel,
                    child: hotfixTargeting
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Text(
                              strings.hotfixPrompt,
                              style: mutedStyle,
                            ),
                          )
                        : tutorial != null && !controller.waveStoryVisible
                        ? TutorialCue(
                            step: tutorial,
                            onSkip: controller.skipTutorial,
                            onNext: controller.advanceTutorial,
                            stage: game.stage,
                          )
                        : controller.waveStoryVisible
                        ? WaveStory(
                            wave: game.wave,
                            story: game.currentWave.story,
                          )
                        : FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              strings.pauseBanner(
                                controller.intermission,
                                game.wave,
                                game.stage,
                                game.difficulty,
                              ),
                              style: const TextStyle(
                                color: amber,
                                fontSize: 11,
                              ),
                            ),
                          ),
                  ),
                ),
              if (lane != null && turret != null && !controller.finished)
                Positioned(
                  left: popoverX,
                  top: popoverY.toDouble(),
                  width: popoverWidth,
                  child: _TurretPopover(
                    controller: controller,
                    lane: lane,
                    turret: turret,
                    onDismiss: onDismiss,
                  ),
                ),
              if (controller.finished)
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 360),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: TacticalPanel(
                        padding: const EdgeInsets.all(12),
                        accent: game.phase == GamePhase.won ? mint : red,
                        selected: true,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              game.phase == GamePhase.won
                                  ? strings.releaseReadyBadge
                                  : strings.releaseHoldBadge,
                              style: const TextStyle(
                                color: ink,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            if (game.report case final report?
                                when game.tactical)
                              DefenseReportCard(report: report),
                            if (onResult != null)
                              TacticalButton(
                                onPressed: onResult,
                                child: Text(strings.viewResultAgain),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _TurretPopover extends StatelessWidget {
  const _TurretPopover({
    required this.controller,
    required this.lane,
    required this.turret,
    required this.onDismiss,
  });

  final GuardController controller;
  final int lane;
  final Defense turret;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final game = controller.game;
    final strings = GuardianLocale.of(context);
    final cost = turret.upgradeCost;
    final accent = turret.tool.tint;
    final upgradeLesson = controller.tutorial == TutorialStep.tools;
    final scale = MediaQuery.textScalerOf(context);
    final baseDamage = turret.tool == GuardTool.sandbox ? 4 : 3;
    return Listener(
      behavior: HitTestBehavior.opaque,
      child: TacticalPanel(
        key: const Key('turret-popover'),
        selected: true,
        accent: accent,
        padding: const EdgeInsets.all(6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Text(
                      '${strings.toolTitle(turret.tool)} · Lv.${turret.level} · ${strings.damageAmount(baseDamage + turret.level - 1)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        fontFeatures: tacticalNumbers,
                      ),
                    ),
                  ),
                ),
                TacticalButton(
                  key: const Key('close-turret'),
                  tooltip: strings.closeLabel,
                  onPressed: onDismiss,
                  tone: TacticalTone.ghost,
                  child: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 3),
            if (game.tactical)
              Row(
                children: [
                  Expanded(
                    child: TacticalButton(
                      key: const Key('upgrade'),
                      accent: accent,
                      onPressed: cost != null && game.credits >= cost
                          ? () {
                              controller.upgrade(lane);
                              if (upgradeLesson &&
                                  controller.tutorial == null) {
                                onDismiss();
                              }
                            }
                          : null,
                      child: Text(
                        cost == null
                            ? strings.maxLevelLabel
                            : '${strings.upgradeLabel} −$cost',
                      ),
                    ),
                  ),
                  if (!upgradeLesson) ...[
                    const SizedBox(width: 4),
                    Expanded(
                      child: TacticalButton(
                        key: const Key('retire'),
                        tone: TacticalTone.danger,
                        onPressed: () {
                          controller.retire(lane);
                          onDismiss();
                        },
                        child: Text('${strings.retireLabel} +${turret.refund}'),
                      ),
                    ),
                    const SizedBox(width: 4),
                    TacticalButton(
                      key: const Key('turret-hotfix'),
                      tooltip: strings.en ? 'Hotfix this lane' : '이 경로에 핫픽스',
                      onPressed: game.canHotfix(lane)
                          ? () {
                              controller.hotfix(lane);
                              onDismiss();
                            }
                          : null,
                      child: const Icon(Icons.bolt),
                    ),
                  ],
                ],
              ),
            if (!upgradeLesson) const SizedBox(height: 3),
            if (!upgradeLesson)
              Row(
                children: [
                  for (final tool in GuardTool.values.where(
                    (tool) => tool != turret.tool,
                  ))
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Builder(
                          builder: (context) {
                            final net =
                                tool.cost - (game.tactical ? turret.refund : 0);
                            return TacticalButton(
                              key: Key('swap-${tool.name}'),
                              accent: tool.tint,
                              tooltip: strings.en
                                  ? 'Swap to ${strings.toolTitle(tool)}'
                                  : '${strings.toolTitle(tool)} 포탑으로 교체',
                              onPressed: game.credits >= net
                                  ? () {
                                      controller.select(tool);
                                      controller.deploy(lane);
                                    }
                                  : null,
                              padding: const EdgeInsets.all(3),
                              child: Text(
                                '${strings.toolTitle(tool)} ${net >= 0 ? '−$net' : '+${-net}'}',
                                style: TextStyle(
                                  fontSize: scale.scale(12) > 19 ? 10 : 12,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
