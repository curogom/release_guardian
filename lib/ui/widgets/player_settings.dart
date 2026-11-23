import 'package:material_ui/material_ui.dart';

import '../../audio/game_audio.dart';
import '../../state/player_profile.dart';
import '../theme/guardian_theme.dart';
import 'audio_controls.dart';

const appVersion = String.fromEnvironment('APP_VERSION', defaultValue: '0.2.0');

Future<void> showPlayerSettings(
  BuildContext context,
  PlayerProfile profile,
  GameAudio audio,
) => showDialog<void>(
  context: context,
  builder: (context) => ListenableBuilder(
    listenable: profile,
    builder: (context, _) => AlertDialog(
      scrollable: true,
      title: const Text('설정'),
      content: SizedBox(
        width: 330,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            AudioSettings(audio: audio),
            const Divider(),
            SwitchListTile(
              key: const Key('settings-motion'),
              contentPadding: EdgeInsets.zero,
              title: const Text('모션 줄이기'),
              value: profile.reduceMotion,
              onChanged: profile.setReducedMotion,
            ),
            const Text('전투 배속'),
            Wrap(
              spacing: 8,
              children: [
                for (final speed in GameSpeed.values)
                  ChoiceChip(
                    key: ValueKey('speed-${speed.multiplier}'),
                    label: Text('${speed.multiplier}x'),
                    selected: profile.speed == speed,
                    onSelected: (_) => profile.setSpeed(speed),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                key: const Key('settings-reset-tutorial'),
                onPressed: profile.tutorialSeen
                    ? () {
                        profile.setTutorialSeen(false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('다음 첫 배포에서 튜토리얼을 시작합니다.'),
                          ),
                        );
                      }
                    : null,
                child: const Text('튜토리얼 초기화'),
              ),
            ),
            const Divider(),
            const Text(
              '버전 $appVersion · 게임 기록과 설정은 이 기기에 저장합니다.',
              style: mutedStyle,
            ),
            const Text('개인정보를 수집하거나 전송하지 않습니다.', style: mutedStyle),
            if (profile.saveFailed)
              const Text('로컬 저장소에 접근할 수 없어요.', style: TextStyle(color: red)),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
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
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('닫기'),
        ),
      ],
    ),
  ),
);
