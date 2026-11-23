import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';

import '../engine/guard_game.dart';
import 'theme/guardian_theme.dart';
import 'widgets/board_chrome.dart';
import 'widgets/campaign_page.dart';
import 'widgets/mission_brief.dart';

enum ResultAction { retry, next }

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key, required this.game, required this.nextStage});

  final GuardGame game;
  final GuardStage? nextStage;

  @override
  Widget build(BuildContext context) {
    final report = game.report!;
    final won = game.phase == GamePhase.won;
    final color = won ? mint : red;
    void retry() => Navigator.pop(context, ResultAction.retry);
    final page = CampaignPage(
      title: '전투 결과',
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: PanelFrame(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    won ? Icons.verified : Icons.gpp_bad,
                    size: 40,
                    color: color,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    won ? '배포 성공' : '방어선 붕괴',
                    style: TextStyle(
                      color: color,
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('${game.stage.title} · ${game.difficulty.label}'),
                  Text(
                    '웨이브 ${game.wave} / ${game.waveCount} · 코어 ${report.integrity} / ${game.maxIntegrity}',
                    style: mutedStyle,
                  ),
                  const SizedBox(height: 4),
                  DefenseReportCard(report: report),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        key: const Key('result-retry'),
                        onPressed: retry,
                        icon: const Icon(Icons.restart_alt),
                        label: const Text('재도전'),
                      ),
                      if (nextStage case final next?)
                        FilledButton.tonal(
                          key: const Key('result-next'),
                          onPressed: () =>
                              Navigator.pop(context, ResultAction.next),
                          child: Text('다음 · ${next.title}'),
                        ),
                      OutlinedButton(
                        key: const Key('result-stages'),
                        onPressed: () {
                          final navigator = Navigator.of(context);
                          navigator.pop();
                          navigator.pop();
                        },
                        child: const Text('스테이지 목록'),
                      ),
                      TextButton(
                        key: const Key('result-home'),
                        onPressed: () => Navigator.popUntil(
                          context,
                          (route) => route.isFirst,
                        ),
                        child: const Text('메인'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyR, includeRepeats: false):
            retry,
      },
      child: Focus(autofocus: true, child: page),
    );
  }
}
