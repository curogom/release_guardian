import 'package:material_ui/material_ui.dart';

import '../audio/game_audio.dart';
import '../engine/guard_game.dart';
import '../state/player_profile.dart';
import 'game_screen.dart';
import 'theme/arena_style.dart';
import 'theme/guardian_theme.dart';
import 'widgets/battlefield_art.dart';
import 'widgets/campaign_page.dart';
import 'widgets/villain_codex.dart';
import 'widgets/enemy_actor.dart';
import 'widgets/player_settings.dart';
import 'widgets/tactical_kit.dart';

class TitleScreen extends StatelessWidget {
  const TitleScreen({super.key, required this.profile, required this.audio});

  final PlayerProfile profile;
  final GameAudio audio;

  void _map(BuildContext context, {GuardStage? stage}) {
    final navigator = Navigator.of(context);
    navigator.push<void>(
      MaterialPageRoute(
        builder: (_) => StageScreen(
          profile: profile,
          audio: audio,
          initialStage: stage ?? GuardStage.firstRelease,
        ),
      ),
    );
    if (stage != null) {
      _openBattle(context, stage, GuardDifficulty.standard, profile, audio);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: profile,
    builder: (context, _) {
      final unlocked = GuardStage.campaign.where(profile.isUnlocked).last;
      final gradesByStage = [
        for (final stage in GuardStage.campaign)
          {
            for (final difficulty in GuardDifficulty.values)
              ?profile.record(stage, difficulty)?.grade,
          },
      ];
      final cleared = gradesByStage.where((grades) => grades.isNotEmpty).length;
      final ranked = gradesByStage
          .where((grades) => grades.contains('S'))
          .length;
      return CampaignPage(
        center: true,
        child: LayoutBuilder(
          builder: (context, bounds) {
            final wide = bounds.maxWidth >= 710;
            final scale = MediaQuery.textScalerOf(context);
            final intro = Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      size: 29,
                      color: tacticalAccent,
                    ),
                    SizedBox(width: 9),
                    Flexible(
                      child: Text(
                        'Flutter로 만든 타워 디펜스',
                        style: TextStyle(
                          color: tacticalAccent,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.15,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '릴리스 가디언',
                  style: TextStyle(
                    color: ink,
                    fontSize: wide ? 56 : 37,
                    height: 1.10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  '여섯 진입구에서 몰려오는 버그를 막고 배포를 지켜요.',
                  style: TextStyle(color: muted, fontSize: 14, height: 1.4),
                ),
                const SizedBox(height: 15),
                TacticalPanel(
                  accent: tacticalAccent,
                  padding: const EdgeInsets.fromLTRB(12, 7, 12, 7),
                  child: Text(
                    '작전 완료 $cleared/4 · S등급 $ranked',
                    style: const TextStyle(
                      color: tacticalAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      fontFeatures: tacticalNumbers,
                    ),
                  ),
                ),
                const SizedBox(height: 17),
                SizedBox(
                  width: wide ? 267 : double.infinity,
                  child: TacticalButton(
                    key: const Key('quick-sortie'),
                    tone: TacticalTone.primary,
                    tooltip: unlocked.title,
                    onPressed: () => _map(context, stage: unlocked),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.play_arrow, size: 22),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            cleared == 0 && unlocked == GuardStage.firstRelease
                                ? '출격하기'
                                : '이어하기',
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 5,
                  runSpacing: 5,
                  children: [
                    TacticalButton(
                      key: const Key('choose-stage'),
                      onPressed: () => _map(context),
                      child: const Text('작전 맵'),
                    ),
                    TacticalButton(
                      key: const Key('show-codex'),
                      onPressed: () => showCodex(
                        context,
                        profile,
                        toolGuide: buildToolGuide,
                      ),
                      child: const Text('버그 도감'),
                    ),
                    TacticalButton(
                      key: const Key('player-settings'),
                      onPressed: () =>
                          showPlayerSettings(context, profile, audio),
                      child: const Text('설정'),
                    ),
                  ],
                ),
              ],
            );
            final scene = TacticalPanel(
              padding: const EdgeInsets.all(3),
              selected: true,
              child: const _LaunchArtwork(),
            );
            return wide
                ? Row(
                    children: [
                      Expanded(flex: 5, child: intro),
                      const SizedBox(width: 24),
                      Expanded(
                        flex: 6,
                        child: AspectRatio(aspectRatio: 1.43, child: scene),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: scale.scale(10) > 15 ? 164 : 228,
                        child: scene,
                      ),
                      const SizedBox(height: 21),
                      intro,
                    ],
                  );
          },
        ),
      );
    },
  );
}

void _openBattle(
  BuildContext context,
  GuardStage stage,
  GuardDifficulty difficulty,
  PlayerProfile profile,
  GameAudio audio,
) {
  Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (_) => GameScreen(
        initialStage: stage,
        initialDifficulty: difficulty,
        profile: profile,
        audio: audio,
      ),
    ),
  );
}

class _LaunchArtwork extends StatelessWidget {
  const _LaunchArtwork();

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(13),
    child: Image.asset(
      'assets/art/launch-campus.webp',
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      semanticLabel: '여섯 진입로가 중앙의 릴리스 캡슐로 이어지는 출시 기지',
    ),
  );
}

class StageScreen extends StatefulWidget {
  const StageScreen({
    super.key,
    required this.profile,
    required this.audio,
    this.initialStage = GuardStage.firstRelease,
  });

  final PlayerProfile profile;
  final GameAudio audio;
  final GuardStage initialStage;

  @override
  State<StageScreen> createState() => _StageScreenState();
}

class _StageScreenState extends State<StageScreen> {
  GuardDifficulty _difficulty = GuardDifficulty.standard;
  late GuardStage _stage = widget.initialStage;
  PlayerProfile get _profile => widget.profile;
  GuardDifficulty _mode(GuardStage stage) =>
      stage == GuardStage.drill ? GuardDifficulty.standard : _difficulty;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _profile,
    builder: (context, _) => CampaignPage(
      title: '스테이지 선택',
      center:
          MediaQuery.sizeOf(context).width >= 750 &&
          MediaQuery.sizeOf(context).height >= 650,
      accent: _stage.accent,
      child: LayoutBuilder(
        builder: (context, bounds) {
          final wide = bounds.maxWidth > 660;
          final short = MediaQuery.sizeOf(context).height < 520;
          final pipeline = TacticalPanel(
            accent: _stage.accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        '작전 파이프라인',
                        style: TextStyle(
                          fontSize: 14,
                          color: ink,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    for (final difficulty in GuardDifficulty.values)
                      Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: TacticalButton(
                          key: ValueKey('difficulty-${difficulty.name}'),
                          selected: _difficulty == difficulty,
                          onPressed: () =>
                              setState(() => _difficulty = difficulty),
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: Text(
                            difficulty.label,
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                      ),
                  ],
                ),
                SizedBox(height: short ? 5 : 10),
                for (final (index, stage) in GuardStage.campaign.indexed) ...[
                  if (index > 0)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 25),
                        child: ColoredBox(
                          color: _profile.isUnlocked(stage)
                              ? stage.accent
                              : tacticalEdge,
                          child: SizedBox(width: 2, height: short ? 4 : 8),
                        ),
                      ),
                    ),
                  _node(stage, formattedNumber: '0${index + 1}'),
                ],
                SizedBox(height: short ? 6 : 12),
                _node(GuardStage.drill, formattedNumber: 'sim'),
              ],
            ),
          );
          final briefing = _briefing(
            previewHeight: wide
                ? short
                      ? 88
                      : 214
                : 0,
          );
          return wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: pipeline),
                    const SizedBox(width: 14),
                    Expanded(flex: 5, child: briefing),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [pipeline, const SizedBox(height: 9), briefing],
                );
        },
      ),
    ),
  );

  Widget _node(GuardStage stage, {required String formattedNumber}) {
    final allowed = _profile.isUnlocked(stage);
    final grade = _profile.record(stage, _mode(stage))?.grade;
    final selected = _stage == stage;
    return TacticalButton(
      key: Key('stage-node-${stage.name}'),
      selected: selected,
      accent: stage.accent,
      onPressed: () => setState(() => _stage = stage),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 35,
            child: Center(
              child: formattedNumber == 'sim'
                  ? const Icon(Icons.model_training, size: 17)
                  : Text(
                      formattedNumber,
                      style: TextStyle(color: allowed ? stage.accent : muted),
                    ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(child: Text(stage.title)),
          const SizedBox(width: 4),
          if (grade != null)
            Text(
              '$grade 등급',
              style: TextStyle(color: stage.accent, fontSize: 10),
            )
          else
            Icon(
              allowed ? Icons.radio_button_checked : Icons.lock_outline,
              color: allowed ? stage.accent : muted,
              size: 15,
            ),
        ],
      ),
    );
  }

  Widget _briefing({required double previewHeight}) {
    final stage = _stage;
    final mode = _mode(stage);
    final allowed = _profile.isUnlocked(stage);
    final record = _profile.record(stage, mode);
    final previous = allowed
        ? null
        : GuardStage.campaign[GuardStage.campaign.indexOf(stage) - 1];
    final enemies = stage.waves
        .expand((wave) => wave.threats.map((spawn) => spawn.fault))
        .toSet();
    return TacticalPanel(
      key: const Key('operation-briefing'),
      accent: stage.accent,
      selected: true,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '작전 브리핑 · ${mode.label}',
            style: TextStyle(
              color: stage.accent,
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            stage.title,
            style: const TextStyle(
              color: ink,
              fontSize: 25,
              fontWeight: FontWeight.w900,
              height: 1.18,
            ),
          ),
          if (previewHeight > 0) ...[
            const SizedBox(height: 9),
            SizedBox(
              height: previewHeight,
              child: TacticalPanel(
                accent: stage.accent,
                padding: const EdgeInsets.all(2),
                child: const _LaunchArtwork(),
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            stage.description,
            style: const TextStyle(color: muted, height: 1.4, fontSize: 12),
          ),
          const SizedBox(height: 7),
          Wrap(
            spacing: 7,
            runSpacing: 2,
            children: [
              for (final kind in enemies)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 30,
                      height: 25,
                      child: FittedBox(
                        child: CustomPaint(
                          size: const Size(40, 36),
                          painter: EnemyPainter(
                            kind: kind,
                            stride: 0,
                            hit: false,
                          ),
                        ),
                      ),
                    ),
                    Text(kind.title, style: mutedStyle),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            '웨이브 ${stage.waves.length} · 코어 ${mode == GuardDifficulty.hardcore ? 6 : 8}',
            style: const TextStyle(
              color: ink,
              fontSize: 12,
              fontFeatures: tacticalNumbers,
            ),
          ),
          Text(
            previous != null
                ? '${previous.title} 성공 후 해금'
                : record == null
                ? '기록 없음'
                : '최고 ${record.score}점${record.grade == null ? '' : ' · ${record.grade}'}',
            style: TextStyle(
              color: record == null ? muted : stage.accent,
              fontSize: 12,
              fontFeatures: tacticalNumbers,
            ),
          ),
          const SizedBox(height: 11),
          SizedBox(
            width: double.infinity,
            child: TacticalButton(
              key: allowed
                  ? ValueKey('open-stage-${stage.name}')
                  : const Key('operation-locked'),
              tone: TacticalTone.primary,
              accent: stage.accent,
              onPressed: allowed
                  ? () => _openBattle(
                      context,
                      stage,
                      mode,
                      _profile,
                      widget.audio,
                    )
                  : null,
              child: Text(allowed ? '작전 개시' : '잠긴 작전'),
            ),
          ),
        ],
      ),
    );
  }
}

Widget buildToolGuide() => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [
    for (final (index, tool) in GuardTool.values.indexed)
      Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: TacticalPanel(
          accent: tool.tint,
          padding: const EdgeInsets.all(6),
          child: Row(
            children: [
              SizedBox(
                width: 38,
                height: 34,
                child: FittedBox(
                  child: CustomPaint(
                    size: const Size(50, 48),
                    painter: TurretPainter(tool: tool, selected: tool),
                  ),
                ),
              ),
              const SizedBox(width: 3),
              Expanded(
                child: Text(
                  tool.title,
                  style: TextStyle(
                    color: tool.tint,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Icon(Icons.arrow_forward, color: muted, size: 15),
              SizedBox(
                width: 33,
                height: 31,
                child: FittedBox(
                  child: CustomPaint(
                    size: const Size(40, 36),
                    painter: EnemyPainter(
                      kind: ThreatKind.values[index],
                      stride: 0,
                      hit: false,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Text(ThreatKind.values[index].title, style: mutedStyle),
              ),
              Text(
                '${tool == GuardTool.sandbox ? 4 : 3} 피해',
                style: const TextStyle(
                  color: ink,
                  fontWeight: FontWeight.w900,
                  fontFeatures: tacticalNumbers,
                ),
              ),
            ],
          ),
        ),
      ),
    const Text('다른 유형에는 기본 피해 1을 줍니다.', style: mutedStyle),
    const SizedBox(height: 14),
    const Text(
      '키보드 조작',
      style: TextStyle(color: ink, fontWeight: FontWeight.w900),
    ),
    const SizedBox(height: 5),
    ...const [
      ('1 · 2 · 3', '포탑 선택'),
      ('Q/W/E · A/S/D', '길에 배치'),
      ('Space', '시작 · 일시정지 · 계속'),
      ('R', '재시작'),
      ('M', '음소거'),
      ('F', '배속 전환'),
    ].map(
      (entry) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            TacticalPanel(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              child: Text('[${entry.$1}]', style: mutedStyle),
            ),
            const SizedBox(width: 6),
            Expanded(child: Text(entry.$2, style: mutedStyle)),
          ],
        ),
      ),
    ),
  ],
);
