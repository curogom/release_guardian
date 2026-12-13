import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../audio/audio_output.dart';
import '../engine/guard_game.dart';
import '../l10n/app_strings.dart';

typedef StageRecord = ({int score, String? grade});
typedef _StageKey = ({GuardStage stage, GuardDifficulty difficulty});

enum GameSpeed {
  normal(1),
  doubleTime(2);

  const GameSpeed(this.multiplier);
  final int multiplier;

  Duration scale(Duration duration) => duration ~/ multiplier;
}

class PlayerProfile extends ChangeNotifier {
  PlayerProfile() : _preferences = null;
  PlayerProfile._(this._preferences);

  static const storageKey = 'release_guardian.profile.v1';

  final SharedPreferencesAsync? _preferences;
  final _records = <_StageKey, StageRecord>{};
  final _cleared = <GuardStage>{};
  final _encountered = <Villain>{};
  final _defeated = <Villain>{};
  Future<void> _writes = Future<void>.value();
  bool _saveFailed = false;

  bool get saveFailed => _saveFailed;
  bool _tutorialSeen = false;
  GuardDifficulty _difficulty = GuardDifficulty.casual;
  bool _reduceMotion = false;
  GameSpeed _speed = GameSpeed.normal;
  AudioMix _audio = defaultAudioMix;
  AppLocale _locale = AppLocale.ko;
  int _endlessBestWave = 0;
  int _endlessBestScore = 0;

  int get endlessBestWave => _endlessBestWave;
  int get endlessBestScore => _endlessBestScore;

  bool get tutorialSeen => _tutorialSeen;
  GuardDifficulty get difficulty => _difficulty;
  bool get clearedDrill => _cleared.contains(GuardStage.drill);
  bool get needsFirstDrill =>
      !tutorialSeen &&
      !_cleared.contains(GuardStage.drill) &&
      _records.keys.every((key) => key.stage == GuardStage.drill);
  bool get reduceMotion => _reduceMotion;
  GameSpeed get speed => _speed;
  AudioMix get audio => _audio;
  AppLocale get locale => _locale;

  static Future<PlayerProfile> load(SharedPreferencesAsync preferences) async {
    final profile = PlayerProfile._(preferences);
    try {
      final saved = await preferences.getString(storageKey);
      if (saved != null) profile._restore(jsonDecode(saved));
    } on FormatException {
      // An unreadable snapshot can be replaced on the next settings change.
    } catch (_) {
      profile._saveFailed = true;
    }
    return profile;
  }

  bool isUnlocked(GuardStage stage) {
    if (stage == GuardStage.endless) {
      return _cleared.contains(GuardStage.firstRelease);
    }
    final index = GuardStage.campaign.indexOf(stage);
    return index <= 0 || _cleared.contains(GuardStage.campaign[index - 1]);
  }

  GuardStage? nextStage(GuardStage stage) {
    final index = GuardStage.campaign.indexOf(stage);
    if (index < 0 || index + 1 >= GuardStage.campaign.length) return null;
    final next = GuardStage.campaign[index + 1];
    return isUnlocked(next) ? next : null;
  }

  StageRecord? record(GuardStage stage, GuardDifficulty difficulty) =>
      _records[(stage: stage, difficulty: difficulty)];

  bool hasEncountered(Villain villain) => _encountered.contains(villain);

  bool hasDefeated(Villain villain) => _defeated.contains(villain);

  void recordVillains({
    required Iterable<Villain> encountered,
    required Iterable<Villain> defeated,
  }) {
    final previousCount = _encountered.length + _defeated.length;
    _defeated.addAll(defeated);
    _encountered
      ..addAll(encountered)
      ..addAll(_defeated);
    if (_encountered.length + _defeated.length != previousCount) _changed();
  }

  void recordRun(
    GuardStage stage,
    GuardDifficulty difficulty,
    DefenseReport report,
  ) {
    final key = (stage: stage, difficulty: difficulty);
    final previous = _records[key];
    const grades = [null, 'C', 'B', 'A', 'S'];
    final grade = grades.indexOf(report.grade) > grades.indexOf(previous?.grade)
        ? report.grade
        : previous?.grade;
    final score = previous != null && previous.score > report.score
        ? previous.score
        : report.score;
    final updated = (score: score, grade: grade);
    final unlocked = report.grade != null && _cleared.add(stage);
    if (previous == updated && !unlocked) return;
    _records[key] = updated;
    _changed();
  }

  void recordEndless({required int wave, required int score}) {
    final bestWave = wave > _endlessBestWave ? wave : _endlessBestWave;
    final bestScore = score > _endlessBestScore ? score : _endlessBestScore;
    if (bestWave == _endlessBestWave && bestScore == _endlessBestScore) return;
    _endlessBestWave = bestWave;
    _endlessBestScore = bestScore;
    _changed();
  }

  void setTutorialSeen(bool value) {
    if (tutorialSeen == value) return;
    _tutorialSeen = value;
    _changed();
  }

  void setDifficulty(GuardDifficulty value) {
    if (difficulty == value) return;
    _difficulty = value;
    _changed();
  }

  void setReducedMotion(bool value) {
    if (reduceMotion == value) return;
    _reduceMotion = value;
    _changed();
  }

  void setSpeed(GameSpeed value) {
    if (speed == value) return;
    _speed = value;
    _changed();
  }

  void setAudio(AudioMix value) {
    if (audio == value) return;
    _audio = value;
    _changed();
  }

  void setLocale(AppLocale value) {
    if (locale == value) return;
    _locale = value;
    _changed();
  }

  Future<void> flush() => _writes;

  void _changed() {
    final preferences = _preferences;
    if (preferences != null) {
      final encoded = jsonEncode({
        'tutorialSeen': tutorialSeen,
        'difficulty': difficulty.name,
        'reduceMotion': reduceMotion,
        'speed': speed.multiplier,
        'locale': locale.code,
        'endlessBestWave': endlessBestWave,
        'endlessBestScore': endlessBestScore,
        'audio': {
          'music': audio.music,
          'effects': audio.effects,
          'muted': audio.muted,
        },
        'cleared': _cleared.map((stage) => stage.name).toList(),
        'encounteredVillains': _encountered
            .map((villain) => villain.name)
            .toList(),
        'defeatedVillains': _defeated.map((villain) => villain.name).toList(),
        'records': {
          for (final entry in _records.entries)
            '${entry.key.stage.name}.${entry.key.difficulty.name}': {
              'score': entry.value.score,
              'grade': entry.value.grade,
            },
        },
      });
      _writes = _writes.then((_) async {
        var failed = false;
        try {
          await preferences.setString(storageKey, encoded);
        } catch (_) {
          failed = true;
        }
        if (failed != _saveFailed) {
          _saveFailed = failed;
          if (!_disposed) notifyListeners();
        }
      });
    }
    notifyListeners();
  }

  void _restore(Object? data) {
    if (data is! Map) return;
    _tutorialSeen = data['tutorialSeen'] == true;
    _reduceMotion = data['reduceMotion'] == true;
    _speed = data['speed'] == 2 ? GameSpeed.doubleTime : GameSpeed.normal;
    _locale = AppLocale.fromCode(data['locale']);
    if (data['endlessBestWave'] case final int wave when wave > 0) {
      _endlessBestWave = wave;
    }
    if (data['endlessBestScore'] case final int score when score > 0) {
      _endlessBestScore = score;
    }
    if (data['audio'] case final Map mix) {
      _audio = (
        music: _volume(mix['music'], defaultAudioMix.music),
        effects: _volume(mix['effects'], defaultAudioMix.effects),
        muted: mix['muted'] == true,
      );
    }
    if (data['cleared'] case final List cleared) {
      _cleared.addAll(
        GuardStage.values.where((stage) => cleared.contains(stage.name)),
      );
    }
    if (data['encounteredVillains'] case final List entries) {
      _encountered.addAll(
        Villain.values.where((villain) => entries.contains(villain.name)),
      );
    }
    if (data['defeatedVillains'] case final List entries) {
      _defeated.addAll(
        Villain.values.where((villain) => entries.contains(villain.name)),
      );
      _encountered.addAll(_defeated);
    }
    if (data['records'] case final Map records) {
      for (final stage in GuardStage.values) {
        for (final difficulty in GuardDifficulty.values) {
          final value = records['${stage.name}.${difficulty.name}'];
          if (value case {'score': final int score, 'grade': final grade}
              when score >= 0) {
            _records[(stage: stage, difficulty: difficulty)] = (
              score: score,
              grade: const ['S', 'A', 'B', 'C'].contains(grade)
                  ? grade as String
                  : null,
            );
          }
        }
      }
    }
    final existingCampaign =
        tutorialSeen ||
        _cleared.any((stage) => stage != GuardStage.drill) ||
        _records.keys.any((key) => key.stage != GuardStage.drill);
    _difficulty =
        GuardDifficulty.values
            .where((mode) => mode.name == data['difficulty'])
            .firstOrNull ??
        (existingCampaign ? GuardDifficulty.standard : GuardDifficulty.casual);
  }

  static double _volume(Object? value, double fallback) =>
      value is num ? value.toDouble().clamp(0.0, 1.0) : fallback;

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
