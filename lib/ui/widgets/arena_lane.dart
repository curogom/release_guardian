import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../state/guard_controller.dart';
import '../theme/arena_style.dart';
import '../theme/guardian_theme.dart';
import 'circuit_painter.dart';
import 'threat_track.dart';

class ArenaLane extends StatelessWidget {
  const ArenaLane({super.key, required this.controller, required this.lane});
  final GuardController controller;
  final int lane;

  @override
  Widget build(BuildContext context) {
    final dangers = controller.game.threats
        .where((t) => t.lane == lane)
        .toList();
    final threatStride = 42.0 * MediaQuery.textScalerOf(context).scale(12) / 12;
    final tools = controller.game.defenses
        .where((d) => d.lane == lane)
        .toList();
    final tint = tools.isEmpty
        ? controller.selected.tint
        : tools.first.tool.tint;
    final calm =
        controller.reduceMotion || MediaQuery.disableAnimationsOf(context);
    final shotColors = {
      if (!calm && !controller.paused && !controller.finished)
        for (final shot in controller.shots)
          if (shot.lane == lane && !shot.killed) shot.threatId: shot.tool.tint,
    };
    return Semantics(
      label: '${laneNames[lane]} 방어 경로',
      hint: '선택한 ${controller.selected.title} 배치',
      child: Material(
        color: const Color(0xff0b1728),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: controller.breach ? red : tint.withValues(alpha: .4),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('lane-$lane'),
          onTap: controller.finished ? null : () => controller.deploy(lane),
          child: SizedBox(
            height: math.max(112, 28 + 2 * threatStride),
            child: LayoutBuilder(
              builder: (context, c) => Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      key: Key('circuit-$lane'),
                      painter: CircuitPainter(
                        tint: tint,
                        occupied: tools.isNotEmpty,
                        breach: controller.breach,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 10,
                    top: 8,
                    child: Text(
                      laneNames[lane],
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Positioned(
                    right: 10,
                    top: 8,
                    child: Text(
                      dangers.isEmpty ? 'CLEAR' : '위협 ${dangers.length}',
                      style: TextStyle(
                        fontSize: 10,
                        color: dangers.isEmpty ? muted : red,
                      ),
                    ),
                  ),
                  Positioned(
                    right: CircuitPainter.slotRight - 15,
                    top: CircuitPainter.slotCenterY - 15,
                    child: Icon(
                      tools.isEmpty
                          ? Icons.add_circle_outline
                          : tools.first.tool.icon,
                      color: tint,
                      size: 30,
                    ),
                  ),
                  Positioned(
                    right: CircuitPainter.slotRight - 28,
                    top:
                        CircuitPainter.slotCenterY +
                        CircuitPainter.slotHaloRadius +
                        4,
                    width: 56,
                    child: Text(
                      key: Key('defense-label-$lane'),
                      tools.isEmpty ? '배치' : tools.first.tool.title,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: tint,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Positioned(
                    right: 4,
                    top: 78,
                    child: Text(
                      '릴리스',
                      style: TextStyle(fontSize: 9, color: mint),
                    ),
                  ),
                  for (var i = 0; i < dangers.length; i++)
                    ThreatTrack(
                      key: ObjectKey(dangers[i]),
                      threat: dangers[i],
                      position: Offset(
                        10 +
                            math.max(0.0, c.maxWidth - 200) *
                                dangers[i].progress,
                        26 + (i % 2) * threatStride,
                      ),
                      duration: Duration(
                        milliseconds: calm || controller.paused ? 0 : 320,
                      ),
                      beamColor: shotColors[dangers[i].id],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
