import 'package:flutter/material.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../widgets/glass_card.dart';
import '../widgets/weekly_progress_chart.dart';
import '../widgets/z_score_calculator_card.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  String _section = 'analytics'; // 'analytics' | 'zscore'

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;

    final totalTasks = app.allTasks.length;
    final completedCount =
        app.allTasks.where((t) => t['completed'] == true).length;
    final completionRate =
        totalTasks > 0 ? ((completedCount / totalTasks) * 100).round() : 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // SUB-TAB SWITCHER
        Container(
          padding: const EdgeInsets.all(5),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: colors.bgCard,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => setState(() => _section = 'analytics'),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: _section == 'analytics'
                          ? colors.blue
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          MdiIcons.chartBar,
                          size: 15,
                          color: _section == 'analytics'
                              ? Colors.white
                              : colors.textMuted,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          'Study Progress',
                          style: TextStyle(
                            color: _section == 'analytics'
                                ? Colors.white
                                : colors.textSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: InkWell(
                  onTap: () => setState(() => _section = 'zscore'),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color:
                          _section == 'zscore' ? colors.blue : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          MdiIcons.calculatorVariant,
                          size: 15,
                          color: _section == 'zscore'
                              ? Colors.white
                              : colors.textMuted,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          'A/L Z-Score Tool',
                          style: TextStyle(
                            color: _section == 'zscore'
                                ? Colors.white
                                : colors.textSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_section == 'zscore')
          const ZScoreCalculatorCard()
        else ...[
          // STREAK CARD
          GlassCard(
            variant: 'streak',
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        'CURRENT STREAK',
                        style: TextStyle(
                          color: colors.textMuted,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${(app.userStats['currentStreak'] as num?)?.toInt() ?? 0}',
                        style: TextStyle(
                          color: colors.orange,
                          fontSize: 42,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(MdiIcons.fire, size: 14, color: colors.orange),
                          const SizedBox(width: 5),
                          Text(
                            'days in a row',
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  height: 68,
                  color: colors.orangeBorder,
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        'BEST STREAK',
                        style: TextStyle(
                          color: colors.textMuted,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${(app.userStats['bestStreak'] as num?)?.toInt() ?? 0}',
                        style: TextStyle(
                          color: colors.orange,
                          fontSize: 42,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(MdiIcons.trophyOutline,
                              size: 14, color: colors.gold),
                          const SizedBox(width: 5),
                          Text(
                            'all-time record',
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 4 STAT BOXES
          Row(
            children: [
              Expanded(
                child: _StatBox(
                  value: '$totalTasks',
                  label: 'TOTAL TASKS',
                  color: colors.textPrimary,
                  labelColor: colors.textMuted,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatBox(
                  value: '$completedCount',
                  label: 'COMPLETED',
                  color: colors.green,
                  labelColor: colors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _StatBox(
                  value: '${app.totalEarnedPoints}',
                  label: 'POINTS',
                  color: colors.gold,
                  labelColor: colors.textMuted,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatBox(
                  value: '$completionRate%',
                  label: 'RATE',
                  color: colors.blue,
                  labelColor: colors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // WEEKLY PROGRESS GRAPH
          WeeklyProgressChart(allTasks: app.allTasks),
        ],
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  final String value;
  final String label;
  final Color color;
  final Color labelColor;

  const _StatBox({
    required this.value,
    required this.label,
    required this.color,
    required this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: labelColor,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}
