import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:release_guardian/audio/audio_output.dart';
import 'package:release_guardian/game.dart';
import 'package:release_guardian/main.dart';
import 'package:release_guardian/ui/widgets/battlefield_art.dart';
import 'package:release_guardian/ui/widgets/combat_fx.dart';

class _RecordedAudio implements AudioOutput {
  int starts = 0;
  int disposals = 0;
  final cues = <GameSound>[];
  final mixes = <AudioMix>[];

  @override
  Future<void> start(AudioMix mix) async {
    starts++;
    mixes.add(mix);
  }

  @override
  Future<void> setMix(AudioMix mix) async => mixes.add(mix);

  @override
  Future<void> play(GameSound sound, {double pan = 0}) async => cues.add(sound);

  @override
  Future<void> dispose() async => disposals++;
}

Finder _key(String name) => find.byKey(ValueKey(name));
Finder _painter<T extends CustomPainter>() => find.byWidgetPredicate(
  (widget) => widget is CustomPaint && widget.painter is T,
);

Future<void> _tap(WidgetTester tester, String name) async {
  final finder = _key(name);
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

Future<void> _app(
  WidgetTester tester, {
  AudioOutput audio = const SilentAudioOutput(),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 800);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    ReleaseGuardianApp(initialStage: GuardStage.drill, audioOutput: audio),
  );
}

void main() {
  testWidgets(
    'each tower has a launch sound and clearing the wave plays a fanfare',
    (tester) async {
      final audio = _RecordedAudio();
      await _app(tester, audio: audio);
      for (final key in [
        'lane-0',
        'tool-ci',
        'lane-1',
        'tool-review',
        'start',
      ]) {
        await _tap(tester, key);
      }
      await tester.pump(const Duration(seconds: 6));
      expect(
        audio.cues,
        containsAllInOrder([
          GameSound.launch,
          GameSound.launchReview,
          GameSound.wave,
        ]),
      );
      await _tap(tester, 'lane-2');
      await _tap(tester, 'tool-sandbox');
      await _tap(tester, 'pause');
      await tester.pump(GuardGame.tickDuration);
      expect(audio.cues, contains(GameSound.launchSandbox));
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'audio starts on interaction and mirrors launch, weak hit and destruction',
    (tester) async {
      final audio = _RecordedAudio();
      await _app(tester, audio: audio);
      expect(audio.starts, 0);

      await _tap(tester, 'lane-0');
      await _tap(tester, 'tool-ci');
      expect(audio.starts, 1);
      expect(audio.cues, [GameSound.deploy]);
      await _tap(tester, 'start');
      expect(audio.cues, [GameSound.deploy, GameSound.launch]);
      await tester.pump(const Duration(milliseconds: 240));
      expect(audio.cues.last, GameSound.weak);
      await tester.pump(const Duration(milliseconds: 160));
      await tester.pump(const Duration(milliseconds: 240));
      expect(audio.cues.last, GameSound.destroy);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(audio.disposals, 1);
    },
  );

  testWidgets(
    'sound settings apply independent volumes and mute rejects cues',
    (tester) async {
      final audio = _RecordedAudio();
      await _app(tester, audio: audio);
      await _tap(tester, 'battle-menu');
      await _tap(tester, 'audio-settings');
      await tester.pumpAndSettle();
      expect(audio.starts, 1);

      final music = tester.getRect(_key('music-volume'));
      await tester.tapAt(
        Offset(music.left + music.width * .20, music.center.dy),
      );
      await tester.pump();
      expect(audio.mixes.last.music, lessThan(defaultAudioMix.music));
      expect(audio.mixes.last.effects, defaultAudioMix.effects);
      await _tap(tester, 'audio-mute');
      expect(audio.mixes.last.muted, isTrue);
      await tester.tap(find.text('닫기').hitTestable());
      await tester.pumpAndSettle();

      await _tap(tester, 'lane-0');
      await _tap(tester, 'tool-ci');
      await _tap(tester, 'start');
      expect(audio.cues, isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'combat cues distinguish resistance and destruction across ticks',
    (tester) async {
      await _app(tester);
      await _tap(tester, 'lane-0');
      await _tap(tester, 'tool-review');
      expect(_painter<DeploymentPainter>(), findsOneWidget);
      await _tap(tester, 'start');
      await tester.pump(const Duration(milliseconds: 255));
      expect(find.text('-1 저항'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 170));
      expect(find.text('-1 저항'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());

      await _app(tester);
      await _tap(tester, 'lane-0');
      await _tap(tester, 'tool-ci');
      await _tap(tester, 'start');
      await tester.pump(const Duration(milliseconds: 255));
      expect(find.text('-3 약점'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 145));
      await tester.pump(const Duration(milliseconds: 260));
      expect(_painter<DestructionPainter>(), findsOneWidget);
      expect(find.text('-3 약점'), findsAtLeastNWidgets(1));
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final systemSetting in [false, true]) {
    testWidgets(
      '${systemSetting ? 'OS' : 'app'} reduced motion suppresses combat effects and keeps sound',
      (tester) async {
        if (systemSetting) {
          tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
              const FakeAccessibilityFeatures(disableAnimations: true);
          addTearDown(
            tester
                .binding
                .platformDispatcher
                .clearAccessibilityFeaturesTestValue,
          );
        }
        final audio = _RecordedAudio();
        await _app(tester, audio: audio);
        if (!systemSetting) {
          await _tap(tester, 'battle-menu');
          await tester.tap(find.byTooltip('모션 줄이기'));
          await tester.pump();
        }
        await _tap(tester, 'lane-0');
        await _tap(tester, 'tool-ci');
        expect(_painter<DeploymentPainter>(), findsNothing);
        await _tap(tester, 'start');
        await tester.pump(const Duration(milliseconds: 250));
        expect(_painter<ProjectilePainter>(), findsNothing);
        expect(find.byType(DamagePopup), findsNothing);
        expect(audio.cues, containsAll([GameSound.launch, GameSound.weak]));

        await _tap(tester, 'pause');
        await _tap(tester, 'restart');
        await _tap(tester, 'start');
        await tester.pump(const Duration(milliseconds: 1900));
        expect(_painter<BreachPainter>(), findsNothing);
        expect(audio.cues, contains(GameSound.breach));
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
