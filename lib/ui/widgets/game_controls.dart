import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../../state/guard_controller.dart';
import '../theme/arena_style.dart';
import '../theme/guardian_theme.dart';
import 'board_chrome.dart';
import 'status_message.dart';

class QuickControls extends StatelessWidget {
  const QuickControls({
    super.key,
    required this.controller,
    required this.frame,
  });
  final GuardController controller;
  final Animation<double> frame;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Container(
      key: const Key('quick-controls'),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: const BoxDecoration(
        color: panel,
        border: Border(top: BorderSide(color: edge)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusMessage(controller: controller, frame: frame, compact: true),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final tool in GuardTool.values)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: OutlinedButton(
                      key: Key(tool.keyName),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        minimumSize: const Size(48, 48),
                        backgroundColor: controller.selected == tool
                            ? tool.tint.withValues(alpha: .16)
                            : Colors.transparent,
                        side: BorderSide(
                          color: controller.selected == tool ? tool.tint : edge,
                        ),
                      ),
                      onPressed: controller.finished
                          ? null
                          : () => controller.select(tool),
                      child: Text(
                        '${tool.title} ${tool.cost}',
                        style: TextStyle(fontSize: 12, color: tool.tint),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(switch (controller.selected) {
            GuardTool.test => '회귀 결함에 강함 · 3 피해',
            GuardTool.review => '판단 결함에 강함 · 3 피해',
            GuardTool.sandbox => '환경 위험에 강함 · 4 피해',
          }, style: TextStyle(color: controller.selected.tint, fontSize: 11)),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: Key(
                    controller.finished
                        ? 'finished'
                        : controller.game.phase == GamePhase.ready
                        ? 'start'
                        : 'pause',
                  ),
                  onPressed: controller.finished
                      ? controller.restart
                      : controller.game.phase == GamePhase.ready
                      ? controller.start
                      : controller.togglePause,
                  icon: Icon(
                    controller.finished
                        ? Icons.restart_alt
                        : controller.game.phase == GamePhase.playing &&
                              !controller.paused
                        ? Icons.pause
                        : Icons.play_arrow,
                  ),
                  label: Text(
                    controller.finished
                        ? '다시 도전'
                        : controller.game.phase == GamePhase.ready
                        ? '시작'
                        : controller.paused
                        ? '계속'
                        : '일시정지',
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                key: const Key('restart'),
                tooltip: '다시 시작',
                onPressed: controller.restart,
                icon: const Icon(Icons.restart_alt),
              ),
              IconButton(
                tooltip: '모션 줄이기',
                isSelected: controller.reduceMotion,
                onPressed: () =>
                    controller.setReducedMotion(!controller.reduceMotion),
                icon: Icon(
                  controller.reduceMotion
                      ? Icons.motion_photos_off
                      : Icons.motion_photos_on,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class DesktopControls extends StatelessWidget {
  const DesktopControls({super.key, required this.controller});
  final GuardController controller;

  @override
  Widget build(BuildContext context) {
    return PanelFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Overline('ARSENAL / 방어 장비'),
          const SizedBox(height: 4),
          const Text(
            '포탑 선택',
            style: TextStyle(
              color: ink,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          const Text('포탑을 고르고 길 옆 배치 칸을 누르세요.', style: mutedStyle),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: controller.selected.tint.withValues(alpha: .08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(
                  controller.selected.icon,
                  color: controller.selected.tint,
                  size: 30,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    switch (controller.selected) {
                      GuardTool.test => '테스트 / 회귀 결함에 3 피해',
                      GuardTool.review => '코드 리뷰 / 판단 결함에 3 피해',
                      GuardTool.sandbox => '샌드박스 / 환경 위험에 4 피해',
                    },
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final tool in GuardTool.values)
                ChoiceChip(
                  key: Key(tool.keyName),
                  label: Wrap(
                    spacing: 4,
                    children: [
                      Text(tool.title),
                      Text(
                        '${tool.cost}',
                        style: const TextStyle(color: amber, fontSize: 11),
                      ),
                    ],
                  ),
                  avatar: Icon(tool.icon, size: 17, color: tool.tint),
                  selected: controller.selected == tool,
                  showCheckmark: false,
                  labelStyle: TextStyle(
                    color: controller.selected == tool ? tool.tint : ink,
                  ),
                  selectedColor: const Color(0xff253d47),
                  side: BorderSide(
                    color: controller.selected == tool ? tool.tint : edge,
                  ),
                  onSelected: controller.finished
                      ? null
                      : (_) => controller.select(tool, clearFeedback: true),
                ),
            ],
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('모션 줄이기', style: TextStyle(fontSize: 12)),
            value: controller.reduceMotion,
            onChanged: controller.setReducedMotion,
          ),
          const SizedBox(height: 9),
          const Text(
            '테스트는 숨은 실패, 리뷰는 그럴듯한 결함, 샌드박스는 실행 위험에 대비합니다.',
            style: mutedStyle,
          ),
          const SizedBox(height: 11),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              if (controller.game.phase == GamePhase.ready)
                FilledButton.icon(
                  key: const Key('start'),
                  onPressed: controller.start,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('시작'),
                ),
              if (controller.game.phase == GamePhase.playing)
                FilledButton.icon(
                  key: const Key('pause'),
                  onPressed: controller.togglePause,
                  icon: Icon(
                    controller.paused ? Icons.play_arrow : Icons.pause,
                  ),
                  label: Text(controller.paused ? '계속' : '일시정지'),
                ),
              OutlinedButton.icon(
                key: const Key('restart'),
                onPressed: controller.restart,
                icon: const Icon(Icons.restart_alt),
                label: const Text('다시 시작'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
