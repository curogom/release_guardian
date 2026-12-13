enum ThreatKind { regression, logic, configuration }

enum GuardDifficulty {
  casual(coreIntegrity: 10, healthDelta: -2, paceDelta: -2, breachDamage: 1),
  standard(coreIntegrity: 8, healthDelta: 0, paceDelta: 0, breachDamage: 2),
  hardcore(coreIntegrity: 6, healthDelta: 2, paceDelta: 1, breachDamage: 2);

  const GuardDifficulty({
    required this.coreIntegrity,
    required this.healthDelta,
    required this.paceDelta,
    required this.breachDamage,
  });

  final int coreIntegrity;
  final int healthDelta;
  final int paceDelta;
  final int breachDamage;
}

typedef ThreatSpawn = ({
  int offset,
  int lane,
  String name,
  ThreatKind fault,
  int hp,
  int pace,
});

const drillPatterns = [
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

class WavePlan {
  WavePlan(
    this.title,
    this.story,
    this.minimumTicks,
    List<ThreatSpawn> threats, {
    this.bossIndex,
  }) : threats = List.unmodifiable(threats);

  final String title;
  final String story;
  final int minimumTicks;
  final int? bossIndex;
  final List<ThreatSpawn> threats;
}

enum GuardStage {
  firstRelease('첫 배포', 'A 길에서 시작해 후반에 세 길의 오류가 섞입니다.', 8),
  changeRush('막판 수정 러시', '공격 대열마다 오류가 몰리는 길이 바뀝니다.', 10),
  trafficSurge('트래픽 폭주', '세 길의 공격 간격이 짧고 갑옷이 두껍습니다.', 10),
  securityPatch('긴급 보안 패치', '같은 길에 다른 유형의 강한 적이 번갈아 옵니다.', 10),
  drill('빠른 훈련', '짧은 세 웨이브로 기본 배치와 상성을 연습합니다.', 8),
  endless('무한 방어', '계속 강해지는 오류를 막고 최고 웨이브에 도전합니다.', 10);

  const GuardStage(this.title, this.description, this.credits);

  final String title;
  final String description;
  final int credits;

  static const campaign = [
    firstRelease,
    changeRush,
    trafficSurge,
    securityPatch,
  ];

  bool get hasDifficulty => campaign.contains(this);

  List<WavePlan> get waves => wavesFor(GuardDifficulty.standard);

  List<WavePlan> wavesFor(GuardDifficulty difficulty) => this == endless
      ? const []
      : this == firstRelease
      ? _firstReleasePlans[difficulty] ?? _stagePlans[this]!
      : _stagePlans[this]!;
}

// A group describes the types entering A/B/C. Each listed pattern repeats
// until the wave is filled, with a fixed cadence and a short drain period.
typedef _WaveRecipe = ({
  String title,
  String story,
  int ticks,
  int cadence,
  int armor,
  int pace,
  List<String> groups,
});

const _waveTitles = ['초록불의 함정', '막판 수정 러시', '릴리스 직전 과부하'];
const _firstStories = [
  '성공 로그만 믿지 마세요.',
  '작은 수정에도 빠진 조건이 있습니다.',
  '실패 하나가 전체로 번지지 않게.',
];

const Map<GuardStage, List<_WaveRecipe>> _recipes = {
  GuardStage.firstRelease: [
    (
      title: '초록불의 함정',
      story: '성공 로그만 믿지 마세요.',
      ticks: 46,
      cadence: 7,
      armor: 6,
      pace: 16,
      groups: ['R--'],
    ),
    (
      title: '막판 수정 러시',
      story: '작은 수정에도 빠진 조건이 있습니다.',
      ticks: 100,
      cadence: 8,
      armor: 8,
      pace: 17,
      // One lane at a time. The cadence leaves time to read each new entry.
      groups: [
        'R--',
        'R--',
        'R--',
        'R--',
        '-L-',
        '-L-',
        '-L-',
        '-L-',
        '--C',
        '--C',
        '--C',
        '--C',
      ],
    ),
    (
      title: '릴리스 직전 과부하',
      story: '실패 하나가 전체로 번지지 않게.',
      ticks: 134,
      cadence: 8,
      armor: 13,
      pace: 17,
      groups: ['LCR', 'CRL', 'RLC', 'LRC'],
    ),
  ],
  GuardStage.changeRush: [
    (
      title: '수정 대기열',
      story: '수정 요청이 동시에 도착합니다.',
      ticks: 100,
      cadence: 9,
      armor: 8,
      pace: 16,
      groups: ['RLC', '-LC', 'RL-'],
    ),
    (
      title: '충돌의 연쇄',
      story: '앞선 수정이 다른 경로의 가정을 깨뜨렸습니다.',
      ticks: 116,
      cadence: 8,
      armor: 12,
      pace: 17,
      groups: ['CLR', 'RLC', 'LR-'],
    ),
    (
      title: '마지막 변경 묶음',
      story: '들어오는 오류를 보고 방어를 재배치하세요.',
      ticks: 129,
      cadence: 8,
      armor: 14,
      pace: 18,
      groups: ['LCR', 'LRC', 'CRL', 'RLC'],
    ),
  ],
  GuardStage.trafficSurge: [
    (
      title: '동시 접속 증가',
      story: '세 경로의 대기열이 빠르게 차오릅니다.',
      ticks: 105,
      cadence: 8,
      armor: 9,
      pace: 16,
      groups: ['RLC', 'RLC', 'RL-'],
    ),
    (
      title: '포화 구간',
      story: '테스트가 밀리면 판단과 환경 오류가 뒤따릅니다.',
      ticks: 121,
      cadence: 7,
      armor: 12,
      pace: 18,
      groups: ['RLL', 'CRC', 'LCR', '-LC'],
    ),
    (
      title: '피크 트래픽',
      story: '길 하나만 비어도 본부까지 밀려듭니다.',
      ticks: 139,
      cadence: 7,
      armor: 15,
      pace: 18,
      groups: ['LCR', 'RCL', 'CRL', 'RLC'],
    ),
  ],
  GuardStage.securityPatch: [
    (
      title: '긴급 패치 도착',
      story: '패치가 의도한 취약점만 고쳤는지 먼저 확인합니다.',
      ticks: 110,
      cadence: 8,
      armor: 9,
      pace: 17,
      groups: ['RLC', 'RLC', '-LC'],
    ),
    (
      title: '예외 경로',
      story: '정상 경로를 통과한 변경이 예외 처리에서 깨집니다.',
      ticks: 130,
      cadence: 8,
      armor: 13,
      pace: 18,
      groups: ['LCC', 'C-R', 'RRL', 'LRL'],
    ),
    (
      title: '격리 실패',
      story: '마지막 변경을 격리해 기존 방어선을 지키세요.',
      ticks: 150,
      cadence: 8,
      armor: 15,
      pace: 17,
      groups: ['CLR', 'LCR', 'RLC', 'CRL'],
    ),
  ],
};

List<WavePlan> _buildWaves(List<_WaveRecipe> recipes) => List.unmodifiable([
  for (var wave = 0; wave < recipes.length; wave++)
    WavePlan(
      recipes[wave].title,
      recipes[wave].story,
      recipes[wave].ticks,
      _buildSpawns(recipes[wave], wave),
    ),
]);

List<ThreatSpawn> _buildSpawns(_WaveRecipe recipe, int wave) {
  final spawns = <ThreatSpawn>[];
  for (
    var packet = 0, tick = 1;
    tick <= recipe.ticks - 8;
    packet++, tick += recipe.cadence
  ) {
    final group = recipe.groups[packet % recipe.groups.length];
    for (var lane = 0; lane < group.length; lane++) {
      final kind = switch (group[lane]) {
        'R' => ThreatKind.regression,
        'L' => ThreatKind.logic,
        'C' => ThreatKind.configuration,
        _ => null,
      };
      if (kind == null) continue;
      final names = _names[kind]!;
      spawns.add((
        offset: tick + lane,
        lane: lane,
        name: names[(packet + wave) % names.length],
        fault: kind,
        hp: recipe.armor + (packet + lane) % 3,
        pace: recipe.pace + (packet + lane) % 2,
      ));
    }
  }
  return spawns;
}

const _names = {
  ThreatKind.regression: ['누락된 회귀 검사', '깨진 경계값', '출시 막판 회귀'],
  ThreatKind.logic: ['빠진 예외 분기', '뒤집힌 판단 분기', '처리 순서 착오'],
  ThreatKind.configuration: ['엇갈린 환경 설정', '누락된 기본 설정', '미리보기 설정 충돌'],
};

final _stagePlans = {
  GuardStage.drill: List<WavePlan>.unmodifiable([
    for (var i = 0; i < drillPatterns.length; i++)
      WavePlan(_waveTitles[i], _firstStories[i], 0, drillPatterns[i]),
  ]),
  for (final entry in _recipes.entries) entry.key: _buildWaves(entry.value),
};

// Keep the tutorial waves shared. The first finale adds mixed threats in
// smaller groups before the campaign's other stages regularly use all lanes.
final _firstReleasePlans = {
  GuardDifficulty.casual: _firstReleaseWithFinale(
    armor: 9,
    groups: [
      'R--',
      '-L-',
      '--C',
      'L--',
      '-C-',
      '--R',
      'CR-',
      '-LC',
      'R-L',
      '-RC',
      'L-C',
      'CR-',
      'RL-',
      '-CR',
      'C-L',
      'L-C',
    ],
  ),
  GuardDifficulty.standard: _firstReleaseWithFinale(
    armor: 11,
    cadence: 6,
    groups: [
      'L--',
      '-C-',
      '--R',
      'R--',
      '-L-',
      '--C',
      'CR-',
      '-LC',
      'R-L',
      'LRC',
      'CRL',
      'RLC',
      'LRC',
      'RLC',
      'CRL',
      'LCR',
      'CRL',
      'RLC',
      'LRC',
      'RLC',
      'CRL',
    ],
  ),
};

List<WavePlan> _firstReleaseWithFinale({
  required int armor,
  int? cadence,
  required List<String> groups,
}) {
  final existing = _stagePlans[GuardStage.firstRelease]!;
  final finale = _recipes[GuardStage.firstRelease]!.last;
  return List.unmodifiable([
    existing[0],
    existing[1],
    WavePlan(
      finale.title,
      finale.story,
      finale.ticks,
      _buildSpawns((
        title: finale.title,
        story: finale.story,
        ticks: finale.ticks,
        cadence: cadence ?? finale.cadence,
        armor: armor,
        pace: 16,
        groups: groups,
      ), 2),
    ),
  ]);
}
