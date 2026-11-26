import 'dart:math' as math;
import 'dart:ui' show FontFeature, ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../theme/guardian_theme.dart';

const tacticalNumbers = [FontFeature.tabularFigures()];
const tacticalAccent = mint;
const tacticalSurface = panel;
const tacticalEdge = edge;

enum TacticalTone { primary, tactical, danger, ghost }

class TacticalPanel extends StatelessWidget {
  const TacticalPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.accent = tacticalAccent,
    this.selected = false,
    this.cut = 10,
    this.surface = tacticalSurface,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color accent;
  final Color surface;
  final bool selected;
  final double cut;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _PanelPainter(accent, surface, selected, cut),
    child: Padding(padding: padding, child: child),
  );
}

class _PanelPainter extends CustomPainter {
  const _PanelPainter(this.accent, this.surface, this.selected, this.cut);
  final Color accent;
  final Color surface;
  final bool selected;
  final double cut;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(.7);
    if (rect.isEmpty) return;
    final round = RRect.fromRectAndRadius(
      rect,
      Radius.circular(math.min(cut + 5, rect.shortestSide / 3)),
    );
    final path = Path()..addRRect(round);
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(surface, accent, .06)!, surface],
        ).createShader(rect),
    );
    if (selected) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = accent.withValues(alpha: .24),
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = selected ? accent : tacticalEdge,
    );
    final glint = Paint()
      ..color = accent.withValues(alpha: selected ? .9 : .32);
    canvas.drawLine(
      Offset(rect.left + cut, rect.top + 1),
      Offset(rect.left + rect.width * .47, rect.top + 1),
      glint,
    );
    canvas.drawLine(
      Offset(rect.right - cut - 12, rect.bottom),
      Offset(rect.right - cut, rect.bottom),
      glint,
    );
  }

  @override
  bool shouldRepaint(_PanelPainter oldDelegate) =>
      accent != oldDelegate.accent ||
      surface != oldDelegate.surface ||
      selected != oldDelegate.selected ||
      cut != oldDelegate.cut;
}

class TacticalButton extends StatefulWidget {
  const TacticalButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.tone = TacticalTone.tactical,
    this.accent = tacticalAccent,
    this.selected = false,
    this.tooltip,
    this.padding = const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
  });

  final VoidCallback? onPressed;
  final Widget child;
  final TacticalTone tone;
  final Color accent;
  final bool selected;
  final String? tooltip;
  final EdgeInsetsGeometry padding;

  @override
  State<TacticalButton> createState() => _TacticalButtonState();
}

class _TacticalButtonState extends State<TacticalButton> {
  bool _pressed = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final accent = widget.tone == TacticalTone.danger ? red : widget.accent;
    final primary = widget.tone == TacticalTone.primary && enabled;
    final active =
        enabled && (widget.selected || primary || _focused || _pressed);
    final surface = switch (widget.tone) {
      TacticalTone.primary when enabled => accent,
      TacticalTone.ghost => const Color(0xfff3f6e6),
      _ => tacticalSurface,
    };
    final foreground = !enabled
        ? muted.withValues(alpha: .68)
        : primary
        ? Colors.white
        : widget.selected
        ? accent
        : ink;
    final button = Semantics(
      button: true,
      enabled: enabled,
      selected: widget.selected ? true : null,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: widget.onPressed,
          onHighlightChanged: (value) => setState(() => _pressed = value),
          onFocusChange: (value) => setState(() => _focused = value),
          splashFactory: NoSplash.splashFactory,
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            child: Transform.translate(
              offset: Offset(0, _pressed && enabled ? 1.5 : 0),
              child: TacticalPanel(
                padding: widget.padding,
                cut: 7,
                accent: accent,
                selected: active,
                surface: surface,
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: IconTheme.merge(
                    data: IconThemeData(color: foreground, size: 18),
                    child: DefaultTextStyle(
                      style: TextStyle(
                        color: foreground,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        fontFeatures: tacticalNumbers,
                        fontFamily: 'Guardian KR',
                        fontFamilyFallback: const [
                          'Apple SD Gothic Neo',
                          'Noto Sans KR',
                          'sans-serif',
                        ],
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                      child: widget.child,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return widget.tooltip == null
        ? button
        : Tooltip(message: widget.tooltip!, child: button);
  }
}

class TacticalSegmentBar extends StatelessWidget {
  const TacticalSegmentBar({
    super.key,
    required this.value,
    required this.total,
    this.accent = tacticalAccent,
    this.reduced = false,
  });

  final int value;
  final int total;
  final Color accent;
  final bool reduced;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 4,
    child: Row(
      children: [
        for (var i = 0; i < total; i++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i == total - 1 ? 0 : 2),
              child: AnimatedContainer(
                duration: reduced
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                decoration: BoxDecoration(
                  color: i < value ? accent : tacticalEdge,
                  boxShadow: i < value
                      ? [
                          BoxShadow(
                            color: accent.withValues(alpha: .36),
                            blurRadius: 4,
                          ),
                        ]
                      : const [],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class TacticalOverlayModal extends StatelessWidget {
  const TacticalOverlayModal({
    super.key,
    required this.title,
    required this.child,
    this.footer,
  });
  final String title;
  final Widget child;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Colors.transparent,
    insetPadding: const EdgeInsets.all(14),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 470),
        child: TacticalPanel(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: ink,
                      ),
                    ),
                  ),
                  TacticalButton(
                    tooltip: GuardianLocale.of(context).closeLabel,
                    onPressed: () => Navigator.pop(context),
                    tone: TacticalTone.ghost,
                    child: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Flexible(child: SingleChildScrollView(child: child)),
              if (footer != null) ...[const SizedBox(height: 10), footer!],
            ],
          ),
        ),
      ),
    ),
  );
}

class LaunchBackdrop extends StatelessWidget {
  const LaunchBackdrop({
    super.key,
    required this.child,
    this.accent = tacticalAccent,
  });

  final Widget child;
  final Color accent;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: RadialGradient(
        center: const Alignment(.45, -.35),
        radius: 1.12,
        colors: [
          Color.lerp(const Color(0xffe5f2cc), accent, .07)!,
          canvasColor,
        ],
      ),
    ),
    child: child,
  );
}

class TacticalToggle extends StatelessWidget {
  const TacticalToggle({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
  });
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    toggled: value,
    child: TacticalButton(
      onPressed: () => onChanged(!value),
      selected: value,
      child: Row(
        children: [
          Expanded(child: Text(title)),
          Icon(
            value ? Icons.check_box_outlined : Icons.check_box_outline_blank,
            color: value ? tacticalAccent : muted,
          ),
        ],
      ),
    ),
  );
}

class TacticalSlider extends StatelessWidget {
  const TacticalSlider({
    super.key,
    required this.sliderKey,
    required this.title,
    required this.value,
    required this.onChanged,
  });
  final Key sliderKey;
  final String title;
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        '$title ${(value * 100).round()}%',
        style: const TextStyle(
          color: muted,
          fontSize: 11,
          fontFeatures: tacticalNumbers,
        ),
      ),
      Semantics(
        label: title,
        child: SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 5,
            activeTrackColor: tacticalAccent,
            inactiveTrackColor: tacticalEdge,
            thumbColor: ink,
            thumbShape: const _TacticalThumb(),
            overlayColor: tacticalAccent.withValues(alpha: .15),
          ),
          child: Slider(key: sliderKey, value: value, onChanged: onChanged),
        ),
      ),
    ],
  );
}

class _TacticalThumb extends SliderComponentShape {
  const _TacticalThumb();

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(16, 16);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final diamond = Path()
      ..moveTo(center.dx, center.dy - 7)
      ..lineTo(center.dx + 7, center.dy)
      ..lineTo(center.dx, center.dy + 7)
      ..lineTo(center.dx - 7, center.dy)
      ..close();
    context.canvas.drawPath(
      diamond,
      Paint()..color = sliderTheme.thumbColor ?? ink,
    );
    context.canvas.drawCircle(center, 2, Paint()..color = tacticalSurface);
  }
}
