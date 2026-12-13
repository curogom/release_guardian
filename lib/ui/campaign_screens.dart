import 'package:material_ui/material_ui.dart';

import '../audio/game_audio.dart';
import '../engine/guard_game.dart';
import '../l10n/app_strings.dart';
import '../state/player_profile.dart';
import 'game_screen.dart';
import 'theme/arena_style.dart';
import 'theme/guardian_theme.dart';
import 'widgets/campaign_page.dart';
import 'widgets/foldable_layout.dart';
import 'widgets/guardian_sprites.dart';
import 'widgets/player_settings.dart';
import 'widgets/tactical_kit.dart';
import 'widgets/villain_codex.dart';

class TitleScreen extends StatelessWidget {
  const TitleScreen({super.key, required this.profile, required this.audio});

  final PlayerProfile profile;
  final GameAudio audio;

  void _map(
    BuildContext context, {
    GuardStage? stage,
    bool guidedDrill = false,
  }) {
    final navigator = Navigator.of(context);
    navigator.push<void>(
      MaterialPageRoute(
        builder: (_) => StageScreen(
          profile: profile,
          audio: audio,
          initialStage: guidedDrill
              ? GuardStage.firstRelease
              : stage ?? GuardStage.campaign.where(profile.isUnlocked).last,
        ),
      ),
    );
    if (stage != null) {
      _openBattle(
        context,
        stage,
        profile.difficulty,
        profile,
        audio,
        guidedDrill: guidedDrill,
      );
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: profile,
    builder: (context, _) {
      final strings = GuardianLocale.of(context);
      final unlocked = GuardStage.campaign.where(profile.isUnlocked).last;
      final guidedDrill = profile.needsFirstDrill;
      final sortie = guidedDrill ? GuardStage.drill : unlocked;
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
            final viewport = MediaQuery.sizeOf(context);
            final foldable = FoldableMetrics.resolve(
              context,
              safeSize: viewport,
            );
            final shortLandscape =
                viewport.height < 460 && bounds.maxWidth >= 520;
            final wide =
                foldable.isDualScreen ||
                bounds.maxWidth >= 600 ||
                shortLandscape;
            final scale = MediaQuery.textScalerOf(context);
            final nextLocale = profile.locale == AppLocale.ko
                ? AppLocale.en
                : AppLocale.ko;
            final intro = Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      size: shortLandscape ? 22 : 29,
                      color: tacticalAccent,
                    ),
                    const SizedBox(width: 9),
                    Flexible(
                      child: Text(
                        strings.titleTagline,
                        style: const TextStyle(
                          color: tacticalAccent,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.15,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: shortLandscape ? 6 : 12),
                Text(
                  strings.appTitle,
                  style: TextStyle(
                    color: ink,
                    fontSize: shortLandscape
                        ? 34
                        : wide
                        ? 52
                        : 37,
                    height: 1.10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: shortLandscape ? 6 : 12),
                Text(
                  strings.titleSubtitle,
                  style: TextStyle(
                    color: muted,
                    fontSize: shortLandscape ? 12 : 14,
                    height: 1.35,
                  ),
                ),
                SizedBox(height: shortLandscape ? 8 : 15),
                TacticalPanel(
                  accent: tacticalAccent,
                  padding: EdgeInsets.fromLTRB(
                    12,
                    shortLandscape ? 5 : 7,
                    12,
                    shortLandscape ? 5 : 7,
                  ),
                  child: Text(
                    strings.titleProgress(
                      cleared,
                      GuardStage.campaign.length,
                      ranked,
                    ),
                    style: const TextStyle(
                      color: tacticalAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      fontFeatures: tacticalNumbers,
                    ),
                  ),
                ),
                SizedBox(height: shortLandscape ? 10 : 17),
                SizedBox(
                  width: wide ? 267 : double.infinity,
                  child: TacticalButton(
                    key: const Key('quick-sortie'),
                    tone: TacticalTone.primary,
                    tooltip: strings.stageTitle(sortie),
                    onPressed: () =>
                        _map(context, stage: sortie, guidedDrill: guidedDrill),
                    padding: EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: shortLandscape ? 8 : 12,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.play_arrow, size: 22),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            cleared == 0
                                ? strings.sortieStart
                                : (strings.en ? 'Continue' : '이어하기'),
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
                      child: Text(strings.stageMap),
                    ),
                    TacticalButton(
                      key: const Key('show-codex'),
                      onPressed: () => showCodex(
                        context,
                        profile,
                        toolGuide: buildToolGuide,
                      ),
                      child: Text(strings.bugCodex),
                    ),
                    TacticalButton(
                      key: const Key('player-settings'),
                      onPressed: () =>
                          showPlayerSettings(context, profile, audio),
                      child: Text(strings.settings),
                    ),
                    TacticalButton(
                      key: const Key('title-locale'),
                      tone: TacticalTone.ghost,
                      tooltip: strings.language,
                      onPressed: () => profile.setLocale(nextLocale),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.language, size: 15),
                          const SizedBox(width: 4),
                          Text(profile.locale == AppLocale.ko ? 'EN' : '한국어'),
                        ],
                      ),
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
            final hingeSpacer = foldable.isDualScreen
                ? foldable.hingeGap + 24
                : shortLandscape
                ? 14.0
                : 24.0;
            return wide
                ? Row(
                    children: [
                      Expanded(
                        flex: foldable.isDualScreen ? 1 : 5,
                        child: intro,
                      ),
                      SizedBox(width: hingeSpacer),
                      Expanded(
                        flex: foldable.isDualScreen ? 1 : 6,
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
  GameAudio audio, {
  bool guidedDrill = false,
}) {
  if (stage.hasDifficulty) profile.setDifficulty(difficulty);
  Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (_) => GameScreen(
        initialStage: stage,
        initialDifficulty: difficulty,
        guidedDrill: guidedDrill,
        profile: profile,
        audio: audio,
      ),
    ),
  );
}

class _LaunchArtwork extends StatelessWidget {
  const _LaunchArtwork();

  @override
  Widget build(BuildContext context) {
    final strings = GuardianLocale.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(13),
      child: Image.asset(
        'assets/art/launch-campus.webp',
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        semanticLabel: strings.en
            ? 'Release base with six approach paths leading to the central release core'
            : '여섯 진입로가 중앙의 릴리스 캡슐로 이어지는 출시 기지',
      ),
    );
  }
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
  late GuardDifficulty _difficulty = _profile.difficulty;
  late GuardStage _stage = widget.initialStage;
  PlayerProfile get _profile => widget.profile;
  GuardDifficulty _mode(GuardStage stage) =>
      stage.hasDifficulty ? _difficulty : GuardDifficulty.standard;

  bool _choosingDifficulty = false;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _profile,
    builder: (context, _) {
      final s = GuardianLocale.of(context);
      final viewport = MediaQuery.sizeOf(context);
      final fold = FoldableMetrics.resolve(context, safeSize: viewport);
      return CampaignPage(
        title: s.stageSelectTitle,
        center: true,
        accent: _stage.accent,
        child: LayoutBuilder(
          builder: (context, bounds) {
            final wide = fold.isDualScreen || bounds.maxWidth >= 560;
            final short = viewport.height < 520;
            final map = _route(
              s,
              short
                  ? 84
                  : wide
                  ? 240
                  : 156,
            );
            final brief = _briefing(s, short: short);
            if (!wide) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [map, const SizedBox(height: 12), brief],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: map),
                SizedBox(width: fold.isDualScreen ? fold.hingeGap + 20 : 16),
                Expanded(child: brief),
              ],
            );
          },
        ),
      );
    },
  );

  void _select(GuardStage stage) => setState(() {
    _stage = stage;
    _choosingDifficulty = false;
  });

  Widget _route(AppStrings s, double height) {
    final stages = GuardStage.campaign;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TacticalPanel(
          padding: const EdgeInsets.all(8),
          child: Column(
            children: [
              SizedBox(height: height, child: const _LaunchArtwork()),
              const SizedBox(height: 10),
              Row(
                children: [
                  for (final (index, stage) in stages.indexed) ...[
                    if (index > 0)
                      SizedBox(
                        width: 14,
                        child: ColoredBox(
                          color: _profile.isUnlocked(stage) ? mint : edge,
                          child: const SizedBox(height: 3),
                        ),
                      ),
                    Expanded(child: _node(s, stage, index)),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _modeButton(s, GuardStage.drill, Icons.model_training),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _modeButton(s, GuardStage.endless, Icons.all_inclusive),
            ),
          ],
        ),
      ],
    );
  }

  Widget _modeButton(AppStrings s, GuardStage stage, IconData icon) =>
      TacticalButton(
        key: Key('stage-node-${stage.name}'),
        accent: stage.accent,
        selected: _stage == stage,
        onPressed: () => _select(stage),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _profile.isUnlocked(stage) ? icon : Icons.lock_outline,
                size: 18,
              ),
              const SizedBox(width: 6),
              Text(s.stageTitle(stage)),
            ],
          ),
        ),
      );

  Widget _node(AppStrings s, GuardStage stage, int index) {
    final unlocked = _profile.isUnlocked(stage);
    final grade = _profile.record(stage, _mode(stage))?.grade;
    final selected = _stage == stage;
    return TacticalButton(
      key: Key('stage-node-${stage.name}'),
      selected: selected,
      tone: selected ? TacticalTone.primary : TacticalTone.tactical,
      accent: stage.accent,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      onPressed: () => _select(stage),
      child: Semantics(
        label:
            '${s.stageTitle(stage)} ${!unlocked
                ? s.lockedMission
                : grade == null
                ? ""
                : s.gradeBadge(grade)}',
        excludeSemantics: true,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('0${index + 1}', style: const TextStyle(fontSize: 15)),
              if (!unlocked)
                const Icon(Icons.lock_outline, size: 13)
              else if (grade != null)
                Text(' $grade', style: const TextStyle(fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _difficultyPicker(AppStrings s) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final difficulty in GuardDifficulty.values)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: TacticalButton(
            key: ValueKey('difficulty-${difficulty.name}'),
            selected: difficulty == _difficulty,
            onPressed: () => setState(() {
              _difficulty = difficulty;
              _choosingDifficulty = false;
            }),
            child: Row(
              children: [
                Icon(
                  difficulty == _difficulty
                      ? Icons.check_circle
                      : Icons.circle_outlined,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(s.difficultyLabel(difficulty))),
                Text('${s.coreLabel} ${difficulty.coreIntegrity}'),
              ],
            ),
          ),
        ),
      const SizedBox(height: 6),
      Text(s.difficultyDescription(_difficulty), style: mutedStyle),
    ],
  );

  Widget _briefing(AppStrings s, {required bool short}) {
    final stage = _stage;
    final mode = _mode(stage);
    final allowed = _profile.isUnlocked(stage);
    final record = _profile.record(stage, mode);
    final campaign = GuardStage.campaign;
    final index = campaign.indexOf(stage);
    final endless = stage == GuardStage.endless;
    final previous = allowed
        ? null
        : endless
        ? GuardStage.firstRelease
        : campaign[index - 1];
    final next = endless
        ? null
        : index + 1 < campaign.length
        ? campaign[index + 1]
        : null;
    final waves = stage.wavesFor(mode);
    final enemies = endless
        ? ThreatKind.values.toSet()
        : waves
              .expand((wave) => wave.threats.map((spawn) => spawn.fault))
              .toSet();
    final roster = Villain.roster(stage);
    return TacticalPanel(
      key: const Key('operation-briefing'),
      accent: stage.accent,
      selected: true,
      padding: EdgeInsets.all(short ? 10 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  s.stageTitle(stage),
                  style: TextStyle(
                    color: stage.accent,
                    fontSize: short ? 21 : 26,
                    fontWeight: FontWeight.w900,
                    height: 1.16,
                  ),
                ),
              ),
              if (index >= 0 && allowed)
                TacticalButton(
                  key: const Key('choose-difficulty'),
                  onPressed: () => setState(
                    () => _choosingDifficulty = !_choosingDifficulty,
                  ),
                  selected: _choosingDifficulty,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(s.difficultyLabel(mode)),
                      Icon(
                        _choosingDifficulty
                            ? Icons.expand_less
                            : Icons.expand_more,
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (_choosingDifficulty)
            _difficultyPicker(s)
          else ...[
            const SizedBox(height: 6),
            Text(
              s.stageDescription(stage),
              style: const TextStyle(color: ink, height: 1.35, fontSize: 14),
            ),
            SizedBox(height: short ? 6 : 14),
            Wrap(
              spacing: 6,
              runSpacing: 3,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final kind in enemies)
                  Semantics(
                    label: s.threatTitle(kind),
                    child: VillainSprite(
                      villain: roster[kind.index],
                      size: short ? 25 : 35,
                    ),
                  ),
                Text(
                  endless
                      ? s.endlessRule
                      : s.waveInfo(waves.length, mode.coreIntegrity),
                  style: const TextStyle(
                    color: ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            if (endless && allowed && _profile.endlessBestWave > 0)
              Text(
                s.endlessRecord(
                  _profile.endlessBestWave,
                  _profile.endlessBestScore,
                ),
                style: TextStyle(
                  color: stage.accent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            if (record != null)
              Text(
                record.grade == null
                    ? s.bestRecord(record.score, null)
                    : '${s.bestRecord(record.score, null)} · ${s.gradeBadge(record.grade!)}',
                style: TextStyle(color: stage.accent),
              ),
            SizedBox(height: short ? 6 : 12),
            Text(
              previous != null
                  ? s.unlockRequirement(s.stageTitle(previous))
                  : endless
                  ? s.en
                        ? 'Defeat a boss to restore 1 core HP'
                        : '보스 처치 시 본부 체력 1 회복'
                  : next != null
                  ? s.nextMission(s.stageTitle(next))
                  : s.en
                  ? 'Final mission'
                  : '마지막 작전',
              style: const TextStyle(
                color: muted,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          SizedBox(height: short ? 8 : 14),
          TacticalButton(
            key: allowed
                ? ValueKey('open-stage-${stage.name}')
                : const Key('operation-locked'),
            tone: TacticalTone.primary,
            accent: stage.accent,
            onPressed: allowed
                ? () =>
                      _openBattle(context, stage, mode, _profile, widget.audio)
                : null,
            child: Text(
              allowed ? s.startMission : s.lockedMission,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}

Widget buildToolGuide(BuildContext context) {
  final strings = GuardianLocale.of(context);
  return Column(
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
                  height: 36,
                  child: Center(
                    child: TurretSprite(tool: tool, selected: tool, size: 36),
                  ),
                ),
                const SizedBox(width: 3),
                Expanded(
                  child: Text(
                    strings.toolTitle(tool),
                    style: TextStyle(
                      color: tool.tint,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const Icon(Icons.arrow_forward, color: muted, size: 15),
                SizedBox(
                  width: 34,
                  height: 32,
                  child: Center(
                    child: VillainSprite(
                      villain: Villain.values[index],
                      size: 32,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    strings.threatTitle(ThreatKind.values[index]),
                    style: mutedStyle,
                  ),
                ),
                Text(
                  strings.damageAmount(tool == GuardTool.sandbox ? 4 : 3),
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
      Text(strings.nonMatchNote, style: mutedStyle),
      const SizedBox(height: 14),
      Text(
        strings.keyboardControlsTitle,
        style: const TextStyle(color: ink, fontWeight: FontWeight.w900),
      ),
      const SizedBox(height: 5),
      ...[
        ('1 · 2 · 3', strings.keySelectTurret),
        ('Q/W/E · A/S/D', strings.keyDeployLane),
        ('Space', strings.keyStartPause),
        ('R', strings.keyRestart),
        ('M', strings.keyMute),
        ('F', strings.keySpeed),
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
}
