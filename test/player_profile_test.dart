import 'package:flutter_test/flutter_test.dart';
import 'package:release_guardian/engine/guard_game.dart';
import 'package:release_guardian/state/player_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MemoryPreferences extends Fake implements SharedPreferencesAsync {
  final _data = _PreferenceData();

  set snapshot(String? value) => _data.snapshot = value;
  set failNextWrite(bool value) => _data.failNextWrite = value;

  @override
  Future<String?> getString(String key) async => _data.snapshot;

  @override
  Future<void> setString(String key, String value) async {
    if (_data.failNextWrite) {
      _data.failNextWrite = false;
      throw StateError('temporary write failure');
    }
    snapshot = value;
  }
}

class _PreferenceData {
  String? snapshot;
  bool failNextWrite = false;
}

DefenseReport report(int score, String? grade) => (
  score: score,
  grade: grade,
  blocked: 10,
  integrity: 4,
  spent: 8,
  finalLeaks: const [],
);

void main() {
  test('endless unlock and independent bests survive profile reload', () async {
    final store = MemoryPreferences()..snapshot = '{"tutorialSeen":true}';
    final profile = await PlayerProfile.load(store);
    addTearDown(profile.dispose);
    expect(profile.isUnlocked(GuardStage.endless), isFalse);
    expect(profile.endlessBestWave, 0);
    profile.recordRun(
      GuardStage.firstRelease,
      GuardDifficulty.standard,
      report(2500, 'S'),
    );
    expect(profile.isUnlocked(GuardStage.endless), isTrue);
    profile.recordEndless(wave: 12, score: 3800);
    profile.recordEndless(wave: 9, score: 4000);
    await profile.flush();
    final restored = await PlayerProfile.load(store);
    addTearDown(restored.dispose);
    expect(restored.isUnlocked(GuardStage.endless), isTrue);
    expect(restored.endlessBestWave, 12);
    expect(restored.endlessBestScore, 4000);
  });

  test('persists independent records, unlocks, and settings', () async {
    final store = MemoryPreferences();
    final profile = await PlayerProfile.load(store);
    addTearDown(profile.dispose);
    const stage = GuardStage.firstRelease;
    const casual = GuardDifficulty.casual;
    const standard = GuardDifficulty.standard;
    const hardcore = GuardDifficulty.hardcore;
    expect(profile.difficulty, casual);
    expect(profile.isUnlocked(GuardStage.drill), isTrue);
    expect(profile.isUnlocked(GuardStage.changeRush), isFalse);
    profile.recordRun(stage, standard, report(1400, null));
    expect(profile.isUnlocked(GuardStage.changeRush), isFalse);
    profile.recordRun(stage, standard, report(900, 'B'));
    profile.recordRun(stage, standard, report(1300, 'C'));
    profile.recordRun(stage, hardcore, report(700, null));
    profile.recordRun(stage, casual, report(1200, 'S'));
    profile.setDifficulty(hardcore);
    profile.setSpeed(GameSpeed.doubleTime);
    profile.setTutorialSeen(true);
    profile.setReducedMotion(true);
    profile.setAudio((music: .24, effects: .62, muted: true));
    await profile.flush();

    final restored = await PlayerProfile.load(store);
    addTearDown(restored.dispose);
    expect(restored.record(stage, standard), (score: 1400, grade: 'B'));
    expect(restored.record(stage, hardcore), (score: 700, grade: null));
    expect(restored.record(stage, casual), (score: 1200, grade: 'S'));
    expect(restored.difficulty, hardcore);
    expect(restored.nextStage(stage), GuardStage.changeRush);
    expect(restored.isUnlocked(GuardStage.trafficSurge), isFalse);
    expect(restored.speed, GameSpeed.doubleTime);
    expect(restored.tutorialSeen, isTrue);
    expect(restored.reduceMotion, isTrue);
    expect(restored.audio, (music: .24, effects: .62, muted: true));

    restored.setTutorialSeen(false);
    await restored.flush();
    final reset = await PlayerProfile.load(store);
    addTearDown(reset.dispose);
    expect(reset.tutorialSeen, isFalse);
    expect(reset.isUnlocked(GuardStage.changeRush), isTrue);
  });

  test('unreadable snapshots and temporary writes do not block play', () async {
    final store = MemoryPreferences()..snapshot = '{invalid JSON';
    final profile = await PlayerProfile.load(store);
    addTearDown(profile.dispose);
    expect(profile.difficulty, GuardDifficulty.casual);
    expect(profile.speed, GameSpeed.normal);
    store.failNextWrite = true;
    profile.setReducedMotion(true);
    await profile.flush();
    expect(profile.saveFailed, isTrue);
    profile.setSpeed(GameSpeed.doubleTime);
    await profile.flush();
    expect(profile.saveFailed, isFalse);

    final restored = await PlayerProfile.load(store);
    addTearDown(restored.dispose);
    expect(restored.reduceMotion, isTrue);
    expect(restored.speed, GameSpeed.doubleTime);
  });

  test('stores encounters and defeats on an existing profile', () async {
    final store = MemoryPreferences()
      ..snapshot =
          '{"tutorialSeen":true,"cleared":["firstRelease"],'
          '"records":{"firstRelease.standard":{"score":7800,"grade":"S"}}}';
    final profile = await PlayerProfile.load(store);
    addTearDown(profile.dispose);
    expect(profile.difficulty, GuardDifficulty.standard);
    expect(profile.record(GuardStage.firstRelease, GuardDifficulty.standard), (
      score: 7800,
      grade: 'S',
    ));
    expect(profile.hasEncountered(Villain.stutter), isFalse);
    profile.recordVillains(
      encountered: const [Villain.stutter],
      defeated: const [Villain.loop],
    );
    await profile.flush();
    final restored = await PlayerProfile.load(store);
    addTearDown(restored.dispose);
    expect(restored.isUnlocked(GuardStage.changeRush), isTrue);
    expect(restored.hasEncountered(Villain.stutter), isTrue);
    expect(restored.hasDefeated(Villain.stutter), isFalse);
    expect(restored.hasEncountered(Villain.loop), isTrue);
    expect(restored.hasDefeated(Villain.loop), isTrue);
  });
}
