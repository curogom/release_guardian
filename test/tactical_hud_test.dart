import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:release_guardian/game.dart';
import 'package:release_guardian/main.dart';
import 'package:release_guardian/ui/widgets/tactical_kit.dart';

Finder keyed(String key) => find.byKey(ValueKey(key));

void main() {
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
          'hotfix',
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
        expect(find.text('테스트 Lv.1'), findsOneWidget);
        await tester.tap(keyed('turret-0'));
        await tester.pump();
        expect(keyed('turret-popover'), findsOneWidget);
        await tester.tap(keyed('upgrade'));
        await tester.pump();
        expect(find.text('테스트 Lv.2'), findsOneWidget);
        await tester.tap(keyed('swap-review'));
        await tester.pump();
        expect(find.text('리뷰 Lv.1'), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();
        expect(keyed('turret-popover'), findsNothing);
        expect(find.byType(TacticalSegmentBar), findsAtLeastNWidgets(2));
        await tester.tap(keyed('turret-0'));
        await tester.pump();
        await tester.tap(keyed('retire'));
        await tester.pump();
        expect(keyed('turret-popover'), findsNothing);
        expect(find.text('배치'), findsNWidgets(3));
        await tester.tap(keyed('start'));
        await tester.pump();
        await tester.tap(keyed('pause'));
        await tester.pump();
        final banner = find.text('일시정지 · 포탑 배치 또는 강화 후 계속');
        final laneStatus = find.descendant(
          of: keyed('lane-0'),
          matching: find.text('위협 1'),
        );
        expect(
          tester.getRect(banner).overlaps(tester.getRect(laneStatus)),
          isFalse,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
