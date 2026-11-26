import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio/audio_output.dart';
import 'audio/game_audio.dart';
import 'audio/platform_audio.dart';
import 'engine/guard_game.dart';
import 'l10n/app_strings.dart';
import 'state/player_profile.dart';
import 'ui/campaign_screens.dart';
import 'ui/game_screen.dart';
import 'ui/theme/guardian_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  PlatformDispatcher.instance.onError = (error, stack) {
    FlutterError.reportError(
      FlutterErrorDetails(exception: error, stack: stack),
    );
    return true;
  };
  ErrorWidget.builder = (details) => const ColoredBox(
    color: canvasColor,
    child: Center(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          '화면을 표시할 수 없어요. 페이지를 새로고침하거나 앱을 다시 열어 주세요.',
          textDirection: TextDirection.ltr,
          style: TextStyle(color: ink, fontFamily: 'Guardian KR', fontSize: 14),
        ),
      ),
    ),
  );
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(['Guardian KR / Noto Sans KR'], license);
  });
  final profile = await PlayerProfile.load(SharedPreferencesAsync());
  runApp(
    ReleaseGuardianApp(audioOutput: createAudioOutput(), profile: profile),
  );
}

class ReleaseGuardianApp extends StatefulWidget {
  const ReleaseGuardianApp({
    super.key,
    this.initialStage,
    this.audioOutput = const SilentAudioOutput(),
    this.profile,
  });

  final GuardStage? initialStage;
  final AudioOutput audioOutput;
  final PlayerProfile? profile;

  @override
  State<ReleaseGuardianApp> createState() => _ReleaseGuardianAppState();
}

class _ReleaseGuardianAppState extends State<ReleaseGuardianApp> {
  late final _profile = widget.profile ?? PlayerProfile();
  late final _audio = GameAudio(widget.audioOutput);
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    final mix = _profile.audio;
    _audio.changeMix(music: mix.music, effects: mix.effects, muted: mix.muted);
    _audio.addListener(_saveAudioMix);
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) => _audio.setActive(
        state == AppLifecycleState.resumed ||
            state == AppLifecycleState.inactive,
      ),
    );
  }

  void _saveAudioMix() => _profile.setAudio(_audio.mix);

  @override
  void dispose() {
    _lifecycle.dispose();
    _audio.removeListener(_saveAudioMix);
    _audio.dispose();
    if (widget.profile == null) _profile.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => _audio.activate(),
    child: ListenableBuilder(
      listenable: _profile,
      builder: (context, _) {
        final strings = AppStrings(_profile.locale);
        return GuardianLocale(
          strings: strings,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            locale: Locale(_profile.locale.code),
            supportedLocales: const [Locale('ko'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            title: strings.appTitle,
            theme: guardianTheme(),
            home: switch (widget.initialStage) {
              final stage? => GameScreen(initialStage: stage, audio: _audio),
              null => TitleScreen(profile: _profile, audio: _audio),
            },
          ),
        );
      },
    ),
  );
}
