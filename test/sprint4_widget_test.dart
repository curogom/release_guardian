import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:release_guardian/engine/guard_game.dart';
import 'package:release_guardian/main.dart';
import 'package:release_guardian/state/player_profile.dart';
import 'package:release_guardian/ui/widgets/arena_lane.dart';

Finder keyed(String key) => find.byKey(ValueKey(key));

Future<void> tap(WidgetTester tester, String key) async {
  final target = keyed(key);
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await tester.pump();
}

Future<void> keys(WidgetTester tester, List<LogicalKeyboardKey> keys) async {
  for (final key in keys) {
    await tester.sendKeyEvent(key);
    await tester.pump();
  }
}

Future<void> step(WidgetTester tester, Duration amount) async {
  await tester.pump(amount);
  await tester.pump();
}

void main() {
  testWidgets('landscape safe areas keep touch battle controls reachable', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(874, 315);
    tester.view.padding = const FakeViewPadding(left: 62, right: 62);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetPadding);

    await tester.pumpWidget(
      const ReleaseGuardianApp(initialStage: GuardStage.drill),
    );
    await tester.pumpAndSettle();
    expect(keyed('start'), findsOneWidget);
    await tap(tester, 'start');
    expect(keyed('pause'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'keyboard drill reaches the result, retries and returns to menu',
    (tester) async {
      final profile = PlayerProfile();
      addTearDown(profile.dispose);
      await tester.pumpWidget(ReleaseGuardianApp(profile: profile));
      await tester.pumpAndSettle();
      await keys(tester, [LogicalKeyboardKey.tab, LogicalKeyboardKey.enter]);
      await tester.pumpAndSettle();
      expect(find.text('스테이지 선택'), findsOneWidget);
      expect(keyed('open-stage-changeRush'), findsNothing);

      var focusedDrill = false;
      for (var i = 0; i < 8 && !focusedDrill; i++) {
        final context = FocusManager.instance.primaryFocus?.context;
        focusedDrill =
            context?.findAncestorWidgetOfExactType<FilledButton>()?.key ==
            const ValueKey('open-stage-drill');
        if (!focusedDrill) await keys(tester, [LogicalKeyboardKey.tab]);
      }
      expect(focusedDrill, isTrue);
      await keys(tester, [LogicalKeyboardKey.enter]);
      await tester.pumpAndSettle();
      expect(keyed('start'), findsOneWidget);

      await keys(tester, [
        LogicalKeyboardKey.keyF,
        LogicalKeyboardKey.keyM,
        LogicalKeyboardKey.digit1,
        LogicalKeyboardKey.keyQ,
        LogicalKeyboardKey.digit2,
        LogicalKeyboardKey.keyW,
        LogicalKeyboardKey.space,
      ]);
      expect(profile.speed, GameSpeed.doubleTime);
      expect(profile.audio.muted, isTrue);
      final controller = tester
          .widget<ArenaLane>(find.byType(ArenaLane).first)
          .controller;
      expect(controller.game.tick, 1);
      expect(controller.game.defenseAt(0)?.tool, GuardTool.test);
      expect(controller.game.defenseAt(1)?.tool, GuardTool.review);
      await step(tester, const Duration(milliseconds: 210));
      expect(controller.game.tick, 2);
      await keys(tester, [LogicalKeyboardKey.space]);
      expect(controller.paused, isTrue);
      await keys(tester, [LogicalKeyboardKey.space]);
      await step(tester, const Duration(seconds: 3));
      expect(controller.intermission, isTrue);
      await keys(tester, [
        LogicalKeyboardKey.digit3,
        LogicalKeyboardKey.keyD,
        LogicalKeyboardKey.space,
      ]);
      await step(tester, const Duration(seconds: 4));
      expect(controller.game.wave, 3);
      await keys(tester, [LogicalKeyboardKey.space]);
      await step(tester, const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('전투 결과'), findsOneWidget);
      expect(find.text('배포 성공'), findsOneWidget);
      expect(
        profile.record(GuardStage.drill, GuardDifficulty.standard)?.grade,
        'S',
      );

      await keys(tester, [LogicalKeyboardKey.keyR]);
      await tester.pumpAndSettle();
      expect(controller.game.phase, GamePhase.ready);
      expect(controller.game.defenses, isEmpty);
      expect(controller.game.integrity, 8);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.textContaining('S 등급'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(keyed('choose-stage'), findsOneWidget);
    },
  );

  testWidgets('title, settings, combat, and result fit at 1.5x and 2x text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final scale in [1.5, 2.0]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await tester.pumpWidget(const ReleaseGuardianApp());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tap(tester, 'player-settings');
      await tester.pumpAndSettle();
      expect(keyed('settings-motion'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tap(tester, 'speed-2');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tap(tester, 'choose-stage');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tap(tester, 'open-stage-firstRelease');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tap(tester, 'tutorial-skip');
      await tap(tester, 'start');
      await step(tester, const Duration(seconds: 15));
      await tester.pumpAndSettle();
      expect(find.text('전투 결과'), findsOneWidget);
      expect(find.text('방어선 붕괴'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tap(tester, 'result-home');
      await tester.pumpAndSettle();
      expect(keyed('choose-stage'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });
}
