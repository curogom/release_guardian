import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../../l10n/app_strings.dart';
import '../../state/guard_controller.dart';
import '../theme/arena_style.dart';
import '../theme/guardian_theme.dart';
import 'guardian_sprites.dart';
import 'status_message.dart';
import 'tactical_kit.dart';

class CommandDock extends StatelessWidget {
  const CommandDock({
    super.key,
    required this.controller,
    required this.frame,
    required this.onHotfix,
    required this.onPrimary,
    required this.onRestart,
    required this.hotfixTargeting,
    required this.side,
    this.dualPane = false,
    this.tabletop = false,
  });

  final GuardController controller;
  final Animation<double> frame;
  final VoidCallback onHotfix;
  final VoidCallback onPrimary;
  final VoidCallback onRestart;
  final bool hotfixTargeting;
  final bool side;
  final bool dualPane;
  final bool tabletop;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final wide = bounds.maxWidth >= 760;
      final largeCard =
          wide || dualPane || (tabletop && bounds.maxHeight >= 220);
      final shortRail =
          side && !dualPane && !tabletop && bounds.maxHeight < 285;
      final tools = [
        for (final (index, tool) in GuardTool.values.indexed)
          _ToolCard(
            controller: controller,
            tool: tool,
            shortcut: wide || dualPane ? index + 1 : null,
            large: largeCard,
            textOnly: shortRail,
          ),
      ];
      final primary = _PrimaryAction(controller: controller, action: onPrimary);
      final restart = TacticalButton(
        key: const Key('restart'),
        tooltip: GuardianLocale.of(context).restartTooltip,
        onPressed: onRestart,
        tone: TacticalTone.ghost,
        child: const Icon(Icons.restart_alt),
      );
      final hotfix = _HotfixButton(
        controller: controller,
        onPressed: onHotfix,
        targeting: hotfixTargeting,
      );
      final status = StatusMessage(
        controller: controller,
        frame: frame,
        compact: !dualPane && !tabletop,
        wrapCompact: side || dualPane || tabletop,
      );
      if (dualPane) {
        return TacticalPanel(
          key: const Key('quick-controls'),
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              status,
              const SizedBox(height: 8),
              _FoldableCounterStrip(stage: controller.game.stage),
              const SizedBox(height: 8),
              for (final tool in tools)
                Padding(padding: const EdgeInsets.only(bottom: 6), child: tool),
              const Spacer(),
              hotfix,
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(child: primary),
                  const SizedBox(width: 6),
                  restart,
                ],
              ),
            ],
          ),
        );
      }
      if (tabletop) {
        return TacticalPanel(
          key: const Key('quick-controls'),
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              status,
              const SizedBox(height: 8),
              _FoldableCounterStrip(stage: controller.game.stage),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final tool in tools)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: tool,
                      ),
                    ),
                ],
              ),
              const Spacer(),
              Row(
                children: [
                  Expanded(child: hotfix),
                  const SizedBox(width: 8),
                  Expanded(flex: 2, child: primary),
                  const SizedBox(width: 6),
                  restart,
                ],
              ),
            ],
          ),
        );
      }
      return TacticalPanel(
        key: const Key('quick-controls'),
        padding: const EdgeInsets.all(6),
        child: side
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  status,
                  const SizedBox(height: 4),
                  if (shortRail) ...[
                    for (final pair in [
                      [tools[0], tools[1]],
                      [tools[2], hotfix],
                    ])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            Expanded(child: pair.first),
                            const SizedBox(width: 4),
                            Expanded(child: pair.last),
                          ],
                        ),
                      ),
                  ] else ...[
                    for (final tool in tools)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: tool,
                      ),
                    hotfix,
                  ],
                  const Spacer(),
                  Row(
                    children: [
                      Expanded(child: primary),
                      const SizedBox(width: 4),
                      restart,
                    ],
                  ),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  status,
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      for (final tool in tools)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: tool,
                          ),
                        ),
                      if (wide) ...[
                        const SizedBox(width: 10),
                        SizedBox(width: 142, child: hotfix),
                        const SizedBox(width: 5),
                        SizedBox(width: 146, child: primary),
                        const SizedBox(width: 5),
                        restart,
                      ],
                    ],
                  ),
                  if (!wide) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(child: hotfix),
                        const SizedBox(width: 5),
                        Expanded(child: primary),
                        const SizedBox(width: 5),
                        restart,
                      ],
                    ),
                  ],
                ],
              ),
      );
    },
  );
}

class _ToolCard extends StatelessWidget {
  const _ToolCard({
    required this.controller,
    required this.tool,
    required this.large,
    required this.textOnly,
    this.shortcut,
  });
  final GuardController controller;
  final GuardTool tool;
  final bool large;
  final bool textOnly;
  final int? shortcut;

  @override
  Widget build(BuildContext context) {
    final strings = GuardianLocale.of(context);
    final selected = controller.selected == tool;
    final targetKind = AppStrings.counterTarget(tool);
    final target = strings.threatTitle(targetKind);
    return Transform.translate(
      offset: Offset(
        0,
        selected &&
                !controller.reduceMotion &&
                !MediaQuery.disableAnimationsOf(context)
            ? -2
            : 0,
      ),
      child: TacticalButton(
        key: Key(tool.keyName),
        onPressed: controller.finished ? null : () => controller.select(tool),
        tooltip: strings.toolTooltip(tool),
        accent: tool.tint,
        selected: selected,
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        child: SizedBox(
          height: large ? 72 : 40,
          child: Row(
            children: [
              if (!textOnly) ...[
                SizedBox(
                  width: large ? 54 : 30,
                  height: large ? 50 : 32,
                  child: Center(
                    child: TurretSprite(
                      tool: tool,
                      selected: tool,
                      size: large ? 48 : 30,
                    ),
                  ),
                ),
                const SizedBox(width: 3),
              ],
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        children: [
                          Text(strings.toolTitle(tool)),
                          const SizedBox(width: 3),
                          const Icon(Icons.bolt, size: 11),
                          Text('${tool.cost}'),
                        ],
                      ),
                    ),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          children: [
                            Icon(
                              targetKind.counterIcon,
                              size: 11,
                              color: tool.tint,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              target,
                              style: TextStyle(
                                color: tool.tint,
                                fontSize: large ? 12 : 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (shortcut != null)
                Align(
                  alignment: Alignment.topRight,
                  child: Text('[$shortcut]', style: mutedStyle),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HotfixButton extends StatelessWidget {
  const _HotfixButton({
    required this.controller,
    required this.onPressed,
    required this.targeting,
  });
  final GuardController controller;
  final VoidCallback onPressed;
  final bool targeting;

  @override
  Widget build(BuildContext context) {
    final strings = GuardianLocale.of(context);
    final game = controller.game;
    final cooldown = game.hotfixCooldown;
    final seconds =
        (cooldown *
                controller.speed.scale(GuardGame.tickDuration).inMilliseconds /
                1000)
            .ceil();
    final ready = Iterable<int>.generate(GuardGame.laneCount)
        .any(game.canHotfix);
    return TacticalButton(
      key: const Key('hotfix'),
      selected: targeting,
      tooltip: strings.hotfixTooltip(game.tactical),
      accent: amber,
      onPressed: ready || targeting ? onPressed : null,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.bolt, size: 16),
                Text(
                  cooldown > 0
                      ? strings.hotfixCharging(seconds)
                      : '${strings.hotfixLabel} ${GuardGame.hotfixCost}',
                ),
              ],
            ),
          ),
          if (cooldown > 0)
            SizedBox(
              width: 76,
              child: TacticalSegmentBar(
                value: ((20 - cooldown) / 4).floor(),
                total: 5,
                accent: amber,
                reduced: controller.reduceMotion,
              ),
            ),
        ],
      ),
    );
  }
}

class _PrimaryAction extends StatelessWidget {
  const _PrimaryAction({required this.controller, required this.action});
  final GuardController controller;
  final VoidCallback action;

  @override
  Widget build(BuildContext context) {
    final strings = GuardianLocale.of(context);
    final highlightStart =
        controller.tutorial == TutorialStep.startWave && controller.canStart;
    final (key, label, icon, enabled) = switch (controller.tutorial) {
      _ when controller.finished => (
        'finished',
        strings.retryLabel,
        Icons.restart_alt,
        true,
      ),
      TutorialStep.route => (
        'tutorial-next',
        strings.tutorialNextRoute,
        Icons.arrow_forward,
        true,
      ),
      final step? when step.placement != null => (
        'start',
        strings.tutorialWaitDeploy(step.placement!.lane),
        Icons.place_outlined,
        false,
      ),
      TutorialStep.tools => (
        'tutorial-upgrade',
        strings.tutorialUpgrade,
        Icons.upgrade,
        true,
      ),
      _ when controller.canStart => (
        'start',
        strings.startLabel,
        Icons.play_arrow,
        true,
      ),
      _ => (
        'pause',
        controller.paused ? strings.resumeLabel : strings.pauseLabel,
        controller.paused ? Icons.play_arrow : Icons.pause,
        true,
      ),
    };
    return TacticalButton(
      key: Key(key),
      tooltip: label,
      accent: highlightStart ? amber : tacticalAccent,
      onPressed: enabled ? action : null,
      tone: TacticalTone.primary,
      padding: const EdgeInsets.all(4),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [Icon(icon), const SizedBox(width: 3), Text(label)],
        ),
      ),
    );
  }
}

class _FoldableCounterStrip extends StatelessWidget {
  const _FoldableCounterStrip({required this.stage});

  final GuardStage stage;

  @override
  Widget build(BuildContext context) {
    final strings = GuardianLocale.of(context);
    final roster = Villain.roster(stage);
    return Row(
      children: [
        for (final (index, tool) in GuardTool.values.indexed)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: tool.tint.withValues(alpha: .09),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: tool.tint.withValues(alpha: .35)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 4,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TurretSprite(tool: tool, selected: tool, size: 22),
                        const SizedBox(width: 3),
                        const Icon(Icons.arrow_forward, size: 11, color: muted),
                        const SizedBox(width: 3),
                        VillainSprite(villain: roster[index], size: 22),
                        const SizedBox(width: 3),
                        Text(
                          strings.threatTitle(ThreatKind.values[index]),
                          style: const TextStyle(
                            color: ink,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
