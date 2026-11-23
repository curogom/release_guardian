import 'package:material_ui/material_ui.dart';

import '../../audio/game_audio.dart';
import '../theme/guardian_theme.dart';

class AudioControls extends StatelessWidget {
  const AudioControls({super.key, required this.audio});

  final GameAudio audio;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: audio,
    builder: (context, _) => IconButton(
      key: const Key('audio-settings'),
      tooltip: '소리 설정',
      onPressed: () => showDialog<void>(
        context: context,
        builder: (context) => _AudioDialog(audio: audio),
      ),
      icon: Icon(audio.mix.muted ? Icons.volume_off : Icons.volume_up_outlined),
    ),
  );
}

class _AudioDialog extends StatelessWidget {
  const _AudioDialog({required this.audio});

  final GameAudio audio;

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('소리 설정'),
    content: AudioSettings(audio: audio),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('닫기'),
      ),
    ],
  );
}

class AudioSettings extends StatelessWidget {
  const AudioSettings({super.key, required this.audio});

  final GameAudio audio;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: audio,
    builder: (context, _) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          key: const Key('audio-mute'),
          contentPadding: EdgeInsets.zero,
          title: const Text('음소거'),
          value: audio.mix.muted,
          onChanged: (value) {
            audio.changeMix(muted: value);
            if (!value) audio.activate();
          },
        ),
        _volume('배경 음악', 'music-volume', audio.mix.music, (value) {
          audio.activate();
          audio.changeMix(music: value);
        }),
        _volume('효과음', 'effects-volume', audio.mix.effects, (value) {
          audio.activate();
          audio.changeMix(effects: value);
        }),
        if (audio.canRetry)
          TextButton(
            onPressed: audio.activate,
            child: const Text('소리 재생 다시 시도'),
          ),
        if (audio.unavailable && !audio.canRetry)
          const Text('소리를 재생할 수 없어요.', style: mutedStyle),
      ],
    ),
  );

  Widget _volume(
    String title,
    String key,
    double value,
    ValueChanged<double> change,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('$title ${(value * 100).round()}%', style: mutedStyle),
      Semantics(
        label: title,
        child: Slider(key: Key(key), value: value, onChanged: change),
      ),
    ],
  );
}
