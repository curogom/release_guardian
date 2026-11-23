import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/services.dart' show HapticFeedback, LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';

import '../audio/audio_output.dart';
import '../audio/game_audio.dart';
import '../engine/guard_game.dart';
import '../state/guard_controller.dart';
import '../state/player_profile.dart';
import 'battle_effects.dart';
import 'result_screen.dart';
import 'theme/guardian_theme.dart';
import 'widgets/arena_field.dart';
import 'widgets/battlefield_art.dart';
import 'widgets/board_chrome.dart';
import 'widgets/game_board.dart';
import 'widgets/game_controls.dart';
import 'widgets/game_hud.dart';
import 'widgets/mission_controls.dart';
import 'widgets/player_settings.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.initialStage,
    this.initialDifficulty = GuardDifficulty.standard,
    this.profile,
    required this.audio,
  });

  final GuardStage initialStage;
  final GuardDifficulty initialDifficulty;
  final PlayerProfile? profile;
  final GameAudio audio;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  GameAudio get _audio => widget.audio;
  late final _effects = BattleEffects(this);
  late final controller = GuardController(
    stage: widget.initialStage,
    difficulty: widget.initialDifficulty,
    profile: widget.profile,
    onAction: _playAction,
  );
  final _keyboard = FocusNode(debugLabel: 'Defense keyboard controls');
  final _scroll = ScrollController();
  Timer? _resultTimer;
  bool _presentingResult = false;
  late final AppLifecycleListener _lifecycle;
  late final _frame = AnimationController(
    vsync: this,
    duration: BattlefieldTiming.frameDuration,
    value: 1,
  );
  int _lastTick = 0;
  late int _lastRun;
  bool _wasPaused = false;
  bool _foreground = true;
  bool _motionDisabled = false;

  bool get _motionAllowed =>
      _foreground && !_motionDisabled && !controller.reduceMotion;
  bool get _animate =>
      _motionAllowed &&
      !controller.paused &&
      controller.game.phase == GamePhase.playing;

  @override
  void initState() {
    super.initState();
    _lastRun = controller.runId;
    controller.addListener(_updatePlayback);
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        _foreground =
            state == AppLifecycleState.resumed ||
            state == AppLifecycleState.inactive;
        if (!_foreground) _effects.clear();
      },
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motionDisabled = MediaQuery.disableAnimationsOf(context);
    if (!_animate) _frame.value = 1;
    if (!_motionAllowed) _effects.clear();
  }

  void _updatePlayback() {
    final tick = controller.game.tick;
    final newRun = controller.runId != _lastRun;
    final justPaused = controller.paused && !_wasPaused;
    if (justPaused || newRun) {
      _effects.clear();
      _audio.cancelScheduled();
    }
    if (newRun) {
      _resultTimer?.cancel();
      if (_scroll.hasClients) _scroll.jumpTo(0);
    }
    if (!_motionAllowed) _effects.clear();
    if (!_animate) {
      _frame.value = 1;
    } else if (_lastTick != tick) {
      _frame.duration = controller.speed.scale(BattlefieldTiming.frameDuration);
      _frame.forward(from: 0);
    }
    if (controller.lastStep case final step?
        when !newRun && _lastTick != tick) {
      _playTick(step);
      final game = controller.game;
      if (widget.profile case final profile? when game.report != null) {
        profile.recordRun(game.stage, game.difficulty, game.report!);
        _resultTimer = Timer(const Duration(milliseconds: 510), _openResult);
      }
    }
    _lastTick = tick;
    _lastRun = controller.runId;
    _wasPaused = controller.paused;
  }

  Future<void> _openResult() async {
    if (!mounted ||
        _presentingResult ||
        !controller.finished ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    final game = controller.game;
    final next = game.phase == GamePhase.won
        ? widget.profile?.nextStage(game.stage)
        : null;
    _presentingResult = true;
    final action = await Navigator.push<ResultAction>(
      context,
      MaterialPageRoute(
        builder: (_) => ResultScreen(game: game, nextStage: next),
      ),
    );
    _presentingResult = false;
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    if (action == ResultAction.retry) {
      controller.restart();
    } else if (action == ResultAction.next && next != null) {
      controller.chooseStage(next, game.difficulty);
    }
    _keyboard.requestFocus();
  }

  Future<void> _settings() async {
    final resume =
        controller.game.phase == GamePhase.playing && !controller.paused;
    if (resume) controller.togglePause();
    await showPlayerSettings(context, widget.profile!, _audio);
    if (!mounted) return;
    if (resume) controller.togglePause();
    _keyboard.requestFocus();
  }

  void _withAudio(VoidCallback action) {
    _audio.activate();
    action();
  }

  void _primaryKey() => _withAudio(() {
    final tutorial = controller.tutorial;
    if (tutorial == TutorialStep.route || tutorial == TutorialStep.tools) {
      controller.advanceTutorial();
    } else if (controller.canStart) {
      controller.start();
    } else {
      controller.togglePause();
    }
  });

  void _muteKey() {
    final muted = !_audio.mix.muted;
    _audio.changeMix(muted: muted);
    if (!muted) _audio.activate();
  }

  Map<ShortcutActivator, VoidCallback> get _shortcuts => {
    for (final (index, key) in [
      LogicalKeyboardKey.digit1,
      LogicalKeyboardKey.digit2,
      LogicalKeyboardKey.digit3,
    ].indexed)
      SingleActivator(key, includeRepeats: false): () => _withAudio(() {
        if (!controller.finished) controller.select(GuardTool.values[index]);
      }),
    for (final keys in [
      [
        LogicalKeyboardKey.keyQ,
        LogicalKeyboardKey.keyW,
        LogicalKeyboardKey.keyE,
      ],
      [
        LogicalKeyboardKey.keyA,
        LogicalKeyboardKey.keyS,
        LogicalKeyboardKey.keyD,
      ],
    ])
      for (final (lane, key) in keys.indexed)
        SingleActivator(key, includeRepeats: false): () =>
            _withAudio(() => controller.deploy(lane)),
    const SingleActivator(LogicalKeyboardKey.space, includeRepeats: false):
        _primaryKey,
    const SingleActivator(LogicalKeyboardKey.keyR, includeRepeats: false): () =>
        _withAudio(controller.restart),
    const SingleActivator(LogicalKeyboardKey.keyM, includeRepeats: false):
        _muteKey,
    const SingleActivator(LogicalKeyboardKey.keyF, includeRepeats: false):
        controller.toggleSpeed,
  };

  void _playAction(BattleAction action, int? lane) {
    final sound = switch (action) {
      BattleAction.select => GameSound.select,
      BattleAction.deploy => GameSound.deploy,
      BattleAction.swap || BattleAction.retire => GameSound.swap,
      BattleAction.upgrade => GameSound.upgrade,
      BattleAction.hotfix => GameSound.hotfix,
    };
    _audio.play(sound, pan: lane == null ? 0 : _pan(lane));
    if (lane != null &&
        (action == BattleAction.deploy ||
            action == BattleAction.swap ||
            action == BattleAction.upgrade)) {
      if (_motionAllowed) _effects.add(DeploymentEffect(lane));
      _haptic();
    }
  }

  void _playTick(StepResult step) {
    _effects.discardUnstarted();
    final terminal = controller.finished || step.nextWave != null;
    for (final shot in step.shots) {
      if (terminal && !shot.killed) continue;
      final delay = terminal
          ? Duration.zero
          : controller.speed.scale(BattlefieldTiming.flightDuration);
      final pan = _pan(shot.lane);
      if (!terminal) _audio.play(GameSound.launch, pan: pan);
      _audio.play(
        shot.killed
            ? GameSound.destroy
            : shot.matched
            ? GameSound.weak
            : GameSound.impact,
        pan: pan,
        delay: delay,
      );
      if (_motionAllowed) {
        _effects.add(
          HitEffect(shot, _contactProgress(shot, step)),
          delay: delay,
        );
      }
    }
    if (step.leaks case [final first, ...]) {
      final delay = terminal
          ? Duration.zero
          : controller.speed.scale(BattlefieldTiming.gateDuration);
      _audio.play(GameSound.breach, pan: _pan(first.lane), delay: delay);
      if (_motionAllowed) _effects.add(const BreachEffect(), delay: delay);
      _haptic(strong: true);
    }
    if (controller.game.phase == GamePhase.won) {
      _audio.play(GameSound.victory);
    } else if (controller.game.phase == GamePhase.lost) {
      _audio.play(GameSound.defeat);
    } else if (step.nextWave != null) {
      _audio.play(GameSound.wave);
    }
  }

  double _contactProgress(ThreatShot shot, StepResult step) {
    if (shot.killed) return shot.target.progress;
    final target = controller.game.threats
        .where((threat) => threat.id == shot.threatId)
        .firstOrNull;
    if (target != null) {
      return lerpDouble(
        target.previousProgress,
        target.progress,
        BattlefieldTiming.travelProgress(BattlefieldTiming.flightEnd),
      )!;
    }
    final arrival = step.leaks
        .where((leak) => leak.threatId == shot.threatId)
        .firstOrNull;
    if (arrival != null) {
      return lerpDouble(
        arrival.target.progress,
        1,
        BattlefieldTiming.flightEnd / BattlefieldTiming.gateArrival,
      )!;
    }
    return shot.target.progress;
  }

  double _pan(int lane) => (lane - 1) * .43;

  void _haptic({bool strong = false}) {
    if (defaultTargetPlatform != TargetPlatform.iOS &&
        defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    final pulse = strong
        ? HapticFeedback.heavyImpact()
        : HapticFeedback.lightImpact();
    unawaited(pulse.catchError((Object _) {}));
  }

  @override
  void dispose() {
    controller.removeListener(_updatePlayback);
    controller.dispose();
    _lifecycle.dispose();
    _audio.cancelScheduled();
    _resultTimer?.cancel();
    _keyboard.dispose();
    _scroll.dispose();
    _effects.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewport = MediaQuery.sizeOf(context);
    final safeWidth = viewport.width - MediaQuery.paddingOf(context).horizontal;
    // Landscape phones have room beside the board but little space below it.
    final wide =
        safeWidth >= 830 || (safeWidth >= 640 && viewport.height < 480);
    return CallbackShortcuts(
      bindings: _shortcuts,
      child: Focus(
        focusNode: _keyboard,
        autofocus: true,
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => Scaffold(
            bottomNavigationBar: !wide
                ? QuickControls(
                    controller: controller,
                    frame: _frame,
                    audio: _audio,
                  )
                : null,
            body: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xff143443), canvasColor, canvasColor],
                  stops: [0, .49, 1],
                ),
              ),
              child: SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final padding = constraints.maxWidth >= 1000 ? 28.0 : 14.0;
                    return SingleChildScrollView(
                      controller: _scroll,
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
                              BoardHeader(
                                leading: widget.profile == null
                                    ? null
                                    : IconButton(
                                        tooltip: '스테이지 목록으로',
                                        onPressed: () =>
                                            Navigator.maybePop(context),
                                        icon: const Icon(Icons.arrow_back),
                                      ),
                                actions: MissionActions(
                                  controller: controller,
                                  compact: !wide,
                                  onSettings: widget.profile == null
                                      ? null
                                      : _settings,
                                ),
                              ),
                              SizedBox(height: wide ? 14 : 10),
                              AnimatedBuilder(
                                animation: _frame,
                                builder: (context, _) => GameHud(
                                  game: controller.game,
                                  integrity: visibleIntegrity(
                                    controller,
                                    _frame.value,
                                  ),
                                ),
                              ),
                              SizedBox(height: wide ? 14 : 10),
                              if (wide)
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(flex: 68, child: _board()),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      flex: 32,
                                      child: DesktopControls(
                                        controller: controller,
                                        audio: _audio,
                                      ),
                                    ),
                                  ],
                                )
                              else ...[
                                _board(compact: true),
                                const SizedBox(height: 42),
                                Text(
                                  '장비 선택 → 레인 터치 · 길별 강화와 철거는 전술 관리에서 할 수 있습니다.',
                                  style: mutedStyle,
                                ),
                              ],
                              const SizedBox(height: 12),
                              const Text(
                                '릴리스 훈련용 게임입니다. 실제 저장소, 시스템 또는 배포 서비스에 연결되지 않습니다.',
                                style: TextStyle(color: muted, fontSize: 11),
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
          ),
        ),
      ),
    );
  }

  Widget _board({bool compact = false}) => GameBoard(
    controller: controller,
    frame: _frame,
    animate: _animate,
    effects: _effects,
    compact: compact,
    onResult: widget.profile == null ? null : _openResult,
  );
}
