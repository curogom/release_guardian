enum GameSound {
  select,
  deploy,
  swap,
  upgrade,
  hotfix,
  launch,
  launchReview,
  launchSandbox,
  impact,
  weak,
  destroy,
  breach,
  wave,
  victory,
  defeat,
}

typedef AudioMix = ({double music, double effects, bool muted});

const defaultAudioMix = (music: .38, effects: .72, muted: false);

abstract interface class AudioOutput {
  Future<void> start(AudioMix mix);
  Future<void> setMix(AudioMix mix);
  Future<void> play(GameSound sound, {double pan = 0});
  Future<void> dispose();
}

class SilentAudioOutput implements AudioOutput {
  const SilentAudioOutput();

  @override
  Future<void> start(AudioMix mix) async {}

  @override
  Future<void> setMix(AudioMix mix) async {}

  @override
  Future<void> play(GameSound sound, {double pan = 0}) async {}

  @override
  Future<void> dispose() async {}
}
