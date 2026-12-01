import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../utils/helpers.dart';
import 'glass_card.dart';

const List<String> _monToSun = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

DateTime _getMondayOfWeek([int weekOffset = 0]) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final diffToMon = 1 - today.weekday;
  return today.add(Duration(days: diffToMon - weekOffset * 7));
}

class WeeklyProgressChart extends StatefulWidget {
  final List<Map<String, dynamic>> allTasks;

  const WeeklyProgressChart({super.key, required this.allTasks});

  @override
  State<WeeklyProgressChart> createState() => _WeeklyProgressChartState();
}

class _WeeklyProgressChartState extends State<WeeklyProgressChart> {
  int _weekOffset = 0;

  @override
  Widget build(BuildContext context) {
    final colors = context.watch<AppProvider>().colors;

    final monday = _getMondayOfWeek(_weekOffset);
    final sunday = monday.add(const Duration(days: 6));
    final fmt = DateFormat('MMM d');
    final weekLabel = _weekOffset == 0
        ? 'This Week (${fmt.format(monday)} – ${fmt.format(sunday)})'
        : _weekOffset == 1
            ? 'Last Week (${fmt.format(monday)} – ${fmt.format(sunday)})'
            : '${fmt.format(monday)} – ${fmt.format(sunday)}';

    final byDate = <String, ({int tasks, int points})>{};
    for (final t in widget.allTasks) {
      if (t['completed'] != true || t['completedAt'] == null) continue;
      final completedAt = t['completedAt'].toString();
      final dt = DateTime.tryParse(completedAt)?.toLocal();
      final key = dt != null ? getDateStrFromDate(dt) : completedAt.split('T').first;
      final prev = byDate[key] ?? (tasks: 0, points: 0);
      byDate[key] = (
        tasks: prev.tasks + 1,
        points: prev.points + ((t['earnedPoints'] as num?)?.toInt() ?? 0),
      );
    }

    final days = <({String label, String dateStr, int tasks, int points})>[];
    int totalWeekTasks = 0;
    int totalWeekPoints = 0;
    int maxTasks = 1;
    int maxPoints = 10;

    for (int i = 0; i < 7; i++) {
      final d = monday.add(Duration(days: i));
      final dateStr = getDateStrFromDate(d);
      final entry = byDate[dateStr] ?? (tasks: 0, points: 0);
      totalWeekTasks += entry.tasks;
      totalWeekPoints += entry.points;
      if (entry.tasks > maxTasks) maxTasks = entry.tasks;
      if (entry.points > maxPoints) maxPoints = entry.points;
      days.add((
        label: _monToSun[i],
        dateStr: dateStr,
        tasks: entry.tasks,
        points: entry.points,
      ));
    }

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(MdiIcons.chartAreaspline, size: 16, color: colors.blue),
                        const SizedBox(width: 7),
                        Text(
                          'Weekly Study Progress',
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      weekLabel,
                      style: TextStyle(
                        color: colors.textMuted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  InkWell(
                    onTap: () => setState(() => _weekOffset = math.min(26, _weekOffset + 1)),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: colors.bgInput,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: colors.border),
                      ),
                      alignment: Alignment.center,
                      child: Icon(LucideIcons.chevronLeft, size: 14, color: colors.textPrimary),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Opacity(
                    opacity: _weekOffset == 0 ? 0.4 : 1.0,
                    child: InkWell(
                      onTap: _weekOffset == 0
                          ? null
                          : () => setState(() => _weekOffset = math.max(0, _weekOffset - 1)),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: colors.bgInput,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: colors.border),
                        ),
                        alignment: Alignment.center,
                        child: Icon(LucideIcons.chevronRight, size: 14, color: colors.textPrimary),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: colors.blueBg,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: colors.blueBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(color: colors.blue, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$totalWeekTasks Task${totalWeekTasks != 1 ? 's' : ''} Completed',
                      style: TextStyle(
                        color: colors.blueSoft,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: colors.greenBg,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: colors.greenBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(color: colors.green, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '+$totalWeekPoints Points Earned',
                      style: TextStyle(
                        color: colors.greenSoft,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 168,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: 1.15,
                minY: 0,
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => colors.bgCardAlt,
                    tooltipRoundedRadius: 8,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final day = days[group.x];
                      final isTask = rodIndex == 0;
                      return BarTooltipItem(
                        isTask
                            ? '${day.label}: ${day.tasks} task${day.tasks != 1 ? 's' : ''}'
                            : '${day.label}: +${day.points} pts',
                        TextStyle(
                          color: isTask ? colors.blueLight : colors.green,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      );
                    },
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 0.25,
                  getDrawingHorizontalLine: (value) {
                    if (value > 1.01) {
                      return const FlLine(color: Colors.transparent, strokeWidth: 0);
                    }
                    return FlLine(
                      color: colors.border,
                      strokeWidth: value == 0 ? 1.2 : 0.8,
                      dashArray: value == 0 ? null : [3, 3],
                    );
                  },
                ),
                borderData: FlBorderData(
                  show: true,
                  border: Border(
                    bottom: BorderSide(color: colors.border, width: 1.2),
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 24,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= days.length) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            days[idx].label,
                            style: TextStyle(
                              color: colors.textMuted,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: List.generate(days.length, (idx) {
                  final d = days[idx];
                  final tNorm = d.tasks > 0 ? math.max(0.08, d.tasks / maxTasks) : 0.03;
                  final pNorm = d.points > 0 ? math.max(0.08, d.points / maxPoints) : 0.03;
                  return BarChartGroupData(
                    x: idx,
                    barsSpace: 3,
                    barRods: [
                      BarChartRodData(
                        toY: tNorm,
                        width: 11,
                        borderRadius: BorderRadius.circular(3.5),
                        gradient: d.tasks > 0
                            ? const LinearGradient(
                                colors: [Color(0xFF60A5FA), Color(0xFF2563EB)],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              )
                            : LinearGradient(colors: [colors.border, colors.border]),
                      ),
                      BarChartRodData(
                        toY: pNorm,
                        width: 11,
                        borderRadius: BorderRadius.circular(3.5),
                        gradient: d.points > 0
                            ? const LinearGradient(
                                colors: [Color(0xFF34D399), Color(0xFF059669)],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              )
                            : LinearGradient(colors: [colors.border, colors.border]),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
          if (_weekOffset > 0) ...[
            const SizedBox(height: 8),
            InkWell(
              onTap: () => setState(() => _weekOffset = 0),
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: colors.bgInput,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(color: colors.border),
                ),
                alignment: Alignment.center,
                child: Text(
                  'Back to Current Week',
                  style: TextStyle(
                    color: colors.blue,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
