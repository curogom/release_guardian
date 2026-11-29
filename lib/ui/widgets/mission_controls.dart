import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../../l10n/app_strings.dart';
import '../../state/guard_controller.dart';
import '../theme/guardian_theme.dart';
import 'tactical_kit.dart';

class MissionActions extends StatelessWidget {
  const MissionActions({super.key, required this.controller});

  final GuardController controller;

  @override
  Widget build(BuildContext context) => TacticalButton(
    key: const Key('stage-menu'),
    tooltip: GuardianLocale.of(context).stageSelectTitle,
    onPressed: () => _showStages(context),
    child: const Icon(Icons.map_outlined, size: 16),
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
      controller.resumeAfterDialog();
    }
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
  Widget build(BuildContext context) {
    final strings = GuardianLocale.of(context);
    return TacticalOverlayModal(
      title: strings.stageSelectTitle,
      footer: TacticalButton(
        key: const Key('stage-apply'),
        tone: TacticalTone.primary,
        onPressed: () => Navigator.pop(context, (
          stage: _stage,
          difficulty: _difficulty,
          replay: false,
        )),
        child: Text(strings.en ? 'Start Mission' : '새 작전'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButton<GuardStage>(
            key: const Key('stage-select'),
            isExpanded: true,
            value: _stage,
            items: [
              for (final stage in GuardStage.values)
                DropdownMenuItem(
                  value: stage,
                  child: Text(strings.stageTitle(stage)),
                ),
            ],
            onChanged: (stage) => setState(() => _stage = stage!),
          ),
          Text(strings.stageDescription(_stage), style: mutedStyle),
          const SizedBox(height: 14),
          if (_stage != GuardStage.drill) ...[
            Wrap(
              spacing: 5,
              children: [
                for (final difficulty in GuardDifficulty.values)
                  TacticalButton(
                    selected: _difficulty == difficulty,
                    onPressed: () => setState(() => _difficulty = difficulty),
                    child: Text(strings.difficultyLabel(difficulty)),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _difficulty == GuardDifficulty.hardcore
                  ? (strings.en
                        ? 'Core 6 · Enemy HP +2 · Faster pace'
                        : '무결성 6 · 적 체력 +2 · 적 이동 증가')
                  : (strings.en
                        ? 'Core 8 · Standard HP and speed'
                        : '무결성 8 · 기본 속도와 체력'),
              style: mutedStyle,
            ),
          ],
          if (widget.game.phase == GamePhase.playing) ...[
            const SizedBox(height: 8),
            Text(
              strings.en
                  ? 'Starting a new mission will end the current run.'
                  : '새 작전을 시작하면 이번 판이 종료됩니다.',
              style: mutedStyle,
            ),
          ],
          TacticalButton(
            key: const Key('tutorial-replay'),
            onPressed: () => Navigator.pop(context, (
              stage: GuardStage.firstRelease,
              difficulty: GuardDifficulty.standard,
              replay: true,
            )),
            child: Text(strings.en ? 'Replay Tutorial' : '튜토리얼 다시 보기'),
          ),
        ],
      ),
    );
  }
}
