import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../theme/guardian_theme.dart';

extension DifficultyLabel on GuardDifficulty {
  String get label => this == GuardDifficulty.standard ? '표준' : '하드코어';
}

class CampaignPage extends StatelessWidget {
  const CampaignPage({super.key, required this.child, this.title});

  final Widget child;
  final String? title;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: title == null ? null : AppBar(title: Text(title!)),
    body: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff143443), canvasColor, canvasColor],
          stops: [0, .5, 1],
        ),
      ),
      child: SafeArea(
        child: SizedBox.expand(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 24, 18, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1040),
                child: SizedBox(width: double.infinity, child: child),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
