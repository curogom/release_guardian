import 'package:material_ui/material_ui.dart';

import '../audio/game_audio.dart';
import '../engine/guard_game.dart';
import '../state/player_profile.dart';
import 'game_screen.dart';
import 'theme/arena_style.dart';
import 'theme/guardian_theme.dart';
import 'widgets/board_chrome.dart';
import 'widgets/campaign_page.dart';
import 'widgets/player_settings.dart';

class TitleScreen extends StatelessWidget {
  const TitleScreen({super.key, required this.profile, required this.audio});

  final PlayerProfile profile;
  final GameAudio audio;

  @override
  Widget build(BuildContext context) => CampaignPage(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 770;
        final intro = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Overline('RELEASE GUARDIAN'),
            const SizedBox(height: 12),
            Text(
              '릴리스 가디언',
              style: TextStyle(
                color: ink,
                fontSize: wide ? 59 : 40,
                height: 1.12,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              '배포 직전, 그럴듯한 오류가 몰려온다.\n세 길에 포탑을 배치해 릴리스 본부를 지키세요.',
              style: TextStyle(color: muted, fontSize: 16, height: 1.5),
            ),
            const SizedBox(height: 27),
            FilledButton.icon(
              key: const Key('choose-stage'),
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      StageScreen(profile: profile, audio: audio),
                ),
              ),
              icon: const Icon(Icons.map_outlined),
              label: const Text('스테이지 선택'),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                OutlinedButton.icon(
                  onPressed: () => showCodex(context),
                  icon: const Icon(Icons.menu_book_outlined),
                  label: const Text('상성 도감'),
                ),
                OutlinedButton.icon(
                  key: const Key('player-settings'),
                  onPressed: () => showPlayerSettings(context, profile, audio),
                  icon: const Icon(Icons.settings_outlined),
                  label: const Text('설정'),
                ),
              ],
            ),
          ],
        );
        const emblem = _SignalEmblem();
        return Padding(
          padding: EdgeInsets.symmetric(vertical: wide ? 112 : 32),
          child: wide
              ? Row(
                  children: [
                    Expanded(flex: 5, child: intro),
                    const SizedBox(width: 38),
                    const Expanded(flex: 4, child: emblem),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [intro, const SizedBox(height: 28), emblem],
                ),
        );
      },
    ),
  );
}

class _SignalEmblem extends StatelessWidget {
  const _SignalEmblem();

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: AspectRatio(
      aspectRatio: 1.38,
      child: PanelFrame(child: CustomPaint(painter: _SignalPainter())),
    ),
  );
}

class _SignalPainter extends CustomPainter {
  const _SignalPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final material = Paint()..color = const Color(0xff20394b);
    final trace = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final node = Paint();
    final hub = Offset(size.width * .76, size.height * .5);
    for (var i = 0; i < 3; i++) {
      final row = size.height * (.24 + i * .26);
      final start = Offset(size.width * .13, row);
      final exit = Offset(size.width * .82, row);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(12, row - 12, size.width - 24, 24),
          const Radius.circular(10),
        ),
        material,
      );
      final tint = [mint, const Color(0xffaebdf5), const Color(0xffd7abec)][i];
      trace.color = tint.withValues(alpha: .42);
      canvas.drawLine(start, exit, trace);
      node.color = tint;
      canvas.drawCircle(start, 4, node);
      canvas.drawCircle(Offset(size.width * (.35 + i * .105), row), 5, node);
    }
    final shield = Path()
      ..moveTo(hub.dx, hub.dy - size.height * .39)
      ..lineTo(hub.dx + size.width * .155, hub.dy - size.height * .30)
      ..lineTo(hub.dx + size.width * .155, hub.dy + size.height * .17)
      ..lineTo(hub.dx, hub.dy + size.height * .39)
      ..lineTo(hub.dx - size.width * .155, hub.dy + size.height * .17)
      ..lineTo(hub.dx - size.width * .155, hub.dy - size.height * .30)
      ..close();
    node.color = const Color(0xff112635);
    canvas.drawPath(shield, node);
    trace.color = mint.withValues(alpha: .75);
    canvas.drawPath(shield, trace);
    final core = Path()
      ..moveTo(hub.dx, hub.dy - 22)
      ..lineTo(hub.dx + 22, hub.dy)
      ..lineTo(hub.dx, hub.dy + 22)
      ..lineTo(hub.dx - 22, hub.dy)
      ..close();
    node.color = mint;
    canvas.drawPath(core, node);
    node.color = canvasColor;
    canvas.drawCircle(hub, 5, node);
  }

  @override
  bool shouldRepaint(_SignalPainter oldDelegate) => false;
}

class StageScreen extends StatefulWidget {
  const StageScreen({super.key, required this.profile, required this.audio});

  final PlayerProfile profile;
  final GameAudio audio;

  @override
  State<StageScreen> createState() => _StageScreenState();
}

class _StageScreenState extends State<StageScreen> {
  GuardDifficulty _difficulty = GuardDifficulty.standard;

  @override
  Widget build(BuildContext context) => CampaignPage(
    title: '스테이지 선택',
    child: ListenableBuilder(
      listenable: widget.profile,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final difficulty in GuardDifficulty.values)
                ChoiceChip(
                  key: ValueKey('difficulty-${difficulty.name}'),
                  label: Text(difficulty.label),
                  selected: _difficulty == difficulty,
                  onSelected: (_) => setState(() => _difficulty = difficulty),
                ),
              Text(
                _difficulty == GuardDifficulty.standard
                    ? '코어 8 · 기본 적 체력과 속도'
                    : '코어 6 · 더 강하고 빠른 적',
                style: mutedStyle,
              ),
            ],
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 12.0;
              final width = constraints.maxWidth >= 660
                  ? (constraints.maxWidth - gap) / 2
                  : constraints.maxWidth;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final stage in GuardStage.values)
                    SizedBox(width: width, child: _stageCard(stage)),
                ],
              );
            },
          ),
        ],
      ),
    ),
  );

  Widget _stageCard(GuardStage stage) {
    final drill = stage == GuardStage.drill;
    final difficulty = drill ? GuardDifficulty.standard : _difficulty;
    final unlocked = widget.profile.isUnlocked(stage);
    final record = widget.profile.record(stage, difficulty);
    return PanelFrame(
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  unlocked ? Icons.shield_outlined : Icons.lock_outline,
                  color: unlocked ? mint : muted,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    stage.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Text(stage.description, style: mutedStyle),
            const SizedBox(height: 10),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 14,
              runSpacing: 6,
              children: [
                if (unlocked)
                  FilledButton.tonal(
                    key: ValueKey('open-stage-${stage.name}'),
                    onPressed: () => Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (context) => GameScreen(
                          initialStage: stage,
                          initialDifficulty: difficulty,
                          profile: widget.profile,
                          audio: widget.audio,
                        ),
                      ),
                    ),
                    child: Text('${stage.title} 입장'),
                  ),
                Text(
                  !unlocked
                      ? '${GuardStage.campaign[GuardStage.campaign.indexOf(stage) - 1].title} 성공 후 해금'
                      : record == null
                      ? '기록 없음'
                      : '최고 ${record.score}점${record.grade == null ? '' : ' · ${record.grade} 등급'}',
                  style: TextStyle(color: record == null ? muted : mint),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showCodex(BuildContext context) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    scrollable: true,
    title: const Text('상성 도감'),
    content: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final tool in GuardTool.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Icon(tool.icon, color: tool.tint),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(switch (tool) {
                    GuardTool.test => '테스트 · 회귀 결함에 3 피해',
                    GuardTool.review => '코드 리뷰 · 판단 결함에 3 피해',
                    GuardTool.sandbox => '샌드박스 · 환경 위험에 4 피해',
                  }),
                ),
              ],
            ),
          ),
        const Text('다른 유형에는 기본 피해 1을 줍니다.', style: mutedStyle),
        const SizedBox(height: 14),
        const Text('키보드 조작'),
        const SizedBox(height: 6),
        const Text(
          '1 / 2 / 3 포탑 선택\nQ / W / E 또는 A / S / D 길에 배치\nSpace 시작·일시정지·계속\nR 재시작 · M 음소거 · F 배속',
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('닫기'),
      ),
    ],
  ),
);
