import 'dart:math' as math;

import 'stage_catalog.dart';

/// Uses integer arithmetic within JavaScript's exact range so the same seed
/// produces the same attack on native and web builds.
class EndlessWaveGenerator {
  const EndlessWaveGenerator(this.seed);

  static const defaultSeed = 20261127;
  final int seed;

  WavePlan plan(int wave) {
    if (wave < 1) throw RangeError.range(wave, 1, null, 'wave');
    const modulus = 2147483647;
    var state =
        (seed % (modulus - 1) + wave % (modulus - 1)) % (modulus - 1) + 1;
    int choose(int count) {
      state = state * 48271 % modulus;
      return state % count;
    }

    final kinds = ThreatKind.values.toList();
    // Hold the opening counters in place. Rotate the three lanes at intervals
    // so builders can afford to change loadout during intermissions.
    if (wave >= 4) {
      final block = (wave - 4) ~/ 5;
      final rotation = (seed + block + 1) % kinds.length;
      for (var i = 0; i < rotation; i++) {
        kinds.add(kinds.removeAt(0));
      }
    }
    final count = math.min(18, 4 + wave * 7 ~/ 10);
    final health = 6 + wave * 14 ~/ 10 + math.max(0, wave - 9) * 8 ~/ 10;
    final pace = math.max(5, 15 - wave ~/ 3);
    final cadence = math.max(4, (health + 4) ~/ 5);
    final bossWave = wave % 5 == 0;
    final lanes = wave == 1
        ? 1
        : wave == 2
        ? 2
        : 3;
    final spawns = <ThreatSpawn>[];
    for (var i = 0; i < count - (bossWave ? 1 : 0); i++) {
      final lane = i % lanes;
      spawns.add((
        offset: 1 + i ~/ lanes * cadence,
        lane: lane,
        name: '부하 오류',
        fault: kinds[lane],
        hp: health + choose(3),
        pace: pace,
      ));
    }
    if (bossWave) {
      final lane = choose(3);
      spawns.add((
        offset: spawns.last.offset + cadence * 2,
        lane: lane,
        name: '과부하 보스',
        fault: kinds[lane],
        hp: health + 8 + wave ~/ 5 * 2,
        pace: math.min(8, pace),
      ));
    }
    return WavePlan(
      bossWave ? '보스 웨이브' : '스트레스 테스트',
      bossWave ? '보스 처치 시 코어 무결성 1 회복' : '다가오는 오류에 맞춰 포탑을 정비하세요.',
      spawns.last.offset,
      spawns,
      bossIndex: bossWave ? spawns.length - 1 : null,
    );
  }
}
