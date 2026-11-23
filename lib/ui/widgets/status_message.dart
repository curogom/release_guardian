import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../../state/guard_controller.dart';
import '../theme/arena_style.dart';
import '../theme/guardian_theme.dart';
import 'arena_field.dart';

class StatusMessage extends StatelessWidget {
  const StatusMessage({
    super.key,
    required this.controller,
    required this.frame,
    this.compact = false,
  });

  final GuardController controller;
  final Animation<double> frame;
  final bool compact;

  @override
  Widget build(BuildContext context) => controller.breach
      ? AnimatedBuilder(
          animation: frame,
          builder: (context, _) =>
              _status(approachingGate(controller, frame.value)),
        )
      : _status(false);

  Widget _status(bool approaching) {
    final (stateLabel, stateColor) = switch (controller.game.phase) {
      GamePhase.won => ('릴리스 준비 완료', mint),
      GamePhase.lost => ('릴리스 보류', red),
      _ => ('', null),
    };
    final placement = controller.placement;
    final feedback = placement == null
        ? controller.feedback
        : '${laneNames[placement.lane]} 경로에 ${placement.tool.title} 배치';
    final summary = feedback.isEmpty ? controller.game.message : feedback;
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const Key('status-message'),
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: 10,
          vertical: compact ? 6 : 8,
        ),
        decoration: BoxDecoration(
          color: stateColor?.withValues(alpha: .10) ?? canvasColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: stateColor ?? edge),
        ),
        child: Text(switch (controller.game.phase) {
          GamePhase.ready when feedback.isEmpty => '포탑을 골라 길 옆에 배치하세요.',
          GamePhase.won ||
          GamePhase.lost => '$stateLabel · ${controller.game.message}',
          GamePhase.playing when controller.paused && feedback.isEmpty =>
            compact
                ? '계속을 누르면 방어가 재개됩니다.'
                : '포탑을 배치할 수 있어요. 계속을 누르면 방어가 재개됩니다.',
          GamePhase.playing when approaching && feedback.isEmpty =>
            '몬스터가 본부 문에 접근하고 있어요.',
          _ => summary,
        }, style: TextStyle(color: stateColor ?? muted, fontSize: 12)),
      ),
    );
  }
}
