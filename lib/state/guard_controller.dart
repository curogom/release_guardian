import 'dart:async';

import 'package:flutter/foundation.dart';

import '../engine/guard_game.dart';

class GuardController extends ChangeNotifier {
  final game = GuardGame();
  GuardTool _selected = GuardTool.test;
  Timer? _timer;
  bool _paused = false;
  bool _intermission = false;
  bool _reduceMotion = false;
  List<ThreatLeak> _leaks = const [];
  int _integrityAtStartOfTick = GuardGame.initialIntegrity;
  List<ThreatShot> _shots = const [];
  String _feedback = '';
  ({int lane, GuardTool tool})? _placement;

  GuardTool get selected => _selected;
  bool get paused => _paused;
  bool get intermission => _intermission;
  bool get reduceMotion => _reduceMotion;
  bool get breach => _leaks.isNotEmpty;
  List<ThreatLeak> get leaks => _leaks;
  int get integrityAtStartOfTick => _integrityAtStartOfTick;
  List<ThreatShot> get shots => _shots;
  String get feedback => _feedback;
  ({int lane, GuardTool tool})? get placement => _placement;
  bool get finished =>
      game.phase == GamePhase.won || game.phase == GamePhase.lost;

  void _run() {
    _timer?.cancel();
    _paused = false;
    _intermission = false;
    _timer = Timer.periodic(const Duration(milliseconds: 400), (_) {
      _advance();
      if (finished || paused) _timer?.cancel();
      notifyListeners();
    });
    notifyListeners();
  }

  void start() {
    if (game.phase != GamePhase.ready) return;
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
    _leaks = result.leaks;
    final nextWave = result.nextWave;
    if (nextWave != null) {
      _paused = true;
      _intermission = true;
      _feedback = '$nextWave웨이브 준비: 도구를 배치하고 계속하세요.';
    }
    _shots = paused || finished ? const [] : result.shots;
  }

  void togglePause() {
    if (game.phase != GamePhase.playing) return;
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
    _timer?.cancel();
    game.restart();
    _shots = const [];
    _leaks = const [];
    _integrityAtStartOfTick = game.integrity;
    _paused = false;
    _intermission = false;
    _selected = GuardTool.test;
    _clearFeedback();
    notifyListeners();
  }

  void deploy(int lane) {
    if (finished) return;
    _clearFeedback();
    if (game.deploy(lane, _selected)) {
      _placement = (lane: lane, tool: _selected);
    } else {
      _feedback = game.message;
    }
    notifyListeners();
  }

  void select(GuardTool tool, {bool clearFeedback = false}) {
    _selected = tool;
    if (clearFeedback) _clearFeedback();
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
