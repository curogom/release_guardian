import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../theme/guardian_theme.dart';
import 'tactical_kit.dart';

extension DifficultyLabel on GuardDifficulty {
  String get label => this == GuardDifficulty.standard ? '표준' : '하드코어';
}

class CampaignPage extends StatelessWidget {
  const CampaignPage({
    super.key,
    required this.child,
    this.title,
    this.accent = tacticalAccent,
    this.center = false,
  });

  final Widget child;
  final String? title;
  final Color accent;
  final bool center;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: LaunchBackdrop(
      accent: accent,
      child: SafeArea(
        child: Column(
          children: [
            if (title case final heading?)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 5, 8, 0),
                child: TacticalPanel(
                  accent: accent,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 3,
                  ),
                  child: Row(
                    children: [
                      TacticalButton(
                        key: const Key('campaign-back'),
                        tone: TacticalTone.ghost,
                        tooltip: '뒤로가기',
                        onPressed: () => Navigator.maybePop(context),
                        child: const Icon(Icons.arrow_back),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          heading,
                          style: const TextStyle(
                            color: ink,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final inset = bounds.maxWidth < 600 ? 12.0 : 28.0;
                  return SingleChildScrollView(
                    padding: EdgeInsets.all(inset),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: center && bounds.maxHeight > inset * 2
                            ? bounds.maxHeight - inset * 2
                            : 0,
                      ),
                      child: Align(
                        alignment: center
                            ? Alignment.center
                            : Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1090),
                          child: SizedBox(width: double.infinity, child: child),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
