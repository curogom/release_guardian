import 'dart:async';

import 'package:flutter/foundation.dart';

import '../engine/guard_game.dart';

enum TutorialStep { route, deploy, startWave, tools }

enum BattleAction { select, deploy, swap, upgrade, retire, hotfix }

class GuardController extends ChangeNotifier {
  GuardController({GuardStage stage = GuardStage.firstRelease, this.onAction})
    : _game = GuardGame(stage: stage) {
    _resetRun();
  }

  GuardGame _game;
  final void Function(BattleAction action, int? lane)? onAction;
  GuardGame get game => _game;
  GuardTool _selected = GuardTool.test;
  Timer? _timer;
  bool _paused = false;
  bool _intermission = false;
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

  GuardTool get selected => _selected;
  bool get paused => _paused;
  bool get intermission => _intermission;
  bool get reduceMotion => _reduceMotion;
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
  bool get canStart =>
      game.phase == GamePhase.ready &&
      (_tutorial == null || _tutorial == TutorialStep.startWave);
  bool get waveStoryVisible =>
      game.tactical &&
      !paused &&
      game.phase == GamePhase.playing &&
      game.waveTick <= 10;

  void _run() {
    _timer?.cancel();
    _paused = false;
    _intermission = false;
    _timer = Timer.periodic(GuardGame.tickDuration, (_) {
      _advance();
      if (finished || paused) _timer?.cancel();
      notifyListeners();
    });
    notifyListeners();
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
      _feedback = '$nextWave웨이브 준비: 도구를 배치하고 계속하세요.';
      if (_tutorial == TutorialStep.startWave && nextWave == 2) {
        _tutorial = TutorialStep.tools;
      }
    }
    _shots = paused || finished ? const [] : result.shots;
  }

  void togglePause() {
    if (game.phase != GamePhase.playing || _tutorial == TutorialStep.tools) {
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
    notifyListeners();
  }

  void replayTutorial() {
    _tutorialSeen = false;
    chooseStage(GuardStage.firstRelease, GuardDifficulty.standard);
  }

  void advanceTutorial() {
    switch (_tutorial) {
      case TutorialStep.route:
        _tutorial = TutorialStep.deploy;
      case TutorialStep.tools:
        skipTutorial();
        return;
      default:
        return;
    }
    _clearFeedback();
    notifyListeners();
  }

  void skipTutorial() {
    _tutorialSeen = true;
    _tutorial = null;
    notifyListeners();
  }

  void _resetRun() {
    _timer?.cancel();
    _runId++;
    _lastStep = null;
    _shots = const [];
    _leaks = const [];
    _integrityAtStartOfTick = game.integrity;
    _paused = false;
    _intermission = false;
    _selected = GuardTool.test;
    _tutorial = !_tutorialSeen && game.stage == GuardStage.firstRelease
        ? TutorialStep.route
        : null;
    _clearFeedback();
  }

  void deploy(int lane) {
    if (finished || _tutorial == TutorialStep.route) return;
    _clearFeedback();
    final replacing = game.tactical && game.defenseAt(lane) != null;
    if (_tutorial == TutorialStep.deploy &&
        (lane != 0 || _selected != GuardTool.test)) {
      _feedback = '테스트를 고르고 A 길에 배치하세요.';
    } else if (game.deploy(lane, _selected)) {
      _placement = (lane: lane, tool: _selected);
      if (_tutorial == TutorialStep.deploy) _tutorial = TutorialStep.startWave;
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

  void upgrade(int lane) =>
      _perform(() => game.upgrade(lane), BattleAction.upgrade, lane);
  void retire(int lane) =>
      _perform(() => game.retire(lane), BattleAction.retire, lane);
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
    _reduceMotion = value;
    notifyListeners();
  }

  void _clearFeedback() {
    _feedback = '';
    _placement = null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
