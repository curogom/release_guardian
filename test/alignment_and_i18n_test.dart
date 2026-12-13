import 'package:release_guardian/ui/widgets/tactical_kit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:release_guardian/game.dart';
import 'package:release_guardian/l10n/app_strings.dart';
import 'package:release_guardian/main.dart';
import 'package:release_guardian/state/player_profile.dart';
import 'package:release_guardian/ui/widgets/guardian_sprites.dart';
import 'package:release_guardian/ui/widgets/launch_map.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemoryPrefs extends Fake implements SharedPreferencesAsync {
  final _store = <String, String>{};

  @override
  Future<String?> getString(String key) async => _store[key];

  @override
  Future<void> setString(String key, String value) async {
    _store[key] = value;
  }
}

Finder _key(String name) => find.byKey(ValueKey(name));

void main() {
  test('collapsed board paths recover when the mobile board opens', () {
    for (final size in [Size.zero, const Size(360, 0), const Size(0, 616)]) {
      final map = LaunchMap(size);
      for (final route in map.routes) {
        for (var entry = 0; entry < route.entrances.length; entry++) {
          expect(map.actorGround(route, entry, .5), size.center(Offset.zero));
        }
      }
    }
    final board = LaunchMap(const Size(348, 616));
    for (final route in board.routes) {
      for (var entry = 0; entry < route.entrances.length; entry++) {
        expect(route.point(entry, .5), isNot(route.entrances[entry]));
      }
    }
  });

  test('LaunchMap scales linearly on widescreen web and keeps all portals inside bounds', () {
    for (final size in [
      const Size(1280, 740),
      const Size(1440, 760),
      const Size(1920, 920),
      const Size(2560, 1200),
      const Size(360, 620),
    ]) {
      final map = LaunchMap(size);
      final bounds = Offset.zero & size;
      expect(
        map.turretSize,
        closeTo((map.portrait ? 96.0 : 84.0) * map.mapScale, .01),
      );
      expect(
        map.coreRadius,
        closeTo((map.portrait ? 114.0 : 82.0) * map.mapScale, .01),
      );
      for (final route in map.routes) {
        expect(
          bounds.contains(route.socket),
          isTrue,
          reason: 'socket in $size',
        );
        for (final entrance in route.entrances) {
          expect(
            bounds.contains(entrance),
            isTrue,
            reason: 'entrance in $size',
          );
        }
      }
    }
    // Widescreen web must scale larger than 1280px desktop instead of clamping at 72px.
    final hd = LaunchMap(const Size(1280, 740));
    final fhd = LaunchMap(const Size(1920, 920));
    expect(fhd.turretSize, greaterThan(hd.turretSize));
    expect(fhd.coreRadius, greaterThan(hd.coreRadius));
  });

  testWidgets(
    'portal 3D bug preview and smart socket recommendations guide placement',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 900);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const ReleaseGuardianApp(initialStage: GuardStage.trafficSurge),
      );
      await tester.pump();

      // Portal incoming badge renders a real 3D VillainSprite preview before Wave 1 starts.
      final incoming = _key('incoming-0');
      expect(incoming, findsOneWidget);
      expect(
        find.descendant(of: incoming, matching: find.byType(VillainSprite)),
        findsOneWidget,
      );

      expect(_key('tool-ci'), findsNothing);
      for (final (lane, key) in [
        'tool-ci',
        'tool-review',
        'tool-sandbox',
      ].indexed) {
        await tester.tap(_key('lane-$lane'));
        await tester.pump();
        expect(tester.widget<TacticalButton>(_key(key)).selected, isTrue);
        expect(find.textContaining('추천 ✓'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'language toggles cleanly between Korean and English on Title, Settings, and Battle',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1280, 860);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      final profile = PlayerProfile()..setTutorialSeen(true);
      addTearDown(profile.dispose);

      await tester.pumpWidget(ReleaseGuardianApp(profile: profile));
      await tester.pumpAndSettle();

      expect(find.text('릴리스 가디언'), findsOneWidget);
      expect(find.text('출격하기'), findsOneWidget);

      // Switch to English via the title bar language toggle.
      await tester.tap(_key('title-locale'));
      await tester.pumpAndSettle();

      expect(profile.locale, AppLocale.en);
      expect(find.text('Release Guardian'), findsOneWidget);
      expect(find.text('Play Now'), findsOneWidget);
      expect(find.text('Stages'), findsOneWidget);
      expect(find.text('Bug Codex'), findsOneWidget);

      // Enter battle and verify localized HUD, recommendations, and controls.
      await tester.tap(_key('quick-sortie'));
      await tester.pumpAndSettle();
      expect(find.text('Start'), findsOneWidget);
      await tester.tap(_key('lane-0'));
      await tester.pump();
      expect(find.textContaining('MATCH ✓'), findsOneWidget);
      await tester.tap(_key('battle-menu'));
      await tester.pump();

      // Open Settings and switch back to Korean.
      await tester.tap(_key('battle-settings'));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsOneWidget);
      await tester.tap(_key('locale-ko'));
      await tester.pumpAndSettle();
      expect(profile.locale, AppLocale.ko);
      expect(find.text('설정'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test('PlayerProfile persists and restores locale preference', () async {
    final store = _MemoryPrefs();
    final profile = await PlayerProfile.load(store);
    addTearDown(profile.dispose);
    expect(profile.locale, AppLocale.ko);
    profile.setLocale(AppLocale.en);
    await profile.flush();

    final restored = await PlayerProfile.load(store);
    addTearDown(restored.dispose);
    expect(restored.locale, AppLocale.en);
  });
}
