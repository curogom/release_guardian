import 'package:material_ui/material_ui.dart';

import '../../audio/game_audio.dart';
import '../../state/player_profile.dart';
import '../theme/guardian_theme.dart';
import 'audio_controls.dart';
import 'tactical_kit.dart';

const appVersion = String.fromEnvironment('APP_VERSION', defaultValue: '0.2.0');

Future<void> showPlayerSettings(
  BuildContext context,
  PlayerProfile profile,
  GameAudio audio,
) => showDialog<void>(
  context: context,
  builder: (context) => ListenableBuilder(
    listenable: profile,
    builder: (context, _) => TacticalOverlayModal(
      title: '설정',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          AudioSettings(audio: audio),
          const SizedBox(height: 8),
          TacticalToggle(
            key: const Key('settings-motion'),
            title: '모션 줄이기',
            value: profile.reduceMotion,
            onChanged: profile.setReducedMotion,
          ),
          const SizedBox(height: 8),
          const Text('전투 배속', style: mutedStyle),
          Wrap(
            spacing: 5,
            runSpacing: 4,
            children: [
              for (final speed in GameSpeed.values)
                TacticalButton(
                  key: ValueKey('speed-${speed.multiplier}'),
                  selected: profile.speed == speed,
                  onPressed: () => profile.setSpeed(speed),
                  child: Text('${speed.multiplier}x'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          TacticalButton(
            key: const Key('settings-reset-tutorial'),
            onPressed: profile.tutorialSeen
                ? () => profile.setTutorialSeen(false)
                : null,
            child: Text(
              profile.tutorialSeen ? '튜토리얼 초기화' : '다음 첫 배포에서 튜토리얼 시작',
            ),
          ),
          const SizedBox(height: 9),
          const Text(
            '버전 $appVersion · 게임 기록과 설정은 이 기기에 저장합니다.',
            style: mutedStyle,
          ),
          const Text('개인정보를 수집하거나 전송하지 않습니다.', style: mutedStyle),
          if (profile.saveFailed)
            const Text('로컬 저장소에 접근할 수 없어요.', style: TextStyle(color: red)),
          const SizedBox(height: 5),
          Align(
            alignment: Alignment.centerLeft,
            child: TacticalButton(
              onPressed: () => showLicensePage(
                context: context,
                applicationName: '릴리스 가디언',
                applicationVersion: appVersion,
              ),
              child: const Text('오픈소스 라이선스'),
            ),
          ),
        ],
      ),
    ),
  ),
);
