import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../../state/guard_controller.dart';
import '../theme/arena_style.dart';
import '../theme/guardian_theme.dart';

class MissionActions extends StatelessWidget {
  const MissionActions({
    super.key,
    required this.controller,
    required this.compact,
    this.onSettings,
  });

  final GuardController controller;
  final bool compact;
  final VoidCallback? onSettings;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (controller.game.tactical && !controller.finished)
        compact
            ? IconButton(
                key: const Key('tactics'),
                tooltip: '전술 관리',
                onPressed: () => _showTactics(context),
                icon: const Icon(Icons.tune),
              )
            : OutlinedButton.icon(
                key: const Key('tactics'),
                onPressed: () => _showTactics(context),
                icon: const Icon(Icons.tune),
                label: const Text('전술 관리'),
              ),
      if (!compact) const SizedBox(width: 8),
      if (onSettings != null)
        IconButton(
          key: const Key('battle-settings'),
          tooltip: '설정',
          onPressed: onSettings,
          icon: const Icon(Icons.settings_outlined),
        )
      else if (compact)
        IconButton(
          key: const Key('stage-menu'),
          tooltip: '스테이지 선택',
          onPressed: () => _showStages(context),
          icon: const Icon(Icons.map_outlined),
        )
      else
        OutlinedButton.icon(
          key: const Key('stage-menu'),
          onPressed: () => _showStages(context),
          icon: const Icon(Icons.map_outlined),
          label: Text(controller.game.stage.title),
        ),
    ],
  );

  Future<void> _showStages(BuildContext context) async {
    final game = controller.game;
    final resume = _pauseIfRunning();
    final selection =
        await showDialog<
          ({GuardStage stage, GuardDifficulty difficulty, bool replay})
        >(
          context: context,
          builder: (context) => _StageDialog(game: game),
        );
    if (!context.mounted) return;
    if (selection?.replay ?? false) {
      controller.replayTutorial();
    } else if (selection != null) {
      controller.chooseStage(selection.stage, selection.difficulty);
    } else if (resume) {
      controller.togglePause();
    }
  }

  Future<void> _showTactics(BuildContext context) async {
    final resume = _pauseIfRunning();
    await showDialog<void>(
      context: context,
      builder: (context) => _TacticsDialog(controller: controller),
    );
    if (context.mounted && resume) controller.togglePause();
  }

  bool _pauseIfRunning() {
    final running =
        controller.game.phase == GamePhase.playing && !controller.paused;
    if (running) controller.togglePause();
    return running;
  }
}

class _StageDialog extends StatefulWidget {
  const _StageDialog({required this.game});

  final GuardGame game;

  @override
  State<_StageDialog> createState() => _StageDialogState();
}

class _StageDialogState extends State<_StageDialog> {
  late GuardStage _stage = widget.game.stage;
  late GuardDifficulty _difficulty = widget.game.difficulty;

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('스테이지 선택'),
    content: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        DropdownButton<GuardStage>(
          key: const Key('stage-select'),
          isExpanded: true,
          value: _stage,
          items: [
            for (final stage in GuardStage.values)
              DropdownMenuItem(value: stage, child: Text(stage.title)),
          ],
          onChanged: (stage) => setState(() => _stage = stage!),
        ),
        Text(_stage.description, style: mutedStyle),
        const SizedBox(height: 14),
        if (_stage != GuardStage.drill) ...[
          SegmentedButton<GuardDifficulty>(
            segments: const [
              ButtonSegment(value: GuardDifficulty.standard, label: Text('표준')),
              ButtonSegment(
                value: GuardDifficulty.hardcore,
                label: Text('하드코어'),
              ),
            ],
            selected: {_difficulty},
            onSelectionChanged: (values) =>
                setState(() => _difficulty = values.single),
          ),
          const SizedBox(height: 8),
          Text(
            _difficulty == GuardDifficulty.hardcore
                ? '무결성 6 · 적 체력 +2 · 적 이동 증가'
                : '무결성 8 · 기본 속도와 체력',
            style: mutedStyle,
          ),
        ],
        if (widget.game.phase == GamePhase.playing) ...[
          const SizedBox(height: 8),
          const Text('새 작전을 시작하면 이번 판이 종료됩니다.', style: mutedStyle),
        ],
        TextButton(
          key: const Key('tutorial-replay'),
          onPressed: () => Navigator.pop(context, (
            stage: GuardStage.firstRelease,
            difficulty: GuardDifficulty.standard,
            replay: true,
          )),
          child: const Text('튜토리얼 다시 보기'),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('닫기'),
      ),
      FilledButton(
        key: const Key('stage-apply'),
        onPressed: () => Navigator.pop(context, (
          stage: _stage,
          difficulty: _difficulty,
          replay: false,
        )),
        child: const Text('새 작전'),
      ),
    ],
  );
}

class _TacticsDialog extends StatefulWidget {
  const _TacticsDialog({required this.controller});

  final GuardController controller;

  @override
  State<_TacticsDialog> createState() => _TacticsDialogState();
}

class _TacticsDialogState extends State<_TacticsDialog> {
  late int _lane = widget.controller.game.defenses.firstOrNull?.lane ?? 0;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final game = controller.game;
        final turret = game.defenseAt(_lane);
        final upgrade = turret?.upgradeCost;
        final charge =
            (game.hotfixCooldown *
                    controller.speed
                        .scale(GuardGame.tickDuration)
                        .inMilliseconds /
                    1000)
                .ceil();
        return AlertDialog(
          scrollable: true,
          title: const Text('전술 관리'),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(
                    value: 0,
                    label: Text('A', semanticsLabel: 'A 길'),
                  ),
                  ButtonSegment(
                    value: 1,
                    label: Text('B', semanticsLabel: 'B 길'),
                  ),
                  ButtonSegment(
                    value: 2,
                    label: Text('C', semanticsLabel: 'C 길'),
                  ),
                ],
                selected: {_lane},
                onSelectionChanged: (values) =>
                    setState(() => _lane = values.single),
              ),
              const SizedBox(height: 14),
              Text(
                turret == null
                    ? '포탑 미배치'
                    : '${turret.tool.title} Lv.${turret.level}',
              ),
              Text('사용 가능 ${game.credits} 크레딧', style: mutedStyle),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  OutlinedButton(
                    key: const Key('upgrade'),
                    onPressed: upgrade != null && game.credits >= upgrade
                        ? () => controller.upgrade(_lane)
                        : null,
                    child: Text(
                      upgrade != null
                          ? '강화 -$upgrade'
                          : turret == null
                          ? '강화'
                          : '최대 강화',
                    ),
                  ),
                  OutlinedButton(
                    key: const Key('retire'),
                    onPressed: turret == null
                        ? null
                        : () => controller.retire(_lane),
                    child: Text(turret == null ? '철거' : '철거 +${turret.refund}'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton.tonal(
                key: const Key('hotfix'),
                onPressed: game.canHotfix(_lane)
                    ? () => controller.hotfix(_lane)
                    : null,
                child: Text(
                  charge > 0
                      ? '핫픽스 충전 $charge초'
                      : '핫픽스 -${GuardGame.hotfixCost}',
                ),
              ),
              Text(
                '적이 있는 길의 이동 속도를 ${2 ~/ controller.speed.multiplier}초간 절반으로 낮춥니다.',
                style: mutedStyle,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('닫기'),
            ),
          ],
        );
      },
    );
  }
}
