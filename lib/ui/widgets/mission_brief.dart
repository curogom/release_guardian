import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../../l10n/app_strings.dart';
import '../theme/guardian_theme.dart';

class WaveStory extends StatelessWidget {
  const WaveStory({super.key, required this.wave, required this.story});

  final int wave;
  final String story;

  @override
  Widget build(BuildContext context) {
    final strings = GuardianLocale.of(context);
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.center,
      child: Text(
        strings.en
            ? 'Wave $wave · ${strings.waveStory(story)}'
            : '$wave웨이브 · $story',
        key: const Key('wave-story'),
        style: const TextStyle(
          color: mint,
          fontSize: 14,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class DefenseReportCard extends StatelessWidget {
  const DefenseReportCard({super.key, required this.report});

  final DefenseReport report;

  @override
  Widget build(BuildContext context) {
    final strings = GuardianLocale.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 9, bottom: 8),
      child: Column(
        key: const Key('defense-report'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 4,
            children: [
              if (report.grade case final grade?)
                Text(
                  strings.gradeBadge(grade),
                  style: const TextStyle(
                    color: mint,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              Text(
                strings.scoreText(report.score),
                style: const TextStyle(
                  color: ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
              Text(
                strings.en
                    ? 'Blocked ${report.blocked}'
                    : '차단 ${report.blocked}',
                style: mutedStyle,
              ),
              Text(
                strings.en
                    ? 'Spent ${report.spent} cr'
                    : '소비 ${report.spent} 크레딧',
                style: mutedStyle,
              ),
            ],
          ),
          if (report.finalLeaks.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              strings.lastBreach(
                report.finalLeaks
                    .map(
                      (leak) =>
                          '${strings.laneName(leak.lane)} / ${strings.villainTitle(leak.target.villain)}',
                    )
                    .join(' · '),
              ),
              style: const TextStyle(fontSize: 11, color: red),
            ),
          ],
        ],
      ),
    );
  }
}
