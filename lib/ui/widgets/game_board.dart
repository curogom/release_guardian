import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../../state/guard_controller.dart';
import '../battle_effects.dart';
import '../theme/guardian_theme.dart';
import 'arena_field.dart';
import 'board_chrome.dart';
import 'mission_brief.dart';
import 'status_message.dart';

class GameBoard extends StatelessWidget {
  const GameBoard({
    super.key,
    required this.controller,
    required this.frame,
    required this.animate,
    required this.effects,
    this.compact = false,
    this.onResult,
  });
  final GuardController controller;
  final Animation<double> frame;
  final bool animate;
  final BattleEffects effects;
  final bool compact;
  final VoidCallback? onResult;

  @override
  Widget build(BuildContext context) {
    final game = controller.game;
    final (stateLabel, stateColor) = switch (game.phase) {
      GamePhase.ready => ('대기', muted),
      GamePhase.playing when controller.paused => ('일시정지', amber),
      GamePhase.playing => ('방어 중', mint),
      GamePhase.won => ('릴리스 준비 완료', mint),
      GamePhase.lost => ('릴리스 보류', red),
    };
    final paused = controller.paused && !controller.finished;
    final won = game.phase == GamePhase.won;
    final tutorial = controller.tutorial;
    final resultIcon = won ? Icons.verified : Icons.gpp_bad;
    final resultTitle = won ? '배포 성공' : '방어선 붕괴';
    final resultStats =
        'WAVE ${game.wave} / ${game.waveCount}   •   CORE ${game.integrity} / ${game.maxIntegrity}';
    return PanelFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Overline(
                      game.tactical
                          ? '${game.stage.title} · ${game.difficulty == GuardDifficulty.standard ? '표준' : '하드코어'}'
                          : 'SECTOR 07 / 릴리스 방어선',
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      '릴리스 본부를 지켜라',
                      style: TextStyle(
                        color: ink,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              StateBadge(label: stateLabel, color: stateColor),
            ],
          ),
          SizedBox(height: compact ? 8 : 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: AnimatedBuilder(
              animation: frame,
              builder: (context, _) => LinearProgressIndicator(
                value:
                    visibleIntegrity(controller, frame.value) /
                    game.maxIntegrity,
                minHeight: 5,
                color:
                    controller.breach &&
                        !approachingGate(controller, frame.value)
                    ? red
                    : mint,
                backgroundColor: edge,
              ),
            ),
          ),
          SizedBox(height: compact ? 8 : 10),
          if (compact && controller.finished)
            Row(
              children: [
                Icon(resultIcon, size: 24, color: stateColor),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    resultTitle,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: stateColor,
                    ),
                  ),
                ),
                Flexible(
                  child: Text(
                    resultStats,
                    style: mutedStyle,
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            )
          else if (controller.waveStoryVisible)
            WaveStory(wave: game.wave, story: game.currentWave.story)
          else if (tutorial != null && !controller.finished)
            TutorialCue(step: tutorial, onSkip: controller.skipTutorial)
          else if (compact && paused)
            _pauseBanner()
          else
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(child: Text('몬스터 진입  →', style: mutedStyle)),
                SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '릴리스 본부',
                    style: mutedStyle,
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
          const SizedBox(height: 5),
          if (!compact && controller.finished) ...[
            Center(child: Icon(resultIcon, size: 52, color: stateColor)),
            const SizedBox(height: 8),
            Center(
              child: Text(
                resultTitle,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: stateColor,
                ),
              ),
            ),
            Center(child: Text(resultStats, style: mutedStyle)),
            const SizedBox(height: 14),
          ],
          if (!compact && paused && tutorial == null) ...[
            _pauseBanner(),
            const SizedBox(height: 6),
          ],
          if (game.report case final report? when game.tactical)
            DefenseReportCard(report: report),
          if (controller.finished && onResult != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: onResult,
                child: const Text('결과 다시 보기'),
              ),
            ),
          ArenaField(
            controller: controller,
            frame: frame,
            animate: animate,
            effects: effects,
          ),
          if (!compact) ...[
            const SizedBox(height: 7),
            StatusMessage(controller: controller, frame: frame),
          ],
        ],
      ),
    );
  }

  Widget _pauseBanner() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(6),
    decoration: BoxDecoration(
      color: amber.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: amber.withValues(alpha: .5)),
    ),
    child: Text(
      controller.intermission
          ? '${controller.game.wave}웨이브 준비 · 장비를 배치한 뒤 계속'
          : '일시정지 · 장비를 배치한 뒤 계속',
      style: const TextStyle(
        color: amber,
        fontWeight: FontWeight.w800,
        fontSize: 12,
      ),
    ),
  );
}
