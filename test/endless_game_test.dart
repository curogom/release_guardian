import 'package:flutter_test/flutter_test.dart';
import 'package:release_guardian/engine/endless_wave_generator.dart';
import 'package:release_guardian/engine/guard_game.dart';

void equipCounters(GuardGame game) {
  final lanes = {
    for (final spawn in game.currentWave.threats) spawn.lane: spawn.fault,
  };
  for (final entry in lanes.entries) {
    final tool = GuardTool.values[entry.value.index];
    if (game.defenseAt(entry.key)?.tool != tool) {
      expect(game.deploy(entry.key, tool), isTrue, reason: 'wave ${game.wave}');
    }
  }
  for (final lane in lanes.keys) {
    while (game.upgrade(lane)) {}
  }
}

void main() {
  test(
    'a wave is reproducible by seed and independent of generation order',
    () {
      const generator = EndlessWaveGenerator(25);
      expect(() => generator.plan(0), throwsRangeError);
      for (var wave = 30; wave >= 1; wave--) {
        final plan = generator.plan(wave);
        expect(plan.threats, EndlessWaveGenerator(25).plan(wave).threats);
        expect(plan.threats.length, inInclusiveRange(4, 18));
        expect(plan.bossIndex, wave % 5 == 0 ? plan.threats.length - 1 : null);
        expect(plan.threats.last.offset, plan.minimumTicks);
        final offsets = plan.threats.map((spawn) => spawn.offset).toList();
        expect(offsets, orderedEquals([...offsets]..sort()));
        expect(
          plan.threats.map((spawn) => spawn.lane).toSet().length,
          wave == 1
              ? 1
              : wave == 2
              ? 2
              : 3,
        );
      }
      expect(
        generator.plan(12).threats,
        isNot(const EndlessWaveGenerator(26).plan(12).threats),
      );
    },
  );

  test('a counter strategy can clear 30 waves and six bosses without a victory cap', () {
    final game = GuardGame(stage: GuardStage.endless);
    var bossKills = 0;
    for (var wave = 1; wave <= 30; wave++) {
      expect(game.wave, wave);
      equipCounters(game);
      for (var tick = 0; game.wave == wave && tick < 200; tick++) {
        final result = game.step();
        if (result.shots.any((shot) => shot.target.isBoss && shot.killed)) {
          bossKills++;
          expect(result.creditsEarned, greaterThanOrEqualTo(8));
        }
        expect(game.phase, GamePhase.playing, reason: 'wave $wave tick $tick');
        expect(game.integrity, greaterThan(0));
      }
      expect(game.wave, wave + 1);
    }
    expect(bossKills, 6);
    expect(game.report, isNull);
    game.restart();
    expect(game.wave, 1);
    expect(
      game.currentWave.threats,
      EndlessWaveGenerator(game.endlessSeed).plan(1).threats,
    );
    expect(game.integrity, game.maxIntegrity);
  });

  test('first boss restores one core point after an earlier leak', () {
    final game = GuardGame(stage: GuardStage.endless);
    while (game.integrity == game.maxIntegrity) {
      game.step();
    }
    expect(game.integrity, 6);
    for (var wave = 1; wave <= 5; wave++) {
      equipCounters(game);
      for (var tick = 0; game.wave == wave && tick < 200; tick++) {
        final prior = game.integrity;
        final step = game.step();
        if (step.shots.any((shot) => shot.target.isBoss && shot.killed)) {
          // Normal kill reward, boss bonus and the next wave allowance.
          expect(step.creditsEarned, 2 + 6 + 2);
          expect(prior, lessThan(game.maxIntegrity));
          expect(game.integrity, prior + 1);
          return;
        }
      }
    }
    fail('Expected a miniboss defeat in wave 5');
  });
}
