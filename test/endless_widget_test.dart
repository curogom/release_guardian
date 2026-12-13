import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:release_guardian/engine/guard_game.dart';
import 'package:release_guardian/l10n/app_strings.dart';
import 'package:release_guardian/main.dart';
import 'package:release_guardian/state/player_profile.dart';
import 'package:release_guardian/ui/widgets/game_board.dart';

import 'endless_game_test.dart' show equipCounters;
import 'player_profile_test.dart' show report;

Finder keyed(String id) => find.byKey(ValueKey(id));

Future<void> tap(WidgetTester tester, String id) async {
  final finder = keyed(id);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'endless saves a defeat separately and retries without changing campaign difficulty',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(tester.view.reset);
      final profile = PlayerProfile()
        ..setDifficulty(GuardDifficulty.hardcore)
        ..setReducedMotion(true)
        ..recordRun(
          GuardStage.firstRelease,
          GuardDifficulty.casual,
          report(4900, 'B'),
        );
      addTearDown(profile.dispose);
      await tester.pumpWidget(ReleaseGuardianApp(profile: profile));
      await tap(tester, 'choose-stage');
      expect(keyed('open-stage-changeRush'), findsOneWidget);
      await tap(tester, 'stage-node-endless');
      expect(keyed('choose-difficulty'), findsNothing);
      await tap(tester, 'open-stage-endless');
      final game = tester
          .widget<GameBoard>(find.byType(GameBoard).first)
          .controller
          .game;
      expect(game.difficulty, GuardDifficulty.standard);
      await tester.tap(keyed('start'));
      await tester.pump(const Duration(seconds: 25));
      await tester.pumpAndSettle();
      expect(game.phase, GamePhase.lost);
      expect(find.text('1웨이브 도달'), findsOneWidget);
      expect(keyed('result-next'), findsNothing);
      expect(keyed('grade-goal'), findsNothing);
      expect(profile.endlessBestWave, 1);
      expect(profile.difficulty, GuardDifficulty.hardcore);
      expect(
        profile.record(GuardStage.firstRelease, GuardDifficulty.casual)?.score,
        4900,
      );
      await tap(tester, 'result-retry');
      expect(game.phase, GamePhase.ready);
      expect(game.integrity, 8);
      expect(game.credits, 10);
      expect(game.defenses, isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('endless unlocks on the stage map and shows boss HP in English', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final profile = PlayerProfile()..setReducedMotion(true);
    addTearDown(profile.dispose);
    await tester.pumpWidget(ReleaseGuardianApp(profile: profile));
    await tap(tester, 'choose-stage');
    await tap(tester, 'stage-node-endless');
    expect(keyed('operation-locked'), findsOneWidget);
    profile.recordRun(
      GuardStage.firstRelease,
      GuardDifficulty.standard,
      report(2400, 'S'),
    );
    profile.recordEndless(wave: 4, score: 3800);
    profile.setLocale(AppLocale.en);
    await tester.pumpAndSettle();
    expect(find.text('Unlimited waves · Core 8'), findsOneWidget);
    expect(find.text('Best wave 4 · Best score 3800'), findsOneWidget);
    await tap(tester, 'open-stage-endless');
    final controller = tester
        .widget<GameBoard>(find.byType(GameBoard).first)
        .controller;
    final game = controller.game;
    expect(game.stage, GuardStage.endless);
    equipCounters(game);
    controller.start();
    for (var next = 2; next <= 5; next++) {
      await tester.pump(const Duration(seconds: 65));
      expect(game.wave, next);
      expect(controller.intermission, isTrue);
      equipCounters(game);
      controller.togglePause();
    }
    final before = tester.getRect(keyed('battle-board'));
    final bossOffset = game.currentWave.threats.last.offset;
    await tester.pump(GuardGame.tickDuration * bossOffset);
    final boss = game.activeBoss;
    expect(boss, isNotNull);
    expect(tester.getRect(keyed('battle-board')), before);
    expect(find.text('Overload Boss'), findsOneWidget);
    final panel = keyed('boss-health');
    expect(panel.hitTestable(), findsOneWidget);
    expect(
      find.descendant(of: panel, matching: find.text('Overload Boss')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: panel,
        matching: find.text('${boss!.health}/${boss.maxHealth}'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
