import 'package:material_ui/material_ui.dart';

import '../theme/guardian_theme.dart';

class BoardHeader extends StatelessWidget {
  const BoardHeader({super.key, required this.actions, this.leading});

  final Widget actions;
  final Widget? leading;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Overline('◈  RELEASE GUARDIAN    /    NEURAL DEFENSE'),
      const SizedBox(height: 5),
      Row(
        children: [
          ?leading,
          Expanded(
            child: Text(
              '릴리스 가디언',
              style: TextStyle(
                color: ink,
                fontSize: MediaQuery.sizeOf(context).width < 500 ? 27 : 34,
                height: 1.2,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          actions,
        ],
      ),
      if (MediaQuery.sizeOf(context).width >= 830) ...const [
        SizedBox(height: 4),
        Text(
          '배포 직전, 그럴듯한 오류가 몰려온다.',
          style: TextStyle(color: muted, fontSize: 14),
        ),
      ],
    ],
  );
}

class PanelFrame extends StatelessWidget {
  const PanelFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xff162b41), panel],
      ),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: edge),
      boxShadow: const [
        BoxShadow(
          color: Color(0x55000000),
          blurRadius: 28,
          offset: Offset(0, 10),
        ),
      ],
    ),
    child: child,
  );
}

class Overline extends StatelessWidget {
  const Overline(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      color: mint,
      fontSize: 10,
      letterSpacing: 1.2,
      fontWeight: FontWeight.w800,
    ),
  );
}

class HudMeter extends StatelessWidget {
  const HudMeter({
    super.key,
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });
  final String label, value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      color: panel,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: edge),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (MediaQuery.sizeOf(context).width >= 500) ...[
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 6),
        ],
        SizedBox(
          width: MediaQuery.sizeOf(context).width < 500
              ? MediaQuery.textScalerOf(context).scale(80).clamp(80.0, 160.0)
              : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: mutedStyle),
              Text(
                value,
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class StateBadge extends StatelessWidget {
  const StateBadge({super.key, required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .11),
      borderRadius: BorderRadius.circular(5),
      border: Border.all(color: color.withValues(alpha: .45)),
    ),
    child: Text(
      label,
      style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700),
    ),
  );
}
