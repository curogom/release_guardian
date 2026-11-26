import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../theme/arena_style.dart';
import '../theme/guardian_theme.dart';
import 'launch_map.dart';

const wideBattlefieldAsset = 'assets/art/battlefield-map-wide.webp';
const portraitBattlefieldAsset = 'assets/art/battlefield-map-portrait.webp';
const coreCapsuleAsset = 'assets/art/sprites/core-capsule.webp';

String turretSpriteAsset(GuardTool tool) =>
    'assets/art/sprites/turret-${tool.name}.webp';

String villainSpriteAsset(Villain villain) =>
    'assets/art/sprites/villain-${villain.name}.webp';

List<String> get allGuardianArtAssets => [
  'assets/art/launch-campus.webp',
  'assets/art/campus-ground.webp',
  'assets/art/villain-concepts.webp',
  wideBattlefieldAsset,
  portraitBattlefieldAsset,
  coreCapsuleAsset,
  for (final tool in GuardTool.values) turretSpriteAsset(tool),
  for (final villain in Villain.values) villainSpriteAsset(villain),
];

/// Renders a 3D toy turret sprite with aim flip, recoil, and Lv.2/3 upgrade rings,
/// or a crisp translucent placement ring over the painted empty stone socket.
class TurretSprite extends StatelessWidget {
  const TurretSprite({
    super.key,
    required this.tool,
    required this.selected,
    this.size = 54,
    this.aim,
    this.level = 1,
    this.recoil = 0,
    this.showPadPrompt = true,
    this.recommended = false,
  });

  final GuardTool? tool;
  final GuardTool selected;
  final double size;
  final Offset? aim;
  final int level;
  final double recoil;
  final bool showPadPrompt;
  final bool recommended;

  @override
  Widget build(BuildContext context) {
    final activeTool = tool;
    if (activeTool == null) {
      if (!showPadPrompt) return SizedBox.square(dimension: size);
      final ringColor = recommended ? const Color(0xffffd166) : selected.tint;
      return SizedBox.square(
        dimension: size,
        child: Align(
          alignment: const Alignment(0, .32),
          child: Container(
            width: size * (recommended ? .78 : .66),
            height: size * (recommended ? .46 : .40),
            decoration: BoxDecoration(
              color: ringColor.withValues(alpha: recommended ? .34 : .22),
              borderRadius: BorderRadius.circular(size),
              border: Border.all(
                color: recommended
                    ? const Color(0xfffff2a6)
                    : Colors.white.withValues(alpha: .88),
                width: recommended ? 2.4 : 1.6,
              ),
              boxShadow: [
                BoxShadow(
                  color: ringColor.withValues(alpha: recommended ? .62 : .30),
                  blurRadius: recommended ? 12 : 6,
                ),
              ],
            ),
            child: Center(
              child: Icon(
                recommended ? Icons.add_circle : Icons.add,
                size: size * .32,
                color: const Color(0xfff9fff6),
              ),
            ),
          ),
        ),
      );
    }

    final flipX = aim != null && aim!.dx > 0;
    final kick = recoil > 0 && aim != null && aim!.distance > 1
        ? -(aim! / aim!.distance) * (recoil * 3.2)
        : Offset.zero;
    final tint = activeTool.tint;

    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          if (level >= 2)
            Positioned(
              bottom: size * .04,
              child: Container(
                width: size * (level >= 3 ? .96 : .86),
                height: size * (level >= 3 ? .46 : .40),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(size),
                  border: Border.all(
                    color: level >= 3
                        ? const Color(0xffffd166)
                        : tint.withValues(alpha: .85),
                    width: level >= 3 ? 2.4 : 1.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (level >= 3 ? const Color(0xffffd166) : tint)
                          .withValues(alpha: .42),
                      blurRadius: level >= 3 ? 9 : 6,
                    ),
                  ],
                ),
              ),
            ),
          Transform.translate(
            offset: kick,
            child: Transform.scale(
              scale: 1 + (level - 1) * .06,
              child: Transform.flip(
                flipX: flipX,
                child: Image.asset(
                  turretSpriteAsset(activeTool),
                  width: size,
                  height: size,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          ),
          if (level >= 2)
            Positioned(
              top: -2,
              right: -2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: level >= 3
                      ? const Color(0xffffd166)
                      : const Color(0xffeff7ee),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: const Color(0xff233a33),
                    width: 1,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Text(
                    '★' * level,
                    style: TextStyle(
                      color: const Color(0xff233a33),
                      fontSize: math.max(7.5, size * .14),
                      height: 1.15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Renders one of the 12 3D clay/toy villain sprites with hit flash or codex silhouette.
class VillainSprite extends StatelessWidget {
  const VillainSprite({
    super.key,
    required this.villain,
    required this.size,
    this.hit = false,
    this.mirror = false,
    this.silhouette = false,
  });

  final Villain villain;
  final double size;
  final bool hit;
  final bool mirror;
  final bool silhouette;

  @override
  Widget build(BuildContext context) {
    Widget image = Image.asset(
      villainSpriteAsset(villain),
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
    if (mirror) {
      image = Transform.flip(flipX: true, child: image);
    }
    if (silhouette) {
      return ColorFiltered(
        colorFilter: const ColorFilter.mode(muted, BlendMode.srcIn),
        child: image,
      );
    }
    if (hit) {
      return ColorFiltered(
        colorFilter: ColorFilter.mode(
          Colors.white.withValues(alpha: .72),
          BlendMode.srcATop,
        ),
        child: image,
      );
    }
    return image;
  }
}

/// Renders the central 3D glass Release Core rocket capsule sprite plus a sleek
/// integrity gauge overlay on the stone pedestal.
class CoreCapsuleSprite extends StatelessWidget {
  const CoreCapsuleSprite({
    super.key,
    required this.integrity,
    required this.maxIntegrity,
  });

  final int integrity;
  final int maxIntegrity;

  @override
  Widget build(BuildContext context) {
    final damaged = integrity <= 2;
    Widget capsule = Image.asset(
      coreCapsuleAsset,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
    if (integrity == 0) {
      capsule = ColorFiltered(
        colorFilter: ColorFilter.mode(
          const Color(0xffc9485b).withValues(alpha: .42),
          BlendMode.srcATop,
        ),
        child: capsule,
      );
    } else if (damaged) {
      capsule = ColorFiltered(
        colorFilter: ColorFilter.mode(
          const Color(0xffff9b54).withValues(alpha: .28),
          BlendMode.srcATop,
        ),
        child: capsule,
      );
    }
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: capsule,
        ),
        CustomPaint(
          painter: LaunchCapsulePainter(
            integrity: integrity,
            maxIntegrity: maxIntegrity,
          ),
        ),
      ],
    );
  }
}
