import 'dart:async';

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
  String _feedback = '';

  bool get _finished =>
      _game.phase == GamePhase.won || _game.phase == GamePhase.lost;

  void _run() {
    _timer?.cancel();
    setState(() => _paused = false);
    _timer = Timer.periodic(const Duration(milliseconds: 400), (_) {
      if (!mounted) return;
      final previousWave = _game.wave;
      setState(() {
        _feedback = '';
        _game.step();
        if (!_finished && _game.wave != previousWave) {
          _paused = true;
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
      _paused = false;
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
                          _controls(),
                          const SizedBox(height: 12),
                          _board(),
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
          label: '릴리스 무결성',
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
          const _Overline('01 / DEFENSE KIT'),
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
                    _Overline('02 / RELEASE PIPELINE'),
                    SizedBox(height: 4),
                    Text(
                      '방어 경로',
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
          const SizedBox(height: 8),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('위협 유입', style: _mutedStyle),
              Text('릴리스 게이트 →', style: _mutedStyle),
            ],
          ),
          const SizedBox(height: 5),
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
    final tools = _game.defenses.where((d) => d.lane == lane).toList();
    return Semantics(
      label: '${_laneNames[lane]} 방어 경로',
      hint: '선택한 ${_selected.title} 배치',
      child: Material(
        color: const Color(0xff0e1927),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(9),
          side: const BorderSide(color: _edge),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('lane-$lane'),
          onTap: _finished ? null : () => _deploy(lane),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      _laneNames[lane],
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 6),
                    if (tools.isEmpty)
                      const Expanded(child: Text('눌러서 배치', style: _mutedStyle))
                    else
                      Expanded(
                        child: Wrap(
                          spacing: 4,
                          runSpacing: 2,
                          children: [
                            for (final defense in tools)
                              _Badge(
                                label: defense.tool.title,
                                color: defense.tool.tint,
                              ),
                          ],
                        ),
                      ),
                    if (dangers.isNotEmpty)
                      Text(
                        '위협 ${dangers.length}',
                        style: const TextStyle(color: _red, fontSize: 10),
                      ),
                  ],
                ),
                SizedBox(
                  height: 36,
                  child: LayoutBuilder(
                    builder: (context, c) => Stack(
                      clipBehavior: Clip.hardEdge,
                      children: [
                        Positioned(
                          left: 1,
                          right: 1,
                          top: 18,
                          child: Container(height: 1, color: _edge),
                        ),
                        Positioned(
                          right: 1,
                          top: 9,
                          bottom: 7,
                          child: Container(width: 2, color: _mint),
                        ),
                        for (var i = 0; i < dangers.length; i++)
                          Positioned(
                            left:
                                (c.maxWidth - 70)
                                    .clamp(0, double.infinity)
                                    .toDouble() *
                                dangers[i].progress.clamp(0.0, 1.0).toDouble(),
                            top: i.isEven ? 0 : 15,
                            child: Tooltip(
                              message:
                                  '${dangers[i].name} · 체력 ${dangers[i].health}',
                              child: Semantics(
                                label:
                                    '${dangers[i].name}, 체력 ${dangers[i].health}',
                                child: Container(
                                  constraints: const BoxConstraints(
                                    maxWidth: 70,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xff431f30),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(color: _red),
                                  ),
                                  child: Text(
                                    dangers[i].name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: _red,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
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
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _Overline('◈  RELEASE GUARDIAN / LOCAL TRAINING BUILD'),
      SizedBox(height: 5),
      Text(
        '릴리스 가디언',
        style: TextStyle(
          color: _ink,
          fontSize: 34,
          height: 1.2,
          fontWeight: FontWeight.w900,
        ),
      ),
      SizedBox(height: 4),
      Text(
        '배포 직전, 그럴듯한 오류가 몰려온다.',
        style: TextStyle(color: _muted, fontSize: 14),
      ),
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
      color: _panel,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: _edge),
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
        Icon(icon, size: 17, color: color),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: _mutedStyle),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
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
