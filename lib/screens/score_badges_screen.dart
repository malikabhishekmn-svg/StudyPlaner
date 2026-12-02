import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import '../constants/game_config.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../utils/helpers.dart';
import '../widgets/glass_card.dart';

class ScoreBadgesScreen extends StatelessWidget {
  const ScoreBadgesScreen({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ScoreBadgesScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;

    final levelInfo = getLevelInfo(app.totalEarnedPoints);
    final currentLevel = levelInfo.currentLevel;
    final nextLevel = levelInfo.nextLevel;
    final progressRange =
        nextLevel != null ? nextLevel.minPoints - currentLevel.minPoints : 1;
    final progressVal =
        nextLevel != null ? app.totalEarnedPoints - currentLevel.minPoints : 1;
    final progressPct =
        nextLevel != null ? (progressVal / progressRange).clamp(0.0, 1.0) : 1.0;

    final completedCount =
        app.allTasks.where((t) => t['completed'] == true).length;
    final currentStreak = (app.userStats['currentStreak'] as num?)?.toInt() ?? 0;
    final bestStreak = (app.userStats['bestStreak'] as num?)?.toInt() ?? 0;

    final unlockedCount = achievements
        .where((a) => app.unlockedAchievements.contains(a.id))
        .length;
    final badgePct = achievements.isNotEmpty
        ? (unlockedCount / achievements.length).clamp(0.0, 1.0)
        : 0.0;

    return Scaffold(
      backgroundColor: colors.bg,
      appBar: AppBar(
        backgroundColor: colors.bgCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(LucideIcons.arrowLeft, color: colors.textPrimary, size: 20),
        ),
        title: Text(
          'Score & Badges',
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: colors.border),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // SCORE & LEVEL HERO CARD
                  GlassCard(
                    variant: 'gold',
                    padding: const EdgeInsets.all(18),
                    margin: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(MdiIcons.star,
                                        size: 13, color: colors.gold),
                                    const SizedBox(width: 5),
                                    Text(
                                      'TOTAL SCORE',
                                      style: TextStyle(
                                        color: colors.textMuted,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${app.totalEarnedPoints}',
                                  style: TextStyle(
                                    color: colors.gold,
                                    fontSize: 42,
                                    fontWeight: FontWeight.w800,
                                    height: 1.05,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 7),
                              decoration: BoxDecoration(
                                color: currentLevel.color.withOpacity(0.14),
                                borderRadius:
                                    BorderRadius.circular(AppRadius.pill),
                                border: Border.all(
                                    color: currentLevel.color.withOpacity(0.45)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(MdiIcons.medal,
                                      size: 15, color: currentLevel.color),
                                  const SizedBox(width: 6),
                                  Text(
                                    currentLevel.name,
                                    style: TextStyle(
                                      color: currentLevel.color,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              nextLevel != null
                                  ? '$progressVal / $progressRange pts to level up'
                                  : 'Maximum Rank Reached',
                              style: TextStyle(
                                color: colors.goldLight,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Next: ${nextLevel != null ? nextLevel.name : 'Legend'}',
                              style: TextStyle(
                                color: colors.textMuted,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          height: 10,
                          decoration: BoxDecoration(
                            color: colors.bgInput,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(color: colors.goldBorder),
                          ),
                          clipBehavior: Clip.antiAlias,
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: progressPct,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [colors.goldDark, colors.gold],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            _ScoreStatChip(
                              icon: LucideIcons.checkCircle2,
                              iconColor: colors.green,
                              label: 'Tasks Done',
                              value: '$completedCount',
                              colors: colors,
                            ),
                            const SizedBox(width: 8),
                            _ScoreStatChip(
                              icon: MdiIcons.fire,
                              iconColor: colors.orange,
                              label: 'Streak',
                              value: '${currentStreak}d',
                              colors: colors,
                            ),
                            const SizedBox(width: 8),
                            _ScoreStatChip(
                              icon: MdiIcons.trophyOutline,
                              iconColor: colors.blue,
                              label: 'Best Streak',
                              value: '${bestStreak}d',
                              colors: colors,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // BADGES GRID CARD
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: colors.goldBg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: colors.goldBorder),
                              ),
                              alignment: Alignment.center,
                              child: Icon(MdiIcons.trophyAward,
                                  size: 22, color: colors.gold),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Achievements & Badges',
                                    style: TextStyle(
                                      color: colors.textPrimary,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Complete tasks & streaks to unlock all badges',
                                    style: TextStyle(
                                      color: colors.textMuted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: colors.goldBg,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.pill),
                                border: Border.all(color: colors.goldBorder),
                              ),
                              child: Text(
                                '$unlockedCount / ${achievements.length}',
                                style: TextStyle(
                                  color: colors.goldLight,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          height: 7,
                          decoration: BoxDecoration(
                            color: colors.bgInput,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(color: colors.border),
                          ),
                          clipBehavior: Clip.antiAlias,
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: badgePct,
                            child: Container(color: colors.gold),
                          ),
                        ),
                        const SizedBox(height: 16),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                            childAspectRatio: 0.9,
                          ),
                          itemCount: achievements.length,
                          itemBuilder: (context, idx) {
                            final ach = achievements[idx];
                            final isUnlocked =
                                app.unlockedAchievements.contains(ach.id);
                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color:
                                    isUnlocked ? colors.goldBg : colors.bgInput,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.lg),
                                border: Border.all(
                                  color: isUnlocked
                                      ? colors.goldBorder
                                      : colors.border,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 50,
                                    height: 50,
                                    margin: const EdgeInsets.only(bottom: 10),
                                    decoration: BoxDecoration(
                                      color: isUnlocked
                                          ? ach.color.withOpacity(0.14)
                                          : colors.bgCard,
                                      borderRadius: BorderRadius.circular(15),
                                      border: Border.all(
                                        color: isUnlocked
                                            ? ach.color.withOpacity(0.45)
                                            : colors.border,
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: Icon(
                                      resolveMdiIcon(ach.icon),
                                      size: 25,
                                      color: isUnlocked
                                          ? ach.color
                                          : colors.textDim,
                                    ),
                                  ),
                                  Text(
                                    ach.name,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: isUnlocked
                                          ? colors.textPrimary
                                          : colors.textSecondary,
                                      fontSize: 13.5,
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
                                      color: colors.textMuted,
                                      fontSize: 11.5,
                                      height: 1.32,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: isUnlocked
                                          ? colors.greenBg
                                          : colors.bgCard,
                                      borderRadius:
                                          BorderRadius.circular(AppRadius.pill),
                                      border: Border.all(
                                        color: isUnlocked
                                            ? colors.greenBorder
                                            : colors.border,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          isUnlocked
                                              ? LucideIcons.checkCircle2
                                              : LucideIcons.lock,
                                          size: 11,
                                          color: isUnlocked
                                              ? colors.greenSoft
                                              : colors.textMuted,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          isUnlocked ? 'Unlocked' : 'Locked',
                                          style: TextStyle(
                                            color: isUnlocked
                                                ? colors.greenSoft
                                                : colors.textMuted,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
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
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ScoreStatChip extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final AppColors colors;

  const _ScoreStatChip({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: colors.bgInput,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: colors.border),
        ),
        child: Column(
          children: [
            Icon(icon, size: 15, color: iconColor),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: colors.textMuted,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
