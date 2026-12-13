import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:release_guardian/game.dart';
import 'package:release_guardian/main.dart';
import 'package:release_guardian/state/player_profile.dart';
import 'package:release_guardian/ui/widgets/guardian_sprites.dart';
import 'package:release_guardian/ui/widgets/launch_map.dart';

typedef DeviceSpec = ({
  String id,
  String label,
  String family,
  Size size,
  FakeViewPadding padding,
  List<ui.DisplayFeature> displayFeatures,
});

final _devices = <DeviceSpec>[
  // iOS devices
  (
    id: 'ios-iphone-16e',
    label: 'iPhone 16e (Portrait)',
    family: 'iOS',
    size: const Size(390, 844),
    padding: const FakeViewPadding(top: 47, bottom: 34),
    displayFeatures: const [],
  ),
  (
    id: 'ios-iphone-17-pro',
    label: 'iPhone 17 Pro (Portrait)',
    family: 'iOS',
    size: const Size(402, 874),
    padding: const FakeViewPadding(top: 62, bottom: 34),
    displayFeatures: const [],
  ),
  (
    id: 'ios-iphone-17-pro-land',
    label: 'iPhone 17 Pro (Landscape)',
    family: 'iOS',
    size: const Size(874, 402),
    padding: const FakeViewPadding(left: 62, right: 62, bottom: 21),
    displayFeatures: const [],
  ),
  (
    id: 'ios-iphone-17-pro-max',
    label: 'iPhone 17 Pro Max (Portrait)',
    family: 'iOS',
    size: const Size(440, 956),
    padding: const FakeViewPadding(top: 62, bottom: 34),
    displayFeatures: const [],
  ),
  (
    id: 'ios-ipad-mini',
    label: 'iPad mini (Portrait)',
    family: 'iOS',
    size: const Size(744, 1133),
    padding: const FakeViewPadding(top: 24, bottom: 20),
    displayFeatures: const [],
  ),
  (
    id: 'ios-ipad-pro-11',
    label: 'iPad Pro 11" (Landscape)',
    family: 'iOS',
    size: const Size(1194, 834),
    padding: const FakeViewPadding(top: 24, bottom: 20),
    displayFeatures: const [],
  ),

  // Android devices
  (
    id: 'android-galaxy-s24',
    label: 'Galaxy S24 (Portrait)',
    family: 'Android',
    size: const Size(360, 780),
    padding: const FakeViewPadding(top: 36, bottom: 24),
    displayFeatures: const [],
  ),
  (
    id: 'android-pixel-9-pro',
    label: 'Pixel 9 Pro (Portrait)',
    family: 'Android',
    size: const Size(412, 915),
    padding: const FakeViewPadding(top: 44, bottom: 24),
    displayFeatures: const [],
  ),
  (
    id: 'android-pixel-9-pro-land',
    label: 'Pixel 9 Pro (Landscape)',
    family: 'Android',
    size: const Size(915, 412),
    padding: const FakeViewPadding(left: 44, right: 24, bottom: 24),
    displayFeatures: const [],
  ),

  // Foldable & Dual-Screen devices
  (
    id: 'fold-galaxy-cover',
    label: 'Galaxy Z Fold Cover (23:9 Slim)',
    family: 'Foldable',
    size: const Size(344, 882),
    padding: const FakeViewPadding(top: 36, bottom: 24),
    displayFeatures: const [],
  ),
  (
    id: 'fold-galaxy-unfolded',
    label: 'Galaxy Z Fold Unfolded (Near-Square)',
    family: 'Foldable',
    size: const Size(768, 860),
    padding: const FakeViewPadding(top: 28, bottom: 24),
    displayFeatures: const [
      ui.DisplayFeature(
        bounds: Rect.fromLTWH(384, 0, 0, 860),
        type: ui.DisplayFeatureType.fold,
        state: ui.DisplayFeatureState.postureFlat,
      ),
    ],
  ),
  (
    id: 'fold-galaxy-flex',
    label: 'Galaxy Z Fold Flex Tabletop (Half-Opened)',
    family: 'Foldable',
    size: const Size(860, 768),
    padding: const FakeViewPadding(top: 24, bottom: 24),
    displayFeatures: const [
      ui.DisplayFeature(
        bounds: Rect.fromLTWH(0, 380, 860, 8),
        type: ui.DisplayFeatureType.fold,
        state: ui.DisplayFeatureState.postureHalfOpened,
      ),
    ],
  ),
  (
    id: 'duo-iphone-fold-hinge',
    label: 'iPhone Duo / Dual-Screen (Vertical Hinge)',
    family: 'Dual-Screen',
    size: const Size(1080, 780),
    padding: const FakeViewPadding(top: 28, bottom: 21),
    displayFeatures: const [
      ui.DisplayFeature(
        bounds: Rect.fromLTWH(526, 0, 28, 780),
        type: ui.DisplayFeatureType.hinge,
        state: ui.DisplayFeatureState.postureFlat,
      ),
    ],
  ),
];

void main() {
  for (final device in _devices) {
    testWidgets('UI QA layout & hit-test check on ${device.label}', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = device.size;
      tester.view.padding = device.padding;
      tester.view.viewPadding = device.padding;
      tester.view.displayFeatures = device.displayFeatures;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      addTearDown(tester.view.resetDisplayFeatures);

      final profile = PlayerProfile()..setTutorialSeen(true);
      addTearDown(profile.dispose);

      // 1. Title screen check (no overflow, quick-sortie hit-testable).
      await tester.pumpWidget(ReleaseGuardianApp(profile: profile));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('quick-sortie')).hitTestable(),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull, reason: '${device.id} title');

      // 2. Stage map screen check.
      await tester.tap(find.byKey(const Key('choose-stage')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('open-stage-firstRelease')).hitTestable(),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull, reason: '${device.id} stages');

      // 3. Battle screen check (zero Scrollable, all sockets & controls inside viewport).
      await tester.tap(find.byKey(const Key('stage-node-drill')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-stage-drill')));
      await tester.pumpAndSettle();
      expect(
        find.byType(Scrollable),
        findsNothing,
        reason: '${device.id} scroll',
      );

      final bounds = Offset.zero & device.size;
      final boardRect = tester.getRect(find.byKey(const Key('battle-board')));
      final dockRect = tester.getRect(find.byKey(const Key('quick-controls')));
      expect(
        boardRect.overlaps(dockRect),
        isFalse,
        reason: '${device.id} overlap',
      );

      // Hinge-safety verification for dual-screen (iPhone Duo) & Flex tabletop (Galaxy Fold).
      for (final feature in device.displayFeatures) {
        final splits =
            feature.type == ui.DisplayFeatureType.hinge ||
            (feature.type == ui.DisplayFeatureType.fold &&
                feature.state == ui.DisplayFeatureState.postureHalfOpened);
        if (!splits) continue;
        expect(
          boardRect.overlaps(feature.bounds),
          isFalse,
          reason: '${device.id} board must not cross hinge ${feature.bounds}',
        );
        expect(
          dockRect.overlaps(feature.bounds),
          isFalse,
          reason: '${device.id} dock must not cross hinge ${feature.bounds}',
        );
      }

      for (final key in [
        'start',
        'battle-menu',
        'battle-speed',
        'lane-0',
        'lane-1',
        'lane-2',
      ]) {
        final finder = find.byKey(ValueKey(key));
        expect(
          finder.hitTestable(),
          findsOneWidget,
          reason: '${device.id} $key',
        );
        expect(
          bounds.contains(tester.getRect(finder).center),
          isTrue,
          reason: '${device.id} $key in bounds',
        );
      }

      // Check LaunchMap portals & sockets stay inside the board and clear of capsule.
      final map = LaunchMap(boardRect.size);
      final capsule = tester.getRect(
        find.byKey(const Key('release-headquarters')),
      );
      for (var lane = 0; lane < GuardGame.laneCount; lane++) {
        final turret = tester.getRect(find.byKey(ValueKey('turret-$lane')));
        final heading = tester.getRect(
          find.byKey(ValueKey('lane-heading-$lane')),
        );
        expect(
          turret.overlaps(capsule),
          isFalse,
          reason: '${device.id} turret-$lane vs capsule',
        );
        expect(
          turret.overlaps(heading),
          isFalse,
          reason: '${device.id} turret-$lane vs heading',
        );
        expect(
          (Offset.zero & boardRect.size).contains(map.routes[lane].socket),
          isTrue,
          reason: '${device.id} socket-$lane in board',
        );
      }

      // Deploy turrets & run 2 ticks of combat.
      await tester.tap(find.byKey(const Key('lane-0')));
      await tester.pump();
      for (final tool in ['tool-ci', 'tool-review', 'tool-sandbox']) {
        final button = find.byKey(ValueKey(tool));
        expect(button.hitTestable(), findsOneWidget);
        expect(
          (Offset.zero & device.size).contains(tester.getCenter(button)),
          isTrue,
        );
      }
      await tester.tap(find.byKey(const Key('tool-ci')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('lane-1')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('tool-review')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('start')));
      await tester.pump(const Duration(milliseconds: 520));
      expect(tester.takeException(), isNull, reason: '${device.id} combat');
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets(
    'capture device QA visual gallery across iOS, Android, Fold, Duo',
    (tester) async {
      final outDir = Directory('docs/visual-evidence/device-qa');
      outDir.createSync(recursive: true);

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

      for (final device in _devices) {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = device.size;
        tester.view.padding = device.padding;
        tester.view.viewPadding = device.padding;
        tester.view.displayFeatures = device.displayFeatures;

        final profile = PlayerProfile()..setTutorialSeen(true);
        final boundaryKey = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: boundaryKey,
            child: ReleaseGuardianApp(profile: profile),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));
        await tester.runAsync(() async {
          final ctx = boundaryKey.currentContext!;
          for (final asset in allGuardianArtAssets) {
            await precacheImage(AssetImage(asset), ctx);
          }
        });
        await tester.pumpAndSettle();

        Future<void> snap(String suffix) async {
          await tester.pump();
          final boundary =
              boundaryKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          await tester.runAsync(() async {
            final image = await boundary.toImage();
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await File('${outDir.path}/${device.id}-$suffix.png')
                .writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }

        if (device.family == 'Foldable' || device.family == 'Dual-Screen') {
          await snap('title');
        }

        // Open battle on Traffic Surge (rich multi-lane threats & recommendations).
        await tester.tap(find.byKey(const Key('choose-stage')));
        await tester.pumpAndSettle();
        if (device.id == 'duo-iphone-fold-hinge' ||
            device.id == 'fold-galaxy-unfolded') {
          await snap('stages');
        }
        await tester.tap(find.byKey(const Key('stage-node-drill')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('open-stage-drill')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('lane-0')));
        await tester.pump();
        for (final tool in ['tool-ci', 'tool-review', 'tool-sandbox']) {
          final button = find.byKey(ValueKey(tool));
          expect(button.hitTestable(), findsOneWidget);
          expect(
            (Offset.zero & device.size).contains(tester.getCenter(button)),
            isTrue,
          );
        }
        await tester.tap(find.byKey(const Key('tool-ci')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('lane-1')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('tool-review')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('start')));
        await tester.pump(const Duration(milliseconds: 520));
        await snap('combat');

        await tester.pumpWidget(const SizedBox.shrink());
        profile.dispose();
      }

      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
      tester.view.resetPadding();
      tester.view.resetViewPadding();
      tester.view.resetDisplayFeatures();
    },
    skip: !Platform.isMacOS || !const bool.fromEnvironment('DEVICE_QA'),
  );
}
