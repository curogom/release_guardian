import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:release_guardian/game.dart';
import 'package:release_guardian/main.dart';
import 'package:release_guardian/ui/widgets/game_board.dart';
import 'package:release_guardian/ui/widgets/tactical_kit.dart';

Finder _key(String name) => find.byKey(ValueKey(name));

void _mobile(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 800);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

Future<void> _tap(WidgetTester tester, String key) async {
  final target = _key(key);
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await tester.pump();
}

void main() {
  testWidgets('mobile tutorial requires upgrading A before starting wave two', (
    tester,
  ) async {
    _mobile(tester);
    await tester.pumpWidget(
      const ReleaseGuardianApp(initialStage: GuardStage.firstRelease),
    );
    expect(find.text('여섯 입구에서 중앙 본부를 지켜요'), findsOneWidget);
    expect(_key('lane-2').hitTestable(), findsOneWidget);
    expect(_key('tutorial-next').hitTestable(), findsOneWidget);
    await _tap(tester, 'tutorial-next');
    expect(find.text('A의 +를 눌러 테스트 포탑을 놓으세요'), findsOneWidget);
    await _tap(tester, 'lane-1');
    expect(find.text('A의 +를 눌러 테스트 포탑을 놓으세요'), findsOneWidget);
    await _tap(tester, 'lane-0');
    await _tap(tester, 'tool-ci');
    expect(_key('tool-ci'), findsNothing);
    expect(find.text('첫 웨이브를 시작하세요'), findsOneWidget);
    await _tap(tester, 'start');
    expect(find.textContaining('성공 로그만 믿지 마세요.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('첫 웨이브를 시작하세요'), findsNothing);
    await tester.pump(const Duration(seconds: 15));
    final controller = tester
        .widget<GameBoard>(find.byType(GameBoard))
        .controller;
    expect(find.text('A 포탑을 눌러 강화하세요'), findsOneWidget);
    expect(_key('tutorial-pointer-upgrade'), findsOneWidget);
    expect(controller.game.defenseAt(0)?.level, 1);
    expect(controller.tutorialBlocksResume, isTrue);
    controller.togglePause();
    expect(controller.paused, isTrue);
    final credits = controller.game.credits;
    await _tap(tester, 'lane-0');
    expect(find.textContaining('회귀 오류 3→4'), findsOneWidget);
    expect(find.textContaining('기타 1→2'), findsOneWidget);
    expect(_key('manage-turret'), findsNothing);
    expect(_key('tutorial-skip'), findsNothing);
    await _tap(tester, 'upgrade');
    expect(controller.game.defenseAt(0)?.level, 2);
    expect(controller.game.credits, credits - 4);
    expect(controller.paused, isTrue);
    expect(_key('tutorial-skip'), findsNothing);
    await _tap(tester, 'pause');
    expect(find.textContaining('작은 수정에도 빠진 조건이 있습니다.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });

  testWidgets('tutorial can be skipped and replayed from stage selection', (
    tester,
  ) async {
    _mobile(tester);
    await tester.pumpWidget(
      const ReleaseGuardianApp(initialStage: GuardStage.firstRelease),
    );
    await _tap(tester, 'tutorial-skip');
    expect(_key('start').hitTestable(), findsOneWidget);
    await _tap(tester, 'battle-menu');
    await _tap(tester, 'restart');
    expect(_key('tutorial-skip'), findsNothing);
    await _tap(tester, 'battle-menu');
    await _tap(tester, 'stage-menu');
    await tester.pumpAndSettle();
    await _tap(tester, 'tutorial-replay');
    await tester.pumpAndSettle();
    expect(find.text('여섯 입구에서 중앙 본부를 지켜요'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'stage selection applies hardcore settings and loss report shows a lane and cause',
    (tester) async {
      _mobile(tester);
      await tester.pumpWidget(
        const ReleaseGuardianApp(initialStage: GuardStage.firstRelease),
      );
      await _tap(tester, 'battle-menu');
      await _tap(tester, 'stage-menu');
      await tester.pumpAndSettle();
      await _tap(tester, 'stage-select');
      await tester.pumpAndSettle();
      await tester.tap(find.text('긴급 보안 패치').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('하드코어'));
      await tester.pumpAndSettle();
      await _tap(tester, 'stage-apply');
      await tester.pumpAndSettle();
      expect(find.byTooltip('긴급 보안 패치 · 하드코어'), findsOneWidget);
      final integrity = find.descendant(
        of: _key('integrity'),
        matching: find.text('6'),
      );
      expect(integrity, findsOneWidget);
      await _tap(tester, 'start');
      await tester.pump(const Duration(seconds: 30));
      final report = _key('defense-report');
      expect(
        find.descendant(of: report, matching: find.text('차단 0')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: report,
          matching: find.textContaining(RegExp(r'마지막 침입 · [ABC] · .+ / .+')),
        ),
        findsOneWidget,
      );
      expect(_key('finished').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('the dock targets a lane for hotfix and keeps combat running', (
    tester,
  ) async {
    _mobile(tester);
    await tester.pumpWidget(
      const ReleaseGuardianApp(initialStage: GuardStage.trafficSurge),
    );
    await _tap(tester, 'lane-0');
    await _tap(tester, 'tool-ci');
    await _tap(tester, 'start');
    expect(tester.widget<TacticalButton>(_key('hotfix')).onPressed, isNotNull);
    await _tap(tester, 'hotfix');
    expect(find.textContaining('빛나는 경로'), findsOneWidget);
    await _tap(tester, 'lane-0');
    expect(find.text('핫픽스 충전 8초'), findsOneWidget);
    expect(tester.widget<TacticalButton>(_key('hotfix')).onPressed, isNull);
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byTooltip('일시정지'), findsOneWidget);
    expect(find.text('A · 빌드 · 핫픽스'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });
}
