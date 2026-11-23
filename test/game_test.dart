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
