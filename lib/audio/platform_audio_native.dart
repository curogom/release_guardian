import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'audio_output.dart';

AudioOutput createAudioOutput() => defaultTargetPlatform == TargetPlatform.macOS
    ? _MacAudioOutput()
    : const SilentAudioOutput();

class _MacAudioOutput implements AudioOutput {
  static const _channel = MethodChannel('release_guardian/audio');

  Map<String, Object> _map(AudioMix mix) => {
    'music': mix.music,
    'effects': mix.effects,
    'muted': mix.muted,
  };

  @override
  Future<void> start(AudioMix mix) =>
      _channel.invokeMethod<void>('start', _map(mix));

  @override
  Future<void> setMix(AudioMix mix) =>
      _channel.invokeMethod<void>('mix', _map(mix));

  @override
  Future<void> play(GameSound sound, {double pan = 0}) =>
      _channel.invokeMethod<void>('play', {'sound': sound.name, 'pan': pan});

  @override
  Future<void> dispose() => _channel.invokeMethod<void>('dispose');
}
