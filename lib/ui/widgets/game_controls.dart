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
    required this.onDismiss,
    required this.hotfixTargeting,
    required this.side,
    this.selectedLane,
    this.menu,
    this.dualPane = false,
    this.tabletop = false,
  });

  final GuardController controller;
  final Animation<double> frame;
  final VoidCallback onHotfix;
  final VoidCallback onPrimary;
  final VoidCallback onDismiss;
  final bool hotfixTargeting;
  final int? selectedLane;
  final Widget? menu;
  final bool side;
  final bool dualPane;
  final bool tabletop;

  @override
  Widget build(BuildContext context) {
    final strings = GuardianLocale.of(context);
    final game = controller.game;
    final rail = side || dualPane;
    final lesson = controller.visibleTutorial;
    final running = game.phase == GamePhase.playing && !controller.paused;
    final lane = selectedLane;
    final canProceed =
        game.finished ||
        game.phase == GamePhase.ready &&
            (controller.canStart || lesson == TutorialStep.route) ||
        controller.paused && !controller.tutorialBlocksResume;
    final status = StatusMessage(
      controller: controller,
      frame: frame,
      targeting: hotfixTargeting,
    );
    final primary = _PrimaryAction(controller: controller, action: onPrimary);
    final skip = TacticalButton(
      key: const Key('tutorial-skip'),
      onPressed: controller.skipTutorial,
      tone: TacticalTone.ghost,
      child: Text(strings.tutorialSkip),
    );
    final hotfix = _HotfixButton(
      controller: controller,
      onPressed: onHotfix,
      targeting: hotfixTargeting,
    );
    Widget content;
    if (menu != null) {
      content = _Bands(
        rail: rail,
        top: FittedBox(fit: BoxFit.scaleDown, child: menu),
        bottom: controller.paused && !controller.tutorialBlocksResume
            ? primary
            : TacticalButton(
                onPressed: onDismiss,
                child: Text(strings.closeLabel),
              ),
      );
    } else if (lane != null && !game.finished) {
      content = _LanePanel(
        key: ValueKey((controller.runId, lane)),
        lane: lane,
        controller: controller,
        rail: rail,
        onDismiss: onDismiss,
      );
    } else if (running) {
      final wave = game.currentWave;
      final progress = game.resolvedThisWave;
      content = _Bands(
        rail: rail,
        top: status,
        bottom: _Actions(
          rail: rail,
          children: [
            if (!hotfixTargeting)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          strings.en
                              ? 'Wave progress  $progress / ${wave.threats.length}'
                              : '웨이브 진행  $progress / ${wave.threats.length}',
                          style: mutedStyle,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: SizedBox(
                        height: 6,
                        child: ColoredBox(
                          color: edge,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: wave.threats.isEmpty
                                  ? 0
                                  : progress / wave.threats.length,
                              child: const ColoredBox(color: mint),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (game.tactical) hotfix,
          ],
        ),
      );
    } else if (lesson != null && !canProceed) {
      content = rail
          ? _Bands(
              rail: true,
              top: status,
              bottom: Center(child: skip),
            )
          : Row(
              children: [
                Expanded(child: status),
                const SizedBox(width: 6),
                skip,
              ],
            );
    } else {
      content = _Bands(
        rail: rail,
        top: status,
        bottom: _Actions(
          rail: rail,
          children: [if (lesson != null) skip, if (canProceed) primary],
        ),
      );
    }
    // Keep the map geometry stable while changing tools mid-flight.
    return SizedBox(
      height: rail || tabletop ? null : 108,
      child: TacticalPanel(
        key: const Key('quick-controls'),
        padding: const EdgeInsets.all(6),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 690,
              maxHeight: rail ? 310 : 96,
            ),
            child: content,
          ),
        ),
      ),
    );
  }
}

class _Bands extends StatelessWidget {
  const _Bands({required this.rail, required this.top, required this.bottom});
  final bool rail;
  final Widget top;
  final Widget bottom;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(child: top),
      const SizedBox(height: 4),
      Expanded(flex: rail ? 3 : 1, child: bottom),
    ],
  );
}

class _Actions extends StatelessWidget {
  const _Actions({required this.rail, required this.children});
  final bool rail;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Flex(
    direction: rail ? Axis.vertical : Axis.horizontal,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, child) in children.indexed) ...[
        if (i > 0) const SizedBox(width: 5, height: 5),
        Expanded(
          child: rail
              ? Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: double.infinity,
                      maxHeight: 62,
                    ),
                    child: child,
                  ),
                )
              : child,
        ),
      ],
    ],
  );
}

class _LanePanel extends StatefulWidget {
  const _LanePanel({
    required super.key,
    required this.controller,
    required this.lane,
    required this.rail,
    required this.onDismiss,
  });
  final GuardController controller;
  final int lane;
  final bool rail;
  final VoidCallback onDismiss;

  @override
  State<_LanePanel> createState() => _LanePanelState();
}

class _LanePanelState extends State<_LanePanel> {
  bool managing = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final lane = widget.lane;
    final g = c.game;
    final s = GuardianLocale.of(context);
    final turret = g.defenseAt(lane);
    final lesson = c.visibleTutorial;
    final target = lesson?.placement?.tool;
    final kind = c.nextKind(lane);
    final recommended =
        target ?? (kind == null ? null : AppStrings.counterTool(kind));
    final title = s.laneName(lane);
    final close = TacticalButton(
      key: const Key('close-turret'),
      onPressed: widget.onDismiss,
      tooltip: s.closeLabel,
      child: const Icon(Icons.close),
    );
    String heading;
    String detail;
    List<Widget> actions;
    if (turret == null || managing || !g.tactical) {
      final refund = g.tactical ? turret?.refund ?? 0 : 0;
      heading = turret == null
          ? title
          : '$title · ${s.toolTitle(turret.tool)} Lv.${turret.level}';
      detail = recommended == turret?.tool && turret != null
          ? (s.en ? 'Already counters the next bug' : '다음 적에 강한 포탑입니다')
          : recommended == null
          ? (s.en ? 'Select a turret' : '포탑 선택')
          : '${s.threatTitle(AppStrings.counterTarget(recommended))}  →  ${s.toolTitle(recommended)} ${s.recommendedTag}';
      actions = [
        for (final tool in GuardTool.values)
          if (tool != turret?.tool)
            _ToolCard(
              tool: tool,
              cost: tool.cost - refund,
              swap: turret != null,
              recommended: recommended == tool,
              buy:
                  (target == null || target == tool) &&
                      g.credits + refund >= tool.cost
                  ? () {
                      c.select(tool);
                      c.deploy(lane);
                      if (g.defenseAt(lane)?.tool == tool) widget.onDismiss();
                    }
                  : null,
            ),
        if (turret != null && g.tactical)
          TacticalButton(
            key: const Key('retire'),
            tone: TacticalTone.danger,
            onPressed: () {
              c.retire(lane);
              widget.onDismiss();
            },
            child: FittedBox(child: Text('${s.retireLabel} +${turret.refund}')),
          ),
      ];
    } else {
      final cost = turret.upgradeCost;
      final weak = turret.damageAgainst(AppStrings.counterTarget(turret.tool));
      String delta(int value) =>
          cost == null ? '$value' : '$value→${value + 1}';
      heading =
          '${"ABC"[lane]} · ${s.toolTitle(turret.tool)} Lv.${turret.level}';
      detail =
          '${s.threatTitle(AppStrings.counterTarget(turret.tool))} ${delta(weak)}   ·   ${s.en ? "Other" : "기타"} ${delta(turret.level)}';
      actions = [
        TacticalButton(
          key: const Key('upgrade'),
          tone: TacticalTone.primary,
          accent: turret.tool.tint,
          onPressed: cost != null && g.credits >= cost
              ? () {
                  c.upgrade(lane);
                  if (lesson == TutorialStep.tools) widget.onDismiss();
                }
              : null,
          child: FittedBox(
            child: Text(
              cost == null ? s.maxLevelLabel : '${s.upgradeLabel} −$cost',
            ),
          ),
        ),
        if (lesson != TutorialStep.tools)
          TacticalButton(
            key: const Key('manage-turret'),
            tone: TacticalTone.ghost,
            onPressed: () => setState(() => managing = true),
            child: FittedBox(child: Text(s.en ? 'Swap / Sell' : '교체 · 철거')),
          ),
      ];
    }
    return _Bands(
      rail: widget.rail,
      top: Row(
        key: const Key('lane-panel'),
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    heading,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: ink,
                    ),
                  ),
                  Text(
                    detail,
                    style: TextStyle(
                      fontSize: 13,
                      color: turret?.tool.tint ?? recommended?.tint ?? muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          close,
        ],
      ),
      bottom: _Actions(rail: widget.rail, children: actions),
    );
  }
}

class _ToolCard extends StatelessWidget {
  const _ToolCard({
    required this.tool,
    required this.cost,
    required this.swap,
    required this.recommended,
    required this.buy,
  });
  final GuardTool tool;
  final int cost;
  final bool swap;
  final bool recommended;
  final VoidCallback? buy;
  @override
  Widget build(BuildContext context) {
    final s = GuardianLocale.of(context);
    final kind = AppStrings.counterTarget(tool);
    return TacticalButton(
      key: Key(swap ? 'swap-${tool.name}' : tool.keyName),
      onPressed: buy,
      accent: tool.tint,
      selected: recommended,
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
      child: Semantics(
        label: swap ? s.swapLabel(tool, cost) : s.toolTooltip(tool),
        excludeSemantics: true,
        child: Row(
          children: [
            TurretSprite(tool: tool, selected: tool, size: 30),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text(s.toolTitle(tool)),
                        const Icon(Icons.bolt, size: 12),
                        Text(
                          cost < 0
                              ? '+${-cost}'
                              : swap
                              ? '−$cost'
                              : '$cost',
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Icon(kind.counterIcon, size: 11, color: tool.tint),
                        Text(
                          s.threatTitle(kind),
                          style: TextStyle(fontSize: 11, color: tool.tint),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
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
                Icon(targeting ? Icons.close : Icons.bolt, size: 16),
                Text(
                  targeting
                      ? (strings.en ? 'Cancel hotfix' : '핫픽스 취소')
                      : cooldown > 0
                      ? strings.hotfixCharging(seconds)
                      : '${strings.hotfixLabel} ${GuardGame.hotfixCost}',
                  semanticsLabel: targeting || cooldown > 0
                      ? null
                      : '${strings.hotfixTooltip(game.tactical)} · ${GuardGame.hotfixCost}',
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
        controller.visibleTutorial == TutorialStep.startWave &&
        controller.canStart;
    final (key, label, icon) = switch (controller.visibleTutorial) {
      _ when controller.finished => (
        'finished',
        strings.retryLabel,
        Icons.restart_alt,
      ),
      TutorialStep.route => (
        'tutorial-next',
        strings.tutorialNextRoute,
        Icons.arrow_forward,
      ),
      _ when controller.canStart => (
        'start',
        strings.startLabel,
        Icons.play_arrow,
      ),
      _ => ('pause', strings.resumeLabel, Icons.play_arrow),
    };
    return TacticalButton(
      key: Key(key),
      accent: highlightStart ? amber : tacticalAccent,
      onPressed: action,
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
