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
              : stage ?? GuardStage.firstRelease,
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
  if (stage != GuardStage.drill) profile.setDifficulty(difficulty);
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
      stage == GuardStage.drill ? GuardDifficulty.standard : _difficulty;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _profile,
    builder: (context, _) {
      final strings = GuardianLocale.of(context);
      return CampaignPage(
        title: strings.stageSelectTitle,
        center:
            MediaQuery.sizeOf(context).width >= 750 &&
            MediaQuery.sizeOf(context).height >= 650,
        accent: _stage.accent,
        child: LayoutBuilder(
          builder: (context, bounds) {
            final viewport = MediaQuery.sizeOf(context);
            final foldable = FoldableMetrics.resolve(
              context,
              safeSize: viewport,
            );
            final wide = foldable.isDualScreen || bounds.maxWidth > 560;
            final short = viewport.height < 520;
            final pipeline = TacticalPanel(
              accent: _stage.accent,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          strings.campaignPipeline,
                          style: const TextStyle(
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
                              strings.difficultyLabel(difficulty),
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
                    _node(strings, stage, formattedNumber: '0${index + 1}'),
                  ],
                  SizedBox(height: short ? 6 : 12),
                  _node(strings, GuardStage.drill, formattedNumber: 'sim'),
                ],
              ),
            );
            final briefing = _briefing(
              strings,
              previewHeight: wide
                  ? short
                        ? 56
                        : 214
                  : 0,
            );
            return wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: foldable.isDualScreen ? 1 : 6,
                        child: pipeline,
                      ),
                      SizedBox(
                        width: foldable.isDualScreen
                            ? foldable.hingeGap + 20
                            : 14,
                      ),
                      Expanded(
                        flex: foldable.isDualScreen ? 1 : 5,
                        child: briefing,
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [pipeline, const SizedBox(height: 9), briefing],
                  );
          },
        ),
      );
    },
  );

  Widget _node(
    AppStrings strings,
    GuardStage stage, {
    required String formattedNumber,
  }) {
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
          Expanded(child: Text(strings.stageTitle(stage))),
          const SizedBox(width: 4),
          if (grade != null)
            Text(
              strings.gradeBadge(grade),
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

  Widget _briefing(AppStrings strings, {required double previewHeight}) {
    final stage = _stage;
    final mode = _mode(stage);
    final allowed = _profile.isUnlocked(stage);
    final record = _profile.record(stage, mode);
    final previous = allowed
        ? null
        : GuardStage.campaign[GuardStage.campaign.indexOf(stage) - 1];
    final waves = stage.wavesFor(mode);
    final enemies = waves
        .expand((wave) => wave.threats.map((spawn) => spawn.fault))
        .toSet();
    final roster = Villain.roster(stage);
    return TacticalPanel(
      key: const Key('operation-briefing'),
      accent: stage.accent,
      selected: true,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.briefingHeader(strings.difficultyLabel(mode)),
            style: TextStyle(
              color: stage.accent,
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            strings.stageTitle(stage),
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
            strings.stageDescription(stage),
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
                      height: 26,
                      child: Center(
                        child: VillainSprite(
                          villain: roster[kind.index],
                          size: 26,
                        ),
                      ),
                    ),
                    Text(strings.threatTitle(kind), style: mutedStyle),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            strings.waveInfo(waves.length, mode.coreIntegrity),
            style: const TextStyle(
              color: ink,
              fontSize: 12,
              fontFeatures: tacticalNumbers,
            ),
          ),
          if (stage != GuardStage.drill)
            Text(strings.difficultyDescription(mode), style: mutedStyle),
          Text(
            previous != null
                ? strings.unlockRequirement(strings.stageTitle(previous))
                : record == null
                ? strings.noRecord
                : strings.bestRecord(record.score, record.grade),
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
              child: Text(
                allowed ? strings.startMission : strings.lockedMission,
              ),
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
