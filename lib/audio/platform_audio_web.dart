import 'dart:js_interop';

import 'package:flutter/services.dart';

import 'audio_output.dart';

AudioOutput createAudioOutput() => _WebAudioOutput();

@JS('AudioContext')
extension type _Context._(JSObject _) implements JSObject {
  external factory _Context();

  external _Node get destination;
  external JSPromise<JSAny?> resume();
  external JSPromise<JSAny?> close();
  external _Gain createGain();
  external JSPromise<_Buffer> decodeAudioData(JSArrayBuffer data);
  external _Source createBufferSource();
  external _Panner createStereoPanner();
}

extension type _Node._(JSObject _) implements JSObject {
  external void connect(_Node output);
  external void disconnect();
}

extension type _Gain._(JSObject _) implements _Node {
  external _Parameter get gain;
}

extension type _Panner._(JSObject _) implements _Node {
  external _Parameter get pan;
}

extension type _Parameter._(JSObject _) implements JSObject {
  external set value(double value);
}

extension type _Buffer._(JSObject _) implements JSObject {}

extension type _Source._(JSObject _) implements _Node {
  external set buffer(_Buffer buffer);
  external set loop(bool value);
  external set onended(JSFunction? callback);
  external void start();
  external void stop();
}

class _WebAudioOutput implements AudioOutput {
  _Context? _context;
  _Gain? _musicGain;
  _Gain? _effectsGain;
  _Source? _music;
  final _buffers = <GameSound, _Buffer>{};
  final _active = <_Source>{};
  bool _disposed = false;

  @override
  Future<void> start(AudioMix mix) async {
    if (_disposed) return;
    final context = _context ??= _Context();
    // This runs synchronously in the pointer callback. Decoding awaits only
    // after requesting activation, so the browser still sees a user gesture.
    await context.resume().toDart;
    if (_disposed) return;
    _musicGain ??= context.createGain()..connect(context.destination);
    _effectsGain ??= context.createGain()..connect(context.destination);
    await setMix(mix);
    if (_music != null) return;

    Future<_Buffer> decode(String name, {String ext = 'wav'}) async {
      final data = await rootBundle.load('assets/audio/$name.$ext');
      return context
          .decodeAudioData(
            Uint8List.fromList(
              data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
            ).buffer.toJS,
          )
          .toDart;
    }

    final clips = await Future.wait([
      decode('uplink', ext: 'm4a'),
      for (final sound in GameSound.values) decode(sound.name),
    ]);
    if (_disposed) return;
    for (final (i, sound) in GameSound.values.indexed) {
      _buffers[sound] = clips[i + 1];
    }
    final music = context.createBufferSource()
      ..buffer = clips.first
      ..loop = true
      ..connect(_musicGain!);
    _music = music;
    music.start();
  }

  @override
  Future<void> setMix(AudioMix mix) async {
    _musicGain?.gain.value = mix.muted ? 0 : mix.music;
    _effectsGain?.gain.value = mix.muted ? 0 : mix.effects;
  }

  @override
  Future<void> play(GameSound sound, {double pan = 0}) async {
    final context = _context;
    final buffer = _buffers[sound];
    if (_disposed ||
        context == null ||
        buffer == null ||
        _active.length >= 14) {
      return;
    }
    final position = context.createStereoPanner()..connect(_effectsGain!);
    position.pan.value = pan;
    final source = context.createBufferSource()
      ..buffer = buffer
      ..connect(position);
    _active.add(source);
    source.onended = ((JSAny? _) {
      source.onended = null;
      source.disconnect();
      position.disconnect();
      _active.remove(source);
    }).toJS;
    source.start();
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    for (final source in _active.toList()) {
      source.stop();
    }
    _music?.stop();
    _music?.disconnect();
    _music = null;
    _buffers.clear();
    _musicGain?.disconnect();
    _effectsGain?.disconnect();
    await _context?.close().toDart;
  }
}
