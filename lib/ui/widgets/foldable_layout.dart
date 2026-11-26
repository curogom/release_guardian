import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:material_ui/material_ui.dart';

enum FoldableMode { standard, verticalDualScreen, horizontalTabletop }

/// Resolved pane geometry for foldable and dual-screen form factors
/// (e.g. iPhone Duo / dual-screen hinge, Galaxy Z Fold Flex tabletop mode).
class FoldableMetrics {
  const FoldableMetrics._({
    required this.mode,
    this.hinge,
    this.firstExtent = 0,
    this.hingeGap = 0,
    this.secondExtent = 0,
  });

  static const standard = FoldableMetrics._(mode: FoldableMode.standard);

  final FoldableMode mode;
  final Rect? hinge;

  /// Width of left pane (for [FoldableMode.verticalDualScreen]) or height of top
  /// pane (for [FoldableMode.horizontalTabletop]) inside the [SafeArea].
  final double firstExtent;

  /// Physical bezel / fold gap between panes inside the [SafeArea].
  final double hingeGap;

  /// Width of right pane or height of bottom pane inside the [SafeArea].
  final double secondExtent;

  bool get isDualScreen => mode == FoldableMode.verticalDualScreen;
  bool get isTabletop => mode == FoldableMode.horizontalTabletop;
  bool get isSplit => mode != FoldableMode.standard;

  static FoldableMetrics resolve(
    BuildContext context, {
    required Size safeSize,
    EdgeInsets safeOffset = EdgeInsets.zero,
  }) {
    final mq = MediaQuery.of(context);
    final features = mq.displayFeatures;
    if (features.isEmpty) return standard;

    final screen = mq.size;
    final consumedLeft = safeOffset.left;
    final consumedTop = safeOffset.top;

    for (final feature in features) {
      if (!_splitsLayout(feature)) continue;
      final b = feature.bounds;
      final vertical = b.height >= b.width;
      if (vertical) {
        final left = (b.left - consumedLeft).clamp(0.0, safeSize.width);
        final right = (b.right - consumedLeft).clamp(left, safeSize.width);
        final second = (safeSize.width - right).clamp(0.0, safeSize.width);
        if (left >= 220 && second >= 220) {
          return FoldableMetrics._(
            mode: FoldableMode.verticalDualScreen,
            hinge: b,
            firstExtent: left,
            hingeGap: (right - left).clamp(0.0, screen.width),
            secondExtent: second,
          );
        }
      } else {
        final top = (b.top - consumedTop).clamp(0.0, safeSize.height);
        final bottom = (b.bottom - consumedTop).clamp(top, safeSize.height);
        final second = (safeSize.height - bottom).clamp(0.0, safeSize.height);
        if (top >= 200 && second >= 180) {
          return FoldableMetrics._(
            mode: FoldableMode.horizontalTabletop,
            hinge: b,
            firstExtent: top,
            hingeGap: (bottom - top).clamp(0.0, screen.height),
            secondExtent: second,
          );
        }
      }
    }
    return standard;
  }

  static bool _splitsLayout(DisplayFeature feature) {
    if (feature.type == DisplayFeatureType.hinge) return true;
    if (feature.type == DisplayFeatureType.fold &&
        feature.state == DisplayFeatureState.postureHalfOpened) {
      return true;
    }
    return false;
  }
}
