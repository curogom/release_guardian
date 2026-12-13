import 'endless_wave_generator.dart';
import 'stage_catalog.dart';
import 'villain_catalog.dart';

export 'stage_catalog.dart'
    show GuardDifficulty, GuardStage, ThreatKind, WavePlan;
export 'villain_catalog.dart';

/// A deterministic, widget-independent three-lane game simulation.
enum GamePhase { ready, playing, won, lost }

enum GuardTool { test, review, sandbox }

extension GuardToolEconomy on GuardTool {
  int get cost => switch (this) {
    GuardTool.test => 3,
    GuardTool.review => 3,
    GuardTool.sandbox => 4,
  };
}

class Threat {
  Threat._(
    this.id,
    this.lane,
    this.entry,
    this.villain,
    this.name,
    this._fault,
    this.maxHealth,
    this._pace,
    this.isBoss,
  ) : _health = maxHealth;

  final int id;
  final int lane;
  final int entry;
  final Villain villain;
  final String name;
  final int maxHealth;
  final ThreatKind _fault;
  final int _pace;
  final bool isBoss;
  int _distance = 0;
  int _previousDistance = 0;
  int _health;

  double get progress => _distance.clamp(0, 100) / 100;
  double get previousProgress => _previousDistance.clamp(0, 100) / 100;
  int get health => _health;

  /// Read-only presentation metadata; does not change simulation behavior.
  ThreatKind get kind => _fault;

  ThreatSnapshot get snapshot => (
    id: id,
    lane: lane,
    entry: entry,
    villain: villain,
    name: name,
    kind: kind,
    health: health,
    maxHealth: maxHealth,
    progress: progress,
    isBoss: isBoss,
  );
}

class Defense {
  const Defense._(
    this.lane,
    this.tool, {
    this.level = 1,
    required this.invested,
  });

  final int lane;
  final GuardTool tool;
  final int level;
  final int invested;

  int damageAgainst(ThreatKind kind) =>
      GuardGame._damage(tool, kind).$1 + level - 1;

  int get refund => invested ~/ 2;
  int? get upgradeCost => switch (level) {
    1 => 4,
    2 => 7,
    _ => null,
  };
}

typedef ThreatSnapshot = ({
  int id,
  int lane,
  int entry,
  Villain villain,
  String name,
  ThreatKind kind,
  int health,
  int maxHealth,
  double progress,
  bool isBoss,
});

class ThreatShot {
  const ThreatShot({
    required this.target,
    required this.tool,
    required this.damage,
    required this.matched,
    required this.killed,
  });

  /// Target state at firing time, including the position of a lethal hit.
  final ThreatSnapshot target;
  final GuardTool tool;
  final int damage;
  final bool matched;
  final bool killed;

  int get threatId => target.id;
  int get lane => target.lane;
}

class ThreatLeak {
  const ThreatLeak(this.target);

  final ThreatSnapshot target;

  int get threatId => target.id;
  int get lane => target.lane;
  ThreatKind get kind => target.kind;
  String get name => target.name;
}

/// Combat events for one tick. Target IDs identify threats within the current run.
class StepResult {
  const StepResult._({
    this.shots = const [],
    this.leaks = const [],
    this.nextWave,
    this.creditsEarned = 0,
  });

  final List<ThreatShot> shots;
  final List<ThreatLeak> leaks;
  final int? nextWave;
  final int creditsEarned;
}

typedef DefenseReport = ({
  int score,
  String? grade,
  int blocked,
  int integrity,
  int spent,
  List<ThreatLeak> finalLeaks,
});

/// Campaign ranks depend only on lost integrity, independent of difficulty.
enum DefenseRank {
  s('S', 0),
  a('A', 2),
  b('B', 4),
  c('C', null);

  const DefenseRank(this.label, this.maxLoss);
  final String label;
  final int? maxLoss;

  static DefenseRank forLoss(int lost) => values.firstWhere(
    (rank) => rank.maxLoss == null || lost <= rank.maxLoss!,
  );

  static ({String grade, int needed})? nextTarget(int lost) {
    final rank = forLoss(lost);
    if (rank == s) return null;
    final next = values[rank.index - 1];
    return (grade: next.label, needed: lost - next.maxLoss!);
  }
}

class GuardGame {
  GuardGame({
    this.stage = GuardStage.drill,
    this.endlessSeed = EndlessWaveGenerator.defaultSeed,
    GuardDifficulty difficulty = GuardDifficulty.standard,
  }) : difficulty = !stage.hasDifficulty
           ? GuardDifficulty.standard
           : difficulty {
    _waves = stage.wavesFor(this.difficulty);
    restart();
  }

  static const int laneCount = 3;
  static const int initialCredits = 8;
  static const int initialIntegrity = 8;
  static const tickDuration = Duration(milliseconds: 400);
  static const hotfixCost = 6;
  static const _hotfixDuration = 5;
  static const _hotfixRecharge = 20;

  final GuardStage stage;
  final GuardDifficulty difficulty;
  late final List<WavePlan> _waves;
  final int endlessSeed;
  late WavePlan _endlessPlan;

  int _wave = 1;
  int _credits = initialCredits;
  int _integrity = initialIntegrity;
  int _tick = 0;
  int _waveTick = 0;
  int _spawned = 0;
  int _nextThreatId = 0;
  int _blocked = 0;
  int _spent = 0;
  int? _hotfixLane;
  int _hotfixReadyAt = 0;
  int _hotfixEndsAt = 0;
  DefenseReport? _report;
  GamePhase _phase = GamePhase.ready;
  String _message = '도구를 배치하고 첫 위협에 대비하세요.';
  final _threats = <Threat>[];
  final _defenses = <int, Defense>{};
  final _laneSpawns = List<int>.filled(laneCount, 0);

  Iterable<({int entry, ThreatKind kind})> upcomingIn(
    int lane, {
    int? throughTick,
  }) sync* {
    var ordinal = _laneSpawns[lane];
    if (finished) return;
    for (final spawn in currentWave.threats.skip(_spawned)) {
      if (throughTick != null && spawn.offset > throughTick) break;
      if (spawn.lane != lane) continue;
      yield (entry: ordinal % 2, kind: spawn.fault);
      ordinal++;
    }
  }

  int get wave => _wave;
  int get credits => _credits;
  int get integrity => _integrity;
  int get tick => _tick;
  int get waveTick => _waveTick;
  int get resolvedThisWave => _spawned - _threats.length;
  int get waveCount => _waves.length;
  bool get endless => stage == GuardStage.endless;
  WavePlan get currentWave => endless ? _endlessPlan : _waves[_wave - 1];
  Threat? get activeBoss =>
      _threats.where((threat) => threat.isBoss).firstOrNull;
  bool get tactical => stage != GuardStage.drill;
  int get maxIntegrity => difficulty.coreIntegrity;
  bool get finished => _phase == GamePhase.won || _phase == GamePhase.lost;
  DefenseReport? get report => _report;
  int get hotfixCooldown => _hotfixReadyAt > _tick ? _hotfixReadyAt - _tick : 0;
  Defense? defenseAt(int lane) => _defenses[lane];
  GamePhase get phase => _phase;
  String get message => _message;
  List<Threat> get threats => List.unmodifiable(_threats);
  List<Defense> get defenses => List.unmodifiable(
    _defenses.values.toList()..sort((a, b) => a.lane.compareTo(b.lane)),
  );

  /// Buy or replace one tool. A rejected action never consumes credits.
  bool deploy(int lane, GuardTool tool) {
    if (finished) return false;
    if (lane < 0 || lane >= laneCount) {
      _message = '배치할 레인을 선택하세요.';
      return false;
    }
    final mounted = _defenses[lane];
    if (mounted?.tool == tool) {
      _message = '이미 같은 도구가 배치돼 있어요.';
      return false;
    }
    final refund = tactical ? mounted?.refund ?? 0 : 0;
    if (_credits + refund < tool.cost) {
      _message = '크레딧이 부족해요.';
      return false;
    }
    _credits += refund - tool.cost;
    _spent += tool.cost;
    _defenses[lane] = Defense._(lane, tool, invested: tool.cost);
    _message = refund > 0
        ? '${lane + 1}번 포탑 교체 · $refund 크레딧 환불'
        : '${lane + 1}번 레인에 도구를 배치했어요.';
    return true;
  }

  bool upgrade(int lane) {
    final mounted = defenseAt(lane);
    final cost = mounted?.upgradeCost;
    if (!tactical || finished || mounted == null || cost == null) return false;
    if (_credits < cost) {
      _message = '강화할 크레딧이 부족해요.';
      return false;
    }
    _credits -= cost;
    _spent += cost;
    final level = mounted.level + 1;
    _defenses[lane] = Defense._(
      lane,
      mounted.tool,
      level: level,
      invested: mounted.invested + cost,
    );
    _message = '${lane + 1}번 포탑 Lv.$level 강화 · $cost 크레딧 사용';
    return true;
  }

  bool retire(int lane) {
    if (!tactical || finished) return false;
    final mounted = _defenses.remove(lane);
    if (mounted == null) return false;
    _credits += mounted.refund;
    _message = '${lane + 1}번 포탑 철거 · ${mounted.refund} 크레딧 환불';
    return true;
  }

  bool canHotfix(int lane) =>
      tactical &&
      _phase == GamePhase.playing &&
      hotfixCooldown == 0 &&
      _credits >= hotfixCost &&
      _threats.any((threat) => threat.lane == lane);

  bool hotfix(int lane) {
    if (!canHotfix(lane)) return false;
    _credits -= hotfixCost;
    _spent += hotfixCost;
    _hotfixLane = lane;
    _hotfixEndsAt = _tick + _hotfixDuration;
    _hotfixReadyAt = _tick + _hotfixRecharge;
    _message = '${lane + 1}번 길 핫픽스 · 2초간 적 이동 속도 절반';
    return true;
  }

  bool laneSlowed(int lane) => _hotfixLane == lane && _tick < _hotfixEndsAt;

  StepResult step() {
    if (finished) {
      return const StepResult._();
    }
    if (_phase == GamePhase.ready) {
      _phase = GamePhase.playing;
      _message = '1단계 시작: ${currentWave.title}';
    }
    _tick++;
    _waveTick++;
    final plan = currentWave;
    final pattern = plan.threats;
    while (_spawned < pattern.length && pattern[_spawned].offset <= _waveTick) {
      final isBoss = _spawned == plan.bossIndex;
      final entry = pattern[_spawned++];
      _threats.add(
        Threat._(
          _nextThreatId++,
          entry.lane,
          _laneSpawns[entry.lane]++ % 2,
          Villain.roster(stage)[entry.fault.index],
          entry.name,
          entry.fault,
          entry.hp + difficulty.healthDelta,
          entry.pace + difficulty.paceDelta,
          isBoss,
        ),
      );
    }

    final shots = <ThreatShot>[];
    final leaks = <ThreatLeak>[];
    final creditsBefore = _credits;
    var handled = 0;
    var bossReward = 0;
    for (final defense in _defenses.values) {
      Threat? target;
      for (final candidate in _threats) {
        if (candidate.lane == defense.lane &&
            (target == null || candidate._distance > target._distance)) {
          target = candidate;
        }
      }
      if (target == null) continue;
      final beforeHit = target.snapshot;
      final (baseDamage, matched) = _damage(defense.tool, target._fault);
      final damage = baseDamage + defense.level - 1;
      target._health -= damage;
      final killed = target._health <= 0;
      shots.add(
        ThreatShot(
          target: beforeHit,
          tool: defense.tool,
          damage: damage,
          matched: matched,
          killed: killed,
        ),
      );
      if (killed) {
        _threats.remove(target);
        _credits += 2;
        if (target.isBoss) {
          bossReward += 6;
          _credits += 6;
          _integrity = (_integrity + 1).clamp(0, maxIntegrity);
        }
        _blocked++;
        handled++;
      }
    }

    for (final threat in _threats) {
      final pace = threat.lane == _hotfixLane && _tick <= _hotfixEndsAt
          ? (threat._pace + 1) ~/ 2
          : threat._pace;
      if (threat._distance + pace >= 100) {
        leaks.add(ThreatLeak(threat.snapshot));
      }
      threat._previousDistance = threat._distance;
      threat._distance += pace;
    }
    _threats.removeWhere((threat) => threat._distance >= 100);
    final breached = leaks.length;
    if (breached > 0) {
      final damage = difficulty.breachDamage * breached;
      _integrity = (_integrity - damage).clamp(0, maxIntegrity);
      _message = '위협 $breached건이 통과했어요. 무결성 -$damage';
    } else if (handled > 0) {
      _message = '위협 $handled건을 막았어요. +${2 * handled + bossReward} 크레딧';
    }
    int? nextWave;
    if (_integrity == 0) {
      _phase = GamePhase.lost;
      _message = '릴리스가 중단됐어요. 도구 조합을 바꿔 다시 도전하세요.';
    } else if (_waveTick >= plan.minimumTicks &&
        _spawned == pattern.length &&
        _threats.isEmpty) {
      if (!endless && _wave == waveCount) {
        _phase = GamePhase.won;
        _message = '릴리스를 지켰어요! 남은 무결성: $_integrity';
      } else {
        _wave++;
        if (endless) {
          _endlessPlan = EndlessWaveGenerator(endlessSeed).plan(_wave);
        }
        _waveTick = 0;
        _spawned = 0;
        _credits += 2;
        nextWave = _wave;
        _message = '$_wave단계 준비: ${currentWave.title} (+2 크레딧)';
      }
    }
    if (finished) {
      _report = (
        score: _blocked * 100 + _integrity * 150,
        grade: _phase == GamePhase.lost
            ? null
            : DefenseRank.forLoss(maxIntegrity - _integrity).label,
        blocked: _blocked,
        integrity: _integrity,
        spent: _spent,
        finalLeaks: List.unmodifiable(leaks),
      );
    }
    return StepResult._(
      shots: List.unmodifiable(shots),
      leaks: List.unmodifiable(leaks),
      nextWave: nextWave,
      creditsEarned: _credits - creditsBefore,
    );
  }

  void restart() {
    _wave = 1;
    if (endless) _endlessPlan = EndlessWaveGenerator(endlessSeed).plan(_wave);
    _credits = stage.credits;
    _integrity = maxIntegrity;
    _tick = 0;
    _waveTick = 0;
    _spawned = 0;
    _nextThreatId = 0;
    _laneSpawns.fillRange(0, laneCount, 0);
    _blocked = 0;
    _spent = 0;
    _report = null;
    _hotfixLane = null;
    _hotfixReadyAt = 0;
    _hotfixEndsAt = 0;
    _phase = GamePhase.ready;
    _message = '도구를 배치하고 첫 위협에 대비하세요.';
    _threats.clear();
    _defenses.clear();
  }

  static (int damage, bool matched) _damage(GuardTool tool, ThreatKind fault) =>
      switch ((tool, fault)) {
        (GuardTool.test, ThreatKind.regression) => (3, true),
        (GuardTool.review, ThreatKind.logic) => (3, true),
        (GuardTool.sandbox, ThreatKind.configuration) => (4, true),
        _ => (1, false),
      };
}
