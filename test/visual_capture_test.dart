import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:release_guardian/game.dart';
import 'package:release_guardian/main.dart';

void main() {
  testWidgets('capture real game frames', (tester) async {
    const sprint4 = bool.fromEnvironment('SPRINT_4');
    const sprint3 = bool.fromEnvironment('SPRINT_3');
    const sprint2 = bool.fromEnvironment('SPRINT_2') || sprint3;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final loader = FontLoader('Guardian KR');
    for (final weight in ['Regular', 'Bold']) {
      loader.addFont(
        Future.value(
          ByteData.sublistView(
            File('assets/fonts/GuardianKR-$weight.ttf').readAsBytesSync(),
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
          initialStage: sprint4
              ? null
              : sprint2
              ? GuardStage.firstRelease
              : GuardStage.drill,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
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
        await File(
          'docs/visual-evidence/${const String.fromEnvironment('ROUND', defaultValue: 'review')}-$name.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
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

    if (sprint4) {
      await capture('desktop-title');
      await tap('choose-stage');
      await tester.pumpAndSettle();
      await capture('desktop-stages');
      tester.view.physicalSize = const Size(360, 800);
      await tester.pumpAndSettle();
      await capture('mobile-stages');
      await tap('open-stage-drill');
      await tester.pumpAndSettle();
      await tap('lane-0');
      await tap('tool-review');
      await tap('lane-1');
      await tap('start');
      await capture(
        'mobile-combat',
        elapsed: const Duration(milliseconds: 355),
      );
      await tester.pump(const Duration(seconds: 5));
      await tap('tool-sandbox');
      await tap('lane-2');
      await tap('pause');
      await tester.pump(const Duration(seconds: 7));
      await tap('pause');
      await tester.pump(const Duration(seconds: 8));
      await tester.pumpAndSettle();
      await capture('mobile-result');
      tester.view.physicalSize = const Size(1280, 900);
      await tester.pumpAndSettle();
      await capture('desktop-result');
      await tap('result-retry');
      await tester.pumpAndSettle();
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
      await tap('tutorial-next');
      await tap('tool-review');
      await tap('lane-1');
      await tap('tool-sandbox');
      await tap('lane-2');

      Future<void> upgradeAll({String? evidence}) async {
        await tap('tactics');
        await tester.pumpAndSettle();
        for (final lane in ['A', 'B', 'C']) {
          await tester.tap(find.text(lane));
          await tester.pump();
          await tap('upgrade');
        }
        if (evidence != null) await capture(evidence);
        await tester.tap(find.text('닫기'));
        await tester.pumpAndSettle();
      }

      await upgradeAll(evidence: 'mobile-tactics');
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
      await tap('restart');
      if (sprint3) {
        await tap('audio-settings');
        await tester.pumpAndSettle();
        await capture('mobile-audio-settings');
        await tester.tap(find.text('닫기'));
        await tester.pumpAndSettle();
      }
      await tap('stage-menu');
      await tester.pumpAndSettle();
      await capture('mobile-stage-menu');
      await tester.tap(find.text('닫기'));
      await tester.pumpAndSettle();
      await tap('start');
      if (sprint3) {
        await tester.pump(const Duration(milliseconds: 2400));
        await capture(
          'mobile-breach-vfx',
          elapsed: const Duration(milliseconds: 335),
        );
      }
      await tester.pump(const Duration(seconds: 16));
      expect(find.text('릴리스 보류'), findsOneWidget);
      await capture('mobile-loss');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      return;
    }

    await capture('desktop-ready');
    await tap('lane-0');
    await tap('tool-review');
    await tap('lane-1');
    await tap('start');
    await tester.pump(const Duration(milliseconds: 400));
    await capture('desktop-combat', elapsed: const Duration(milliseconds: 120));
    await capture('desktop-impact', elapsed: const Duration(milliseconds: 130));
    await tap('pause');
    await capture('desktop-paused');
    await tap('pause');
    await tester.pump(const Duration(seconds: 4));
    await capture('wave-transition');
    await tap('tool-sandbox');
    await tap('lane-2');
    await tap('pause');
    await tester.pump(const Duration(seconds: 4));
    await tap('pause');
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('릴리스 준비 완료'), findsOneWidget);
    await capture('desktop-win');
    tester.view.physicalSize = const Size(360, 800);
    await tester.pump();
    await capture('mobile-win');
    await tap('restart');
    await capture('mobile-ready');
    await tap('lane-0');
    await tap('start');
    await capture('mobile-combat', elapsed: const Duration(milliseconds: 120));
    await capture('mobile-impact', elapsed: const Duration(milliseconds: 130));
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
