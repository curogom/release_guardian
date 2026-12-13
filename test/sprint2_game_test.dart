import 'package:flutter_test/flutter_test.dart';
import 'package:release_guardian/game.dart';

GuardTool _counter(ThreatKind kind) => switch (kind) {
  ThreatKind.regression => GuardTool.test,
  ThreatKind.logic => GuardTool.review,
  ThreatKind.configuration => GuardTool.sandbox,
};

int _damage(Defense turret, ThreatKind kind) {
  final base = turret.tool == _counter(kind)
      ? turret.tool == GuardTool.sandbox
            ? 4
            : 3
      : 1;
  return base + turret.level - 1;
}

/// Responds to the front enemy already visible on each road.
void _playAdaptive(GuardGame game) {
  for (var lane = 0; lane < GuardGame.laneCount; lane++) {
    if (game.stage != GuardStage.firstRelease || lane == 0) {
      game.deploy(lane, GuardTool.values[lane]);
    }
  }
  while (!game.finished && game.tick < 750) {
    for (var lane = 0; lane < GuardGame.laneCount; lane++) {
      final enemies = game.threats.where((enemy) => enemy.lane == lane).toList()
        ..sort((a, b) => b.progress.compareTo(a.progress));
      if (enemies.isEmpty) continue;
      final enemy = enemies.first;
      final turret = game.defenseAt(lane);
      final speed = enemy.progress - enemy.previousProgress;
      final shotsLeft =
          (100 - (enemy.progress * 100).round()) / (speed * 100).round();
      if (turret == null ||
          shotsLeft.ceil() * _damage(turret, enemy.kind) < enemy.health) {
        game.deploy(lane, _counter(enemy.kind));
      }
      if (game.credits >= 10) game.upgrade(lane);
    }
    game.step();
  }
}

void main() {
  test('grade targets use the same loss thresholds as the score report', () {
    expect(DefenseRank.nextTarget(0), isNull);
    for (final (lost, grade, target, needed) in [
      (1, 'A', 'S', 1),
      (2, 'A', 'S', 2),
      (3, 'B', 'A', 1),
      (4, 'B', 'A', 2),
      (5, 'C', 'B', 1),
      (7, 'C', 'B', 3),
    ]) {
      expect(DefenseRank.forLoss(lost).label, grade);
      expect(DefenseRank.nextTarget(lost), (grade: target, needed: needed));
    }
  });

  test('first release finale rewards one more upgrade as difficulty rises', () {
    GuardGame finish(GuardDifficulty difficulty, List<int> levels) {
      final game = GuardGame(
        stage: GuardStage.firstRelease,
        difficulty: difficulty,
      );
      expect(game.deploy(0, GuardTool.test), isTrue);
      while (!game.finished) {
        final result = game.step();
        if (result.nextWave == 2) {
          expect(game.upgrade(0), isTrue);
          expect(game.deploy(1, GuardTool.review), isTrue);
          expect(game.deploy(2, GuardTool.sandbox), isTrue);
        }
        if (result.nextWave == 3) {
          expect(game.integrity, difficulty.coreIntegrity);
          for (final (lane, level) in levels.indexed) {
            while (game.defenseAt(lane)!.level < level) {
              expect(game.upgrade(lane), isTrue);
            }
          }
        }
      }
      return game;
    }

    final casual = finish(GuardDifficulty.casual, [2, 1, 1]);
    expect(casual.phase, GamePhase.won);
    expect(casual.integrity, 6);
    final standard = finish(GuardDifficulty.standard, [3, 3, 2]);
    expect(standard.phase, GamePhase.won);
    expect(standard.integrity, 6);
    expect(finish(GuardDifficulty.standard, [3, 3, 3]).report?.score, 7800);
    expect(finish(GuardDifficulty.hardcore, [3, 3, 2]).phase, GamePhase.lost);
    expect(finish(GuardDifficulty.hardcore, [3, 3, 3]).phase, GamePhase.won);
  });

  test('first release wave two forecasts sequential single-type lanes', () {
    final game = GuardGame(stage: GuardStage.firstRelease);
    game.deploy(0, GuardTool.test);
    while (game.wave == 1 && !game.finished) {
      game.step();
    }
    expect(game.wave, 2);
    final spawns = game.currentWave.threats;
    expect(spawns.map((spawn) => spawn.lane), [
      ...List.filled(4, 0),
      ...List.filled(4, 1),
      ...List.filled(4, 2),
    ]);
    for (var lane = 0; lane < GuardGame.laneCount; lane++) {
      final first = spawns.firstWhere((spawn) => spawn.lane == lane);
      expect(game.upcomingIn(lane, throughTick: first.offset - 1), isEmpty);
      expect(
        game.upcomingIn(lane, throughTick: first.offset).single.kind,
        ThreatKind.values[lane],
      );
      expect(game.upcomingIn(lane).map((spawn) => spawn.entry), [0, 1, 0, 1]);
    }
  });

  for (final stage in GuardStage.campaign) {
    for (final difficulty in GuardDifficulty.values) {
      group('${stage.name} ${difficulty.name}', () {
        test('adaptive defense clears within the stage time budget', () {
          final game = GuardGame(stage: stage, difficulty: difficulty);
          _playAdaptive(game);

          expect(game.phase, GamePhase.won);
          final elapsed = GuardGame.tickDuration * game.tick;
          final minimumSeconds = stage == GuardStage.firstRelease ? 100 : 120;
          expect(elapsed.inSeconds, inInclusiveRange(minimumSeconds, 300));
          final report = game.report!;
          expect(report.grade, isIn(['S', 'A', 'B', 'C']));
          expect(report.blocked, greaterThan(0));
          expect(report.spent, greaterThan(stage.credits));
          expect(report.integrity, game.integrity);
          expect(report.score, report.blocked * 100 + report.integrity * 150);
          expect(report.finalLeaks, isEmpty);
        });

        test('an undefended launch fails and identifies the decisive leak', () {
          final game = GuardGame(stage: stage, difficulty: difficulty);
          while (!game.finished && game.tick < 750) {
            game.step();
          }
          expect(game.phase, GamePhase.lost);
          expect(game.report!.integrity, 0);
          expect(game.report!.grade, isNull);
          expect(game.report!.blocked, 0);
          expect(game.report!.spent, 0);
          expect(game.report!.finalLeaks, isNotEmpty);
          expect(
            game.report!.finalLeaks.every(
              (leak) => leak.lane >= 0 && leak.lane < 3 && leak.name.isNotEmpty,
            ),
            isTrue,
          );
        });
      });
    }

    test('${stage.name} mixes types within each late-wave lane', () {
      final late = stage.waves.last.threats;
      for (var lane = 0; lane < GuardGame.laneCount; lane++) {
        final types = late
            .where((spawn) => spawn.lane == lane)
            .map((spawn) => spawn.fault);
        expect(types.toSet(), hasLength(ThreatKind.values.length));
      }
      final static = GuardGame(stage: stage);
      for (var lane = 0; lane < GuardGame.laneCount; lane++) {
        static.deploy(lane, GuardTool.values[lane]);
      }
      for (var i = 0; i < 750 && !static.finished; i++) {
        static.step();
      }
      expect(static.phase, GamePhase.lost);
    });
  }

  test('upgrade spending and partial refunds do not duplicate credits', () {
    final game = GuardGame(stage: GuardStage.trafficSurge);
    expect(game.deploy(0, GuardTool.test), isTrue);
    expect(game.upgrade(0), isTrue);
    expect(game.credits, 3);
    final shot = game.step().shots.single;
    expect(shot.matched, isTrue);
    expect(shot.damage, 4);
    expect(game.upgrade(0), isFalse);
    expect(game.credits, 3);
    expect(game.defenseAt(0)!.level, 2);
    expect(game.deploy(0, GuardTool.sandbox), isTrue);
    expect(game.credits, 2);
    expect(game.defenseAt(0)!.level, 1);
    expect(game.retire(0), isTrue);
    expect(game.credits, 4);
    expect(game.retire(0), isFalse);
    expect(game.credits, 4);
  });

  test('level three increases damage and has no further upgrade', () {
    final game = GuardGame(stage: GuardStage.firstRelease);
    game.deploy(0, GuardTool.test);
    for (var i = 0; i < 10; i++) {
      game.step();
    }
    expect(game.upgrade(0), isTrue);
    while (game.credits < 7 && game.wave == 1) {
      game.step();
    }
    expect(game.upgrade(0), isTrue);
    expect(game.defenseAt(0)!.level, 3);
    expect(game.defenseAt(0)!.invested, 14);
    expect(game.upgrade(0), isFalse);
  });

  test('hotfix buys five half-speed steps on one road and must recharge', () {
    final game = GuardGame(stage: GuardStage.firstRelease);
    expect(game.hotfix(0), isFalse);
    game.step();
    expect(game.hotfix(1), isFalse);
    final enemy = game.threats.single;
    expect(game.hotfix(0), isTrue);
    expect(game.credits, 2);
    expect(game.hotfixCooldown, 20);
    expect(game.hotfix(0), isFalse);
    expect(game.credits, 2);
    for (var i = 0; i < 5; i++) {
      game.step();
      expect(enemy.progress - enemy.previousProgress, closeTo(.08, .001));
    }
    game.step();
    expect(enemy.progress - enemy.previousProgress, closeTo(.16, .001));
    while (game.tick <= 20) {
      game.step();
    }
    expect(game.hotfixCooldown, 0);
    game.restart();
    expect(game.defenses, isEmpty);
    expect(game.credits, 8);
    expect(game.report, isNull);
    expect(game.laneSlowed(0), isFalse);
  });
}
