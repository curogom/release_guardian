import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:release_guardian/game.dart';
import 'package:release_guardian/main.dart';
import 'package:release_guardian/ui/widgets/game_board.dart';
import 'package:release_guardian/ui/widgets/battlefield_art.dart';
import 'package:release_guardian/ui/widgets/enemy_actor.dart';
import 'package:release_guardian/ui/widgets/guardian_sprites.dart';

import 'endless_game_test.dart' show equipCounters;

void main() {
  testWidgets('capture real game frames', (tester) async {
    const round = String.fromEnvironment('ROUND', defaultValue: 'review');
    const ui1 = round == 'ui1';
    const ui2 = round == 'ui2';
    const polish = round == 'polish';
    const depth = round == 'launch-25d' || round == 'launch-ground' || polish;
    const launch = round == 'launch' || depth;
    const ui3 = round == 'ui3' || launch;
    const sprint4 = bool.fromEnvironment('SPRINT_4');
    const sprint3 = bool.fromEnvironment('SPRINT_3');
    const sprint2 = bool.fromEnvironment('SPRINT_2') || sprint3;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final loader = FontLoader('Pretendard');
    for (final weight in ['Regular', 'Bold']) {
      loader.addFont(
        Future.value(
          ByteData.sublistView(
            File('assets/fonts/Pretendard-$weight.ttf').readAsBytesSync(),
          ),
        ),
      );
    }
    await loader.load();
    final icons = FontLoader('MaterialIcons');
    icons.addFont(
      Future.value(
        ByteData.sublistView(
          File(
            '.fvm/flutter_sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
          ).readAsBytesSync(),
        ),
      ),
    );
    await icons.load();
    final boundaryKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: const ReleaseGuardianApp(
          initialStage: sprint4 || ui3 || round == 'p0' || round == 'p1'
              ? null
              : ui1 || ui2
              ? GuardStage.trafficSurge
              : sprint2
              ? GuardStage.firstRelease
              : GuardStage.drill,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(() async {
      final context = boundaryKey.currentContext!;
      for (final asset in allGuardianArtAssets) {
        await precacheImage(AssetImage(asset), context);
      }
    });
    await tester.pump();
    Future<void> capture(
      String name, {
      Duration elapsed = const Duration(milliseconds: 300),
    }) async {
      await tester.pump(elapsed);
      for (final state in tester.stateList<ScrollableState>(
        find.byType(Scrollable),
      )) {
        state.position.jumpTo(0);
      }
      await tester.pump();
      final boundary =
          boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File('docs/visual-evidence/$round-$name.png')
            .writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    Future<void> tap(String key) async {
      final f = find.byKey(ValueKey(key));
      await tester.ensureVisible(f);
      await tester.pump();
      await tester.tap(f);
      await tester.pump();
    }

    if (round == 'p0' || round == 'p1') {
      tester.view.physicalSize = const Size(360, 800);
      await tester.pump();
      await tap('quick-sortie');
      await tester.pumpAndSettle();
      await tap('battle-speed');
      await tap('lane-0');
      await tap('tool-ci');
      await capture('guide');
      await tap('lane-1');
      await capture('buy');
      await tap('tool-review');
      await tap('start');
      await tester.pump(const Duration(seconds: 4));
      await tap('lane-2');
      await tap('tool-sandbox');
      await tap('pause');
      await tester.pump(const Duration(seconds: 5));
      await capture('filled');
      await tap('pause');
      await tester.pump(const Duration(seconds: 7));
      await tester.pumpAndSettle();
      await tap('result-next');
      await tester.pumpAndSettle();
      await capture('first');
      await tap('lane-0');
      await tap('tool-ci');
      await tap('start');
      await capture('hit', elapsed: const Duration(milliseconds: 150));
      await tester.pump(const Duration(seconds: 4));
      await capture('combat');
      await tester.pump(const Duration(seconds: 20));
      await tap('lane-0');
      await capture('upgrade');
      await tap('upgrade');
      await tap('lane-1');
      await tap('tool-review');
      await tap('lane-2');
      await tap('tool-sandbox');
      await tap('lane-2');
      await capture('menu');
      tester.view.physicalSize = const Size(844, 390);
      await tester.pump();
      await capture('landscape');
      await tap('close-turret');
      await tap('pause');
      tester.view.physicalSize = const Size(1280, 900);
      await tester.pump();
      await capture('desktop', elapsed: const Duration(milliseconds: 150));
      await tester.pump(const Duration(seconds: 40));
      tester.view.physicalSize = const Size(360, 800);
      await tester.pump();
      await capture('third');
      await tap('pause');
      await tester.pump(const Duration(seconds: 60));
      await tester.pumpAndSettle();
      expect(find.text('4900점'), findsOneWidget);
      await capture('result');
      if (round == 'p1') {
        tester.view.physicalSize = const Size(844, 390);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('result-stages')).hitTestable(),
          findsOneWidget,
        );
        await capture('result-wide');
        tester.view.physicalSize = const Size(360, 800);
        await tester.pumpAndSettle();
        await tap('result-stages');
        await tester.pumpAndSettle();
        await capture('map');
        await tap('choose-difficulty');
        await capture('difficulty');
        await tap('stage-node-endless');
        await capture('endless');
        await tap('open-stage-endless');
        await tester.pumpAndSettle();
        final battle = tester
            .widget<GameBoard>(find.byType(GameBoard).first)
            .controller;
        final game = battle.game;
        for (var i = 1; i <= 5; i++) {
          expect(game.wave, i);
          equipCounters(game);
          if (i == 1) {
            battle.start();
          } else {
            battle.togglePause();
          }
          if (i < 5) await tester.pump(const Duration(seconds: 65));
        }
        await tester.pump(
          battle.speed.scale(GuardGame.tickDuration) *
              game.currentWave.threats.last.offset,
        );
        expect(game.activeBoss, isNotNull);
        await capture('boss', elapsed: const Duration(milliseconds: 90));
        await tester.pumpWidget(const SizedBox.shrink());
        return;
      }
      await tap('result-retry');
      await tester.pumpAndSettle();
      await capture('retry');
      await tester.pumpWidget(const SizedBox.shrink());
      return;
    }

    if (ui1) {
      await capture('desktop-ready');
      await tap('lane-0');
      await tap('tool-ci');
      await tap('turret-0');
      await capture('desktop-popover');
      await tap('upgrade');
      await tap('close-turret');
      await tap('start');
      await capture(
        'desktop-combat',
        elapsed: const Duration(milliseconds: 100),
      );
      await tap('pause');
      tester.view.physicalSize = const Size(360, 800);
      await tester.pump();
      await tap('turret-0');
      await capture('mobile-popover');
      await tap('close-turret');
      await capture('mobile-paused');
      tester.view.physicalSize = const Size(844, 390);
      await tester.pump();
      await tap('turret-0');
      await capture('landscape-popover');
      await tap('close-turret');
      await capture('landscape-paused');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      return;
    }
    if (ui2) {
      await capture('desktop-traffic-telegraph');
      expect(find.byKey(const Key('incoming-2')), findsOneWidget);
      await tap('turret-0');
      await tap('tool-ci');
      await tap('turret-1');
      await tap('tool-review');
      await tap('turret-2');
      await tap('tool-sandbox');
      await tap('start');
      await tester.pump(const Duration(milliseconds: 800));
      await capture(
        'desktop-three-projectiles',
        elapsed: const Duration(milliseconds: 100),
      );
      final views = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
      expect(
        views
            .map((view) => view.painter)
            .whereType<ProjectilePainter>()
            .map((painter) => painter.tool)
            .toSet(),
        GuardTool.values.toSet(),
      );
      await tester.pump(const Duration(milliseconds: 4800));
      final controller = tester
          .widget<GameBoard>(find.byType(GameBoard).first)
          .controller;
      while (!controller.game.canHotfix(0) && controller.game.tick < 35) {
        await tester.pump(const Duration(milliseconds: 400));
      }
      tester.view.physicalSize = const Size(844, 390);
      await tester.pump();
      await tap('hotfix');
      await tap('lane-0');
      expect(controller.game.laneSlowed(0), isTrue);
      await capture(
        'landscape-hotfix',
        elapsed: const Duration(milliseconds: 150),
      );
      await tester.pump(const Duration(seconds: 12));
      await tap('pause');
      await tap('turret-0');
      await tap('upgrade');
      await tap('upgrade');
      await tap('close-turret');
      await tap('turret-1');
      await tap('upgrade');
      await tap('close-turret');
      expect(controller.game.defenses.map((turret) => turret.level), [3, 2, 1]);
      await capture('landscape-levels');
      tester.view.physicalSize = const Size(360, 800);
      await tester.pump();
      await capture('mobile-levels');
      if (find.byKey(const Key('stage-menu')).evaluate().isEmpty) {
        await tap('battle-menu');
      }
      await tap('stage-menu');
      await tester.pumpAndSettle();
      await tap('stage-select');
      await tester.pumpAndSettle();
      await tester.tap(find.text('빠른 훈련').last);
      await tester.pumpAndSettle();
      await tap('stage-apply');
      await tester.pumpAndSettle();
      await tap('turret-0');
      await tap('tool-ci');
      await tap('battle-menu');
      await tester.tap(find.byTooltip('모션 줄이기'));
      await tap('battle-menu');
      await tester.pump();
      await tap('start');
      await capture(
        'mobile-drill-reduced-motion',
        elapsed: const Duration(milliseconds: 120),
      );
      final actor = tester.widget<EnemyActor>(find.byType(EnemyActor).first);
      expect(actor.stride, 0);

      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      return;
    }
    Future<void> routeFrame() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 360));
      await tester.pump();
    }

    if (ui3) {
      await capture('desktop-title');
      if (polish) {
        await tap('title-locale');
        await capture('desktop-title-en');
        await tap('title-locale');
      }
      tester.view.physicalSize = const Size(360, 800);
      await tester.pump();
      await capture('mobile-title');
      for (final (control, name) in [
        ('show-codex', 'codex'),
        ('player-settings', 'settings'),
      ]) {
        await tap(control);
        await routeFrame();
        await capture('mobile-$name');
        tester.view.physicalSize = const Size(1280, 900);
        await tester.pump();
        await capture('desktop-$name');
        await tester.tap(find.byTooltip('닫기'));
        await routeFrame();
        tester.view.physicalSize = const Size(360, 800);
        await tester.pump();
      }
      await tap('choose-stage');
      await routeFrame();
      await tap('stage-node-drill');
      await capture('mobile-stages');
      if (polish) {
        tester.view.physicalSize = const Size(844, 390);
        await tester.pump();
        await capture('landscape-stages');
      }
      tester.view.physicalSize = const Size(1280, 900);
      await tester.pump();
      await capture('desktop-stages');
      if (polish) {
        // Capture friendly tutorial Step 2 spotlight & placement hints on First Release.
        await tap('stage-node-firstRelease');
        await tap('open-stage-firstRelease');
        await routeFrame();
        await tap('tutorial-next');
        await capture('desktop-tutorial-deploy');
        await tap('battle-menu');
        await tap('battle-back');
        await routeFrame();
        await tap('stage-node-drill');
      }
      await tap('open-stage-drill');
      await routeFrame();
      await tap('battle-speed');
      await tap('lane-0');
      await tap('tool-ci');
      await tap('lane-1');
      await tap('tool-review');
      await tap('start');
      if (launch) {
        await capture(
          'desktop-combat',
          elapsed: const Duration(milliseconds: 130),
        );
        if (polish) {
          expect(find.text('-3 약점'), findsOneWidget);
          tester.view.physicalSize = const Size(1920, 1080);
          await tester.pump();
          await capture('web-1920-combat', elapsed: Duration.zero);
        }
        tester.view.physicalSize = const Size(360, 800);
        await tester.pump();
        await capture('mobile-combat', elapsed: Duration.zero);
        if (depth) {
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          tester.platformDispatcher.textScaleFactorTestValue = 1.5;
          tester.view.physicalSize = const Size(844, 390);
          await tester.pump();
          await capture('landscape-combat', elapsed: Duration.zero);
          if (polish) {
            expect(find.byKey(const Key('battlefield-map')), findsOneWidget);
            final status = find.byKey(const Key('status-text'));
            final paragraph = tester.renderObject<RenderParagraph>(status);
            final message = paragraph.text.toPlainText();
            final word = message.indexOf('함정');
            expect(word, isNonNegative);
            final boxes = paragraph.getBoxesForSelection(
              TextSelection(baseOffset: word, extentOffset: word + 2),
            );
            expect(boxes.map((box) => box.top).toSet(), hasLength(1));
            expect(paragraph.didExceedMaxLines, isFalse);
          }
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        }
        tester.view.physicalSize = const Size(1280, 900);
        await tester.pump();
      }
      await tester.pump(const Duration(seconds: 3));
      await tap('lane-2');
      await tap('tool-sandbox');
      await tap('pause');
      await tester.pump(const Duration(seconds: 4));
      await tap('pause');
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('NEW RECORD'), findsOneWidget);
      expect(find.text('2500점'), findsOneWidget);
      await capture('desktop-win');
      if (polish) {
        tester.view.physicalSize = const Size(844, 390);
        await tester.pump();
        await capture('landscape-win');
      }
      tester.view.physicalSize = const Size(360, 800);
      await tester.pump();
      await capture('mobile-win');
      await tap('result-retry');
      await routeFrame();
      await tap('start');
      await tester.pump(const Duration(seconds: 4));
      if (find.text('계속').evaluate().isNotEmpty) {
        await tap('pause');
        await tester.pump(const Duration(seconds: 5));
      }
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('방어선 붕괴'), findsOneWidget);
      await capture('mobile-loss');
      tester.view.physicalSize = const Size(1280, 900);
      await tester.pump();
      await capture('desktop-loss');
      if (polish) {
        await tap('result-retry');
        await routeFrame();
        await tap('lane-0');
        await tap('tool-review');
        await tap('start');
        await capture(
          'desktop-resist',
          elapsed: const Duration(milliseconds: 130),
        );
        expect(find.text('-1 저항'), findsOneWidget);
        tester.view.physicalSize = const Size(360, 800);
        await tester.pump();
        await capture('mobile-resist', elapsed: Duration.zero);
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        tester.view.physicalSize = const Size(844, 390);
        await tester.pump();
        await capture('landscape-resist', elapsed: Duration.zero);
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      return;
    }
    if (sprint4) {
      await capture('desktop-title');
      await tap('choose-stage');
      await routeFrame();
      await capture('desktop-stages');
      tester.view.physicalSize = const Size(360, 800);
      await routeFrame();
      await capture('mobile-stages');
      await tap('stage-node-drill');
      await tap('open-stage-drill');
      await routeFrame();
      await tap('lane-0');
      await tap('tool-ci');
      await tap('lane-1');
      await tap('tool-review');
      await tap('start');
      await capture(
        'mobile-combat',
        elapsed: const Duration(milliseconds: 355),
      );
      await tester.pump(const Duration(seconds: 5));
      await tap('lane-2');
      await tap('tool-sandbox');
      await tap('pause');
      await tester.pump(const Duration(seconds: 7));
      await tap('pause');
      await tester.pump(const Duration(seconds: 8));
      await routeFrame();
      await capture('mobile-result');
      tester.view.physicalSize = const Size(1280, 900);
      await routeFrame();
      await capture('desktop-result');
      await tap('result-retry');
      await routeFrame();
      await capture('desktop-retry');
      await tester.pumpWidget(const SizedBox.shrink());
      return;
    }
    if (sprint2) {
      await capture('desktop-tutorial');
      tester.view.physicalSize = const Size(360, 800);
      await tester.pump();
      await capture('mobile-tutorial');
      await tap('tutorial-next');
      await tap('lane-0');
      await tap('tool-ci');
      if (sprint3) {
        await capture(
          'mobile-deploy-pulse',
          elapsed: const Duration(milliseconds: 80),
        );
      }
      await tap('start');
      await capture(
        'mobile-combat',
        elapsed: const Duration(milliseconds: 120),
      );
      await capture(
        'mobile-impact',
        elapsed: const Duration(milliseconds: 220),
      );
      if (sprint3) {
        await tester.pump(const Duration(milliseconds: 60));
        await capture(
          'mobile-destroy',
          elapsed: const Duration(milliseconds: 305),
        );
      }
      await tester.pump(const Duration(seconds: 20));
      await capture('mobile-tool-lesson');
      await tap('lane-0');
      await tap('upgrade');
      await tap('lane-1');
      await tap('tool-review');
      await tap('lane-2');
      await tap('tool-sandbox');

      Future<void> upgradeAll({int fromLane = 0, String? evidence}) async {
        for (var lane = fromLane; lane < 3; lane++) {
          await tap('turret-$lane');
          await tap('upgrade');
          if (lane == 2 && evidence != null) await capture(evidence);
          await tap('close-turret');
        }
      }

      await upgradeAll(fromLane: 1, evidence: 'mobile-tactics');
      tester.view.physicalSize = const Size(1280, 900);
      await tester.pump();
      await tap('pause');
      await tester.pump(const Duration(milliseconds: 4000));
      await capture(
        'desktop-mixed-wave',
        elapsed: const Duration(milliseconds: 120),
      );
      if (sprint3) {
        await capture(
          'desktop-resist',
          elapsed: const Duration(milliseconds: 220),
        );
      }
      await tester.pump(const Duration(seconds: 55));
      await upgradeAll();
      await tap('pause');
      await tester.pump(const Duration(seconds: 55));
      expect(find.text('릴리스 준비 완료'), findsOneWidget);
      expect(find.byKey(const Key('defense-report')), findsOneWidget);
      await capture('desktop-win');
      tester.view.physicalSize = const Size(360, 800);
      await tester.pump();
      await capture('mobile-win');
      await tap('finished');
      if (sprint3) {
        await tap('battle-menu');
        await tap('audio-settings');
        await tester.pumpAndSettle();
        await capture('mobile-audio-settings');
        await tester.tap(find.text('닫기').hitTestable());
        await tester.pumpAndSettle();
      }
      if (find.byKey(const Key('stage-menu')).evaluate().isEmpty) {
        await tap('battle-menu');
      }
      await tap('stage-menu');
      await tester.pumpAndSettle();
      await capture('mobile-stage-menu');
      await tester.tap(find.byTooltip('닫기').hitTestable());
      await tester.pumpAndSettle();
      await tap('battle-menu');
      await tap('start');
      if (sprint3) {
        await tester.pump(const Duration(milliseconds: 2400));
        await capture(
          'mobile-breach-vfx',
          elapsed: const Duration(milliseconds: 335),
        );
      }
      await tester.pump(const Duration(seconds: 20));
      expect(find.text('릴리스 보류'), findsOneWidget);
      await capture('mobile-loss');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      return;
    }

    await capture('desktop-ready');
    await tap('lane-0');
    await tap('tool-ci');
    await tap('lane-1');
    await tap('tool-review');
    await tap('start');
    await tester.pump(const Duration(milliseconds: 400));
    await capture('desktop-combat', elapsed: const Duration(milliseconds: 120));
    await capture('desktop-impact', elapsed: const Duration(milliseconds: 130));
    await tap('pause');
    await capture('desktop-paused');
    await tap('pause');
    await tester.pump(const Duration(seconds: 4));
    await capture('wave-transition');
    await tap('lane-2');
    await tap('tool-sandbox');
    await tap('pause');
    await tester.pump(const Duration(seconds: 4));
    await tap('pause');
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('릴리스 준비 완료'), findsOneWidget);
    await capture('desktop-win');
    tester.view.physicalSize = const Size(360, 800);
    await tester.pump();
    await capture('mobile-win');
    await tap('finished');
    await capture('mobile-ready');
    await tap('lane-0');
    await tap('tool-ci');
    await tap('start');
    await capture('mobile-combat', elapsed: const Duration(milliseconds: 120));
    await capture('mobile-impact', elapsed: const Duration(milliseconds: 130));
    await tap('pause');
    await tap('restart');
    await tap('start');
    await tester.pump(const Duration(milliseconds: 1200));
    await tap('pause');
    await capture('mobile-crowded');
    await tap('pause');
    await tester.pump(const Duration(milliseconds: 400));
    await capture(
      'mobile-gate-approach',
      elapsed: const Duration(milliseconds: 230),
    );
    await capture('mobile-breach', elapsed: const Duration(milliseconds: 75));
    await tester.pump(const Duration(seconds: 5));
    if (find.text('계속').evaluate().isNotEmpty) {
      await tap('pause');
      await tester.pump(const Duration(seconds: 5));
    }
    expect(find.text('릴리스 보류'), findsOneWidget);
    await capture('mobile-loss');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: !Platform.isMacOS || !const bool.fromEnvironment('CAPTURE'));
}
