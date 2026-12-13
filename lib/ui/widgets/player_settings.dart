import 'package:material_ui/material_ui.dart';

import '../../audio/game_audio.dart';
import '../../l10n/app_strings.dart';
import '../../state/player_profile.dart';
import '../theme/guardian_theme.dart';
import 'audio_controls.dart';
import 'tactical_kit.dart';

const appVersion = String.fromEnvironment('APP_VERSION', defaultValue: '0.3.0');

Future<void> showPlayerSettings(
  BuildContext context,
  PlayerProfile profile,
  GameAudio audio,
) => showDialog<void>(
  context: context,
  builder: (context) => ListenableBuilder(
    listenable: profile,
    builder: (context, _) {
      final strings = AppStrings(profile.locale);
      return GuardianLocale(
        strings: strings,
        child: TacticalOverlayModal(
          title: strings.settings,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(strings.language, style: mutedStyle),
              const SizedBox(height: 4),
              Wrap(
                spacing: 5,
                runSpacing: 4,
                children: [
                  for (final locale in AppLocale.values)
                    TacticalButton(
                      key: ValueKey('locale-${locale.code}'),
                      selected: profile.locale == locale,
                      onPressed: () => profile.setLocale(locale),
                      child: Text(locale.label),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              AudioSettings(audio: audio),
              const SizedBox(height: 8),
              TacticalToggle(
                key: const Key('settings-motion'),
                title: strings.reduceMotion,
                value: profile.reduceMotion,
                onChanged: profile.setReducedMotion,
              ),
              const SizedBox(height: 8),
              Text(strings.battleSpeed, style: mutedStyle),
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
                  profile.tutorialSeen
                      ? strings.resetTutorial
                      : strings.tutorialArmed,
                ),
              ),
              const SizedBox(height: 9),
              Text(strings.versionFooter(appVersion), style: mutedStyle),
              if (profile.saveFailed)
                Text(strings.storageError, style: const TextStyle(color: red)),
              const SizedBox(height: 5),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  TacticalButton(
                    key: const Key('settings-privacy'),
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) => GuardianLocale(
                        strings: strings,
                        child: TacticalOverlayModal(
                          title: strings.privacyPolicy,
                          child: Text(
                            strings.privacyDetails,
                            style: mutedStyle,
                          ),
                        ),
                      ),
                    ),
                    child: Text(strings.privacyPolicy),
                  ),
                  TacticalButton(
                    onPressed: () => showLicensePage(
                      context: context,
                      applicationName: strings.appTitle,
                      applicationVersion: appVersion,
                    ),
                    child: Text(strings.openSourceLicenses),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  ),
);
