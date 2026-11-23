import 'dart:async';

import 'package:flutter/foundation.dart';

import 'audio_output.dart';

class GameAudio extends ChangeNotifier {
  GameAudio(this._output);

  final AudioOutput _output;
  final _scheduled = <Timer>{};
  AudioMix _mix = defaultAudioMix;
  bool _active = true;
  bool _starting = false;
  bool _started = false;
  bool _disposed = false;
  bool _unavailable = false;
  ({GameSound sound, double pan})? _initialCue;

  AudioMix get mix => _mix;
  bool get unavailable => _unavailable;
  bool get canRetry => _unavailable && !_started;
  AudioMix get _effectiveMix =>
      (music: _mix.music, effects: _mix.effects, muted: _mix.muted || !_active);

  void activate() {
    if (_disposed || _started || _starting || _mix.muted) return;
    _starting = true;
    unawaited(_activate());
  }

  Future<void> _activate() async {
    try {
      await _output.start(_effectiveMix);
      if (_disposed) return;
      _started = true;
      _unavailable = false;
      await _output.setMix(_effectiveMix);
      final cue = _initialCue;
      if (cue != null) play(cue.sound, pan: cue.pan);
    } catch (_) {
      if (!_disposed) _unavailable = true;
    } finally {
      _initialCue = null;
      _starting = false;
      if (!_disposed) notifyListeners();
    }
  }

  void changeMix({double? music, double? effects, bool? muted}) {
    _mix = (
      music: music ?? _mix.music,
      effects: effects ?? _mix.effects,
      muted: muted ?? _mix.muted,
    );
    if (_mix.muted) cancelScheduled();
    if (_started) unawaited(_applyMix());
    notifyListeners();
  }

  void setActive(bool value) {
    _active = value;
    if (!value) cancelScheduled();
    if (_started) unawaited(_applyMix());
  }

  Future<void> _applyMix() async {
    try {
      await _output.setMix(_effectiveMix);
    } catch (_) {
      _markUnavailable();
    }
  }

  void play(GameSound sound, {double pan = 0, Duration delay = Duration.zero}) {
    if (_disposed || !_active || _mix.muted || _mix.effects == 0) return;
    if (delay == Duration.zero) {
      if (_started) {
        unawaited(_emit(sound, pan));
      } else if (_starting) {
        _initialCue ??= (sound: sound, pan: pan);
      }
      return;
    }
    late final Timer pending;
    pending = Timer(delay, () {
      _scheduled.remove(pending);
      play(sound, pan: pan);
    });
    _scheduled.add(pending);
  }

  Future<void> _emit(GameSound sound, double pan) async {
    try {
      await _output.play(sound, pan: pan);
    } catch (_) {
      _markUnavailable();
    }
  }

  void _markUnavailable() {
    if (_disposed || _unavailable) return;
    _unavailable = true;
    notifyListeners();
  }

  void cancelScheduled() {
    _initialCue = null;
    for (final pending in _scheduled) {
      pending.cancel();
    }
    _scheduled.clear();
  }

  @override
  void dispose() {
    _disposed = true;
    cancelScheduled();
    unawaited(_close());
    super.dispose();
  }

  Future<void> _close() async {
    try {
      await _output.dispose();
    } catch (_) {
      // The page/window can already be closing.
    }
  }
}
