import 'package:material_ui/material_ui.dart';

import '../../audio/game_audio.dart';
import '../../l10n/app_strings.dart';
import '../theme/guardian_theme.dart';
import 'tactical_kit.dart';

class AudioControls extends StatelessWidget {
  const AudioControls({super.key, required this.audio});

  final GameAudio audio;

  @override
  Widget build(BuildContext context) {
    final strings = GuardianLocale.of(context);
    return ListenableBuilder(
      listenable: audio,
      builder: (context, _) => TacticalButton(
        key: const Key('audio-settings'),
        tooltip: strings.en ? 'Audio Settings' : '소리 설정',
        onPressed: () => showDialog<void>(
          context: context,
          builder: (context) => _AudioDialog(audio: audio),
        ),
        child: Icon(
          audio.mix.muted ? Icons.volume_off : Icons.volume_up_outlined,
          size: 16,
        ),
      ),
    );
  }
}

class _AudioDialog extends StatelessWidget {
  const _AudioDialog({required this.audio});

  final GameAudio audio;

  @override
  Widget build(BuildContext context) {
    final strings = GuardianLocale.of(context);
    return TacticalOverlayModal(
      title: strings.en ? 'Audio Settings' : '소리 설정',
      footer: TacticalButton(
        onPressed: () => Navigator.pop(context),
        child: Text(strings.closeLabel),
      ),
      child: AudioSettings(audio: audio),
    );
  }
}

class AudioSettings extends StatelessWidget {
  const AudioSettings({super.key, required this.audio});

  final GameAudio audio;

  @override
  Widget build(BuildContext context) {
    final strings = GuardianLocale.of(context);
    return ListenableBuilder(
      listenable: audio,
      builder: (context, _) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TacticalToggle(
            key: const Key('audio-mute'),
            title: strings.muteLabel,
            value: audio.mix.muted,
            onChanged: (value) {
              audio.changeMix(muted: value);
              if (!value) audio.activate();
            },
          ),
          _volume(
            strings.en ? 'Music' : '배경 음악',
            'music-volume',
            audio.mix.music,
            (value) {
              audio.activate();
              audio.changeMix(music: value);
            },
          ),
          _volume(
            strings.en ? 'SFX' : '효과음',
            'effects-volume',
            audio.mix.effects,
            (value) {
              audio.activate();
              audio.changeMix(effects: value);
            },
          ),
          if (audio.canRetry)
            TacticalButton(
              onPressed: audio.activate,
              child: Text(strings.en ? 'Retry Audio' : '소리 재생 다시 시도'),
            ),
          if (audio.unavailable && !audio.canRetry)
            Text(
              strings.en ? 'Audio is unavailable.' : '소리를 재생할 수 없어요.',
              style: mutedStyle,
            ),
        ],
      ),
    );
  }

  Widget _volume(
    String title,
    String key,
    double value,
    ValueChanged<double> change,
  ) => TacticalSlider(
    sliderKey: Key(key),
    title: title,
    value: value,
    onChanged: change,
  );
}
