import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../theme/guardian_theme.dart';
import 'board_chrome.dart';

class GameHud extends StatelessWidget {
  const GameHud({super.key, required this.game, required this.integrity});
  final GuardGame game;
  final int integrity;

  @override
  Widget build(BuildContext context) {
    final wave = game.wave.clamp(1, 3).toInt();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        HudMeter(
          key: const Key('wave'),
          label: '웨이브 $wave / 3',
          value: GuardGame.waveTitles[wave - 1],
          color: mint,
          icon: Icons.waves,
        ),
        HudMeter(
          key: const Key('integrity'),
          label: '코어 무결성',
          value: '$integrity',
          color: integrity <= 2 ? red : ink,
          icon: Icons.favorite_border,
        ),
        HudMeter(
          key: const Key('credits'),
          label: '크레딧',
          value: '${game.credits}',
          color: amber,
          icon: Icons.bolt_outlined,
        ),
      ],
    );
  }
}
