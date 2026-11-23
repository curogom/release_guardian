import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../../state/guard_controller.dart';
import '../theme/arena_style.dart';
import '../theme/guardian_theme.dart';
import 'circuit_painter.dart';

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
                      painter: CircuitPainter(
                        tint: tint,
                        occupied: tools.isNotEmpty,
                        breach: controller.breach,
                        shots: calm || controller.finished
                            ? []
                            : controller.shots
                                  .where((s) => s.lane == lane && !s.killed)
                                  .expand(
                                    (s) => dangers
                                        .where((t) => t.id == s.threatId)
                                        .map((t) => t.progress),
                                  )
                                  .toList(),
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
                    right: 44,
                    top: 42,
                    child: Column(
                      children: [
                        Icon(
                          tools.isEmpty
                              ? Icons.add_circle_outline
                              : tools.first.tool.icon,
                          color: tint,
                          size: 30,
                        ),
                        Text(
                          tools.isEmpty ? '배치' : tools.first.tool.title,
                          style: TextStyle(
                            color: tint,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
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
                    AnimatedPositioned(
                      key: ObjectKey(dangers[i]),
                      duration: Duration(
                        milliseconds: calm || controller.paused ? 0 : 320,
                      ),
                      curve: Curves.easeOut,
                      left:
                          10 +
                          (c.maxWidth - 200).clamp(0, double.infinity) *
                              dangers[i].progress,
                      top: 26 + (i % 2) * threatStride,
                      child: Tooltip(
                        message: '${dangers[i].name} · 체력 ${dangers[i].health}',
                        child: Container(
                          width: 96,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xff411d3d),
                            borderRadius: BorderRadius.circular(
                              dangers[i].kind == ThreatKind.configuration
                                  ? 14
                                  : dangers[i].kind == ThreatKind.logic
                                  ? 2
                                  : 6,
                            ),
                            border: Border.all(color: dangers[i].tint),
                            boxShadow: [
                              BoxShadow(
                                color: dangers[i].tint.withValues(alpha: .15),
                                blurRadius: 12,
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    dangers[i].icon,
                                    color: dangers[i].tint,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'HP ${dangers[i].health}',
                                    style: const TextStyle(
                                      color: red,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                dangers[i].displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.1,
                                  color: ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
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
