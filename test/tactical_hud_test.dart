import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:release_guardian/game.dart';
import 'package:release_guardian/main.dart';
import 'package:release_guardian/ui/widgets/game_board.dart';
import 'package:release_guardian/ui/widgets/tactical_kit.dart';

Finder keyed(String key) => find.byKey(ValueKey(key));

void main() {
  testWidgets('opening, retargeting and dismissing do not purchase a turret', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ReleaseGuardianApp(initialStage: GuardStage.trafficSurge),
    );
    final game = tester
        .widget<GameBoard>(find.byType(GameBoard))
        .controller
        .game;
    final credits = game.credits;
    Future<void> tap(String name) async {
      await tester.tap(keyed(name));
      await tester.pump();
    }

    await tap('lane-0');
    expect(tester.widget<TacticalButton>(keyed('tool-ci')).selected, isTrue);
    await tap('lane-1');
    expect(
      tester.widget<TacticalButton>(keyed('tool-review')).selected,
      isTrue,
    );
    await tap('close-turret');
    expect(game.credits, credits);
    expect(game.defenses, isEmpty);
    await tap('lane-1');
    await tap('tool-review');
    expect(game.credits, credits - GuardTool.review.cost);
    expect(game.defenseAt(1)?.tool, GuardTool.review);
    expect(keyed('tool-review'), findsNothing);
    expect(keyed('restart'), findsNothing);
    await tap('start');
    expect(keyed('hotfix'), findsOneWidget);
    await tap('lane-1');
    expect(keyed('hotfix'), findsNothing);
    expect(keyed('upgrade'), findsOneWidget);
    await tap('pause');
    expect(keyed('restart'), findsOneWidget);
    expect(keyed('lane-panel'), findsNothing);
    await tap('pause');
    expect(keyed('restart'), findsNothing);
    expect(keyed('lane-panel'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final viewport in [
    const Size(1280, 900),
    const Size(360, 800),
    const Size(844, 390),
  ]) {
    for (final scale in [1.0, 1.5]) {
      testWidgets('battle dock and turret controls fit at $viewport ×$scale', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = viewport;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(
          const ReleaseGuardianApp(initialStage: GuardStage.trafficSurge),
        );
        await tester.pump();
        expect(find.byType(Scrollable), findsNothing);
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.byType(FilledButton), findsNothing);
        final board = tester.getRect(keyed('battle-board'));
        final bounds = Offset.zero & viewport;
        expect(
          (board.width * board.height) / (viewport.width * viewport.height),
          inInclusiveRange(.65, .80),
        );
        expect(
          board.overlaps(tester.getRect(keyed('quick-controls'))),
          isFalse,
        );
        for (final name in [
          'start',
          'battle-menu',
          'battle-speed',
          'lane-0',
          'lane-1',
          'lane-2',
        ]) {
          final control = keyed(name);
          expect(control.hitTestable(), findsOneWidget);
          expect(bounds.contains(tester.getRect(control).center), isTrue);
        }
        await tester.tap(keyed('turret-0'));
        await tester.pump();
        expect(keyed('tool-ci').hitTestable(), findsOneWidget);
        expect(keyed('hotfix'), findsNothing);
        await tester.tap(keyed('tool-ci'));
        await tester.pump();
        expect(keyed('tool-ci'), findsNothing);
        await tester.tap(keyed('turret-0'));
        await tester.pump();
        expect(keyed('lane-panel'), findsOneWidget);
        await tester.tap(keyed('upgrade'));
        await tester.pump();
        expect(find.textContaining('테스트 Lv.2'), findsOneWidget);
        expect(keyed('retire'), findsNothing);
        expect(tester.getRect(keyed('lane-panel')).overlaps(board), isFalse);
        await tester.tap(keyed('manage-turret'));
        await tester.pump();
        await tester.tap(keyed('swap-review'));
        await tester.pump();
        expect(keyed('lane-panel'), findsNothing);
        await tester.tap(keyed('turret-0'));
        await tester.pump();
        expect(find.textContaining('리뷰 Lv.1'), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();
        expect(keyed('lane-panel'), findsNothing);
        expect(find.byType(TacticalSegmentBar), findsAtLeastNWidgets(2));
        await tester.tap(keyed('turret-0'));
        await tester.pump();
        await tester.tap(keyed('manage-turret'));
        await tester.pump();
        await tester.tap(keyed('retire'));
        await tester.pump();
        expect(keyed('lane-panel'), findsNothing);
        expect(find.textContaining('A의 +'), findsOneWidget);
        await tester.tap(keyed('start'));
        await tester.pump();
        await tester.tap(keyed('pause'));
        await tester.pump();
        expect(keyed('restart').hitTestable(), findsOneWidget);
        expect(
          tester.getRect(keyed('quick-controls')).overlaps(board),
          isFalse,
        );
        expect(keyed('pause'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
