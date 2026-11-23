import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../theme/arena_style.dart';
import '../theme/guardian_theme.dart';
import 'circuit_painter.dart';

/// Uses one animated position for both the card and the beam aimed at it.
class ThreatTrack extends StatelessWidget {
  const ThreatTrack({
    super.key,
    required this.threat,
    required this.position,
    required this.duration,
    this.beamColor,
  });

  static const cardWidth = 96.0;
  final Threat threat;
  final Offset position;
  final Duration duration;
  final Color? beamColor;

  @override
  Widget build(BuildContext context) {
    final card = _ThreatCard(threat: threat);
    final color = beamColor;
    Widget at(Offset offset, Widget child) => Stack(
      children: [
        if (color != null)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: BeamPainter(
                  tint: color,
                  target: offset + const Offset(cardWidth / 2, 19),
                ),
              ),
            ),
          ),
        Positioned(left: offset.dx, top: offset.dy, child: child),
      ],
    );

    return Positioned.fill(
      child: duration == Duration.zero
          ? at(position, card)
          : TweenAnimationBuilder<Offset>(
              duration: duration,
              curve: Curves.easeOut,
              tween: Tween(end: position),
              builder: (context, offset, child) => at(offset, child!),
              child: card,
            ),
    );
  }
}

class _ThreatCard extends StatelessWidget {
  const _ThreatCard({required this.threat});

  final Threat threat;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: '${threat.name} · 체력 ${threat.health}',
    child: Container(
      width: ThreatTrack.cardWidth,
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xff411d3d),
        borderRadius: BorderRadius.circular(
          threat.kind == ThreatKind.configuration
              ? 14
              : threat.kind == ThreatKind.logic
              ? 2
              : 6,
        ),
        border: Border.all(color: threat.tint),
        boxShadow: [
          BoxShadow(color: threat.tint.withValues(alpha: .15), blurRadius: 12),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(threat.icon, color: threat.tint, size: 16),
              const SizedBox(width: 4),
              Text(
                'HP ${threat.health}',
                style: const TextStyle(
                  color: red,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          Text(
            threat.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, height: 1.1, color: ink),
          ),
        ],
      ),
    ),
  );
}
