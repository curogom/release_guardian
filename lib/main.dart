import 'package:material_ui/material_ui.dart';

import 'ui/game_screen.dart';
import 'ui/theme/guardian_theme.dart';

void main() => runApp(const ReleaseGuardianApp());

class ReleaseGuardianApp extends StatelessWidget {
  const ReleaseGuardianApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: '릴리스 가디언',
    theme: guardianTheme(),
    home: const GameScreen(),
  );
}
