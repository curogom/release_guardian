import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:release_guardian/main.dart';

Finder control(String name) => find.byKey(ValueKey<String>(name));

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
    final travelers = tester.widgetList<AnimatedPositioned>(
      find.byType(AnimatedPositioned),
    );
    expect(travelers, isNotEmpty);
    expect(
      travelers.every((traveler) => traveler.duration == Duration.zero),
      isTrue,
    );
    await tester.pump(const Duration(milliseconds: 400));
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
}
