import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/services.dart' show HapticFeedback, LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';

import '../audio/audio_output.dart';
import '../audio/game_audio.dart';
import '../engine/guard_game.dart';
import '../l10n/app_strings.dart';
import '../state/guard_controller.dart';
import '../state/player_profile.dart';
import 'battle_effects.dart';
import 'result_screen.dart';
import 'theme/arena_style.dart';
import 'widgets/arena_field.dart';
import 'widgets/audio_controls.dart';
import 'widgets/battlefield_art.dart';
import 'widgets/campus_contours.dart';
import 'widgets/foldable_layout.dart';
import 'widgets/game_board.dart';
import 'widgets/game_controls.dart';
import 'widgets/game_hud.dart';
import 'widgets/mission_controls.dart';
import 'widgets/player_settings.dart';
import 'widgets/tactical_kit.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.initialStage,
    this.initialDifficulty = GuardDifficulty.standard,
    this.guidedDrill = false,
    this.profile,
    required this.audio,
  });

  final GuardStage initialStage;
  final GuardDifficulty initialDifficulty;
  final bool guidedDrill;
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
    guidedDrill: widget.guidedDrill,
    profile: widget.profile,
    onAction: _playAction,
  );
  final _keyboard = FocusNode(debugLabel: 'Defense keyboard controls');
  int? _selectedLane;
  bool _menu = false;
  bool _hotfixTargeting = false;
  Timer? _resultTimer;
  bool _presentingResult = false;
  bool _newRecord = false;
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
        _foreground = state == AppLifecycleState.resumed;
        if (!_foreground) {
          _effects.clear();
          controller.interrupt();
        }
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
      _newRecord = false;
    }
    if (newRun ||
        justPaused ||
        controller.finished ||
        (_wasPaused && !controller.paused)) {
      _menu = justPaused && !controller.intermission;
      _selectedLane = null;
      _hotfixTargeting = false;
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
        final report = game.report!;
        final previous = profile.record(game.stage, game.difficulty);
        if (game.endless) {
          _newRecord =
              game.wave > profile.endlessBestWave ||
              report.score > profile.endlessBestScore;
          profile.recordEndless(wave: game.wave, score: report.score);
        } else {
          _newRecord = report.score > (previous?.score ?? 0);
          profile.recordRun(game.stage, game.difficulty, report);
        }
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
        ? widget.guidedDrill && game.stage == GuardStage.drill
              ? GuardStage.firstRelease
              : widget.profile?.nextStage(game.stage)
        : null;
    _presentingResult = true;
    final action = await Navigator.push<ResultAction>(
      context,
      MaterialPageRoute(
        builder: (_) => ResultScreen(
          game: game,
          nextStage: next,
          newRecord: _newRecord,
          reduceMotion: controller.reduceMotion,
        ),
      ),
    );
    _presentingResult = false;
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    if (action == ResultAction.retry) {
      controller.restart();
    } else if (action == ResultAction.next && next != null) {
      controller.chooseStage(
        next,
        game.stage == GuardStage.drill
            ? widget.profile?.difficulty ?? GuardDifficulty.casual
            : game.difficulty,
      );
    }
    _keyboard.requestFocus();
  }

  Future<void> _settings() async {
    final resume =
        controller.game.phase == GamePhase.playing && !controller.paused;
    if (resume) controller.togglePause();
    await showPlayerSettings(context, widget.profile!, _audio);
    if (!mounted) return;
    if (resume) controller.resumeAfterDialog();
    _keyboard.requestFocus();
  }

  void _withAudio(VoidCallback action) {
    _audio.activate();
    action();
  }

  void _primaryKey() => _withAudio(() {
    _dismissTactics();
    final tutorial = controller.visibleTutorial;
    if (tutorial == TutorialStep.route) {
      controller.advanceTutorial();
    } else if (tutorial == TutorialStep.tools) {
      setState(() => _selectedLane = 0);
    } else if (controller.canStart) {
      controller.start();
    } else if (controller.finished) {
      controller.restart();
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
        SingleActivator(key, includeRepeats: false): () => _withAudio(() {
          _dismissTactics();
          controller.deploy(lane);
        }),
    const SingleActivator(LogicalKeyboardKey.space, includeRepeats: false):
        _primaryKey,
    const SingleActivator(LogicalKeyboardKey.keyR, includeRepeats: false): () =>
        _withAudio(controller.restart),
    const SingleActivator(LogicalKeyboardKey.keyM, includeRepeats: false):
        _muteKey,
    const SingleActivator(LogicalKeyboardKey.keyF, includeRepeats: false):
        controller.toggleSpeed,
    if (_selectedLane != null || _hotfixTargeting || _menu)
      const SingleActivator(LogicalKeyboardKey.escape, includeRepeats: false):
          _dismissTactics,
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
    widget.profile?.recordVillains(
      encountered: [
        for (final threat in controller.game.threats) threat.villain,
        for (final leak in step.leaks) leak.target.villain,
      ],
      defeated: [
        for (final shot in step.shots)
          if (shot.killed) shot.target.villain,
      ],
    );
    _effects.discardUnstarted();
    final terminal = controller.finished || step.nextWave != null;
    for (final shot in step.shots) {
      if (terminal && !shot.killed) continue;
      final delay = terminal
          ? Duration.zero
          : controller.speed.scale(BattlefieldTiming.flightDuration);
      final pan = _pan(shot.lane);
      if (!terminal) {
        final launch = switch (shot.tool) {
          GuardTool.test => GameSound.launch,
          GuardTool.review => GameSound.launchReview,
          GuardTool.sandbox => GameSound.launchSandbox,
        };
        _audio.play(launch, pan: pan);
      }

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
    _effects.dispose();
    _frame.dispose();
    super.dispose();
  }

  void _dismissTactics() {
    if (_selectedLane != null || _hotfixTargeting || _menu) {
      setState(() {
        _selectedLane = null;
        _menu = false;
        _hotfixTargeting = false;
      });
    }
  }

  void _tapLane(int lane) => _withAudio(() {
    final lesson = controller.visibleTutorial;
    if (controller.finished || lesson == TutorialStep.route) return;
    if (lesson == TutorialStep.tools && lane != 0) return;
    if (lesson?.placement case final target? when lane != target.lane) return;
    if (_hotfixTargeting) {
      if (controller.game.canHotfix(lane)) {
        controller.hotfix(lane);
        _dismissTactics();
      }
      return;
    }
    setState(() {
      _menu = false;
      _selectedLane = _selectedLane == lane ? null : lane;
    });
  });

  Widget _menuControl(AppStrings strings) {
    final running =
        controller.game.phase == GamePhase.playing && !controller.paused;
    return TacticalButton(
      key: Key(running ? 'pause' : 'battle-menu'),
      tooltip: running
          ? strings.pauseLabel
          : (_menu ? strings.closeLabel : (strings.en ? 'Menu' : '메뉴')),
      onPressed: running
          ? _primaryKey
          : () => setState(() {
              _menu = !_menu;
              _hotfixTargeting = false;
              _selectedLane = null;
            }),
      child: Icon(running ? Icons.pause : (_menu ? Icons.close : Icons.menu)),
    );
  }

  Widget _menuActions(AppStrings strings) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (widget.profile != null) ...[
        TacticalButton(
          key: const Key('battle-back'),
          tooltip: strings.backToStages,
          onPressed: () => Navigator.maybePop(context),
          child: const Icon(Icons.arrow_back),
        ),
        ListenableBuilder(
          listenable: _audio,
          builder: (context, _) => TacticalButton(
            key: const Key('battle-mute'),
            tooltip: _audio.mix.muted ? strings.unmuteLabel : strings.muteLabel,
            onPressed: _muteKey,
            child: Icon(
              _audio.mix.muted ? Icons.volume_off : Icons.volume_up_outlined,
            ),
          ),
        ),
      ],
      _settingsControl(strings),
      TacticalButton(
        key: const Key('restart'),
        tooltip: strings.restartTooltip,
        onPressed: () => _withAudio(controller.restart),
        child: const Icon(Icons.restart_alt),
      ),
    ],
  );

  void _chooseHotfix() => setState(() {
    _selectedLane = null;
    _hotfixTargeting = !_hotfixTargeting;
  });

  Widget _settingsControl(AppStrings strings) {
    if (widget.profile != null) {
      return TacticalButton(
        key: const Key('battle-settings'),
        tooltip: strings.settings,
        onPressed: _settings,
        child: const Icon(Icons.settings_outlined, size: 16),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        MissionActions(controller: controller),
        TacticalButton(
          tooltip: strings.reduceMotion,
          selected: controller.reduceMotion,
          onPressed: () =>
              controller.setReducedMotion(!controller.reduceMotion),
          child: const Icon(Icons.motion_photos_off_outlined, size: 16),
        ),
        AudioControls(audio: _audio),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: _shortcuts,
    child: Focus(
      focusNode: _keyboard,
      autofocus: true,
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => Scaffold(
          body: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                key: const Key('fullscreen-ground'),
                child: ClipRect(
                  child: Transform.scale(
                    scale: 1.22,
                    child: const Image(
                      image: AssetImage('assets/art/campus-ground.webp'),
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0x62fff4cf),
                      Color.lerp(
                        const Color(0xff70904d),
                        controller.game.stage.accent,
                        .20,
                      )!.withValues(alpha: .19),
                    ],
                  ),
                ),
              ),
              IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: CampusContoursPainter(
                      controller.game.stage.accent,
                      faint: true,
                    ),
                  ),
                ),
              ),
              Builder(
                builder: (outerContext) {
                  final safeOffset = MediaQuery.paddingOf(outerContext);
                  return SafeArea(
                    child: LayoutBuilder(
                      builder: (context, bounds) {
                        final foldable = FoldableMetrics.resolve(
                          outerContext,
                          safeSize: bounds.biggest,
                          safeOffset: safeOffset,
                        );
                        final side =
                            !foldable.isSplit &&
                            bounds.maxWidth >= 600 &&
                            bounds.maxHeight < 480;
                        final padding = side ? 4.0 : 6.0;
                        final mainHud = SizedBox(
                          height: side ? 44 : 52,
                          child: AnimatedBuilder(
                            animation: _frame,
                            builder: (context, _) => GameHud(
                              controller: controller,
                              integrity: visibleIntegrity(
                                controller,
                                _frame.value,
                              ),
                              menu: _menuControl(GuardianLocale.of(context)),
                            ),
                          ),
                        );
                        final hud =
                            controller.game.currentWave.bossIndex == null
                            ? mainHud
                            : Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  mainHud,
                                  const SizedBox(height: 3),
                                  BossMeter(game: controller.game),
                                ],
                              );
                        final board = GameBoard(
                          controller: controller,
                          frame: _frame,
                          animate: _animate,
                          effects: _effects,
                          onTurret: _tapLane,
                          onDismiss: _dismissTactics,
                          selectedLane: _selectedLane,
                          hotfixTargeting: _hotfixTargeting,
                          onResult: widget.profile == null ? null : _openResult,
                        );
                        final dock = CommandDock(
                          controller: controller,
                          frame: _frame,
                          onPrimary: _primaryKey,
                          onHotfix: _chooseHotfix,
                          selectedLane: _selectedLane,
                          onDismiss: _dismissTactics,
                          menu: _menu
                              ? _menuActions(GuardianLocale.of(context))
                              : null,
                          hotfixTargeting: _hotfixTargeting,
                          side: side,
                          dualPane: foldable.isDualScreen,
                          tabletop: foldable.isTabletop,
                        );
                        if (foldable.isDualScreen) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(
                                width: foldable.firstExtent,
                                child: Padding(
                                  padding: EdgeInsets.all(padding),
                                  child: board,
                                ),
                              ),
                              SizedBox(width: foldable.hingeGap),
                              Expanded(
                                child: Padding(
                                  padding: EdgeInsets.all(padding),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      hud,
                                      SizedBox(height: padding),
                                      Expanded(child: dock),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          );
                        }
                        if (foldable.isTabletop) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(
                                height: foldable.firstExtent,
                                child: Padding(
                                  padding: EdgeInsets.all(padding),
                                  child: Column(
                                    children: [
                                      hud,
                                      SizedBox(height: padding),
                                      Expanded(child: board),
                                    ],
                                  ),
                                ),
                              ),
                              SizedBox(height: foldable.hingeGap),
                              Expanded(
                                child: Padding(
                                  padding: EdgeInsets.all(padding),
                                  child: dock,
                                ),
                              ),
                            ],
                          );
                        }
                        return Padding(
                          padding: EdgeInsets.all(padding),
                          child: Column(
                            children: [
                              hud,
                              SizedBox(height: padding),
                              if (side)
                                Expanded(
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Expanded(child: board),
                                      SizedBox(width: padding),
                                      SizedBox(width: 190, child: dock),
                                    ],
                                  ),
                                )
                              else ...[
                                Expanded(child: board),
                                SizedBox(height: padding),
                                dock,
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
