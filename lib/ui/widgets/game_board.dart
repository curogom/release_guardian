import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../../state/guard_controller.dart';
import '../theme/arena_style.dart';
import '../theme/guardian_theme.dart';
import 'board_chrome.dart';
import 'arena_lane.dart';

class GameBoard extends StatelessWidget {
  const GameBoard({super.key, required this.controller});
  final GuardController controller;

  @override
  Widget build(BuildContext context) {
    final (stateLabel, stateColor) = switch (controller.game.phase) {
      GamePhase.ready => ('대기', muted),
      GamePhase.playing when controller.paused => ('일시정지', amber),
      GamePhase.playing => ('방어 중', mint),
      GamePhase.won => ('릴리스 준비 완료', mint),
      GamePhase.lost => ('릴리스 보류', red),
    };
    final placement = controller.placement;
    final feedback = placement == null
        ? controller.feedback
        : '${laneNames[placement.lane]} 경로에 ${placement.tool.title} 배치';
    final summary = feedback.isEmpty ? controller.game.message : feedback;
    return PanelFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Overline('SECTOR 07 / 릴리스 방어선'),
                    SizedBox(height: 4),
                    Text(
                      '코어를 지켜라',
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
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: controller.game.integrity / GuardGame.initialIntegrity,
              minHeight: 5,
              color: controller.breach ? red : mint,
              backgroundColor: edge,
            ),
          ),
          const SizedBox(height: 10),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('FAULT RIFT  →', style: mutedStyle),
              Text('RELEASE CORE', style: mutedStyle),
            ],
          ),
          const SizedBox(height: 5),
          if (controller.finished) ...[
            Center(
              child: Icon(
                controller.game.phase == GamePhase.won
                    ? Icons.verified
                    : Icons.gpp_bad,
                size: 52,
                color: stateColor,
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                controller.game.phase == GamePhase.won ? '배포 성공' : '방어선 붕괴',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: stateColor,
                ),
              ),
            ),
            Center(
              child: Text(
                'WAVE ${controller.game.wave} / 3   •   CORE ${controller.game.integrity} / 8',
                style: mutedStyle,
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (controller.paused && !controller.finished) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(6),
              margin: const EdgeInsets.only(bottom: 6),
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
            ),
          ],
          for (var lane = 0; lane < 3; lane++) ...[
            ArenaLane(controller: controller, lane: lane),
            const SizedBox(height: 7),
          ],
          Semantics(
            liveRegion: true,
            child: Container(
              key: const Key('status-message'),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: controller.finished
                    ? stateColor.withValues(alpha: .10)
                    : canvasColor,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: controller.finished ? stateColor : edge,
                ),
              ),
              child: Text(
                controller.finished
                    ? '$stateLabel · ${controller.game.message}'
                    : controller.paused && feedback.isEmpty
                    ? '도구를 배치할 수 있어요. 계속을 누르면 플레이가 재개됩니다.'
                    : summary,
                style: TextStyle(
                  color: controller.finished ? stateColor : muted,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
