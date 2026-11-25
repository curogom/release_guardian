import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../engine/guard_game.dart';
import '../../state/player_profile.dart';
import '../theme/guardian_theme.dart';
import 'enemy_actor.dart';
import 'tactical_kit.dart';

Future<void> showCodex(
  BuildContext context,
  PlayerProfile profile, {
  required Widget Function() toolGuide,
}) => showDialog<void>(
  context: context,
  builder: (context) => _VillainCodex(profile: profile, toolGuide: toolGuide),
);

class _VillainCodex extends StatefulWidget {
  const _VillainCodex({required this.profile, required this.toolGuide});

  final PlayerProfile profile;
  final Widget Function() toolGuide;

  @override
  State<_VillainCodex> createState() => _VillainCodexState();
}

class _VillainCodexState extends State<_VillainCodex> {
  Villain? _selected;
  bool _showTools = false;

  @override
  Widget build(BuildContext context) {
    final count = Villain.values.where(widget.profile.hasEncountered).length;
    return TacticalOverlayModal(
      title: '버그 도감',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: TacticalButton(
                  key: const Key('codex-villains'),
                  selected: !_showTools,
                  onPressed: () => setState(() => _showTools = false),
                  child: Text('조우 기록 $count/${Villain.values.length}'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: TacticalButton(
                  key: const Key('codex-tools'),
                  selected: _showTools,
                  onPressed: () => setState(() => _showTools = true),
                  child: const Text('상성과 조작'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_showTools)
            widget.toolGuide()
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                'assets/art/villain-concepts.webp',
                height: 105,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                '처음 만나면 이름이, 차단하면 실제 Flutter 이슈가 열립니다.',
                style: mutedStyle,
              ),
            ),
            for (final stage in GuardStage.campaign) ...[
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 4),
                child: Text(
                  stage.title,
                  style: const TextStyle(
                    color: ink,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              for (final villain in Villain.roster(stage)) _card(villain),
            ],
          ],
        ],
      ),
    );
  }

  Widget _card(Villain villain) {
    final seen = widget.profile.hasEncountered(villain);
    final defeated = widget.profile.hasDefeated(villain);
    final expanded = _selected == villain;
    final portrait = CustomPaint(
      size: const Size(40, 36),
      painter: EnemyPainter(
        kind: ThreatKind.regression,
        villain: villain,
        stride: 0,
        hit: false,
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: TacticalPanel(
        padding: const EdgeInsets.all(3),
        selected: expanded,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TacticalButton(
              key: Key('codex-entry-${villain.name}'),
              onPressed: () =>
                  setState(() => _selected = expanded ? null : villain),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              child: Row(
                children: [
                  if (seen)
                    portrait
                  else
                    ColorFiltered(
                      colorFilter: const ColorFilter.mode(
                        muted,
                        BlendMode.srcIn,
                      ),
                      child: portrait,
                    ),
                  const SizedBox(width: 7),
                  Expanded(child: Text(seen ? villain.title : '미조우')),
                  Icon(
                    expanded
                        ? Icons.expand_less
                        : defeated
                        ? Icons.task_alt
                        : Icons.expand_more,
                    size: 17,
                    color: defeated ? mint : muted,
                  ),
                ],
              ),
            ),
            if (expanded)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      defeated
                          ? villain.history
                          : seen
                          ? '전투에서 이 빌런을 차단해 기록을 여세요.'
                          : '작전에서 이 빌런을 만나보세요.',
                      style: const TextStyle(color: muted, fontSize: 12),
                    ),
                    if (defeated) ...[
                      const SizedBox(height: 5),
                      TacticalButton(
                        key: Key('codex-source-${villain.name}'),
                        onPressed: () => _openRecord(villain),
                        child: Text('Flutter 기록 #${villain.record} ↗'),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _openRecord(Villain villain) async {
    var opened = false;
    try {
      opened = await launchUrl(
        villain.source,
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: '_blank',
      );
    } catch (_) {
      // The link remains available for copying through the dialog feedback.
    }
    if (opened || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: SelectableText(villain.source.toString())),
    );
  }
}
