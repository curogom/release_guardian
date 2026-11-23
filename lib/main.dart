import 'package:material_ui/material_ui.dart';

import 'audio/audio_output.dart';
import 'audio/platform_audio.dart';
import 'engine/guard_game.dart';
import 'ui/game_screen.dart';
import 'ui/theme/guardian_theme.dart';

void main() => runApp(ReleaseGuardianApp(audioOutput: createAudioOutput()));

class ReleaseGuardianApp extends StatelessWidget {
  const ReleaseGuardianApp({
    super.key,
    this.initialStage = GuardStage.firstRelease,
    this.audioOutput = const SilentAudioOutput(),
  });

  final GuardStage initialStage;
  final AudioOutput audioOutput;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: '릴리스 가디언',
    theme: guardianTheme(),
    home: GameScreen(initialStage: initialStage, audioOutput: audioOutput),
  );
}
