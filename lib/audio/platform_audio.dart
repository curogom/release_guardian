import 'audio_output.dart';
import 'platform_audio_native.dart'
    if (dart.library.js_interop) 'platform_audio_web.dart'
    as platform;

AudioOutput createAudioOutput() => platform.createAudioOutput();
