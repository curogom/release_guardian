import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../../state/guard_controller.dart';
import '../theme/arena_style.dart';
import '../theme/guardian_theme.dart';
import 'battlefield_art.dart';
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
  });

  final GuardController controller;
  final Animation<double> frame;
  final VoidCallback onHotfix;
  final VoidCallback onPrimary;
  final VoidCallback onRestart;
  final bool hotfixTargeting;
  final bool side;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final wide = bounds.maxWidth >= 760;
      final tools = [
        for (final (index, tool) in GuardTool.values.indexed)
          _ToolCard(
            controller: controller,
            tool: tool,
            shortcut: wide ? index + 1 : null,
            large: wide,
          ),
      ];
      final primary = _PrimaryAction(controller: controller, action: onPrimary);
      final restart = TacticalButton(
        key: const Key('restart'),
        tooltip: '다시 시작',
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
        compact: true,
        wrapCompact: side,
      );
      return TacticalPanel(
        key: const Key('quick-controls'),
        padding: const EdgeInsets.all(6),
        child: side
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  status,
                  const SizedBox(height: 4),
                  if (bounds.maxHeight < 285)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          for (final tool in tools) Expanded(child: tool),
                        ],
                      ),
                    )
                  else
                    for (final tool in tools)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: tool,
                      ),
                  hotfix,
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
    this.shortcut,
  });
  final GuardController controller;
  final GuardTool tool;
  final bool large;
  final int? shortcut;

  @override
  Widget build(BuildContext context) {
    final selected = controller.selected == tool;
    final (target, targetIcon) = switch (tool) {
      GuardTool.test => ('회귀 오류', Icons.bug_report_outlined),
      GuardTool.review => ('판단 오류', Icons.account_tree_outlined),
      GuardTool.sandbox => ('환경 오류', Icons.settings_outlined),
    };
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
        tooltip: '${tool.title} · ${tool.cost} 크레딧 · $target에 강함',
        accent: tool.tint,
        selected: selected,
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        child: SizedBox(
          height: large ? 72 : 40,
          child: Row(
            children: [
              SizedBox(
                width: large ? 54 : 25,
                height: large ? 50 : 32,
                child: FittedBox(
                  child: CustomPaint(
                    size: const Size(50, 48),
                    painter: TurretPainter(tool: tool, selected: tool),
                  ),
                ),
              ),
              const SizedBox(width: 3),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(tool.title),
                    ),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          children: [
                            const Icon(Icons.bolt, size: 12),
                            Text('${tool.cost}'),
                            const SizedBox(width: 4),
                            Icon(targetIcon, size: 12, color: tool.tint),
                            if (large) ...[
                              const SizedBox(width: 4),
                              Text(target, style: mutedStyle),
                            ],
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
      tooltip: game.tactical ? '핫픽스 · 경로 선택' : '핫픽스는 캠페인 작전에서 사용합니다.',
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
                      ? '핫픽스 충전 $seconds초'
                      : '핫픽스 ${GuardGame.hotfixCost}',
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
    final (key, label, icon, enabled) = switch (controller.tutorial) {
      _ when controller.finished => (
        'finished',
        '다시 도전',
        Icons.restart_alt,
        true,
      ),
      TutorialStep.route => (
        'tutorial-next',
        '경로 확인',
        Icons.arrow_forward,
        true,
      ),
      TutorialStep.deploy => ('start', 'A 길에 배치', Icons.place_outlined, false),
      TutorialStep.tools => ('tutorial-next', '설명 마치기', Icons.check, true),
      _ when controller.canStart => ('start', '시작', Icons.play_arrow, true),
      _ => (
        'pause',
        controller.paused ? '계속' : '일시정지',
        controller.paused ? Icons.play_arrow : Icons.pause,
        true,
      ),
    };
    return TacticalButton(
      key: Key(key),
      tooltip: label,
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
