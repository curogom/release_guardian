import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:release_guardian/game.dart';
import 'package:release_guardian/main.dart';
import 'package:release_guardian/ui/battle_effects.dart';
import 'package:release_guardian/ui/widgets/game_board.dart';

Finder keyed(String key) => find.byKey(ValueKey(key));

void main() {
  testWidgets('phone combat renders every phase of all three waves', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(1206, 2622);
    tester.view.padding = const FakeViewPadding(top: 186, bottom: 102);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const ReleaseGuardianApp(initialStage: GuardStage.drill),
    );

    Future<void> tap(String key) async {
      await tester.tap(keyed(key));
      await tester.pump();
    }

    Future<void> runWave() async {
      for (var i = 0; i < 240; i++) {
        await tester.pump(const Duration(milliseconds: 17));
        expect(tester.takeException(), isNull, reason: 'frame $i');
      }
    }

    await tap('lane-0');
    await tap('tool-ci');
    await tap('lane-1');
    await tap('tool-review');
    await tap('start');
    await runWave();
    await tap('lane-2');
    await tap('tool-sandbox');
    await tap('pause');
    await runWave();
    await tap('pause');
    await runWave();
    expect(find.text('릴리스 준비 완료'), findsOneWidget);
  });

  testWidgets('overlapping impacts show the latest damage in each lane', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ReleaseGuardianApp(initialStage: GuardStage.drill),
    );
    final board = tester.widget<GameBoard>(find.byType(GameBoard).first);

    HitEffect hit(int id, int lane) => HitEffect(
      ThreatShot(
        target: (
          id: id,
          lane: lane,
          entry: 0,
          villain: Villain.stutter,
          name: '덜컥이',
          kind: ThreatKind.regression,
          health: 6,
          maxHealth: 6,
          progress: .4,
          isBoss: false,
        ),
        tool: GuardTool.test,
        damage: 3,
        matched: true,
        killed: false,
      ),
      .4,
    );

    board.effects.add(hit(10, 0));
    board.effects.add(const DeploymentEffect(0));
    board.effects.add(hit(11, 1));
    board.effects.add(hit(12, 0));
    await tester.pump();

    expect(keyed('damage-10'), findsNothing);
    expect(keyed('damage-11'), findsOneWidget);
    expect(keyed('damage-12'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the mobile settings show the privacy policy offline', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ReleaseGuardianApp());
    await tester.tap(keyed('player-settings'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(keyed('settings-privacy'));
    await tester.tap(keyed('settings-privacy'));
    await tester.pumpAndSettle();
    expect(find.textContaining('개인정보를 수집하거나 전송하지 않습니다'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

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
      expect(keyed('tool-ci').hitTestable(), findsOneWidget);
      await tester.tap(keyed('tool-ci'));
      await tester.pump();
      final controller = tester
          .widget<GameBoard>(find.byType(GameBoard).first)
          .controller;
      expect(controller.game.defenseAt(0)?.tool, GuardTool.test);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'short landscape rail gives each tool a full row at enlarged text size',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(800, 320);
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        const ReleaseGuardianApp(initialStage: GuardStage.drill),
      );
      expect(keyed('start').hitTestable(), findsOneWidget);
      expect(keyed('hotfix'), findsNothing);
      await tester.tap(keyed('lane-0'));
      await tester.pump();
      final first = tester.getRect(keyed('tool-ci'));
      final last = tester.getRect(keyed('tool-sandbox'));
      expect(last.center.dy, greaterThan(first.center.dy));
      expect(last.width, greaterThan(70));
      for (final key in [
        'tool-ci',
        'tool-review',
        'tool-sandbox',
        'close-turret',
      ]) {
        expect(keyed(key).hitTestable(), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
