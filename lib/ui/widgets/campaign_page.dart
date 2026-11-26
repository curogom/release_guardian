import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../../l10n/app_strings.dart';
import '../theme/guardian_theme.dart';
import 'campus_contours.dart';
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
    this.debrief = false,
  });

  final Widget child;
  final String? title;
  final Color accent;
  final bool center;
  final bool debrief;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: LaunchBackdrop(
      accent: accent,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (debrief)
            RepaintBoundary(
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
                child: const Image(
                  image: AssetImage('assets/art/launch-campus.webp'),
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          if (debrief) const ColoredBox(color: Color(0x9825382b)),
          IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(painter: CampusContoursPainter(accent)),
            ),
          ),
          SafeArea(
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
                            tooltip: GuardianLocale.of(context).en
                                ? 'Back'
                                : '뒤로가기',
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
                      final vertical = bounds.maxHeight < 430 ? 10.0 : inset;
                      return SingleChildScrollView(
                        padding: EdgeInsets.symmetric(
                          horizontal: inset,
                          vertical: vertical,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: center && bounds.maxHeight > vertical * 2
                                ? bounds.maxHeight - vertical * 2
                                : 0,
                          ),
                          child: Align(
                            alignment: center
                                ? Alignment.center
                                : Alignment.topCenter,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 1090),
                              child: SizedBox(
                                width: double.infinity,
                                child: child,
                              ),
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
        ],
      ),
    ),
  );
}
