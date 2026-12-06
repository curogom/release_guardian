import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';

import '../engine/guard_game.dart';
import '../l10n/app_strings.dart';
import 'theme/arena_style.dart';
import 'theme/guardian_theme.dart';
import 'widgets/campaign_page.dart';
import 'widgets/tactical_kit.dart';

enum ResultAction { retry, next }

class ResultScreen extends StatelessWidget {
  const ResultScreen({
    super.key,
    required this.game,
    required this.nextStage,
    this.newRecord = false,
    this.reduceMotion = false,
  });

  final GuardGame game;
  final GuardStage? nextStage;
  final bool newRecord;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final strings = GuardianLocale.of(context);
    final report = game.report!;
    final won = game.phase == GamePhase.won;
    final color = won ? game.stage.accent : red;
    final short = MediaQuery.sizeOf(context).height < 520;
    final reduced = reduceMotion || MediaQuery.disableAnimationsOf(context);
    void retry() => Navigator.pop(context, ResultAction.retry);
    final page = CampaignPage(
      title: strings.resultTitle,
      accent: color,
      center: true,
      debrief: true,
      child: Align(
        alignment: Alignment.center,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 890),
          child: TacticalPanel(
            selected: true,
            accent: color,
            padding: EdgeInsets.all(short ? 12 : 16),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: reduced ? 1 : 0, end: 1),
              duration: reduced
                  ? Duration.zero
                  : const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              builder: (context, progress, _) => LayoutBuilder(
                builder: (context, bounds) {
                  final compact = bounds.maxWidth < 550;
                  final stamp = _ResultStamp(
                    color: color,
                    grade: report.grade,
                    compact: compact,
                    short: short,
                    progress: progress,
                  );
                  final headline = Column(
                    crossAxisAlignment: compact
                        ? CrossAxisAlignment.center
                        : CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        won ? strings.victoryHeadline : strings.defeatHeadline,
                        textAlign: compact ? TextAlign.center : TextAlign.start,
                        style: TextStyle(
                          color: color,
                          fontSize: compact || short ? 26 : 39,
                          fontWeight: FontWeight.w900,
                          height: 1.14,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${strings.stageTitle(game.stage)} · ${strings.difficultyLabel(game.difficulty)}',
                        style: const TextStyle(
                          color: ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${strings.waveLabel} ${game.wave}/${game.waveCount}',
                        style: const TextStyle(
                          color: muted,
                          fontFeatures: tacticalNumbers,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Semantics(
                        label: strings.en
                            ? 'Score ${report.score} pts'
                            : '점수 ${report.score}점',
                        excludeSemantics: true,
                        child: Text(
                          strings.scoreText((report.score * progress).round()),
                          key: const Key('animated-score'),
                          style: const TextStyle(
                            color: ink,
                            fontSize: 28,
                            fontFeatures: tacticalNumbers,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      if (newRecord)
                        const TacticalPanel(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          selected: true,
                          accent: amber,
                          child: Text(
                            'NEW RECORD',
                            style: TextStyle(
                              color: amber,
                              fontWeight: FontWeight.w900,
                              fontSize: 10,
                            ),
                          ),
                        ),
                    ],
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (compact)
                        Column(
                          children: [
                            stamp,
                            const SizedBox(height: 8),
                            headline,
                          ],
                        )
                      else
                        Row(
                          children: [
                            stamp,
                            const SizedBox(width: 25),
                            Expanded(child: headline),
                          ],
                        ),
                      SizedBox(height: short ? 9 : 15),
                      Row(
                        key: const Key('result-statistics'),
                        children: [
                          Expanded(
                            child: _StatTile(
                              strings.statBlocked,
                              '${report.blocked}',
                              color,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _StatTile(
                              strings.statCore,
                              '${report.integrity}/${game.maxIntegrity}',
                              color,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _StatTile(
                              strings.statSpent,
                              '${report.spent}',
                              color,
                            ),
                          ),
                        ],
                      ),
                      if (report.finalLeaks.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        TacticalPanel(
                          accent: red,
                          padding: const EdgeInsets.all(7),
                          child: Text(
                            strings.lastBreach(
                              report.finalLeaks
                                  .map(
                                    (leak) =>
                                        '${strings.laneName(leak.lane)} / ${strings.villainTitle(leak.target.villain)}',
                                  )
                                  .join(' · '),
                            ),
                            style: const TextStyle(color: red, fontSize: 12),
                          ),
                        ),
                      ],
                      SizedBox(height: short ? 8 : 14),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (nextStage case final next?)
                            TacticalButton(
                              key: const Key('result-next'),
                              accent: color,
                              tone: TacticalTone.primary,
                              tooltip: strings.stageTitle(next),
                              onPressed: () =>
                                  Navigator.pop(context, ResultAction.next),
                              child: Text(
                                game.stage == GuardStage.drill
                                    ? strings.stageTitle(next)
                                    : strings.en
                                    ? 'Next Mission'
                                    : '다음 작전',
                              ),
                            ),
                          TacticalButton(
                            key: const Key('result-retry'),
                            accent: color,
                            tone: nextStage == null
                                ? TacticalTone.primary
                                : TacticalTone.tactical,
                            onPressed: retry,
                            child: Text(strings.resultRetry),
                          ),
                          TacticalButton(
                            key: const Key('result-stages'),
                            onPressed: () {
                              final navigator = Navigator.of(context);
                              navigator.pop();
                              navigator.pop();
                            },
                            child: Text(strings.stageMap),
                          ),
                          TacticalButton(
                            key: const Key('result-home'),
                            tone: TacticalTone.ghost,
                            onPressed: () => Navigator.popUntil(
                              context,
                              (route) => route.isFirst,
                            ),
                            child: Text(strings.mainMenu),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyR, includeRepeats: false):
            retry,
      },
      child: Focus(autofocus: true, child: page),
    );
  }
}

class _ResultStamp extends StatelessWidget {
  const _ResultStamp({
    required this.color,
    required this.grade,
    required this.compact,
    required this.short,
    required this.progress,
  });

  final Color color;
  final String? grade;
  final bool compact;
  final bool short;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 105.0 : (short ? 132.0 : 176.0);
    final rank = grade;
    return Transform.scale(
      scale: .78 + .22 * progress,
      child: Semantics(
        label: rank == null
            ? GuardianLocale.of(context).releaseHoldBadge
            : GuardianLocale.of(context).gradeBadge(rank),
        child: SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: _StampPainter(color),
            child: Center(
              child: rank != null
                  ? Text(
                      rank,
                      style: TextStyle(
                        fontSize: size * .5,
                        color: color,
                        fontWeight: FontWeight.w900,
                        height: 1,
                        shadows: [
                          Shadow(
                            color: color.withValues(alpha: .48),
                            blurRadius: 28,
                          ),
                        ],
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.gpp_bad_outlined,
                          size: size * .34,
                          color: color,
                        ),
                        Text(
                          'RELEASE HOLD',
                          style: TextStyle(
                            color: color,
                            fontSize: compact ? 7 : 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StampPainter extends CustomPainter {
  const _StampPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color.withValues(alpha: .22), Colors.transparent],
      ).createShader(Offset.zero & size);
    canvas.drawCircle(center, size.width * .5, paint);
    paint.shader = null;
    for (final scale in [.43, .36]) {
      final edge = size.width * scale;
      final corner = edge * .32;
      final path = Path()
        ..moveTo(-corner, -edge)
        ..lineTo(corner, -edge)
        ..lineTo(edge, -corner)
        ..lineTo(edge, corner)
        ..lineTo(corner, edge)
        ..lineTo(-corner, edge)
        ..lineTo(-edge, corner)
        ..lineTo(-edge, -corner)
        ..close();
      canvas.drawPath(
        path.shift(center),
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = scale > .4 ? 2 : .75
          ..color = color.withValues(alpha: scale > .4 ? .85 : .4),
      );
    }
  }

  @override
  bool shouldRepaint(_StampPainter oldDelegate) => color != oldDelegate.color;
}

class _StatTile extends StatelessWidget {
  const _StatTile(this.label, this.value, this.color);
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => TacticalPanel(
    accent: color,
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
    child: Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(label, style: mutedStyle),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 20,
              fontWeight: FontWeight.w900,
              fontFeatures: tacticalNumbers,
            ),
          ),
        ),
      ],
    ),
  );
}
