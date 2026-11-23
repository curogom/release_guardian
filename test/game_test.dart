import 'package:flutter_test/flutter_test.dart';
import 'package:release_guardian/game.dart';

void main() {
  test('ready deployment costs credits and rejected actions are free', () {
    final game = GuardGame();
    expect(game.phase, GamePhase.ready);
    expect(game.credits, 8);
    expect(game.deploy(-1, GuardTool.test), isFalse);
    expect(game.deploy(3, GuardTool.test), isFalse);
    expect(game.deploy(0, GuardTool.test), isTrue);
    expect(game.credits, 5);
    expect(game.deploy(0, GuardTool.test), isFalse);
    expect(game.credits, 5);
    expect(game.deploy(0, GuardTool.review), isTrue);
    expect(game.defenses, hasLength(1));
    expect(game.defenses.single.tool, GuardTool.review);
    expect(game.credits, 2);
    expect(game.deploy(2, GuardTool.sandbox), isFalse);
    expect(game.credits, 2);
  });

  test('first tick begins play and the correct counter earns credits', () {
    final game = GuardGame()..deploy(0, GuardTool.test);
    game.step();
    expect(game.phase, GamePhase.playing);
    expect(game.tick, 1);
    expect(game.threats.single.lane, 0);
    expect(game.threats.single.health, 3);
    expect(game.threats.single.progress, closeTo(.2, .001));
    game.step();
    expect(game.credits, 7);
    expect(game.threats.every((threat) => threat.lane != 0), isTrue);
  });

  test('step reports actual targets, counter damage and wave rewards', () {
    final game = GuardGame()
      ..deploy(0, GuardTool.test)
      ..deploy(1, GuardTool.review);
    final firstStep = game.step();
    final firstTarget = game.threats.single;
    expect(firstStep.shots.single, (
      threatId: firstTarget.id,
      lane: 0,
      tool: GuardTool.test,
      damage: 3,
      matched: true,
      killed: false,
    ));
    expect(firstStep.creditsEarned, 0);

    final secondStep = game.step();
    final kill = secondStep.shots.singleWhere((shot) => shot.lane == 0);
    expect(kill.threatId, firstTarget.id);
    expect(kill.killed, isTrue);
    expect(secondStep.creditsEarned, 2);
    expect(firstStep.shots.single.killed, isFalse);

    var step = secondStep;
    for (var i = 0; i < 4; i++) {
      step = game.step();
    }
    expect(step.shots.single.killed, isTrue);
    expect(step.nextWave, 2);
    expect(step.creditsEarned, 4); // Final threat and wave bonus.
    expect(step.leaks, isEmpty);
  });

  test('step identifies a leaked target even when it was shot that tick', () {
    final game = GuardGame()..deploy(0, GuardTool.review);
    final firstStep = game.step();
    final target = game.threats.single;
    expect(firstStep.shots.single.damage, 1);
    expect(firstStep.shots.single.matched, isFalse);

    var step = firstStep;
    for (var i = 0; i < 4; i++) {
      step = game.step();
    }
    expect(step.shots.single.threatId, target.id);
    expect(step.shots.single.killed, isFalse);
    expect(step.leaks.single, (
      threatId: target.id,
      lane: 0,
      kind: ThreatKind.regression,
      name: '누락된 회귀 검사',
    ));
    expect(game.integrity, 6);
    expect(game.threats.any((threat) => threat.id == target.id), isFalse);
    expect(step.creditsEarned, 0);
  });

  test('unblocked threats breach and stop the simulation at a loss', () {
    final game = GuardGame();
    for (var i = 0; i < 60 && game.phase != GamePhase.lost; i++) {
      game.step();
    }
    expect(game.phase, GamePhase.lost);
    expect(game.integrity, 0);
    final stoppedAt = game.tick;
    expect(game.deploy(1, GuardTool.review), isFalse);
    game.step();
    expect(game.tick, stoppedAt);
  });

  test('matching three tools clears all three waves with full integrity', () {
    final game = GuardGame();
    expect(game.deploy(0, GuardTool.test), isTrue);
    expect(game.deploy(1, GuardTool.review), isTrue);
    expect(game.deploy(2, GuardTool.sandbox), isFalse);
    final visited = <int>{game.wave};
    for (var i = 0; i < 60 && game.phase != GamePhase.won; i++) {
      if (game.wave == 2 && game.defenses.length == 2) {
        expect(game.deploy(2, GuardTool.sandbox), isTrue);
      }
      game.step();
      visited.add(game.wave);
    }
    expect(visited, {1, 2, 3});
    expect(game.phase, GamePhase.won);
    expect(game.integrity, initialIntegrity);
    expect(game.credits, 28);
    expect(game.tick, 18);
    expect(game.threats, isEmpty);
  });

  test('restart resets removed threats, tools, clock and economy', () {
    final game = GuardGame()..deploy(0, GuardTool.review);
    game.step();
    expect(game.threats, isNotEmpty);
    game.restart();
    expect(game.phase, GamePhase.ready);
    expect(game.wave, 1);
    expect(game.tick, 0);
    expect(game.credits, GuardGame.initialCredits);
    expect(game.integrity, initialIntegrity);
    expect(game.threats, isEmpty);
    expect(game.defenses, isEmpty);
    game.step();
    expect(game.threats.single.health, 6);
  });
}

const initialIntegrity = GuardGame.initialIntegrity;
