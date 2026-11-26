import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../engine/guard_game.dart';
import '../../l10n/app_strings.dart';
import '../../state/player_profile.dart';
import '../theme/guardian_theme.dart';
import 'guardian_sprites.dart';
import 'tactical_kit.dart';

Future<void> showCodex(
  BuildContext context,
  PlayerProfile profile, {
  required Widget Function(BuildContext context) toolGuide,
}) => showDialog<void>(
  context: context,
  builder: (context) => _VillainCodex(profile: profile, toolGuide: toolGuide),
);

class _VillainCodex extends StatefulWidget {
  const _VillainCodex({required this.profile, required this.toolGuide});

  final PlayerProfile profile;
  final Widget Function(BuildContext context) toolGuide;

  @override
  State<_VillainCodex> createState() => _VillainCodexState();
}

class _VillainCodexState extends State<_VillainCodex> {
  Villain? _selected;
  bool _showTools = false;

  @override
  Widget build(BuildContext context) {
    final strings = GuardianLocale.of(context);
    final count = Villain.values.where(widget.profile.hasEncountered).length;
    return TacticalOverlayModal(
      title: strings.bugCodex,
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
                  child: Text(
                    strings.codexEncountered(count, Villain.values.length),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: TacticalButton(
                  key: const Key('codex-tools'),
                  selected: _showTools,
                  onPressed: () => setState(() => _showTools = true),
                  child: Text(strings.codexMatchupsTab),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_showTools)
            widget.toolGuide(context)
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
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(strings.codexIntro, style: mutedStyle),
            ),
            for (final stage in GuardStage.campaign) ...[
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 4),
                child: Text(
                  strings.stageTitle(stage),
                  style: const TextStyle(
                    color: ink,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              for (final villain in Villain.roster(stage))
                _card(strings, villain),
            ],
          ],
        ],
      ),
    );
  }

  Widget _card(AppStrings strings, Villain villain) {
    final seen = widget.profile.hasEncountered(villain);
    final defeated = widget.profile.hasDefeated(villain);
    final expanded = _selected == villain;
    final portrait = VillainSprite(
      villain: villain,
      size: 38,
      silhouette: !seen,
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
                  portrait,
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      seen ? strings.villainTitle(villain) : strings.undiscovered,
                    ),
                  ),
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
                          ? strings.villainHistory(villain)
                          : seen
                          ? strings.defeatToUnlock
                          : strings.meetToUnlock,
                      style: const TextStyle(color: muted, fontSize: 12),
                    ),
                    if (defeated) ...[
                      const SizedBox(height: 5),
                      TacticalButton(
                        key: Key('codex-source-${villain.name}'),
                        onPressed: () => _openRecord(villain),
                        child: Text(strings.flutterIssueLink(villain.record)),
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
