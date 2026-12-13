import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../../l10n/app_strings.dart';
import '../../state/guard_controller.dart';
import '../theme/guardian_theme.dart';
import 'tactical_kit.dart';

class GameHud extends StatelessWidget {
  const GameHud({
    super.key,
    required this.controller,
    required this.integrity,
    required this.menu,
  });
  final GuardController controller;
  final int integrity;
  final Widget menu;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final game = controller.game;
      final strings = GuardianLocale.of(context);
      final compact = bounds.maxWidth < 585;
      final reduced =
          controller.reduceMotion || MediaQuery.disableAnimationsOf(context);
      final difficulty = strings.difficultyLabel(game.difficulty);
      final stageName = strings.stageTitle(game.stage);
      final title = '$stageName · $difficulty';
      return TacticalPanel(
        key: const Key('battle-hud'),
        padding: EdgeInsets.symmetric(horizontal: compact ? 3 : 7),
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Tooltip(
                  message: title,
                  child: compact
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  stageName,
                                  style: const TextStyle(
                                    color: ink,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(difficulty, style: mutedStyle),
                              ),
                            ),
                          ],
                        )
                      : Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: ink,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                ),
              ),
            ),
            _HudMeter(
              key: const Key('wave'),
              label: strings.waveLabel,
              shortLabel: strings.waveLabel,
              icon: Icons.waves,
              value: game.wave,
              total: game.endless ? null : game.waveCount,
              showTotal: !game.endless,
              compact: compact,
              reduced: reduced,
            ),
            _HudMeter(
              key: const Key('integrity'),
              label: strings.coreIntegrityLabel,
              shortLabel: strings.coreLabel,
              icon: Icons.shield_outlined,
              value: integrity,
              total: game.maxIntegrity,
              compact: compact,
              reduced: reduced,
              accent: integrity <= 2 ? red : tacticalAccent,
            ),
            _HudMeter(
              key: const Key('credits'),
              label: strings.creditsLabel,
              shortLabel: strings.creditsLabel,
              icon: Icons.bolt,
              value: game.credits,
              compact: compact,
              reduced: reduced,
              accent: amber,
            ),
            if (!compact) const SizedBox(width: 8),
            TacticalButton(
              key: const Key('battle-speed'),
              tooltip: strings.battleSpeed,
              onPressed: controller.toggleSpeed,
              selected: controller.speed.multiplier == 2,
              child: FittedBox(child: Text('${controller.speed.multiplier}x')),
            ),
            menu,
          ],
        ),
      );
    },
  );
}

class _HudMeter extends StatelessWidget {
  const _HudMeter({
    super.key,
    required this.label,
    required this.shortLabel,
    required this.icon,
    required this.value,
    required this.compact,
    required this.reduced,
    this.total,
    this.showTotal = false,
    this.accent = tacticalAccent,
  });

  final String label;
  final String shortLabel;
  final IconData icon;
  final int value;
  final int? total;
  final bool showTotal;
  final bool compact;
  final bool reduced;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final fraction = showTotal ? '$value/$total' : '$value';
    return Tooltip(
      message: total == null ? '$label $value' : '$label $value / $total',
      child: SizedBox(
        width: compact ? (total == null ? 42 : 49) : 90,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: FittedBox(
                  child: Row(
                    children: [
                      Icon(icon, color: accent, size: 13),
                      if (!compact) ...[
                        const SizedBox(width: 3),
                        Text(shortLabel, style: mutedStyle),
                      ],
                      const SizedBox(width: 3),
                      Text(
                        fraction,
                        style: TextStyle(
                          fontSize: 12,
                          color: accent,
                          fontWeight: FontWeight.w900,
                          fontFeatures: tacticalNumbers,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (total case final count?) ...[
                const SizedBox(height: 2),
                TacticalSegmentBar(
                  value: value,
                  total: count,
                  accent: accent,
                  reduced: reduced,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Reserve the same strip during the preview and the fight, keeping the map still.
class BossMeter extends StatelessWidget {
  const BossMeter({super.key, required this.game});
  final GuardGame game;

  @override
  Widget build(BuildContext context) {
    final s = GuardianLocale.of(context);
    final boss = game.activeBoss;
    final spawn = game.currentWave.threats[game.currentWave.bossIndex!];
    return SizedBox(
      height: 25,
      child: TacticalPanel(
        key: const Key('boss-health'),
        accent: red,
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        child: Row(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                s.bossLabel,
                style: const TextStyle(
                  color: red,
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 9),
            if (boss == null)
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${s.laneName(spawn.lane)} · ${s.threatTitle(spawn.fault)}',
                    style: const TextStyle(color: ink, fontSize: 12),
                  ),
                ),
              )
            else ...[
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    height: 7,
                    child: ColoredBox(
                      color: edge,
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: boss.health / boss.maxHealth,
                        child: const ColoredBox(color: red),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 9),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${boss.health}/${boss.maxHealth}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: ink,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
