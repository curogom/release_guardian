import 'package:material_ui/material_ui.dart';

import '../state/guard_controller.dart';
import 'theme/guardian_theme.dart';
import 'widgets/board_chrome.dart';
import 'widgets/game_board.dart';
import 'widgets/game_controls.dart';
import 'widgets/game_hud.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final controller = GuardController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Scaffold(
        bottomNavigationBar: MediaQuery.sizeOf(context).width < 830
            ? QuickControls(controller: controller)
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
                          const BoardHeader(),
                          SizedBox(height: wide ? 14 : 10),
                          GameHud(game: controller.game),
                          SizedBox(height: wide ? 14 : 10),
                          if (wide)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 68,
                                  child: GameBoard(controller: controller),
                                ),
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
                            GameBoard(controller: controller, compact: true),
                            const SizedBox(height: 32),
                            Text(
                              '장비 선택 → 레인 터치 · 교체 시에도 크레딧을 사용합니다.',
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
}
