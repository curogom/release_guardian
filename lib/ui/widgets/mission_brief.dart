import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../../l10n/app_strings.dart';
import '../../state/guard_controller.dart';
import '../theme/arena_style.dart';
import '../theme/guardian_theme.dart';
import 'guardian_sprites.dart';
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
  const TutorialCue({
    super.key,
    required this.step,
    required this.onSkip,
    this.onNext,
    this.stage = GuardStage.firstRelease,
  });

  final TutorialStep step;
  final VoidCallback onSkip;
  final VoidCallback? onNext;
  final GuardStage stage;

  @override
  Widget build(BuildContext context) {
    final strings = GuardianLocale.of(context);
    final showInlineNext =
        onNext != null &&
        (step == TutorialStep.route || step == TutorialStep.tools);
    final roster = Villain.roster(stage);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    strings.tutorialStepTitle(step.index),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: mint,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    strings.tutorialStepGuide(step.index),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: ink,
                      fontSize: 11,
                      height: 1.25,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            if (showInlineNext) ...[
              TacticalButton(
                key: const Key('tutorial-cue-next'),
                tone: TacticalTone.primary,
                onPressed: onNext,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    step == TutorialStep.route
                        ? strings.tutorialNextRoute
                        : strings.tutorialDone,
                  ),
                ),
              ),
              const SizedBox(width: 4),
            ],
            SizedBox(
              width: 72,
              child: TacticalButton(
                key: const Key('tutorial-skip'),
                tone: TacticalTone.ghost,
                onPressed: onSkip,
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(strings.tutorialSkip),
                ),
              ),
            ),
          ],
        ),
        if (step == TutorialStep.tools) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              for (final (index, tool) in GuardTool.values.indexed)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: tool.tint.withValues(alpha: .10),
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                          color: tool.tint.withValues(alpha: .42),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TurretSprite(
                                tool: tool,
                                selected: tool,
                                size: 22,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                strings.toolTitle(tool),
                                style: TextStyle(
                                  color: tool.tint,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 2),
                                child: Icon(
                                  Icons.arrow_forward,
                                  size: 11,
                                  color: muted,
                                ),
                              ),
                              VillainSprite(
                                villain: roster[index],
                                size: 20,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                strings.threatTitle(ThreatKind.values[index]),
                                style: const TextStyle(
                                  color: ink,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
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
          ),
        ],
      ],
    );
  }
}

class WaveStory extends StatelessWidget {
  const WaveStory({super.key, required this.wave, required this.story});

  final int wave;
  final String story;

  @override
  Widget build(BuildContext context) {
    final strings = GuardianLocale.of(context);
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        strings.en
            ? 'Wave $wave · ${strings.waveStory(story)}'
            : '$wave웨이브 · $story',
        key: const Key('wave-story'),
        style: const TextStyle(
          color: mint,
          fontSize: 11,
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
