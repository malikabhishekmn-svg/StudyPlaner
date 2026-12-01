import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../utils/helpers.dart';
import '../widgets/glass_card.dart';
import '../widgets/task_modals.dart';

const List<String> _weekdays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _currentDate = DateTime.now();
  String _selectedDate = getTodayStr();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;

    final todayStr = getTodayStr();
    final year = _currentDate.year;
    final month = _currentDate.month;
    final monthTitle = DateFormat('MMMM y').format(_currentDate);

    final firstDaySunIndex = DateTime(year, month, 1).weekday % 7;
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final daysInPrevMonth = DateTime(year, month, 0).day;

    final cells = <({int day, bool otherMonth, String? dateStr})>[];
    for (int i = firstDaySunIndex - 1; i >= 0; i--) {
      cells.add((day: daysInPrevMonth - i, otherMonth: true, dateStr: null));
    }
    for (int d = 1; d <= daysInMonth; d++) {
      final dateStr =
          '$year-${month.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';
      cells.add((day: d, otherMonth: false, dateStr: dateStr));
    }
    final remaining = (7 - (cells.length % 7)) % 7;
    for (int i = 1; i <= remaining; i++) {
      cells.add((day: i, otherMonth: true, dateStr: null));
    }

    final selectedDayTasks = _selectedDate.isEmpty
        ? <Map<String, dynamic>>[]
        : app.allTasks.where((t) => t['deadline'] == _selectedDate).toList();

    final selectedDt = _selectedDate.isNotEmpty
        ? DateTime.tryParse('${_selectedDate}T00:00:00')
        : null;
    final selectedDateFormatted = selectedDt != null
        ? DateFormat('EEEE, MMMM d, y').format(selectedDt)
        : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassCard(
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  InkWell(
                    onTap: () => setState(
                      () => _currentDate = DateTime(year, month - 1, 1),
                    ),
                    borderRadius: BorderRadius.circular(11),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: colors.bgInput,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: colors.border),
                      ),
                      alignment: Alignment.center,
                      child: Icon(LucideIcons.chevronLeft,
                          size: 16, color: colors.textPrimary),
                    ),
                  ),
                  Text(
                    monthTitle,
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Row(
                    children: [
                      InkWell(
                        onTap: () => setState(
                          () => _currentDate = DateTime(year, month + 1, 1),
                        ),
                        borderRadius: BorderRadius.circular(11),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: colors.bgInput,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(color: colors.border),
                          ),
                          alignment: Alignment.center,
                          child: Icon(LucideIcons.chevronRight,
                              size: 16, color: colors.textPrimary),
                        ),
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: () {
                          setState(() {
                            _currentDate = DateTime.now();
                            _selectedDate = todayStr;
                          });
                          app.showToast('Jumped to today!', type: 'info');
                        },
                        borderRadius: BorderRadius.circular(11),
                        child: Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: colors.blue,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Row(
                            children: [
                              Icon(LucideIcons.calendarDays,
                                  size: 12, color: Colors.white),
                              SizedBox(width: 5),
                              Text(
                                'Today',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: _weekdays
                    .map(
                      (w) => Expanded(
                        child: Text(
                          w.toUpperCase(),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colors.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  childAspectRatio: 1,
                ),
                itemCount: cells.length,
                itemBuilder: (context, idx) {
                  final cell = cells[idx];
                  if (cell.otherMonth || cell.dateStr == null) {
                    return Padding(
                      padding: const EdgeInsets.all(2.5),
                      child: Opacity(
                        opacity: 0.35,
                        child: Center(
                          child: Text(
                            '${cell.day}',
                            style: TextStyle(
                              color: colors.textDim,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    );
                  }

                  final dateStr = cell.dateStr!;
                  final dayTasks = app.allTasks
                      .where((t) => t['deadline'] == dateStr)
                      .toList();
                  final hasTasks = dayTasks.isNotEmpty;
                  final hasOverdue = dayTasks.any((t) =>
                      t['completed'] != true &&
                      dateStr.compareTo(todayStr) < 0);
                  final allDone = hasTasks &&
                      dayTasks.every((t) => t['completed'] == true);
                  final isToday = dateStr == todayStr;
                  final isSelected = dateStr == _selectedDate;

                  Color cellBg = colors.bgInput;
                  Color cellBorder = colors.border;
                  Color numColor = colors.textPrimary;

                  if (hasTasks && !allDone && !hasOverdue) {
                    cellBg = colors.goldBg;
                    cellBorder = colors.goldBorder;
                  }
                  if (hasOverdue) {
                    cellBg = colors.redBg;
                    cellBorder = colors.redBorder;
                  }
                  if (allDone) {
                    cellBg = colors.greenBg;
                    cellBorder = colors.greenBorder;
                    numColor = colors.greenSoft;
                  }
                  if (isToday) {
                    cellBg = colors.blue;
                    cellBorder = colors.blue;
                    numColor = Colors.white;
                  }

                  return Padding(
                    padding: const EdgeInsets.all(2.5),
                    child: InkWell(
                      onTap: () => setState(() => _selectedDate = dateStr),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        decoration: BoxDecoration(
                          color: cellBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected && !isToday
                                ? colors.blue
                                : cellBorder,
                            width: isSelected || isToday ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${cell.day}',
                              style: TextStyle(
                                color: numColor,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (dayTasks.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: dayTasks.take(4).map((t) {
                                  final dotColor = isToday
                                      ? Colors.white
                                      : t['completed'] == true
                                          ? colors.green
                                          : dateStr.compareTo(todayStr) < 0
                                              ? colors.red
                                              : colors.goldDark;
                                  return Container(
                                    width: 4.5,
                                    height: 4.5,
                                    margin: const EdgeInsets.symmetric(
                                        horizontal: 1),
                                    decoration: BoxDecoration(
                                      color: dotColor,
                                      shape: BoxShape.circle,
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.only(top: 12),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: colors.border)),
                ),
                child: Wrap(
                  spacing: 14,
                  runSpacing: 8,
                  children: [
                    _LegendItem(
                        color: colors.goldDark,
                        label: 'Pending',
                        textColor: colors.textSecondary),
                    _LegendItem(
                        color: colors.green,
                        label: 'Completed',
                        textColor: colors.textSecondary),
                    _LegendItem(
                        color: colors.red,
                        label: 'Overdue',
                        textColor: colors.textSecondary),
                    _LegendItem(
                        color: colors.blue,
                        label: 'Today',
                        textColor: colors.textSecondary),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_selectedDate.isNotEmpty) ...[
          const SizedBox(height: 12),
          GlassCard(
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
                              Icon(LucideIcons.calendarDays,
                                  size: 14, color: colors.blue),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Text(
                                  selectedDateFormatted,
                                  style: TextStyle(
                                    color: colors.textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${selectedDayTasks.length} TASK${selectedDayTasks.length != 1 ? 'S' : ''} SCHEDULED',
                            style: TextStyle(
                              color: colors.textMuted,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      onPressed: () => app.openAddTaskWithDate(_selectedDate),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 9),
                        backgroundColor: colors.blue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                      ),
                      icon: const Icon(LucideIcons.plus, size: 12),
                      label: const Text(
                        'Add Task',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (selectedDayTasks.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: colors.bgInput,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: colors.border),
                    ),
                    child: Column(
                      children: [
                        Icon(LucideIcons.calendarPlus,
                            size: 26, color: colors.textDim),
                        const SizedBox(height: 8),
                        Text(
                          'No tasks scheduled for this date',
                          style:
                              TextStyle(color: colors.textMuted, fontSize: 13),
                        ),
                      ],
                    ),
                  )
                else
                  ...selectedDayTasks.map((task) {
                    final done = task['completed'] == true;
                    final className = task['className']?.toString() ?? '';
                    final hasRem = task['reminderAt'] != null ||
                        task['deadlineTime'] != null;
                    return Opacity(
                      opacity: done ? 0.68 : 1.0,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: colors.bgInput,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(color: colors.border),
                        ),
                        child: Row(
                          children: [
                            InkWell(
                              onTap: () => app.toggleTask(
                                  task['id'].toString(), done),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color:
                                      done ? colors.green : Colors.transparent,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color:
                                        done ? colors.green : colors.textDim,
                                    width: 2,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: done
                                    ? const Icon(LucideIcons.check,
                                        size: 12, color: Colors.white)
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: InkWell(
                                onTap: () => ViewTaskModal.show(context, task),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      task['title']?.toString() ?? '',
                                      style: TextStyle(
                                        color: colors.textPrimary,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        decoration: done
                                            ? TextDecoration.lineThrough
                                            : TextDecoration.none,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        _DayStatusPill(
                                          bg: done
                                              ? colors.greenBg
                                              : colors.goldBg,
                                          border: done
                                              ? colors.greenBorder
                                              : colors.goldBorder,
                                          icon: done
                                              ? LucideIcons.checkCircle2
                                              : LucideIcons.clock,
                                          color: done
                                              ? colors.greenSoft
                                              : colors.goldLight,
                                          label: done ? 'Completed' : 'Pending',
                                        ),
                                        if (hasRem)
                                          _DayStatusPill(
                                            bg: colors.blueBg,
                                            border: colors.blueBorder,
                                            icon: LucideIcons.bell,
                                            color: colors.blueSoft,
                                            label: task['reminderAt'] != null
                                                ? formatReminderDisplay(
                                                    task['reminderAt'])
                                                : formatTimeDisplay(
                                                    task['deadlineTime']
                                                        ?.toString()),
                                          ),
                                        if (className.isNotEmpty)
                                          _DayStatusPill(
                                            bg: colors.purpleBg,
                                            border: colors.purpleBorder,
                                            icon: LucideIcons.graduationCap,
                                            color: colors.purpleSoft,
                                            label: className,
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () => EditTaskModal.show(context, task),
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Icon(LucideIcons.pencil,
                                    size: 14, color: colors.textMuted),
                              ),
                            ),
                            InkWell(
                              onTap: () =>
                                  app.deleteTask(task['id'].toString()),
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Icon(LucideIcons.trash2,
                                    size: 14, color: colors.red),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final Color textColor;

  const _LegendItem({
    required this.color,
    required this.label,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
              color: textColor, fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _DayStatusPill extends StatelessWidget {
  final Color bg;
  final Color border;
  final IconData icon;
  final Color color;
  final String label;

  const _DayStatusPill({
    required this.bg,
    required this.border,
    required this.icon,
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
