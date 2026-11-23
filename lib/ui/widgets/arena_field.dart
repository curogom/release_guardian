import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../../state/guard_controller.dart';
import 'arena_lane.dart';
import 'battlefield_art.dart';

bool approachingGate(GuardController controller, double frame) =>
    controller.breach && frame < BattlefieldTiming.gateArrival;

int visibleIntegrity(GuardController controller, double frame) =>
    approachingGate(controller, frame)
    ? controller.integrityAtStartOfTick
    : controller.game.integrity;

class ArenaField extends StatelessWidget {
  const ArenaField({
    super.key,
    required this.controller,
    required this.frame,
    required this.animate,
  });

  final GuardController controller;
  final Animation<double> frame;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final laneHeight = math.max(
      112.0,
      100 + MediaQuery.textScalerOf(context).scale(12),
    );
    final compact = MediaQuery.sizeOf(context).width < 830;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Row(
        children: [
          Expanded(
            child: AnimatedBuilder(
              animation: frame,
              builder: (context, _) => Column(
                children: [
                  for (var lane = 0; lane < GuardGame.laneCount; lane++)
                    SizedBox(
                      height: laneHeight,
                      child: ArenaLane(
                        controller: controller,
                        lane: lane,
                        frame: frame.value,
                        animate: animate,
                      ),
                    ),
                ],
              ),
            ),
          ),
          AnimatedBuilder(
            animation: frame,
            builder: (context, _) {
              final integrity = visibleIntegrity(controller, frame.value);
              return Semantics(
                label:
                    '릴리스 본부 · 무결성 $integrity / ${controller.game.maxIntegrity}',
                child: RepaintBoundary(
                  key: const Key('release-headquarters'),
                  child: CustomPaint(
                    size: Size(
                      compact ? 60 : 104,
                      laneHeight * GuardGame.laneCount,
                    ),
                    painter: HeadquartersPainter(
                      laneHeight: laneHeight,
                      integrity: integrity,
                      maxIntegrity: controller.game.maxIntegrity,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
