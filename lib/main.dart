import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'game.dart';

void main() => runApp(const ReleaseGuardianApp());

const _ink = Color(0xffeef6fa);
const _muted = Color(0xff9db2c7);
const _canvas = Color(0xff09131f);
const _panel = Color(0xff111f2f);
const _edge = Color(0xff263b4e);
const _mint = Color(0xff84ead5);
const _amber = Color(0xffffcc89);
const _red = Color(0xffff9eaa);
const _waveNames = ['초록불의 함정', '막판 수정 러시', '릴리스 직전 과부하'];
const _laneNames = ['A · 빌드', 'B · 검토', 'C · 실행'];

extension on GuardTool {
  String get title => switch (this) {
    GuardTool.test => '테스트',
    GuardTool.review => '리뷰',
    GuardTool.sandbox => '샌드박스',
  };
  String get keyName => switch (this) {
    GuardTool.test => 'tool-ci',
    GuardTool.review => 'tool-review',
    GuardTool.sandbox => 'tool-sandbox',
  };
  IconData get icon => switch (this) {
    GuardTool.test => Icons.rule_outlined,
    GuardTool.review => Icons.fact_check_outlined,
    GuardTool.sandbox => Icons.shield_outlined,
  };
  Color get tint => switch (this) {
    GuardTool.test => _mint,
    GuardTool.review => Color(0xffbad1ff),
    GuardTool.sandbox => Color(0xffddbdff),
  };
}

extension on Threat {
  String get displayName => switch (name) {
    '누락된 회귀 검사' => '회귀 검사 누락',
    '엇갈린 환경 설정' => '환경 설정 충돌',
    '뒤집힌 판단 분기' => '판단 분기 역전',
    '누락된 기본 설정' => '기본 설정 누락',
    '미리보기 설정 충돌' => '미리보기 충돌',
    '겹쳐 들어온 수정' => '수정 충돌',
    '마지막 구성 차이' => '구성 차이',
    _ => name,
  };
  Color get tint => switch (kind) {
    ThreatKind.regression => _red,
    ThreatKind.logic => _amber,
    ThreatKind.configuration => const Color(0xffff86d0),
  };
  IconData get icon => switch (kind) {
    ThreatKind.regression => Icons.bug_report,
    ThreatKind.logic => Icons.call_split,
    ThreatKind.configuration => Icons.settings,
  };
}

class ReleaseGuardianApp extends StatelessWidget {
  const ReleaseGuardianApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: '릴리스 가디언',
    theme: ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: _mint,
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: _canvas,
      fontFamily: 'Apple SD Gothic Neo',
      fontFamilyFallback: const ['Apple SD Gothic Neo', 'Noto Sans CJK KR'],
    ),
    home: const _GameScreen(),
  );
}

class _GameScreen extends StatefulWidget {
  const _GameScreen();

  @override
  State<_GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<_GameScreen> {
  final GuardGame _game = GuardGame();
  GuardTool _selected = GuardTool.test;
  Timer? _timer;
  bool _paused = false;
  bool _intermission = false;
  bool _reduceMotion = false;
  bool _breach = false;
  List<({int lane, double progress})> _shots = [];
  String _feedback = '';

  bool get _finished =>
      _game.phase == GamePhase.won || _game.phase == GamePhase.lost;

  void _run() {
    _timer?.cancel();
    setState(() {
      _paused = false;
      _intermission = false;
    });
    _timer = Timer.periodic(const Duration(milliseconds: 400), (_) {
      if (!mounted) return;
      final previousWave = _game.wave;
      setState(() {
        _feedback = '';
        final integrity = _game.integrity;
        _shots = [
          for (final d in _game.defenses)
            for (final t
                in _game.threats.where((t) => t.lane == d.lane).take(1))
              (lane: d.lane, progress: t.progress),
        ];
        _game.step();
        _breach = _game.integrity < integrity;
        if (!_finished && _game.wave != previousWave) {
          _paused = true;
          _intermission = true;
          _feedback = '${_game.wave}웨이브 준비: 도구를 배치하고 계속하세요.';
        }
      });
      if (_finished || _paused) _timer?.cancel();
    });
  }

  void _start() {
    if (_game.phase != GamePhase.ready) return;
    setState(() {
      _feedback = '';
      _game.step();
    });
    if (!_finished) _run();
  }

  void _togglePause() {
    if (_game.phase != GamePhase.playing) return;
    if (_paused) {
      _run();
    } else {
      _timer?.cancel();
      setState(() => _paused = true);
    }
  }

  void _restart() {
    _timer?.cancel();
    setState(() {
      _game.restart();
      _shots = [];
      _breach = false;
      _paused = false;
      _intermission = false;
      _selected = GuardTool.test;
      _feedback = '';
    });
  }

  void _deploy(int lane) {
    if (_finished) return;
    setState(() {
      final placed = _game.deploy(lane, _selected);
      _feedback = placed
          ? '${_laneNames[lane]} 경로에 ${_selected.title} 배치'
          : _game.message;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: MediaQuery.sizeOf(context).width < 830
          ? _quickControls()
          : null,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xff143443), _canvas, _canvas],
            stops: [0, .49, 1],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 830;
              final padding = constraints.maxWidth >= 1000 ? 28.0 : 14.0;
              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  padding,
                  wide ? 26 : 14,
                  padding,
                  24,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1110),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _Header(),
                        const SizedBox(height: 14),
                        _hud(),
                        const SizedBox(height: 14),
                        if (wide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 68, child: _board()),
                              const SizedBox(width: 12),
                              Expanded(flex: 32, child: _controls()),
                            ],
                          )
                        else ...[
                          _board(),
                          const SizedBox(height: 8),
                          Text(
                            '장비 선택 → 레인 터치 · 교체 시에도 크레딧을 사용합니다.',
                            style: _mutedStyle,
                          ),
                        ],
                        const SizedBox(height: 12),
                        const Text(
                          '릴리스 훈련용 게임입니다. 실제 저장소, 시스템 또는 배포 서비스에 연결되지 않습니다.',
                          style: TextStyle(color: _muted, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _quickControls() => SafeArea(
    top: false,
    child: Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: const BoxDecoration(
        color: _panel,
        border: Border(top: BorderSide(color: _edge)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              for (final tool in GuardTool.values)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: OutlinedButton(
                      key: Key(tool.keyName),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        minimumSize: const Size(48, 48),
                        backgroundColor: _selected == tool
                            ? tool.tint.withValues(alpha: .16)
                            : Colors.transparent,
                        side: BorderSide(
                          color: _selected == tool ? tool.tint : _edge,
                        ),
                      ),
                      onPressed: _finished
                          ? null
                          : () => setState(() => _selected = tool),
                      child: Text(
                        '${tool.title} ${tool.cost}',
                        style: TextStyle(fontSize: 12, color: tool.tint),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(switch (_selected) {
            GuardTool.test => '회귀 결함에 강함 · 3 피해',
            GuardTool.review => '판단 결함에 강함 · 3 피해',
            GuardTool.sandbox => '환경 위험에 강함 · 4 피해',
          }, style: TextStyle(color: _selected.tint, fontSize: 11)),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: Key(
                    _finished
                        ? 'finished'
                        : _game.phase == GamePhase.ready
                        ? 'start'
                        : 'pause',
                  ),
                  onPressed: _finished
                      ? _restart
                      : _game.phase == GamePhase.ready
                      ? _start
                      : _togglePause,
                  icon: Icon(
                    _finished
                        ? Icons.restart_alt
                        : _game.phase == GamePhase.playing && !_paused
                        ? Icons.pause
                        : Icons.play_arrow,
                  ),
                  label: Text(
                    _finished
                        ? '다시 도전'
                        : _game.phase == GamePhase.ready
                        ? '시작'
                        : _paused
                        ? '계속'
                        : '일시정지',
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                key: const Key('restart'),
                tooltip: '다시 시작',
                onPressed: _restart,
                icon: const Icon(Icons.restart_alt),
              ),
              IconButton(
                tooltip: '모션 줄이기',
                isSelected: _reduceMotion,
                onPressed: () => setState(() => _reduceMotion = !_reduceMotion),
                icon: Icon(
                  _reduceMotion
                      ? Icons.motion_photos_off
                      : Icons.motion_photos_on,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _hud() {
    final wave = _game.wave.clamp(1, 3).toInt();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _Meter(
          key: const Key('wave'),
          label: '웨이브 $wave / 3',
          value: _waveNames[wave - 1],
          color: _mint,
          icon: Icons.waves,
        ),
        _Meter(
          key: const Key('integrity'),
          label: '코어 무결성',
          value: '${_game.integrity}',
          color: _game.integrity <= 2 ? _red : _ink,
          icon: Icons.favorite_border,
        ),
        _Meter(
          key: const Key('credits'),
          label: '크레딧',
          value: '${_game.credits}',
          color: _amber,
          icon: Icons.bolt_outlined,
        ),
      ],
    );
  }

  Widget _controls() {
    return _Frame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Overline('ARSENAL / 방어 장비'),
          const SizedBox(height: 4),
          const Text(
            '도구 선택',
            style: TextStyle(
              color: _ink,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          const Text('도구를 고르고 방어 경로를 눌러 배치하세요.', style: _mutedStyle),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _selected.tint.withValues(alpha: .08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(_selected.icon, color: _selected.tint, size: 30),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    switch (_selected) {
                      GuardTool.test => '테스트 / 회귀 결함에 3 피해',
                      GuardTool.review => '코드 리뷰 / 판단 결함에 3 피해',
                      GuardTool.sandbox => '샌드박스 / 환경 위험에 4 피해',
                    },
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final tool in GuardTool.values)
                ChoiceChip(
                  key: Key(tool.keyName),
                  label: Wrap(
                    spacing: 4,
                    children: [
                      Text(tool.title),
                      Text(
                        '${tool.cost}',
                        style: const TextStyle(color: _amber, fontSize: 11),
                      ),
                    ],
                  ),
                  avatar: Icon(tool.icon, size: 17, color: tool.tint),
                  selected: _selected == tool,
                  showCheckmark: false,
                  labelStyle: TextStyle(
                    color: _selected == tool ? tool.tint : _ink,
                  ),
                  selectedColor: const Color(0xff253d47),
                  side: BorderSide(
                    color: _selected == tool ? tool.tint : _edge,
                  ),
                  onSelected: _finished
                      ? null
                      : (_) => setState(() {
                          _selected = tool;
                          _feedback = '';
                        }),
                ),
            ],
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('모션 줄이기', style: TextStyle(fontSize: 12)),
            value: _reduceMotion,
            onChanged: (value) => setState(() => _reduceMotion = value),
          ),
          const SizedBox(height: 9),
          const Text(
            '테스트는 숨은 실패, 리뷰는 그럴듯한 결함, 샌드박스는 실행 위험에 대비합니다.',
            style: _mutedStyle,
          ),
          const SizedBox(height: 11),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              if (_game.phase == GamePhase.ready)
                FilledButton.icon(
                  key: const Key('start'),
                  onPressed: _start,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('시작'),
                ),
              if (_game.phase == GamePhase.playing)
                FilledButton.icon(
                  key: const Key('pause'),
                  onPressed: _togglePause,
                  icon: Icon(_paused ? Icons.play_arrow : Icons.pause),
                  label: Text(_paused ? '계속' : '일시정지'),
                ),
              OutlinedButton.icon(
                key: const Key('restart'),
                onPressed: _restart,
                icon: const Icon(Icons.restart_alt),
                label: const Text('다시 시작'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _board() {
    final (stateLabel, stateColor) = switch (_game.phase) {
      GamePhase.ready => ('대기', _muted),
      GamePhase.playing when _paused => ('일시정지', _amber),
      GamePhase.playing => ('방어 중', _mint),
      GamePhase.won => ('릴리스 준비 완료', _mint),
      GamePhase.lost => ('릴리스 보류', _red),
    };
    final summary = _feedback.isEmpty ? _game.message : _feedback;
    return _Frame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Overline('SECTOR 07 / 릴리스 방어선'),
                    SizedBox(height: 4),
                    Text(
                      '코어를 지켜라',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              _Badge(label: stateLabel, color: stateColor),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _game.integrity / GuardGame.initialIntegrity,
              minHeight: 5,
              color: _breach ? _red : _mint,
              backgroundColor: _edge,
            ),
          ),
          const SizedBox(height: 10),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('FAULT RIFT  →', style: _mutedStyle),
              Text('RELEASE CORE', style: _mutedStyle),
            ],
          ),
          const SizedBox(height: 5),
          if (_finished) ...[
            Center(
              child: Icon(
                _game.phase == GamePhase.won ? Icons.verified : Icons.gpp_bad,
                size: 52,
                color: stateColor,
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                _game.phase == GamePhase.won ? '배포 성공' : '방어선 붕괴',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: stateColor,
                ),
              ),
            ),
            Center(
              child: Text(
                'WAVE ${_game.wave} / 3   •   CORE ${_game.integrity} / 8',
                style: _mutedStyle,
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (_paused && !_finished) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(6),
              margin: const EdgeInsets.only(bottom: 6),
              decoration: BoxDecoration(
                color: _amber.withValues(alpha: .1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _amber.withValues(alpha: .5)),
              ),
              child: Text(
                _intermission
                    ? '${_game.wave}웨이브 준비 · 장비를 배치한 뒤 계속'
                    : '일시정지 · 장비를 배치한 뒤 계속',
                style: const TextStyle(
                  color: _amber,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ),
          ],
          for (var lane = 0; lane < 3; lane++) ...[
            _lane(lane),
            const SizedBox(height: 7),
          ],
          Semantics(
            liveRegion: true,
            child: Container(
              key: const Key('status-message'),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: _finished ? stateColor.withValues(alpha: .10) : _canvas,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _finished ? stateColor : _edge),
              ),
              child: Text(
                _finished
                    ? '$stateLabel · ${_game.message}'
                    : _paused && _feedback.isEmpty
                    ? '도구를 배치할 수 있어요. 계속을 누르면 플레이가 재개됩니다.'
                    : summary,
                style: TextStyle(
                  color: _finished ? stateColor : _muted,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _lane(int lane) {
    final dangers = _game.threats.where((t) => t.lane == lane).toList();
    final threatStride = 42.0 * MediaQuery.textScalerOf(context).scale(12) / 12;
    final tools = _game.defenses.where((d) => d.lane == lane).toList();
    final tint = tools.isEmpty ? _selected.tint : tools.first.tool.tint;
    final calm = _reduceMotion || MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: '${_laneNames[lane]} 방어 경로',
      hint: '선택한 ${_selected.title} 배치',
      child: Material(
        color: const Color(0xff0b1728),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: _breach ? _red : tint.withValues(alpha: .4)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('lane-$lane'),
          onTap: _finished ? null : () => _deploy(lane),
          child: SizedBox(
            height: math.max(112, 28 + 2 * threatStride),
            child: LayoutBuilder(
              builder: (context, c) => Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _CircuitPainter(
                        tint: tint,
                        occupied: tools.isNotEmpty,
                        breach: _breach,
                        shots: calm || _finished
                            ? []
                            : _shots
                                  .where((s) => s.lane == lane)
                                  .map((s) => s.progress)
                                  .toList(),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 10,
                    top: 8,
                    child: Text(
                      _laneNames[lane],
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Positioned(
                    right: 10,
                    top: 8,
                    child: Text(
                      dangers.isEmpty ? 'CLEAR' : '위협 ${dangers.length}',
                      style: TextStyle(
                        fontSize: 10,
                        color: dangers.isEmpty ? _muted : _red,
                      ),
                    ),
                  ),
                  Positioned(
                    right: 44,
                    top: 42,
                    child: Column(
                      children: [
                        Icon(
                          tools.isEmpty
                              ? Icons.add_circle_outline
                              : tools.first.tool.icon,
                          color: tint,
                          size: 30,
                        ),
                        Text(
                          tools.isEmpty ? '배치' : tools.first.tool.title,
                          style: TextStyle(
                            color: tint,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Positioned(
                    right: 4,
                    top: 78,
                    child: Text(
                      '릴리스',
                      style: TextStyle(fontSize: 9, color: _mint),
                    ),
                  ),
                  for (var i = 0; i < dangers.length; i++)
                    AnimatedPositioned(
                      key: ObjectKey(dangers[i]),
                      duration: Duration(
                        milliseconds: calm || _paused ? 0 : 320,
                      ),
                      curve: Curves.easeOut,
                      left:
                          10 +
                          (c.maxWidth - 200).clamp(0, double.infinity) *
                              dangers[i].progress,
                      top: 26 + (i % 2) * threatStride,
                      child: Tooltip(
                        message: '${dangers[i].name} · 체력 ${dangers[i].health}',
                        child: Container(
                          width: 96,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xff411d3d),
                            borderRadius: BorderRadius.circular(
                              dangers[i].kind == ThreatKind.configuration
                                  ? 14
                                  : dangers[i].kind == ThreatKind.logic
                                  ? 2
                                  : 6,
                            ),
                            border: Border.all(color: dangers[i].tint),
                            boxShadow: [
                              BoxShadow(
                                color: dangers[i].tint.withValues(alpha: .15),
                                blurRadius: 12,
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    dangers[i].icon,
                                    color: dangers[i].tint,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'HP ${dangers[i].health}',
                                    style: const TextStyle(
                                      color: _red,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                dangers[i].displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.1,
                                  color: _ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const _mutedStyle = TextStyle(color: _muted, fontSize: 11);

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const _Overline('◈  RELEASE GUARDIAN    /    NEURAL DEFENSE'),
      const SizedBox(height: 5),
      const Text(
        '릴리스 가디언',
        style: TextStyle(
          color: _ink,
          fontSize: 34,
          height: 1.2,
          fontWeight: FontWeight.w900,
        ),
      ),
      if (MediaQuery.sizeOf(context).width >= 830) ...const [
        SizedBox(height: 4),
        Text(
          '배포 직전, 그럴듯한 오류가 몰려온다.',
          style: TextStyle(color: _muted, fontSize: 14),
        ),
      ],
    ],
  );
}

class _Frame extends StatelessWidget {
  const _Frame({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xff162b41), _panel],
      ),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: _edge),
      boxShadow: const [
        BoxShadow(
          color: Color(0x55000000),
          blurRadius: 28,
          offset: Offset(0, 10),
        ),
      ],
    ),
    child: child,
  );
}

class _Overline extends StatelessWidget {
  const _Overline(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      color: _mint,
      fontSize: 10,
      letterSpacing: 1.2,
      fontWeight: FontWeight.w800,
    ),
  );
}

class _Meter extends StatelessWidget {
  const _Meter({
    super.key,
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });
  final String label, value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      color: _panel,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: _edge),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (MediaQuery.sizeOf(context).width >= 500) ...[
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 6),
        ],
        SizedBox(
          width: MediaQuery.sizeOf(context).width < 500 ? 80 : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: _mutedStyle),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .11),
      borderRadius: BorderRadius.circular(5),
      border: Border.all(color: color.withValues(alpha: .45)),
    ),
    child: Text(
      label,
      style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700),
    ),
  );
}

/// Procedural circuit arena: no downloaded art or runtime assets.
class _CircuitPainter extends CustomPainter {
  const _CircuitPainter({
    required this.tint,
    required this.occupied,
    required this.breach,
    required this.shots,
  });
  final Color tint;
  final bool occupied, breach;
  final List<double> shots;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final w = size.width;
    final h = size.height;
    p.color = tint.withValues(alpha: .08);
    for (double x = -h; x < w; x += 28) {
      canvas.drawLine(Offset(x, h), Offset(x + h, 0), p);
    }
    final center = Offset(w - 64, 57);
    p.color = tint.withValues(alpha: .22);
    for (final y in [40.0, 62.0, 84.0]) {
      final path = Path()
        ..moveTo(0, y)
        ..lineTo(w * .45, y)
        ..lineTo(w * .6, 62)
        ..lineTo(w - 26, 62);
      canvas.drawPath(path, p);
    }
    p
      ..color = breach ? _red : tint
      ..strokeWidth = 2;
    final hex = Path();
    for (var i = 0; i < 6; i++) {
      final angle = math.pi / 3 * i;
      final x = center.dx + 22 * math.cos(angle);
      final y = center.dy + 22 * math.sin(angle);
      if (i == 0) {
        hex.moveTo(x, y);
      } else {
        hex.lineTo(x, y);
      }
    }
    hex.close();
    canvas.drawPath(hex, p);
    canvas.drawCircle(
      const Offset(3, 62),
      20,
      p..color = _red.withValues(alpha: .5),
    );
    if (occupied) {
      canvas.drawCircle(center, 28, p..color = tint.withValues(alpha: .2));
    }
    p
      ..color = breach ? _red : _mint
      ..strokeWidth = 1.5;
    final rack = RRect.fromRectAndRadius(
      Rect.fromLTWH(w - 28, 33, 23, 39),
      const Radius.circular(4),
    );
    canvas.drawRRect(rack, Paint()..color = const Color(0xff153e42));
    canvas.drawRRect(rack, p);
    for (var row = 0; row < 3; row++) {
      final y = 42.0 + row * 10;
      canvas.drawLine(Offset(w - 23, y), Offset(w - 10, y), p);
      canvas.drawCircle(Offset(w - 10, y), 1.5, Paint()..color = p.color);
    }
    canvas.drawLine(Offset(w - 40, 57), Offset(w - 29, 57), p);
    for (final progress in shots) {
      final target = Offset(
        58 + (w - 200).clamp(0, double.infinity) * progress,
        52,
      );
      canvas.drawLine(
        center,
        target,
        p
          ..color = tint.withValues(alpha: .24)
          ..strokeWidth = 7,
      );
      canvas.drawLine(
        center,
        target,
        p
          ..color = tint
          ..strokeWidth = 1.5,
      );
      canvas.drawCircle(target, 10, p);
      canvas.drawLine(
        target - const Offset(0, 15),
        target + const Offset(0, 15),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CircuitPainter oldDelegate) => true;
}
