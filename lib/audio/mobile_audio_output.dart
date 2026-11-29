import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'audio_output.dart';

/// Uses the bundled AAC loop and wav cues. Platform commands are ordered so
/// that a background mute or disposal also covers cues still loading assets.
class MobileAudioOutput implements AudioOutput {
  static const _voiceLimit = 8;
  final _voices = <AudioPlayer>[];
  AudioPlayer? _music;
  AudioMix _mix = defaultAudioMix;
  Future<void> _tail = Future.value();
  int _queuedCues = 0;
  bool _closed = false;

  Future<void> _enqueue(Future<void> Function() command) {
    final result = _tail.then((_) => command());
    _tail = result.catchError((Object _) {});
    return result;
  }

  AudioPlayer _newPlayer() => AudioPlayer()..positionUpdater = null;

  @override
  Future<void> start(AudioMix mix) => _enqueue(() async {
    if (_closed || _music != null) return;
    final player = _newPlayer();
    try {
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(mix.muted ? 0 : mix.music);
      await player.setSource(AssetSource('audio/uplink.m4a'));
      if (!mix.muted && mix.music > 0) await player.resume();
      _music = player;
      _mix = mix;
    } catch (_) {
      await player.dispose();
      rethrow;
    }
  });

  @override
  Future<void> setMix(AudioMix mix) => _enqueue(() async {
    if (_closed) return;
    _mix = mix;
    final music = _music;
    if (music != null) {
      if (mix.muted || mix.music == 0) {
        if (music.state == PlayerState.playing) await music.pause();
      } else {
        await music.setVolume(mix.music);
        if (music.state != PlayerState.playing) await music.resume();
      }
    }
    for (final voice in _voices.where((v) => v.state == PlayerState.playing)) {
      if (mix.muted || mix.effects == 0) {
        await voice.stop();
      } else {
        await voice.setVolume(mix.effects);
      }
    }
  });

  @override
  Future<void> play(GameSound sound, {double pan = 0}) async {
    if (_closed || _queuedCues >= _voiceLimit) return;
    _queuedCues++;
    try {
      await _enqueue(() async {
        if (_closed || _mix.muted || _mix.effects == 0) return;
        var voice = _voices
            .where((v) => v.state != PlayerState.playing)
            .firstOrNull;
        if (voice == null) {
          if (_voices.length == _voiceLimit) return;
          voice = _newPlayer();
          if (defaultTargetPlatform == TargetPlatform.android) {
            // The music player owns audio focus; short cues must not interrupt it.
            try {
              await voice.setAudioContext(
                AudioContext(
                  android: const AudioContextAndroid(
                    usageType: AndroidUsageType.game,
                    audioFocus: AndroidAudioFocus.none,
                  ),
                ),
              );
            } catch (_) {
              await voice.dispose();
              rethrow;
            }
          }
          _voices.add(voice);
        }
        await voice.play(
          AssetSource('audio/${sound.name}.wav'),
          volume: _mix.effects,
          balance: defaultTargetPlatform == TargetPlatform.android ? pan : null,
        );
      });
    } finally {
      _queuedCues--;
    }
  }

  @override
  Future<void> dispose() {
    _closed = true;
    return _enqueue(() async {
      await Future.wait([
        if (_music case final music?) music.dispose(),
        for (final v in _voices) v.dispose(),
      ]);
      _music = null;
      _voices.clear();
    });
  }
}
