import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:release_guardian/game.dart';
import 'package:release_guardian/main.dart';
import 'package:release_guardian/ui/widgets/circuit_painter.dart';
import 'package:release_guardian/ui/widgets/threat_track.dart';

Finder control(String name) => find.byKey(ValueKey<String>(name));

final beams = find.byWidgetPredicate(
  (widget) => widget is CustomPaint && widget.painter is BeamPainter,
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
  testWidgets('the release board starts without overflow on a narrow screen', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ReleaseGuardianApp());

    expect(find.textContaining('릴리스 가디언'), findsWidgets);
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
    await tester.pumpWidget(const ReleaseGuardianApp());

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
    final movingThreat = find.text('빠진 예외 분기');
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
    await tester.pumpWidget(const ReleaseGuardianApp());
    await tapControl(tester, 'tool-ci');
    await tapControl(tester, 'lane-0');
    await tapControl(tester, 'tool-review');
    await tapControl(tester, 'lane-1');
    await tapControl(tester, 'start');

    await tester.pump(const Duration(seconds: 4));
    expect(find.text('계속'), findsOneWidget);
    expect(find.textContaining('2웨이브 준비:'), findsOneWidget);
    expect(beams, findsNothing);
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
    expect(beams, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mobile reduced motion keeps travel instantaneous', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const ReleaseGuardianApp());
    await tester.tap(find.byTooltip('모션 줄이기'));
    await tester.pump();
    await tapControl(tester, 'start');
    final traveler = find.byTooltip('누락된 회귀 검사 · 체력 6');
    final startX = tester.getTopLeft(traveler).dx;
    final laneWidth = tester.getSize(control('lane-0')).width;
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      tester.getTopLeft(traveler).dx,
      closeTo(startX + (laneWidth - 200) * .2, .01),
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('two mobile threats never obscure each other while paused', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const ReleaseGuardianApp());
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
    await tester.pumpWidget(const ReleaseGuardianApp());
    await tapControl(tester, 'start');
    expect(control('pause'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    // The widget-test binding checks that no timers remain pending at teardown.
    expect(tester.takeException(), isNull);
  });

  testWidgets('equipment labels sit below their frames on mobile and desktop', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const ReleaseGuardianApp());

    void expectLabel(int lane, String name) {
      final label = control('defense-label-$lane');
      final painterRect = tester.getRect(control('circuit-$lane'));
      final labelRect = tester.getRect(label);
      expect(tester.widget<Text>(label).data, name);
      expect(
        labelRect.top,
        greaterThan(
          painterRect.top +
              CircuitPainter.slotCenterY +
              CircuitPainter.slotHaloRadius,
        ),
      );
      expect(
        labelRect.center.dx,
        closeTo(painterRect.right - CircuitPainter.slotRight, .01),
      );
      expect(painterRect.contains(labelRect.bottomCenter), isTrue);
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
  });

  testWidgets('a beam follows the rendered card on the second row', (
    tester,
  ) async {
    final game = GuardGame();
    for (var i = 0; i < 4; i++) {
      game.step();
    }
    final threat = game.threats.last;
    final card = find.byTooltip('${threat.name} · 체력 ${threat.health}');

    Future<void> showAt(double x) => tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 300,
            height: 112,
            child: Stack(
              children: [
                ThreatTrack(
                  threat: threat,
                  position: Offset(x, 68),
                  duration: const Duration(milliseconds: 320),
                  beamColor: Colors.blue,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await showAt(10);
    final startX = tester.getCenter(card).dx;
    await showAt(100);
    await tester.pump(const Duration(milliseconds: 120));
    final cardRect = tester.getRect(card);
    final beam = tester.widget<CustomPaint>(beams).painter! as BeamPainter;
    final endpoint = tester.getTopLeft(beams) + beam.target;
    expect(cardRect.center.dx, inExclusiveRange(startX, startX + 90));
    expect(endpoint.dx, closeTo(cardRect.center.dx, .01));
    expect(cardRect.contains(endpoint), isTrue);
    expect(endpoint.dy, greaterThan(tester.getTopLeft(beams).dy + 68));
  });

  testWidgets('a cleared lane and pauses never display a stale beam', (
    tester,
  ) async {
    await tester.pumpWidget(const ReleaseGuardianApp());
    await tapControl(tester, 'lane-0');
    await tapControl(tester, 'start');
    expect(beams, findsOneWidget);
    final lane = control('lane-0');
    await tapControl(tester, 'pause');
    expect(beams, findsNothing);
    await tapControl(tester, 'pause');
    expect(beams, findsNothing);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.descendant(of: lane, matching: find.text('CLEAR')), findsOne);
    expect(beams, findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('mobile status stays above controls through combat and defeat', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const ReleaseGuardianApp());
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
}
