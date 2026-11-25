import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:material_ui/material_ui.dart';
import 'package:release_guardian/game.dart';
import 'package:release_guardian/main.dart';
import 'package:release_guardian/ui/widgets/battlefield_art.dart';
import 'package:release_guardian/ui/widgets/enemy_actor.dart';
import 'package:release_guardian/ui/widgets/combat_fx.dart';
import 'package:release_guardian/ui/widgets/launch_map.dart';
import 'package:release_guardian/ui/widgets/launch_scenery.dart';

Finder control(String name) => find.byKey(ValueKey<String>(name));

final projectiles = find.byWidgetPredicate(
  (widget) => widget is CustomPaint && widget.painter is ProjectilePainter,
);

Future<void> tapControl(WidgetTester tester, String name) async {
  final finder = control(name);
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

String textWithin(Finder target) {
  final texts = [
    ...target.evaluate(),
    ...find.descendant(of: target, matching: find.byType(Text)).evaluate(),
  ];
  return texts
      .map((element) => element.widget)
      .whereType<Text>()
      .map((text) => text.data ?? text.textSpan?.toPlainText() ?? '')
      .join(' ');
}

void main() {
  test(
    'the preview follows the same alternating entry as each spawned enemy',
    () {
      final game = GuardGame();
      expect(game.upcomingIn(0).take(2).map((spawn) => spawn.entry), [0, 1]);
      game.step();
      expect(game.threats.single.entry, 0);
      expect(game.upcomingIn(0).first.entry, 1);
      game.step();
      game.step();
      game.step();
      expect(game.threats.where((threat) => threat.lane == 0).last.entry, 1);
      game.restart();
      expect(game.upcomingIn(0).first.entry, 0);
    },
  );

  testWidgets('the release board starts without overflow on a narrow screen', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      const ReleaseGuardianApp(initialStage: GuardStage.drill),
    );

    expect(find.byTooltip('빠른 훈련 · 표준'), findsOneWidget);
    expect(control('wave'), findsOneWidget);
    expect(control('integrity'), findsOneWidget);
    expect(control('credits'), findsOneWidget);
    expect(control('tool-ci'), findsOneWidget);
    expect(control('tool-review'), findsOneWidget);
    expect(control('tool-sandbox'), findsOneWidget);
    expect(control('lane-0'), findsOneWidget);
    expect(control('start').hitTestable(), findsOneWidget);
    expect(control('lane-2').hitTestable(), findsOneWidget);
    await tester.ensureVisible(control('start'));
    await tester.pump();
    expect(control('start').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('place a test, run, pause, resume, and reset the board', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ReleaseGuardianApp(initialStage: GuardStage.drill),
    );

    final credits = control('credits');
    final initialCredits = textWithin(credits);
    final lane = control('lane-0');
    final initialLane = textWithin(lane);
    expect(initialCredits, isNotEmpty);

    await tapControl(tester, 'tool-ci');
    await tapControl(tester, 'lane-0');
    expect(
      find.descendant(of: lane, matching: find.text('테스트')),
      findsOneWidget,
    );
    expect(textWithin(credits), isNot(initialCredits));

    await tapControl(tester, 'start');
    expect(find.text('일시정지'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 800));

    await tapControl(tester, 'pause');
    expect(find.text('계속'), findsOneWidget);
    final movingThreat = find.text('루프링');
    expect(movingThreat, findsOneWidget);
    final pausedThreatX = tester.getTopLeft(movingThreat).dx;
    final pausedHud = [
      'wave',
      'integrity',
      'credits',
    ].map((key) => textWithin(control(key))).toList();
    await tester.pump(const Duration(seconds: 3));
    expect(
      ['wave', 'integrity', 'credits'].map((key) => textWithin(control(key))),
      orderedEquals(pausedHud),
    );
    expect(tester.getTopLeft(movingThreat).dx, pausedThreatX);

    await tapControl(tester, 'pause');
    expect(find.text('일시정지'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));
    // Allow the new 320ms travel interpolation to advance between engine ticks.
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.getTopLeft(movingThreat).dx, greaterThan(pausedThreatX));
    await tapControl(tester, 'restart');
    expect(control('start'), findsOneWidget);
    expect(textWithin(lane), initialLane);
    expect(textWithin(credits), initialCredits);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pause between waves allows reinforcements and a complete win', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ReleaseGuardianApp(initialStage: GuardStage.drill),
    );
    await tapControl(tester, 'tool-ci');
    await tapControl(tester, 'lane-0');
    await tapControl(tester, 'tool-review');
    await tapControl(tester, 'lane-1');
    await tapControl(tester, 'start');

    await tester.pump(const Duration(seconds: 4));
    expect(find.text('계속'), findsOneWidget);
    expect(find.textContaining('2웨이브 준비:'), findsOneWidget);
    expect(projectiles, findsNothing);
    await tapControl(tester, 'tool-sandbox');
    await tapControl(tester, 'lane-2');
    expect(
      find.descendant(of: control('lane-2'), matching: find.text('샌드박스')),
      findsOneWidget,
    );

    await tapControl(tester, 'pause');
    await tester.pump(const Duration(seconds: 4));
    expect(find.textContaining('3웨이브 준비:'), findsOneWidget);
    await tapControl(tester, 'pause');
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('릴리스 준비 완료'), findsOneWidget);
    expect(control('pause'), findsNothing);
    expect(projectiles, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mobile reduced motion keeps travel instantaneous', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      const ReleaseGuardianApp(initialStage: GuardStage.drill),
    );
    await tester.tap(find.byTooltip('모션 줄이기'));
    await tester.pump();
    await tapControl(tester, 'start');
    final traveler = find.byTooltip('누락된 회귀 검사 · 체력 6');
    final startX = tester.getTopLeft(traveler).dx;
    final route =
        tester.widget<CustomPaint>(control('road-0')).painter!
            as LaunchRoadPainter;
    final map = LaunchMap(tester.getSize(control('road-0')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      tester.getTopLeft(traveler).dx,
      closeTo(
        startX +
            map.actorGround(route.route, 0, .4).dx -
            map.actorGround(route.route, 0, .2).dx,
        .01,
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'portrait campus props clear the turret controls and route labels',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        const ReleaseGuardianApp(initialStage: GuardStage.drill),
      );
      final props = find.byWidgetPredicate(
        (widget) => switch (widget) {
          Positioned(key: ValueKey<String>(value: final name)) =>
            name.startsWith('scenery-'),
          _ => false,
        },
      );
      expect(props, findsAtLeastNWidgets(7));
      for (final landmark in [4, 9, 12, 13, 14]) {
        expect(control('scenery-$landmark'), findsOneWidget);
      }
      final sockets = [
        for (var lane = 0; lane < GuardGame.laneCount; lane++) ...[
          tester.getRect(control('turret-$lane')),
          tester.getRect(control('defense-label-$lane')),
          tester.getRect(control('lane-heading-$lane')),
        ],
      ];
      for (final prop in props.evaluate()) {
        final bounds = tester.getRect(find.byKey(prop.widget.key!));
        expect(
          sockets.any(bounds.overlaps),
          isFalse,
          reason: '${prop.widget.key}',
        );
      }
      expect(
        tester.getRect(control('lane-heading-1')).top,
        greaterThan(tester.getRect(control('turret-1')).bottom),
      );
      await tapControl(tester, 'start');
      final portal = tester.getRect(control('entrance-0-0'));
      final arch = Rect.fromLTRB(
        portal.center.dx - portal.width * .31,
        portal.top,
        portal.center.dx + portal.width * .40,
        portal.center.dy,
      );
      expect(tester.getRect(control('enemy-health-0')).overlaps(arch), isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('landscape status shows the complete start message at 1.5x', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(844, 390);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      const ReleaseGuardianApp(initialStage: GuardStage.drill),
    );
    await tapControl(tester, 'start');
    final status = control('status-text');
    expect(tester.widget<Text>(status).data, '1단계 시작: 초록불의 함정');
    expect(
      tester.renderObject<RenderParagraph>(status).didExceedMaxLines,
      isFalse,
    );
    expect(
      tester
          .getRect(control('status-message'))
          .overlaps(tester.getRect(control('tool-ci'))),
      isFalse,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('two mobile threats never obscure each other while paused', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      const ReleaseGuardianApp(initialStage: GuardStage.drill),
    );
    await tapControl(tester, 'start');
    await tester.pump(const Duration(milliseconds: 1200));
    await tapControl(tester, 'pause');
    final older = find.byTooltip('누락된 회귀 검사 · 체력 6');
    final newer = find.byTooltip('깨진 경계값 · 체력 8');
    expect(older, findsOneWidget);
    expect(newer, findsOneWidget);
    expect(
      tester.getRect(older).overlaps(tester.getRect(newer)),
      isFalse,
      reason: '${tester.getRect(older)} vs ${tester.getRect(newer)}',
    );
    expect(control('lane-2').hitTestable(), findsOneWidget);
    expect(find.text('일시정지 · 장비를 배치한 뒤 계속').hitTestable(), findsOneWidget);
    expect(control('pause').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('disposing the running game cancels its periodic timer', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ReleaseGuardianApp(initialStage: GuardStage.drill),
    );
    await tapControl(tester, 'start');
    expect(control('pause'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    // The widget-test binding checks that no timers remain pending at teardown.
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'six entrances join at one headquarters and labels stay below turrets',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        const ReleaseGuardianApp(initialStage: GuardStage.drill),
      );

      final gates = <Offset>{};
      final origins = <Offset>{};
      for (var lane = 0; lane < GuardGame.laneCount; lane++) {
        final road = control('road-$lane');
        final painter =
            tester.widget<CustomPaint>(road).painter! as LaunchRoadPainter;
        final route = painter.route;
        for (var entry = 0; entry < 2; entry++) {
          final entrance = control('entrance-$lane-$entry');
          expect(
            (tester.getCenter(entrance) -
                    (route.point(entry, 0) + tester.getTopLeft(road)))
                .distance,
            lessThan(.01),
          );
          origins.add(tester.getCenter(entrance));
          expect(
            (route.point(entry, LaunchRoute.jointProgress) - route.junction)
                .distance,
            lessThan(.01),
          );
        }
        final gate = route.point(0, 1) + tester.getTopLeft(road);
        expect(
          tester.getRect(control('release-headquarters')).contains(gate),
          isTrue,
        );
        gates.add(gate);
      }
      expect(origins, hasLength(6));
      expect(gates, hasLength(3));
      expect(
        tester.getRect(control('fullscreen-ground')),
        const Rect.fromLTWH(0, 0, 360, 800),
      );
      final world = tester.widget<Stack>(control('launch-world'));
      final depthOrder = world.children.map((child) => child.key).toList();
      final capsule = depthOrder.indexOf(const Key('capsule-position'));
      expect(depthOrder.indexOf(const Key('portal-0-0')), lessThan(capsule));
      expect(depthOrder.indexOf(const Key('portal-2-1')), greaterThan(capsule));
      expect(depthOrder.indexOf(const Key('scenery-1')), lessThan(capsule));
      expect(depthOrder.indexOf(const Key('scenery-9')), greaterThan(capsule));
      expect(
        (tester.widget<CustomPaint>(control('ground-shadows')).painter!
                as GroundShadowPainter)
            .shadows,
        hasLength(greaterThan(10)),
      );

      void expectLabel(int lane, String name) {
        final label = control('defense-label-$lane');
        final turret = tester.getCenter(control('turret-$lane'));
        final labelRect = tester.getRect(label);
        expect(tester.widget<Text>(label).data, name);
        expect(
          labelRect.top,
          greaterThan(turret.dy + LaneGeometry.turretRadius),
        );
        expect(labelRect.center.dx, closeTo(turret.dx, .01));
        expect(
          tester
              .getRect(control('battle-board'))
              .contains(labelRect.bottomCenter),
          isTrue,
        );
      }

      expectLabel(0, '배치');
      await tapControl(tester, 'lane-0');
      await tapControl(tester, 'tool-sandbox');
      await tapControl(tester, 'lane-1');
      expectLabel(0, '테스트');
      expectLabel(1, '샌드박스');
      tester.view.physicalSize = const Size(1280, 900);
      await tester.pump();
      await tapControl(tester, 'tool-review');
      expectLabel(2, '배치');
      // Restart to afford the third label in this viewport.
      await tapControl(tester, 'restart');
      await tapControl(tester, 'tool-review');
      await tapControl(tester, 'lane-2');
      expectLabel(2, '리뷰');
    },
  );

  testWidgets('a projectile flies from the turret to a moving monster', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ReleaseGuardianApp(initialStage: GuardStage.drill),
    );
    await tapControl(tester, 'lane-0');
    List<GroundShadow> shadows() =>
        (tester.widget<CustomPaint>(control('ground-shadows')).painter!
                as GroundShadowPainter)
            .shadows;
    final restingShadows = shadows();
    await tapControl(tester, 'start');
    final actor = find.byType(EnemyActor);

    ProjectilePainter projectile() =>
        tester.widget<CustomPaint>(projectiles).painter! as ProjectilePainter;
    final initialX = tester.getCenter(actor).dx;
    final firstShadow = shadows().singleWhere(
      (shadow) => !restingShadows.contains(shadow),
    );
    await tester.pump(const Duration(milliseconds: 90));
    final movingShadow = shadows().singleWhere(
      (shadow) => !restingShadows.contains(shadow),
    );
    final early = projectile();
    final arenaOffset = tester.getTopLeft(projectiles);
    expect(early.origin, isNot(early.target));
    expect(early.progress, inExclusiveRange(0, 1));
    expect(early.position, isNot(early.origin));
    expect(early.position, isNot(early.target));
    expect(tester.getRect(actor).contains(early.target + arenaOffset), isTrue);
    expect(tester.getCenter(actor).dx, greaterThan(initialX));
    expect(movingShadow.ground.dx, greaterThan(firstShadow.ground.dx));
    expect(tester.widget<EnemyActor>(actor).health, 6);

    await tester.pump(const Duration(milliseconds: 175));
    expect(projectiles, findsNothing);
    expect(tester.widget<EnemyActor>(actor).health, 3);
    expect(find.byType(DamagePopup), findsOneWidget);
    expect(
      tester.getRect(find.byType(DamagePopup)).bottom,
      lessThan(tester.getRect(control('enemy-health-0')).top),
    );
    final impacts = find.byWidgetPredicate(
      (widget) => widget is CustomPaint && widget.painter is ImpactPainter,
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(impacts, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 32));
    expect(impacts, findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('pausing cancels a shot and a lethal shot clears after impact', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ReleaseGuardianApp(initialStage: GuardStage.drill),
    );
    await tapControl(tester, 'lane-0');
    await tapControl(tester, 'start');
    expect(projectiles, findsOneWidget);
    final lane = control('lane-0');
    final clear = find.descendant(of: lane, matching: find.text('CLEAR'));
    await tapControl(tester, 'pause');
    expect(projectiles, findsNothing);
    await tapControl(tester, 'pause');
    expect(projectiles, findsNothing);
    await tester.pump(const Duration(milliseconds: 400));
    expect(clear, findsNothing);
    expect(projectiles, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 260));
    expect(clear, findsOneWidget);
    expect(projectiles, findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('mobile status stays above controls through combat and defeat', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      const ReleaseGuardianApp(initialStage: GuardStage.drill),
    );
    final status = control('status-message');
    final panel = control('quick-controls');

    void expectVisible() {
      final rect = tester.getRect(status);
      final panelRect = tester.getRect(panel);
      expect(status.hitTestable(), findsOneWidget);
      expect(rect.top, greaterThanOrEqualTo(panelRect.top));
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(360));
      expect(rect.bottom, lessThan(tester.getTopLeft(control('tool-ci')).dy));
      expect(panelRect.bottom, lessThanOrEqualTo(800));
    }

    expectVisible();
    await tapControl(tester, 'start');
    expectVisible();
    await tester.pump(const Duration(milliseconds: 1200));
    await tapControl(tester, 'pause');
    expectVisible();
    expect(control('lane-2').hitTestable(), findsOneWidget);
    await tapControl(tester, 'pause');
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('계속'), findsOneWidget);
    expectVisible();
    await tapControl(tester, 'pause');
    await tester.pump(const Duration(seconds: 5));
    expect(textWithin(status), contains('릴리스 보류'));
    expectVisible();
    expect(tester.takeException(), isNull);
  });

  testWidgets('an unblocked monster walks to the gate before disappearing', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      const ReleaseGuardianApp(initialStage: GuardStage.drill),
    );
    await tapControl(tester, 'start');
    final enemy = find.byTooltip('누락된 회귀 검사 · 체력 6');
    final hq = control('release-headquarters');
    int shownIntegrity() => tester
        .widgetList<CustomPaint>(
          find.descendant(of: hq, matching: find.byType(CustomPaint)),
        )
        .map((widget) => widget.painter)
        .whereType<LaunchCapsulePainter>()
        .single
        .integrity;

    await tester.pump(const Duration(milliseconds: 1600));
    final road = control('road-0');
    final route =
        (tester.widget<CustomPaint>(road).painter! as LaunchRoadPainter).route;
    final gate = route.gate + tester.getTopLeft(road);
    final beforeGate = (tester.getCenter(enemy) - gate).distance;
    expect(shownIntegrity(), 8);
    expect(textWithin(control('integrity')), endsWith('8'));
    expect(textWithin(control('status-message')), contains('본부 문에 접근'));
    await tester.pump(const Duration(milliseconds: 260));
    expect((tester.getCenter(enemy) - gate).distance, lessThan(beforeGate));
    final approaching = tester.getRect(enemy);
    expect(approaching.center.dx, closeTo(gate.dx, 8));
    expect(approaching.bottom, closeTo(gate.dy, 8));
    final name = tester.getRect(
      find.descendant(of: enemy, matching: find.text('덜컥이')),
    );
    expect(tester.getRect(road).contains(name.topLeft), isTrue);
    expect(tester.getRect(road).contains(name.bottomRight), isTrue);
    expect(name.right, lessThan(tester.getRect(hq).left));
    await tester.pump(const Duration(milliseconds: 40));
    expect(enemy, findsNothing);
    expect(shownIntegrity(), 6);
    expect(textWithin(control('integrity')), endsWith('6'));
    expect(textWithin(control('status-message')), contains('무결성 -2'));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
