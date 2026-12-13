import 'dart:async';

import 'package:flutter/foundation.dart';

import '../engine/guard_game.dart';
import 'player_profile.dart';

enum TutorialStep {
  route,
  deploy,
  startWave,
  tools,
  drillReview,
  drillSandbox;

  ({int lane, GuardTool tool})? get placement => switch (this) {
    deploy => (lane: 0, tool: GuardTool.test),
    drillReview => (lane: 1, tool: GuardTool.review),
    drillSandbox => (lane: 2, tool: GuardTool.sandbox),
    _ => null,
  };
}

enum BattleAction { select, deploy, swap, upgrade, retire, hotfix }

class GuardController extends ChangeNotifier {
  GuardController({
    GuardStage stage = GuardStage.firstRelease,
    GuardDifficulty difficulty = GuardDifficulty.standard,
    this.guidedDrill = false,
    this.profile,
    this.onAction,
  }) : _game = GuardGame(stage: stage, difficulty: difficulty) {
    _resetRun();
    profile?.addListener(_preferencesChanged);
  }

  GuardGame _game;
  final PlayerProfile? profile;
  final bool guidedDrill;
  final void Function(BattleAction action, int? lane)? onAction;
  GuardGame get game => _game;
  GuardTool _selected = GuardTool.test;
  Timer? _timer;
  bool _paused = false;
  bool _intermission = false;
  bool _interrupted = false;
  bool _reduceMotion = false;
  List<ThreatLeak> _leaks = const [];
  int _integrityAtStartOfTick = GuardGame.initialIntegrity;
  List<ThreatShot> _shots = const [];
  StepResult? _lastStep;
  int _runId = 0;
  String _feedback = '';
  ({int lane, GuardTool tool})? _placement;
  TutorialStep? _tutorial;
  bool _tutorialSeen = false;
  bool _drillSkipped = false;
  GameSpeed _speed = GameSpeed.normal;

  GuardTool get selected => _selected;
  bool get paused => _paused;
  bool get intermission => _intermission;
  bool get reduceMotion => _reduceMotion;
  GameSpeed get speed => _speed;
  bool get breach => _leaks.isNotEmpty;
  List<ThreatLeak> get leaks => _leaks;
  int get integrityAtStartOfTick => _integrityAtStartOfTick;
  List<ThreatShot> get shots => _shots;
  StepResult? get lastStep => _lastStep;
  int get runId => _runId;
  String get feedback => _feedback;
  ({int lane, GuardTool tool})? get placement => _placement;
  bool get finished => game.finished;
  TutorialStep? get tutorial => _tutorial;
  // Keep startWave internally until wave two so the upgrade lesson still runs.
  TutorialStep? get visibleTutorial =>
      _tutorial == TutorialStep.startWave && game.phase != GamePhase.ready
      ? null
      : _tutorial;

  int? get previewThroughTick =>
      game.phase == GamePhase.playing && !intermission
      ? game.waveTick + 8
      : null;

  ThreatKind? nextKind(int lane) =>
      game.upcomingIn(lane, throughTick: previewThroughTick).firstOrNull?.kind;

  bool get tutorialBlocksResume =>
      _tutorial == TutorialStep.tools || _tutorial == TutorialStep.drillSandbox;
  bool get canStart =>
      game.phase == GamePhase.ready &&
      (_tutorial == null || _tutorial == TutorialStep.startWave);
  bool get waveStoryVisible =>
      game.tactical &&
      !paused &&
      game.phase == GamePhase.playing &&
      game.waveTick <= 10;

  void _run() {
    _interrupted = false;
    _paused = false;
    _intermission = false;
    _scheduleTick();
    notifyListeners();
  }

  void _scheduleTick() {
    _timer?.cancel();
    _timer = Timer(speed.scale(GuardGame.tickDuration), () {
      _advance();
      if (!finished && !paused) _scheduleTick();
      notifyListeners();
    });
  }

  void start() {
    if (!canStart) return;
    _advance();
    if (!finished) {
      _run();
    } else {
      notifyListeners();
    }
  }

  void _advance() {
    _clearFeedback();
    _integrityAtStartOfTick = game.integrity;
    final result = game.step();
    _lastStep = result;
    _leaks = result.leaks;
    final nextWave = result.nextWave;
    if (nextWave != null) {
      _paused = true;
      _intermission = true;
      if (_tutorial == TutorialStep.startWave && nextWave == 2) {
        if (game.stage == GuardStage.drill && game.defenseAt(2) == null) {
          _tutorial = TutorialStep.drillSandbox;
        } else if (game.tactical && _canPracticeUpgrade) {
          _tutorial = TutorialStep.tools;
        } else {
          _completeTutorial();
        }
      }
    }
    _shots = paused || finished ? const [] : result.shots;
  }

  void interrupt() {
    if (game.phase != GamePhase.playing) return;
    _interrupted = true;
    if (!paused) togglePause();
  }

  void resumeAfterDialog() {
    if (paused && !_interrupted && !intermission) togglePause();
  }

  void togglePause() {
    if (game.phase != GamePhase.playing || tutorialBlocksResume) {
      return;
    }
    if (_paused) {
      _run();
    } else {
      _timer?.cancel();
      _paused = true;
      _shots = const [];
      notifyListeners();
    }
  }

  void restart() {
    game.restart();
    _resetRun();
    notifyListeners();
  }

  void chooseStage(GuardStage stage, GuardDifficulty difficulty) {
    _game = GuardGame(stage: stage, difficulty: difficulty);
    _resetRun();
    if (stage != GuardStage.drill) profile?.setDifficulty(difficulty);
    notifyListeners();
  }

  void replayTutorial() {
    profile?.setTutorialSeen(false);
    _tutorialSeen = false;
    chooseStage(GuardStage.firstRelease, GuardDifficulty.standard);
    _tutorial = TutorialStep.route;
    notifyListeners();
  }

  void advanceTutorial() {
    switch (_tutorial) {
      case TutorialStep.route:
        _tutorial = TutorialStep.deploy;
      default:
        return;
    }
    _clearFeedback();
    notifyListeners();
  }

  void skipTutorial() {
    if (game.stage == GuardStage.drill) _drillSkipped = true;
    _completeTutorial();
    notifyListeners();
  }

  void _completeTutorial() {
    _tutorial = null;
    if (game.stage == GuardStage.firstRelease) {
      _tutorialSeen = true;
      profile?.setTutorialSeen(true);
    }
  }

  void _resetRun() {
    _timer?.cancel();
    _runId++;
    _interrupted = false;
    _lastStep = null;
    _shots = const [];
    _leaks = const [];
    _integrityAtStartOfTick = game.integrity;
    _paused = false;
    _intermission = false;
    _selected = GuardTool.test;
    _reduceMotion = profile?.reduceMotion ?? _reduceMotion;
    _speed = profile?.speed ?? _speed;
    _tutorial = switch (game.stage) {
      GuardStage.drill when guidedDrill && !_drillSkipped =>
        TutorialStep.deploy,
      GuardStage.firstRelease when !(profile?.tutorialSeen ?? _tutorialSeen) =>
        profile?.clearedDrill == true
            ? TutorialStep.deploy
            : TutorialStep.route,
      _ => null,
    };
    _clearFeedback();
  }

  void deploy(int lane) {
    if (finished ||
        _tutorial == TutorialStep.route ||
        _tutorial == TutorialStep.tools) {
      return;
    }
    _clearFeedback();
    final replacing = game.tactical && game.defenseAt(lane) != null;
    final placement = _tutorial?.placement;
    if (placement != null &&
        (lane != placement.lane || _selected != placement.tool)) {
      notifyListeners();
      return;
    }
    if (game.deploy(lane, _selected)) {
      _placement = (lane: lane, tool: _selected);
      _tutorial = switch (_tutorial) {
        TutorialStep.deploy when game.stage == GuardStage.drill =>
          TutorialStep.drillReview,
        TutorialStep.deploy ||
        TutorialStep.drillReview => TutorialStep.startWave,
        TutorialStep.drillSandbox => null,
        _ => _tutorial,
      };
      if (replacing) {
        _placement = null;
        _feedback = game.message;
      }
      onAction?.call(replacing ? BattleAction.swap : BattleAction.deploy, lane);
    } else {
      _feedback = game.message;
    }
    notifyListeners();
  }

  bool get _canPracticeUpgrade {
    return switch (game.defenseAt(0)) {
      Defense(level: 1, upgradeCost: final cost?) => game.credits >= cost,
      _ => false,
    };
  }

  void upgrade(int lane) => _perform(
    () {
      if (_tutorial == TutorialStep.tools && lane != 0) return false;
      if (!game.upgrade(lane)) return false;
      if (_tutorial == TutorialStep.tools && lane == 0) _completeTutorial();
      return true;
    },
    BattleAction.upgrade,
    lane,
  );
  void retire(int lane) => _perform(
    () => _tutorial != TutorialStep.tools && game.retire(lane),
    BattleAction.retire,
    lane,
  );
  void hotfix(int lane) =>
      _perform(() => game.hotfix(lane), BattleAction.hotfix, lane);

  void _perform(bool Function() action, BattleAction cue, int lane) {
    if (!action()) return;
    _clearFeedback();
    _feedback = game.message;
    onAction?.call(cue, lane);
    notifyListeners();
  }

  void select(GuardTool tool, {bool clearFeedback = false}) {
    final changed = _selected != tool;
    _selected = tool;
    if (clearFeedback) _clearFeedback();
    if (changed) onAction?.call(BattleAction.select, null);
    notifyListeners();
  }

  void setReducedMotion(bool value) {
    if (profile case final profile?) {
      profile.setReducedMotion(value);
      return;
    }
    _reduceMotion = value;
    notifyListeners();
  }

  void toggleSpeed() {
    final next = _speed == GameSpeed.normal
        ? GameSpeed.doubleTime
        : GameSpeed.normal;
    if (profile case final profile?) {
      profile.setSpeed(next);
    } else {
      _changePlayback(reducedMotion: _reduceMotion, speed: next);
    }
  }

  void _preferencesChanged() {
    final preferences = profile!;
    _changePlayback(
      reducedMotion: preferences.reduceMotion,
      speed: preferences.speed,
    );
  }

  void _changePlayback({
    required bool reducedMotion,
    required GameSpeed speed,
  }) {
    if (_reduceMotion == reducedMotion && _speed == speed) return;
    _speed = speed;
    _reduceMotion = reducedMotion;
    notifyListeners();
  }

  void _clearFeedback() {
    _feedback = '';
    _placement = null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    profile?.removeListener(_preferencesChanged);
    super.dispose();
  }
}
