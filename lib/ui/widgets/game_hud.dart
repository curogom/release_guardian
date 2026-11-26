import 'package:material_ui/material_ui.dart';

import '../../audio/game_audio.dart';
import '../../l10n/app_strings.dart';
import '../../state/guard_controller.dart';
import '../theme/guardian_theme.dart';
import 'tactical_kit.dart';

class GameHud extends StatelessWidget {
  const GameHud({
    super.key,
    required this.controller,
    required this.integrity,
    required this.audio,
    required this.onMute,
    required this.settings,
    this.onBack,
    this.onPause,
  });
  final GuardController controller;
  final int integrity;
  final GameAudio audio;
  final VoidCallback? onMute;
  final Widget settings;
  final VoidCallback? onBack;
  final VoidCallback? onPause;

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
            if (onBack != null)
              TacticalButton(
                key: const Key('battle-back'),
                tooltip: strings.backToStages,
                onPressed: onBack,
                tone: TacticalTone.ghost,
                child: const Icon(Icons.arrow_back, size: 16),
              ),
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
              total: game.waveCount,
              showTotal: true,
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
            if (!compact && onPause != null)
              TacticalButton(
                key: const Key('hud-pause'),
                tooltip: controller.paused
                    ? strings.resumeLabel
                    : strings.pauseLabel,
                onPressed: onPause,
                child: Icon(controller.paused ? Icons.play_arrow : Icons.pause),
              ),
            if (onMute != null)
              ListenableBuilder(
                listenable: audio,
                builder: (context, _) => TacticalButton(
                  key: const Key('battle-mute'),
                  tooltip: audio.mix.muted
                      ? strings.unmuteLabel
                      : strings.muteLabel,
                  selected: audio.mix.muted,
                  onPressed: onMute,
                  padding: const EdgeInsets.all(3),
                  child: Icon(
                    audio.mix.muted
                        ? Icons.volume_off
                        : Icons.volume_up_outlined,
                    size: 16,
                  ),
                ),
              ),
            settings,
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
        width: compact ? (total == null ? 26 : 32) : 90,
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
