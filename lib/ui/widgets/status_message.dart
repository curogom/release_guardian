import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../../l10n/app_strings.dart';
import '../../state/guard_controller.dart';
import '../theme/guardian_theme.dart';
import 'arena_field.dart';
import 'mission_brief.dart';

/// One source for the current instruction. The board never overlays this on enemies.
class StatusMessage extends StatelessWidget {
  const StatusMessage({
    super.key,
    required this.controller,
    required this.frame,
    required this.targeting,
  });
  final GuardController controller;
  final Animation<double> frame;
  final bool targeting;

  String _prepare(AppStrings s) {
    final game = controller.game;
    final lanes = [for (var i = 0; i < GuardGame.laneCount; i++) i];
    final empty = lanes.where(
      (i) => game.defenseAt(i) == null && controller.nextKind(i) != null,
    );
    for (final lane in empty) {
      final tool = AppStrings.counterTool(controller.nextKind(lane)!);
      if (tool.cost <= game.credits) {
        return s.en
            ? 'Tap ${"ABC"[lane]} + for ${s.toolTitle(tool)}'
            : '${"ABC"[lane]}의 +를 눌러 ${s.toolTitle(tool)} 배치';
      }
    }
    if (game.endless) {
      for (final defense in game.defenses) {
        final incoming = controller.nextKind(defense.lane);
        if (incoming == null) continue;
        final counter = AppStrings.counterTool(incoming);
        if (defense.tool == counter ||
            game.credits + defense.refund < counter.cost) {
          continue;
        }
        final lane = 'ABC'[defense.lane];
        return s.en
            ? 'Switch $lane to ${s.toolTitle(counter)}'
            : '$lane 포탑 교체 추천 · ${s.toolTitle(counter)}';
      }
    }
    if (game.tactical) {
      final available =
          game.defenses
              .where(
                (d) =>
                    d.upgradeCost != null &&
                    d.upgradeCost! <= game.credits &&
                    controller.nextKind(d.lane) != null,
              )
              .toList()
            ..sort((a, b) => a.level.compareTo(b.level));
      if (available.isNotEmpty) {
        final names = available
            .where((d) => d.level == available.first.level)
            .map((d) => 'ABC'[d.lane])
            .join('·');
        return s.en ? 'Upgrade available on $names' : '$names 포탑을 강화할 수 있어요';
      }
    }
    if (empty.isNotEmpty) {
      return s.en ? 'Earn credits by stopping bugs' : '버그를 막아 크레딧을 모으세요';
    }
    return s.en ? 'Defenses ready' : '방어 준비 완료';
  }

  @override
  Widget build(BuildContext context) {
    final s = GuardianLocale.of(context);
    final game = controller.game;
    final step = controller.visibleTutorial;
    return Semantics(
      key: const Key('status-message'),
      liveRegion: true,
      child: AnimatedBuilder(
        animation: controller.breach
            ? frame
            : const AlwaysStoppedAnimation<double>(1),
        builder: (context, _) {
          final warning = controller.breach && !controller.paused;
          if (controller.waveStoryVisible && !targeting && !warning) {
            return WaveStory(wave: game.wave, story: game.currentWave.story);
          }
          final message = switch (game.phase) {
            GamePhase.won => s.victoryHeadline,
            GamePhase.lost => s.translateEngineMessage(game.message),
            _ when targeting => s.hotfixPrompt,
            _ when step != null => s.tutorialStepGuide(step.index),
            GamePhase.ready => _prepare(s),
            _ when controller.intermission =>
              s.en
                  ? 'Wave ${game.wave} · ${_prepare(s)}'
                  : '${game.wave}웨이브 준비 · ${_prepare(s)}',
            _ when controller.paused => s.statusPaused(false),
            _ when warning =>
              approachingGate(controller, frame.value)
                  ? s.statusApproaching
                  : s.translateEngineMessage(game.message),
            _ =>
              s.en
                  ? 'Wave ${game.wave} · ${s.waveTitle(game.currentWave.title)}'
                  : '${game.wave}웨이브 · ${game.currentWave.title}',
          };
          return FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              message,
              key: const Key('status-text'),
              style: TextStyle(
                fontSize: 15,
                color: warning ? red : ink,
                fontWeight: FontWeight.w800,
              ),
            ),
          );
        },
      ),
    );
  }
}
