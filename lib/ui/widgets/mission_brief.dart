import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../../state/guard_controller.dart';
import '../theme/arena_style.dart';
import '../theme/guardian_theme.dart';
import 'tactical_kit.dart';

extension TutorialCopy on TutorialStep {
  String get title => switch (this) {
    TutorialStep.route => '1/4 · 경로 확인',
    TutorialStep.deploy => '2/4 · 테스트 배치',
    TutorialStep.startWave => '3/4 · 첫 웨이브',
    TutorialStep.tools => '4/4 · 도구 상성',
  };
}

class TutorialCue extends StatelessWidget {
  const TutorialCue({super.key, required this.step, required this.onSkip});

  final TutorialStep step;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            step.title,
            style: const TextStyle(
              color: mint,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
      SizedBox(
        width: 72,
        child: TacticalButton(
          key: const Key('tutorial-skip'),
          tone: TacticalTone.ghost,
          onPressed: onSkip,
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: const FittedBox(fit: BoxFit.scaleDown, child: Text('건너뛰기')),
        ),
      ),
    ],
  );
}

class WaveStory extends StatelessWidget {
  const WaveStory({super.key, required this.wave, required this.story});

  final int wave;
  final String story;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Text(
      '$wave웨이브 · $story',
      key: const Key('wave-story'),
      style: const TextStyle(
        color: mint,
        fontSize: 11,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

class DefenseReportCard extends StatelessWidget {
  const DefenseReportCard({super.key, required this.report});

  final DefenseReport report;

  @override
  Widget build(BuildContext context) => Padding(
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
                '$grade 등급',
                style: const TextStyle(
                  color: mint,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            Text(
              '${report.score}점',
              style: const TextStyle(
                color: ink,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
            Text('차단 ${report.blocked}', style: mutedStyle),
            Text('소비 ${report.spent} 크레딧', style: mutedStyle),
          ],
        ),
        if (report.finalLeaks.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            '마지막 침입 · ${report.finalLeaks.map((leak) => '${laneNames[leak.lane]} / ${leak.name}').join(' · ')}',
            style: const TextStyle(fontSize: 11, color: red),
          ),
        ],
      ],
    ),
  );
}
