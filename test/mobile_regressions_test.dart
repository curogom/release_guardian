import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:release_guardian/game.dart';
import 'package:release_guardian/main.dart';
import 'package:release_guardian/ui/widgets/game_board.dart';

Finder keyed(String key) => find.byKey(ValueKey(key));

void main() {
  testWidgets('leaving combat freezes the clock until the player resumes', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ReleaseGuardianApp(initialStage: GuardStage.drill),
    );
    await tester.tap(keyed('start'));
    await tester.pump();
    final controller = tester
        .widget<GameBoard>(find.byType(GameBoard).first)
        .controller;
    final atExit = (
      controller.game.tick,
      controller.game.wave,
      controller.game.integrity,
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump(const Duration(seconds: 5));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    controller.resumeAfterDialog();
    await tester.pump(const Duration(seconds: 2));
    expect((
      controller.game.tick,
      controller.game.wave,
      controller.game.integrity,
    ), atExit);
    expect(controller.paused, isTrue);
    await tester.tap(keyed('pause'));
    await tester.pump(GuardGame.tickDuration);
    expect(controller.game.tick, greaterThan(atExit.$1));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'long-pressing a forecast explains the counter and leaves the socket usable',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const ReleaseGuardianApp(initialStage: GuardStage.drill),
      );
      final badge = keyed('incoming-0');
      await tester.longPress(badge);
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.textContaining('진입 예고 ·'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.tap(keyed('lane-0'));
      await tester.pump();
      final controller = tester
          .widget<GameBoard>(find.byType(GameBoard).first)
          .controller;
      expect(controller.game.defenseAt(0)?.tool, GuardTool.test);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'short landscape rail gives each tool half a row at enlarged text size',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(800, 320);
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        const ReleaseGuardianApp(initialStage: GuardStage.drill),
      );
      final first = tester.getRect(keyed('tool-ci'));
      final last = tester.getRect(keyed('tool-sandbox'));
      expect(last.center.dy, greaterThan(first.center.dy));
      expect(last.width, greaterThan(70));
      for (final key in [
        'tool-ci',
        'tool-review',
        'tool-sandbox',
        'hotfix',
        'start',
      ]) {
        expect(keyed(key).hitTestable(), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
