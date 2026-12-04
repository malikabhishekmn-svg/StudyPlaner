import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import '../constants/game_config.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../widgets/glass_card.dart';
import '../widgets/graphical_badge.dart';

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;
    final unlockedCount = achievements
        .where((a) => app.unlockedAchievements.contains(a.id))
        .length;

    return GlassCard(
      child: Column(
        children: [
          Column(
            children: [
              Container(
                width: 58,
                height: 58,
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: colors.goldBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.goldBorder),
                ),
                alignment: Alignment.center,
                child: Icon(MdiIcons.trophyAward, size: 28, color: colors.gold),
              ),
              Text(
                'Achievements',
                style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Master challenges & streaks to unlock badges',
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.textMuted, fontSize: 13),
              ),
              const SizedBox(height: 10),
              RichText(
                text: TextSpan(
                  style: const TextStyle(fontSize: 15),
                  children: [
                    TextSpan(
                      text: '$unlockedCount',
                      style: TextStyle(
                        color: colors.gold,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    TextSpan(
                      text: ' / ',
                      style: TextStyle(color: colors.textMuted),
                    ),
                    TextSpan(
                      text: '${achievements.length}',
                      style: TextStyle(
                        color: colors.blue,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    TextSpan(
                      text: ' unlocked',
                      style: TextStyle(color: colors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.84,
            ),
            itemCount: achievements.length,
            itemBuilder: (context, idx) {
              final ach = achievements[idx];
              final isUnlocked = app.unlockedAchievements.contains(ach.id);
              final tierVisual = getBadgeTierVisual(resolveBadgeTier(ach.id));
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isUnlocked ? colors.goldBg : colors.bgInput,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(
                    color: isUnlocked
                        ? tierVisual.primary.withOpacity(0.5)
                        : colors.border,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GraphicalBadgeEmblem(
                      achievement: ach,
                      unlocked: isUnlocked,
                      size: 58,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      tierVisual.label.toUpperCase(),
                      style: TextStyle(
                        color: isUnlocked
                            ? tierVisual.primary
                            : colors.textDim,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ach.name,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ach.desc,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 12,
                        height: 1.33,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (isUnlocked)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: colors.greenBg,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(color: colors.greenBorder),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(LucideIcons.checkCircle2,
                                size: 11, color: colors.greenSoft),
                            const SizedBox(width: 5),
                            Text(
                              'Unlocked',
                              style: TextStyle(
                                color: colors.greenSoft,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: colors.bgCard,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(color: colors.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(LucideIcons.lock,
                                size: 10, color: colors.textMuted),
                            const SizedBox(width: 5),
                            Text(
                              'Locked',
                              style: TextStyle(
                                color: colors.textMuted,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
