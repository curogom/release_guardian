import 'package:material_ui/material_ui.dart';

import '../engine/guard_game.dart';
import '../state/guard_controller.dart';
import 'theme/guardian_theme.dart';
import 'widgets/arena_field.dart';
import 'widgets/battlefield_art.dart';
import 'widgets/board_chrome.dart';
import 'widgets/game_board.dart';
import 'widgets/game_controls.dart';
import 'widgets/game_hud.dart';
import 'widgets/mission_controls.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.initialStage});

  final GuardStage initialStage;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late final controller = GuardController(stage: widget.initialStage);
  late final _frame = AnimationController(
    vsync: this,
    duration: BattlefieldTiming.frameDuration,
    value: 1,
  );
  int _lastTick = 0;
  bool _motionDisabled = false;

  bool get _animate =>
      !_motionDisabled &&
      !controller.reduceMotion &&
      !controller.paused &&
      controller.game.phase == GamePhase.playing;

  @override
  void initState() {
    super.initState();
    controller.addListener(_updatePlayback);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motionDisabled = MediaQuery.disableAnimationsOf(context);
    if (!_animate) _frame.value = 1;
  }

  void _updatePlayback() {
    final tick = controller.game.tick;
    if (!_animate) {
      _frame.value = 1;
    } else if (_lastTick != tick) {
      _frame.forward(from: 0);
    }
    _lastTick = tick;
  }

  @override
  void dispose() {
    controller.removeListener(_updatePlayback);
    controller.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Scaffold(
        bottomNavigationBar: MediaQuery.sizeOf(context).width < 830
            ? QuickControls(controller: controller, frame: _frame)
            : null,
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xff143443), canvasColor, canvasColor],
              stops: [0, .49, 1],
            ),
          ),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 830;
                final padding = constraints.maxWidth >= 1000 ? 28.0 : 14.0;
                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    padding,
                    wide ? 26 : 14,
                    padding,
                    24,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1110),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          BoardHeader(
                            actions: MissionActions(
                              controller: controller,
                              compact: !wide,
                            ),
                          ),
                          SizedBox(height: wide ? 14 : 10),
                          AnimatedBuilder(
                            animation: _frame,
                            builder: (context, _) => GameHud(
                              game: controller.game,
                              integrity: visibleIntegrity(
                                controller,
                                _frame.value,
                              ),
                            ),
                          ),
                          SizedBox(height: wide ? 14 : 10),
                          if (wide)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 68, child: _board()),
                                const SizedBox(width: 12),
                                Expanded(
                                  flex: 32,
                                  child: DesktopControls(
                                    controller: controller,
                                  ),
                                ),
                              ],
                            )
                          else ...[
                            _board(compact: true),
                            const SizedBox(height: 42),
                            Text(
                              '장비 선택 → 레인 터치 · 길별 강화와 철거는 전술 관리에서 할 수 있습니다.',
                              style: mutedStyle,
                            ),
                          ],
                          const SizedBox(height: 12),
                          const Text(
                            '릴리스 훈련용 게임입니다. 실제 저장소, 시스템 또는 배포 서비스에 연결되지 않습니다.',
                            style: TextStyle(color: muted, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _board({bool compact = false}) => GameBoard(
    controller: controller,
    frame: _frame,
    animate: _animate,
    compact: compact,
  );
}
