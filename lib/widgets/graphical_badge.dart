import 'package:flutter/material.dart';
import '../constants/game_config.dart';
import '../constants/theme.dart';

enum BadgeTier { bronze, silver, gold, platinum, diamond }

class BadgeTierVisual {
  final BadgeTier tier;
  final String label;
  final Color primary;
  final Color secondary;
  final Color highlight;
  final Color ribbon;

  const BadgeTierVisual({
    required this.tier,
    required this.label,
    required this.primary,
    required this.secondary,
    required this.highlight,
    required this.ribbon,
  });
}

BadgeTier resolveBadgeTier(String achievementId) {
  switch (achievementId) {
    case 'first_task':
    case 'ten_tasks':
      return BadgeTier.bronze;
    case 'twenty_five':
    case 'streak_5':
    case 'points_250':
      return BadgeTier.silver;
    case 'fifty_tasks':
    case 'streak_14':
    case 'points_1000':
      return BadgeTier.gold;
    case 'hundred_tasks':
    case 'streak_30':
      return BadgeTier.platinum;
    case 'two_fifty_tasks':
    case 'points_2500':
      return BadgeTier.diamond;
    default:
      return BadgeTier.silver;
  }
}

BadgeTierVisual getBadgeTierVisual(BadgeTier tier) {
  switch (tier) {
    case BadgeTier.bronze:
      return const BadgeTierVisual(
        tier: BadgeTier.bronze,
        label: 'Bronze',
        primary: Color(0xFFD97742),
        secondary: Color(0xFF7C2D12),
        highlight: Color(0xFFFDBA74),
        ribbon: Color(0xFFB45309),
      );
    case BadgeTier.silver:
      return const BadgeTierVisual(
        tier: BadgeTier.silver,
        label: 'Silver',
        primary: Color(0xFFCBD5E1),
        secondary: Color(0xFF475569),
        highlight: Color(0xFFF8FAFC),
        ribbon: Color(0xFF64748B),
      );
    case BadgeTier.gold:
      return const BadgeTierVisual(
        tier: BadgeTier.gold,
        label: 'Gold',
        primary: Color(0xFFFBBF24),
        secondary: Color(0xFFB45309),
        highlight: Color(0xFFFEF08A),
        ribbon: Color(0xFFD97706),
      );
    case BadgeTier.platinum:
      return const BadgeTierVisual(
        tier: BadgeTier.platinum,
        label: 'Platinum',
        primary: Color(0xFF818CF8),
        secondary: Color(0xFF312E81),
        highlight: Color(0xFFE0E7FF),
        ribbon: Color(0xFF4F46E5),
      );
    case BadgeTier.diamond:
      return const BadgeTierVisual(
        tier: BadgeTier.diamond,
        label: 'Diamond',
        primary: Color(0xFF22D3EE),
        secondary: Color(0xFF0E7490),
        highlight: Color(0xFFCFFAFE),
        ribbon: Color(0xFF06B6D4),
      );
  }
}

AchievementDef? findAchievementById(String? id) {
  if (id == null || id.isEmpty) return null;
  for (final a in achievements) {
    if (a.id == id) return a;
  }
  return null;
}

class GraphicalBadgeEmblem extends StatelessWidget {
  final AchievementDef achievement;
  final bool unlocked;
  final double size;
  final bool showRibbons;

  const GraphicalBadgeEmblem({
    super.key,
    required this.achievement,
    required this.unlocked,
    this.size = 64,
    this.showRibbons = true,
  });

  @override
  Widget build(BuildContext context) {
    final visual = getBadgeTierVisual(resolveBadgeTier(achievement.id));
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _ShieldBadgePainter(
              visual: visual,
              unlocked: unlocked,
              showRibbons: showRibbons,
            ),
          ),
          Padding(
            padding: EdgeInsets.only(bottom: size * 0.05),
            child: Icon(
              resolveMdiIcon(achievement.icon),
              size: size * 0.36,
              color: unlocked ? visual.highlight : const Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShieldBadgePainter extends CustomPainter {
  final BadgeTierVisual visual;
  final bool unlocked;
  final bool showRibbons;

  const _ShieldBadgePainter({
    required this.visual,
    required this.unlocked,
    required this.showRibbons,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    if (unlocked) {
      final glowPaint = Paint()
        ..color = visual.primary.withOpacity(0.24)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.14);
      canvas.drawCircle(Offset(w * 0.5, h * 0.48), w * 0.34, glowPaint);
    }

    if (showRibbons) {
      final leftRibbon = Path()
        ..moveTo(w * 0.24, h * 0.68)
        ..lineTo(w * 0.12, h * 0.96)
        ..lineTo(w * 0.28, h * 0.88)
        ..lineTo(w * 0.38, h * 0.96)
        ..lineTo(w * 0.42, h * 0.72)
        ..close();

      final rightRibbon = Path()
        ..moveTo(w * 0.76, h * 0.68)
        ..lineTo(w * 0.88, h * 0.96)
        ..lineTo(w * 0.72, h * 0.88)
        ..lineTo(w * 0.62, h * 0.96)
        ..lineTo(w * 0.58, h * 0.72)
        ..close();

      final ribbonPaint = Paint()
        ..color = unlocked ? visual.ribbon : const Color(0xFF334155);
      canvas.drawPath(leftRibbon, ribbonPaint);
      canvas.drawPath(rightRibbon, ribbonPaint);
    }

    final shieldPath = Path()
      ..moveTo(w * 0.5, h * 0.06)
      ..lineTo(w * 0.86, h * 0.20)
      ..quadraticBezierTo(w * 0.86, h * 0.64, w * 0.5, h * 0.88)
      ..quadraticBezierTo(w * 0.14, h * 0.64, w * 0.14, h * 0.20)
      ..close();

    final outerFill = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: unlocked
            ? [visual.highlight, visual.primary, visual.secondary]
            : const [Color(0xFF334155), Color(0xFF1E293B), Color(0xFF0F172A)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(shieldPath, outerFill);

    final innerShield = Path()
      ..moveTo(w * 0.5, h * 0.13)
      ..lineTo(w * 0.78, h * 0.24)
      ..quadraticBezierTo(w * 0.78, h * 0.60, w * 0.5, h * 0.80)
      ..quadraticBezierTo(w * 0.22, h * 0.60, w * 0.22, h * 0.24)
      ..close();

    final innerPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: unlocked
            ? [
                visual.secondary.withOpacity(0.95),
                const Color(0xFF0F172A).withOpacity(0.92),
              ]
            : const [Color(0xFF1E293B), Color(0xFF0F172A)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(innerShield, innerPaint);

    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.032
      ..color = unlocked
          ? visual.highlight.withOpacity(0.85)
          : const Color(0xFF475569);
    canvas.drawPath(shieldPath, borderPaint);

    if (unlocked) {
      final starPaint = Paint()..color = visual.highlight;
      final cx = w * 0.5;
      final cy = h * 0.155;
      final r = w * 0.045;
      canvas.drawCircle(Offset(cx, cy), r, starPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ShieldBadgePainter oldDelegate) =>
      oldDelegate.unlocked != unlocked ||
      oldDelegate.visual.tier != visual.tier ||
      oldDelegate.showRibbons != showRibbons;
}

class LatestBadgePill extends StatelessWidget {
  final AchievementDef achievement;
  final AppColors colors;
  final bool compact;

  const LatestBadgePill({
    super.key,
    required this.achievement,
    required this.colors,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final visual = getBadgeTierVisual(resolveBadgeTier(achievement.id));
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: visual.primary.withOpacity(0.14),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: visual.primary.withOpacity(0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GraphicalBadgeEmblem(
            achievement: achievement,
            unlocked: true,
            size: compact ? 16 : 20,
            showRibbons: false,
          ),
          SizedBox(width: compact ? 4 : 6),
          Flexible(
            child: Text(
              compact
                  ? achievement.name
                  : '${visual.label} • ${achievement.name}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: visual.primary,
                fontSize: compact ? 10 : 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
