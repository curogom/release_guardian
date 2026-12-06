import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../../l10n/app_strings.dart';
import '../../state/guard_controller.dart';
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
  Widget build(BuildContext context) {
    final strings = GuardianLocale.of(context);
    final splitHeading =
        compact &&
        wrapCompact &&
        MediaQuery.textScalerOf(context).scale(10) > 10;
    return controller.breach
        ? AnimatedBuilder(
            animation: frame,
            builder: (context, _) => _status(
              strings,
              approachingGate(controller, frame.value),
              splitHeading,
            ),
          )
        : _status(strings, false, splitHeading);
  }

  Widget _status(AppStrings strings, bool approaching, bool splitHeading) {
    final stateColor = switch (controller.game.phase) {
      GamePhase.won => mint,
      GamePhase.lost => red,
      _ => null,
    };
    final placement = controller.placement;
    final feedback = placement == null
        ? strings.translateEngineMessage(controller.feedback)
        : strings.statusDeployed(placement.lane, placement.tool);
    final summary = feedback.isEmpty
        ? strings.translateEngineMessage(controller.game.message)
        : feedback;
    final tutorialHint = switch (controller.tutorial) {
      TutorialStep.route => strings.tutorialStatusHint(0),
      TutorialStep.deploy ||
      TutorialStep.drillReview ||
      TutorialStep.drillSandbox => strings.tutorialStatusHint(
        controller.tutorial!.index,
      ),
      TutorialStep.startWave when controller.game.phase == GamePhase.ready =>
        strings.tutorialStatusHint(2),
      TutorialStep.tools => strings.tutorialStatusHint(3),
      _ => null,
    };
    final message = switch (controller.game.phase) {
      _ when tutorialHint != null && !controller.finished => tutorialHint,
      GamePhase.ready when feedback.isEmpty => strings.statusReady(),
      GamePhase.won => strings.statusReleaseReady(controller.game.message),
      GamePhase.lost => strings.statusReleaseHold(controller.game.message),
      GamePhase.playing when controller.paused && feedback.isEmpty =>
        strings.statusPaused(compact),
      GamePhase.playing when approaching && feedback.isEmpty =>
        strings.statusApproaching,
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
            splitHeading ? message.replaceFirst(': ', ':\n') : message,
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
