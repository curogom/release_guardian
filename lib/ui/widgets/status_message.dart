import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../../state/guard_controller.dart';
import '../theme/arena_style.dart';
import '../theme/guardian_theme.dart';
import 'arena_field.dart';
import 'tactical_kit.dart';

class StatusMessage extends StatelessWidget {
  const StatusMessage({
    super.key,
    required this.controller,
    required this.frame,
    this.compact = false,
    this.wrapCompact = false,
  });

  final GuardController controller;
  final Animation<double> frame;
  final bool compact;
  final bool wrapCompact;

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
    final tutorialHint = switch (controller.tutorial) {
      TutorialStep.route => '여섯 진입구에서 중앙 릴리스 본부로 이어지는 세 경로를 확인하세요.',
      TutorialStep.deploy => '테스트 포탑을 고르고 A 길 배치 칸을 누르세요.',
      TutorialStep.startWave when controller.game.phase == GamePhase.ready =>
        '첫 웨이브를 시작해 테스트 포탑이 회귀 오류를 막는 모습을 보세요.',
      TutorialStep.tools =>
        '테스트는 회귀, 리뷰는 판단 오류, 샌드박스는 환경 오류에 강합니다. 통과한 오류는 본부 무결성을 낮춥니다.',
      _ => null,
    };
    final message = switch (controller.game.phase) {
      _ when tutorialHint != null && !controller.finished =>
        controller.tutorial == TutorialStep.deploy && feedback.isNotEmpty
            ? feedback
            : tutorialHint,
      GamePhase.ready when feedback.isEmpty => '포탑을 골라 길 옆에 배치하세요.',
      GamePhase.won ||
      GamePhase.lost => '$stateLabel · ${controller.game.message}',
      GamePhase.playing when controller.paused && feedback.isEmpty =>
        compact ? '계속을 누르면 방어가 재개됩니다.' : '포탑을 배치할 수 있어요. 계속을 누르면 방어가 재개됩니다.',
      GamePhase.playing when approaching && feedback.isEmpty =>
        '몬스터가 본부 문에 접근하고 있어요.',
      _ => summary,
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const Key('status-message'),
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: wrapCompact ? 6 : 10,
          vertical: compact ? 3 : 8,
        ),
        decoration: BoxDecoration(
          color: stateColor?.withValues(alpha: .10) ?? canvasColor,
          border: Border.all(color: stateColor ?? edge),
        ),
        child: Tooltip(
          message: message,
          excludeFromSemantics: true,
          child: Text(
            message,
            key: const Key('status-text'),
            maxLines: compact ? (wrapCompact ? 2 : 1) : null,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: stateColor ?? muted,
              fontSize: wrapCompact ? 10 : 11,
              fontFeatures: tacticalNumbers,
              height: 1.22,
            ),
          ),
        ),
      ),
    );
  }
}
