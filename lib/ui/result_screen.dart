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
    final color = won || game.endless ? game.stage.accent : red;
    final short = MediaQuery.sizeOf(context).height < 520;
    final reduced = reduceMotion || MediaQuery.disableAnimationsOf(context);
    void retry() => Navigator.pop(context, ResultAction.retry);
    final page = CampaignPage(
      title: strings.resultTitle,
      trailing: TacticalButton(
        key: const Key('result-home'),
        tone: TacticalTone.ghost,
        tooltip: strings.mainMenu,
        onPressed: () => Navigator.popUntil(context, (route) => route.isFirst),
        child: const Icon(Icons.home_outlined),
      ),
      accent: color,
      center: true,
      debrief: true,
      child: Align(
        alignment: Alignment.center,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 740),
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
                    endless: game.endless,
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
                        game.endless
                            ? (strings.en
                                  ? 'Wave ${game.wave} reached'
                                  : '${game.wave}웨이브 도달')
                            : won
                            ? strings.victoryHeadline
                            : strings.defeatHeadline,
                        textAlign: compact ? TextAlign.center : TextAlign.start,
                        style: TextStyle(
                          color: color,
                          fontSize: compact || short ? 26 : 30,
                          fontWeight: FontWeight.w900,
                          height: 1.14,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        game.endless
                            ? strings.stageTitle(game.stage)
                            : '${strings.stageTitle(game.stage)} · ${strings.difficultyLabel(game.difficulty)}',
                        style: const TextStyle(
                          color: ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (!game.endless)
                        Text(
                          strings.wavePosition(game.wave, game.waveCount),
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
                  final summary = Column(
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
                            const SizedBox(width: 12),
                            Expanded(child: headline),
                          ],
                        ),
                      SizedBox(height: short ? 6 : 15),
                      if (won) ...[
                        _GradeGoal(
                          game: game,
                          color: color,
                          progress: progress,
                        ),
                        const SizedBox(height: 10),
                      ],
                    ],
                  );
                  final details = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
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
                                        '${strings.laneName(leak.lane)} / ${leak.target.isBoss ? strings.bossLabel : strings.villainTitle(leak.target.villain)}',
                                  )
                                  .join(' · '),
                            ),
                            style: const TextStyle(color: red, fontSize: 12),
                          ),
                        ),
                      ],
                      SizedBox(height: short ? 8 : 14),
                      Row(
                        children: [
                          if (nextStage case final next?) ...[
                            Expanded(
                              flex: 2,
                              child: TacticalButton(
                                key: const Key('result-next'),
                                accent: color,
                                tone: TacticalTone.primary,
                                onPressed: () =>
                                    Navigator.pop(context, ResultAction.next),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    game.stage == GuardStage.drill
                                        ? strings.stageTitle(next)
                                        : strings.nextMission(
                                            strings.stageTitle(next),
                                          ),
                                    style: const TextStyle(fontSize: 15),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: TacticalButton(
                              key: const Key('result-retry'),
                              accent: color,
                              tone: nextStage == null
                                  ? TacticalTone.primary
                                  : TacticalTone.tactical,
                              onPressed: retry,
                              child: Text(strings.resultRetry),
                            ),
                          ),
                          if (nextStage == null) const SizedBox(width: 8),
                          if (nextStage == null)
                            Expanded(child: _mapButton(context, strings)),
                        ],
                      ),
                      if (nextStage != null) ...[
                        const SizedBox(height: 6),
                        _mapButton(context, strings),
                      ],
                    ],
                  );
                  if (!compact) {
                    return Row(
                      children: [
                        Expanded(flex: 6, child: summary),
                        const SizedBox(width: 18),
                        Expanded(flex: 5, child: details),
                      ],
                    );
                  }
                  return Column(children: [summary, details]);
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

  Widget _mapButton(BuildContext context, AppStrings strings) => TacticalButton(
    key: const Key('result-stages'),
    tone: TacticalTone.ghost,
    onPressed: () {
      final navigator = Navigator.of(context);
      navigator.pop();
      navigator.pop();
    },
    child: Text(strings.stageMap),
  );
}

class _GradeGoal extends StatelessWidget {
  const _GradeGoal({
    required this.game,
    required this.color,
    required this.progress,
  });
  final GuardGame game;
  final Color color;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final s = GuardianLocale.of(context);
    final target = DefenseRank.nextTarget(game.maxIntegrity - game.integrity);
    final hint = target == null
        ? (s.en ? 'Perfect defense' : '피해 없이 완벽 방어')
        : s.en
        ? 'Protect ${target.needed} more for rank ${target.grade}'
        : '${target.needed}칸 더 지키면 ${target.grade}';
    return Column(
      children: [
        Text(
          '${s.en ? "Core" : "본부"} ${game.integrity}/${game.maxIntegrity} · $hint',
          key: const Key('grade-goal'),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 8),
        TacticalSegmentBar(
          value: (game.integrity * progress).round(),
          total: game.maxIntegrity,
          accent: color,
          reduced: true,
        ),
      ],
    );
  }
}

class _ResultStamp extends StatelessWidget {
  const _ResultStamp({
    required this.color,
    required this.grade,
    required this.endless,
    required this.compact,
    required this.short,
    required this.progress,
  });

  final Color color;
  final String? grade;
  final bool endless;
  final bool compact;
  final bool short;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 112.0 : (short ? 90.0 : 124.0);
    final rank = grade;
    return Transform.scale(
      scale: .78 + .22 * progress,
      child: Semantics(
        label: endless
            ? GuardianLocale.of(context).stageTitle(GuardStage.endless)
            : rank == null
            ? GuardianLocale.of(context).releaseHoldBadge
            : GuardianLocale.of(context).gradeBadge(rank),
        child: SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: _StampPainter(color),
            child: Center(
              child: endless
                  ? Icon(Icons.all_inclusive, color: color, size: size * .5)
                  : rank != null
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
                            fontSize: compact || short ? 7 : 9,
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
