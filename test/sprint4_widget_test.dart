import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:release_guardian/engine/guard_game.dart';
import 'package:release_guardian/main.dart';
import 'package:release_guardian/state/player_profile.dart';
import 'package:release_guardian/ui/widgets/game_board.dart';
import 'package:release_guardian/ui/widgets/tactical_kit.dart';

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
  testWidgets('bug codex lists the roster and reveals only defeated records', (
    tester,
  ) async {
    final profile = PlayerProfile()
      ..recordVillains(
        encountered: const [Villain.loop],
        defeated: const [Villain.stutter],
      );
    addTearDown(profile.dispose);
    await tester.pumpWidget(ReleaseGuardianApp(profile: profile));
    await tap(tester, 'show-codex');
    await tester.pumpAndSettle();
    expect(find.text('조우 기록 2/12'), findsOneWidget);
    expect(find.text('미조우'), findsNWidgets(10));
    expect(keyed('codex-entry-fold'), findsOneWidget);
    await tap(tester, 'codex-entry-loop');
    expect(find.text('전투에서 이 빌런을 차단해 기록을 여세요.'), findsOneWidget);
    expect(keyed('codex-source-loop'), findsNothing);
    await tap(tester, 'codex-entry-stutter');
    expect(find.textContaining('Flutter 기록 #61450'), findsOneWidget);
    await tap(tester, 'codex-tools');
    expect(find.text('키보드 조작'), findsOneWidget);
  });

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
      final profile = PlayerProfile()..setReducedMotion(true);
      addTearDown(profile.dispose);
      await tester.pumpWidget(ReleaseGuardianApp(profile: profile));
      await tester.pumpAndSettle();
      await keys(tester, [
        LogicalKeyboardKey.tab,
        LogicalKeyboardKey.tab,
        LogicalKeyboardKey.enter,
      ]);
      await tester.pumpAndSettle();
      expect(find.text('스테이지 선택'), findsOneWidget);
      expect(keyed('open-stage-changeRush'), findsNothing);

      Future<void> activateFocused(String id) async {
        for (var i = 0; i < 12; i++) {
          final context = FocusManager.instance.primaryFocus?.context;
          if (context?.findAncestorWidgetOfExactType<TacticalButton>()?.key ==
              ValueKey(id)) {
            await keys(tester, [LogicalKeyboardKey.enter]);
            await tester.pumpAndSettle();
            return;
          }
          await keys(tester, [LogicalKeyboardKey.tab]);
        }
        fail('Keyboard focus did not reach $id');
      }

      await activateFocused('stage-node-drill');
      await activateFocused('open-stage-drill');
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
          .widget<GameBoard>(find.byType(GameBoard).first)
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

  testWidgets('new players practice matching turrets before first release', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final profile = PlayerProfile()
      ..setReducedMotion(true)
      ..setSpeed(GameSpeed.doubleTime);
    addTearDown(profile.dispose);
    await tester.pumpWidget(ReleaseGuardianApp(profile: profile));
    await tap(tester, 'quick-sortie');
    await tester.pumpAndSettle();
    final controller = tester
        .widget<GameBoard>(find.byType(GameBoard))
        .controller;
    expect(controller.game.stage, GuardStage.drill);
    expect(find.text('A의 +를 눌러 테스트 포탑을 놓으세요'), findsOneWidget);
    await tap(tester, 'lane-0');
    await tap(tester, 'tool-ci');
    expect(find.text('B의 +를 눌러 리뷰 포탑을 놓으세요'), findsOneWidget);
    await tap(tester, 'lane-1');
    await tap(tester, 'tool-review');
    await tap(tester, 'start');
    await step(tester, const Duration(seconds: 3));
    expect(find.text('C의 +를 눌러 샌드박스를 놓으세요'), findsOneWidget);
    controller.togglePause();
    expect(controller.paused, isTrue);
    await tap(tester, 'lane-2');
    await tap(tester, 'tool-sandbox');
    await tap(tester, 'pause');
    await step(tester, const Duration(seconds: 4));
    expect(controller.game.wave, 3);
    await tap(tester, 'pause');
    await step(tester, const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('배포 성공'), findsOneWidget);
    expect(keyed('result-retry'), findsOneWidget);
    expect(find.text('본부 8/8 · 피해 없이 완벽 방어'), findsOneWidget);
    expect(profile.needsFirstDrill, isFalse);
    expect(profile.tutorialSeen, isFalse);
    await tap(tester, 'result-next');
    await tester.pumpAndSettle();
    expect(controller.game.stage, GuardStage.firstRelease);
    expect(controller.game.difficulty, GuardDifficulty.casual);
    expect(controller.game.integrity, 10);
    expect(find.text('A의 +를 눌러 테스트 포탑을 놓으세요'), findsOneWidget);
    expect(keyed('tutorial-next'), findsNothing);
    await tap(tester, 'lane-0');
    await tap(tester, 'tool-ci');
    await tap(tester, 'start');
    await step(tester, const Duration(seconds: 20));
    expect(controller.tutorialBlocksResume, isTrue);
    await tap(tester, 'lane-0');
    await tap(tester, 'upgrade');
    expect(profile.tutorialSeen, isTrue);
    expect(controller.game.defenseAt(0)?.level, 2);
    await tap(tester, 'lane-1');
    await tap(tester, 'tool-review');
    await tap(tester, 'lane-2');
    await tap(tester, 'tool-sandbox');
    expect(find.textContaining('배치'), findsNothing);
    await tap(tester, 'pause');
    await step(tester, const Duration(seconds: 40));
    expect(find.textContaining('B·C 포탑을 강화'), findsOneWidget);
    await tap(tester, 'pause');
    await step(tester, const Duration(seconds: 60));
    await tester.pumpAndSettle();
    expect(find.text('본부 6/10 · 2칸 더 지키면 A'), findsOneWidget);
    expect(find.text('4900점'), findsOneWidget);
    await tap(tester, 'result-retry');
    await tester.pumpAndSettle();
    expect(controller.game.difficulty, GuardDifficulty.casual);
    expect(controller.game.defenses, isEmpty);
    expect(keyed('tutorial-skip'), findsNothing);
    expect(keyed('start').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('title sortie resumes at the latest unlocked operation', (
    tester,
  ) async {
    final profile = PlayerProfile()
      ..setReducedMotion(true)
      ..recordRun(GuardStage.firstRelease, GuardDifficulty.hardcore, (
        score: 1800,
        grade: 'S',
        blocked: 6,
        integrity: 8,
        spent: 10,
        finalLeaks: [],
      ));
    addTearDown(profile.dispose);
    await tester.pumpWidget(ReleaseGuardianApp(profile: profile));
    await tester.pumpAndSettle();
    expect(find.text('이어하기'), findsOneWidget);
    expect(find.text('작전 완료 1/4 · S등급 1'), findsOneWidget);
    await tap(tester, 'quick-sortie');
    await tester.pumpAndSettle();
    final controller = tester
        .widget<GameBoard>(find.byType(GameBoard).first)
        .controller;
    expect(controller.game.stage, GuardStage.changeRush);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(keyed('open-stage-changeRush'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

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
      final profile = PlayerProfile()..setReducedMotion(true);
      addTearDown(profile.dispose);
      await tester.pumpWidget(ReleaseGuardianApp(profile: profile));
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
      for (final mode in GuardDifficulty.values) {
        await tap(tester, 'choose-difficulty');
        final key = 'difficulty-${mode.name}';
        await tap(tester, key);
        expect(keyed(key), findsNothing);
        expect(
          find.descendant(
            of: keyed('choose-difficulty'),
            matching: find.text(['입문', '표준', '하드코어'][mode.index]),
          ),
          findsOneWidget,
        );
      }
      await tap(tester, 'open-stage-firstRelease');
      await tester.pumpAndSettle();
      expect(profile.difficulty, GuardDifficulty.hardcore);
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
