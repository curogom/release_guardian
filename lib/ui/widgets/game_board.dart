import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../../l10n/app_strings.dart';
import '../../state/guard_controller.dart';
import '../battle_effects.dart';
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
    return SizedBox.expand(
      key: const Key('battle-board'),
      child: LayoutBuilder(
        builder: (context, bounds) {
          if (bounds.biggest.isEmpty) return const SizedBox.shrink();
          final map = LaunchMap(bounds.biggest);
          return Stack(
            fit: StackFit.expand,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTap: onDismiss,
                child: ArenaField(
                  map: map,
                  controller: controller,
                  frame: frame,
                  animate: animate,
                  effects: effects,
                  onTurret: onTurret,
                  hotfixTargeting: hotfixTargeting,
                  selectedLane: selectedLane,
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
