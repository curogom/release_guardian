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

enum ThreatKind { regression, logic, configuration }

class Threat {
  Threat._(this.lane, this.name, this._fault, this._health, this._pace);

  final int lane;
  final String name;
  final ThreatKind _fault;
  final int _pace;
  int _distance = 0;
  int _health;

  double get progress => _distance.clamp(0, 100) / 100;
  int get health => _health;

  /// Read-only presentation metadata; does not change simulation behavior.
  ThreatKind get kind => _fault;
}

class Defense {
  const Defense._(this.lane, this.tool);

  final int lane;
  final GuardTool tool;
}

typedef _Spawn = ({
  int offset,
  int lane,
  String name,
  ThreatKind fault,
  int hp,
  int pace,
});

const List<List<_Spawn>> _patterns = [
  [
    (
      offset: 1,
      lane: 0,
      name: '누락된 회귀 검사',
      fault: ThreatKind.regression,
      hp: 6,
      pace: 20,
    ),
    (
      offset: 2,
      lane: 1,
      name: '빠진 예외 분기',
      fault: ThreatKind.logic,
      hp: 6,
      pace: 20,
    ),
    (
      offset: 4,
      lane: 0,
      name: '깨진 경계값',
      fault: ThreatKind.regression,
      hp: 8,
      pace: 20,
    ),
  ],
  [
    (
      offset: 1,
      lane: 2,
      name: '엇갈린 환경 설정',
      fault: ThreatKind.configuration,
      hp: 8,
      pace: 20,
    ),
    (
      offset: 2,
      lane: 0,
      name: '기존 동작 회귀',
      fault: ThreatKind.regression,
      hp: 9,
      pace: 20,
    ),
    (
      offset: 3,
      lane: 1,
      name: '뒤집힌 판단 분기',
      fault: ThreatKind.logic,
      hp: 9,
      pace: 25,
    ),
    (
      offset: 4,
      lane: 2,
      name: '누락된 기본 설정',
      fault: ThreatKind.configuration,
      hp: 8,
      pace: 25,
    ),
  ],
  [
    (
      offset: 1,
      lane: 0,
      name: '출시 막판 회귀',
      fault: ThreatKind.regression,
      hp: 9,
      pace: 25,
    ),
    (
      offset: 1,
      lane: 1,
      name: '처리 순서 착오',
      fault: ThreatKind.logic,
      hp: 12,
      pace: 25,
    ),
    (
      offset: 2,
      lane: 2,
      name: '미리보기 설정 충돌',
      fault: ThreatKind.configuration,
      hp: 12,
      pace: 25,
    ),
    (
      offset: 3,
      lane: 0,
      name: '겹쳐 들어온 수정',
      fault: ThreatKind.regression,
      hp: 10,
      pace: 20,
    ),
    (
      offset: 4,
      lane: 1,
      name: '놓친 경계 조건',
      fault: ThreatKind.logic,
      hp: 9,
      pace: 25,
    ),
    (
      offset: 5,
      lane: 2,
      name: '마지막 구성 차이',
      fault: ThreatKind.configuration,
      hp: 12,
      pace: 25,
    ),
  ],
];

class GuardGame {
  GuardGame();

  static const int laneCount = 3;
  static const int initialCredits = 8;
  static const int initialIntegrity = 8;
  static const List<String> waveTitles = ['초록불의 함정', '막판 수정 러시', '릴리스 직전 과부하'];

  int _wave = 1;
  int _credits = initialCredits;
  int _integrity = initialIntegrity;
  int _tick = 0;
  int _waveTick = 0;
  int _spawned = 0;
  GamePhase _phase = GamePhase.ready;
  String _message = '도구를 배치하고 첫 위협에 대비하세요.';
  final _threats = <Threat>[];
  final _defenses = <int, Defense>{};

  int get wave => _wave;
  int get credits => _credits;
  int get integrity => _integrity;
  int get tick => _tick;
  GamePhase get phase => _phase;
  String get message => _message;
  List<Threat> get threats => List.unmodifiable(_threats);
  List<Defense> get defenses => List.unmodifiable(
    _defenses.values.toList()..sort((a, b) => a.lane.compareTo(b.lane)),
  );

  /// Buy or replace one tool. A rejected action never consumes credits.
  bool deploy(int lane, GuardTool tool) {
    if (_phase == GamePhase.won || _phase == GamePhase.lost) return false;
    if (lane < 0 || lane >= laneCount) {
      _message = '배치할 레인을 선택하세요.';
      return false;
    }
    if (_defenses[lane]?.tool == tool) {
      _message = '이미 같은 도구가 배치돼 있어요.';
      return false;
    }
    if (_credits < tool.cost) {
      _message = '크레딧이 부족해요.';
      return false;
    }
    _credits -= tool.cost;
    _defenses[lane] = Defense._(lane, tool);
    _message = '${lane + 1}번 레인에 도구를 배치했어요.';
    return true;
  }

  void step() {
    if (_phase == GamePhase.won || _phase == GamePhase.lost) return;
    if (_phase == GamePhase.ready) {
      _phase = GamePhase.playing;
      _message = '1단계 시작: ${waveTitles.first}';
    }
    _tick++;
    _waveTick++;
    final pattern = _patterns[_wave - 1];
    while (_spawned < pattern.length && pattern[_spawned].offset <= _waveTick) {
      final entry = pattern[_spawned++];
      _threats.add(
        Threat._(entry.lane, entry.name, entry.fault, entry.hp, entry.pace),
      );
    }

    var handled = 0;
    for (final defense in _defenses.values) {
      Threat? target;
      for (final candidate in _threats) {
        if (candidate.lane == defense.lane &&
            (target == null || candidate._distance > target._distance)) {
          target = candidate;
        }
      }
      if (target == null) continue;
      target._health -= _damage(defense.tool, target._fault);
      if (target._health <= 0) {
        _threats.remove(target);
        _credits += 2;
        handled++;
      }
    }

    var breached = 0;
    for (final threat in _threats) {
      threat._distance += threat._pace;
      if (threat._distance >= 100) breached++;
    }
    _threats.removeWhere((threat) => threat._distance >= 100);
    if (breached > 0) {
      _integrity = (_integrity - 2 * breached).clamp(0, initialIntegrity);
      _message = '위협 $breached건이 통과했어요. 무결성 -${2 * breached}';
    } else if (handled > 0) {
      _message = '위협 $handled건을 막았어요. +${2 * handled} 크레딧';
    }
    if (_integrity == 0) {
      _phase = GamePhase.lost;
      _message = '릴리스가 중단됐어요. 도구 조합을 바꿔 다시 도전하세요.';
      return;
    }
    if (_spawned != pattern.length || _threats.isNotEmpty) return;

    if (_wave == _patterns.length) {
      _phase = GamePhase.won;
      _message = '릴리스를 지켰어요! 남은 무결성: $_integrity';
      return;
    }
    _wave++;
    _waveTick = 0;
    _spawned = 0;
    _credits += 2;
    _message = '$_wave단계 준비: ${waveTitles[_wave - 1]} (+2 크레딧)';
  }

  void restart() {
    _wave = 1;
    _credits = initialCredits;
    _integrity = initialIntegrity;
    _tick = 0;
    _waveTick = 0;
    _spawned = 0;
    _phase = GamePhase.ready;
    _message = '도구를 배치하고 첫 위협에 대비하세요.';
    _threats.clear();
    _defenses.clear();
  }

  static int _damage(GuardTool tool, ThreatKind fault) =>
      switch ((tool, fault)) {
        (GuardTool.test, ThreatKind.regression) => 3,
        (GuardTool.review, ThreatKind.logic) => 3,
        (GuardTool.sandbox, ThreatKind.configuration) => 4,
        _ => 1,
      };
}
