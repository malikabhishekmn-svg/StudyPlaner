import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../utils/helpers.dart';

class TaskCard extends StatelessWidget {
  final Map<String, dynamic> task;
  final String search;
  final VoidCallback onToggle;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const TaskCard({
    super.key,
    required this.task,
    this.search = '',
    required this.onToggle,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
  });

  Widget _buildTitle(AppColors colors, bool isCompleted) {
    final title = task['title']?.toString() ?? '';
    final baseStyle = TextStyle(
      color: colors.textPrimary.withOpacity(isCompleted ? 0.6 : 1.0),
      fontSize: 15,
      fontWeight: FontWeight.w600,
      height: 1.4,
      decoration: isCompleted ? TextDecoration.lineThrough : TextDecoration.none,
    );

    final q = search.trim();
    if (q.isEmpty) {
      return Text(title, style: baseStyle);
    }

    final lowerTitle = title.toLowerCase();
    final lowerQ = q.toLowerCase();
    final spans = <TextSpan>[];
    int start = 0;
    while (true) {
      final idx = lowerTitle.indexOf(lowerQ, start);
      if (idx == -1) {
        if (start < title.length) {
          spans.add(TextSpan(text: title.substring(start)));
        }
        break;
      }
      if (idx > start) {
        spans.add(TextSpan(text: title.substring(start, idx)));
      }
      spans.add(
        TextSpan(
          text: title.substring(idx, idx + q.length),
          style: TextStyle(
            backgroundColor: colors.goldBg,
            color: colors.goldLight,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
      start = idx + q.length;
    }

    return RichText(text: TextSpan(style: baseStyle, children: spans));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.watch<AppProvider>().colors;
    final isCompleted = task['completed'] == true;
    final info = getDeadlineInfo(
      task['deadline']?.toString(),
      !task.containsKey('reminderAt') ? task['deadlineTime']?.toString() : null,
    );
    final pts = calculatePoints(task['deadline']?.toString());
    final reminderDateObj = getTaskReminderDate(task);
    final reminderLabel = task['reminderAt'] != null
        ? formatReminderDisplay(task['reminderAt'])
        : (reminderDateObj != null ? formatReminderDisplay(reminderDateObj) : '');

    final priority = task['priority']?.toString();
    final priorityColor = priority == 'high'
        ? colors.red
        : priority == 'low'
            ? colors.green
            : colors.blue;
    final leftBarColor = isCompleted ? colors.green : priorityColor;

    final subtasks = (task['subtasks'] as List?) ?? [];
    final subtasksTotal = subtasks.length;
    final subtasksDone = subtasks.where((s) => s is Map && s['done'] == true).length;
    final allSubtasksDone = subtasksTotal > 0 && subtasksDone == subtasksTotal;

    Color dlBg;
    Color dlBorder;
    Color dlText;
    if (info.cls == 'overdue') {
      dlBg = colors.redBg;
      dlBorder = colors.redBorder;
      dlText = colors.redSoft;
    } else if (info.cls == 'today') {
      dlBg = colors.orangeBg;
      dlBorder = colors.orangeBorder;
      dlText = colors.orange;
    } else if (info.cls == 'soon') {
      dlBg = colors.goldBg;
      dlBorder = colors.goldBorder;
      dlText = colors.goldLight;
    } else {
      dlBg = colors.blueBg;
      dlBorder = colors.blueBorder;
      dlText = colors.blueSoft;
    }

    final className = task['className']?.toString() ?? '';
    final deadline = task['deadline']?.toString() ?? '';
    final earnedPoints = (task['earnedPoints'] as num?)?.toInt() ?? 0;
    final notes = task['notes']?.toString() ?? '';
    final pendingSync = task['_pendingSync'] == true;

    return Opacity(
      opacity: isCompleted ? 0.72 : 1.0,
      child: Container(
        margin: const EdgeInsets.only(bottom: 9),
        decoration: BoxDecoration(
          color: isCompleted ? colors.bgCardAlt : colors.bgCard,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: colors.border),
          boxShadow: !colors.isDark
              ? const [
                  BoxShadow(
                    color: Color.fromRGBO(15, 23, 42, 0.04),
                    offset: Offset(0, 1),
                    blurRadius: 4,
                  ),
                ]
              : null,
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: leftBarColor),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 13),
                  child: Row(
                    children: [
                      InkWell(
                        onTap: onToggle,
                        borderRadius: BorderRadius.circular(13),
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isCompleted ? colors.blue : Colors.transparent,
                            border: Border.all(
                              color: isCompleted ? colors.blue : colors.textDim,
                              width: 2,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: isCompleted
                              ? const Icon(LucideIcons.check, size: 13, color: Colors.white)
                              : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: InkWell(
                          onTap: onView,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildTitle(colors, isCompleted),
                              const SizedBox(height: 7),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  if (className.isNotEmpty)
                                    _BadgePill(
                                      bg: colors.purpleBg,
                                      border: colors.purpleBorder,
                                      icon: LucideIcons.graduationCap,
                                      iconColor: colors.purpleSoft,
                                      label: className,
                                      textColor: colors.purpleSoft,
                                    ),
                                  if (!isCompleted && deadline.isNotEmpty)
                                    _BadgePill(
                                      bg: dlBg,
                                      border: dlBorder,
                                      icon: info.cls == 'overdue'
                                          ? LucideIcons.alertTriangle
                                          : LucideIcons.calendar,
                                      iconColor: dlText,
                                      label: info.label,
                                      textColor: dlText,
                                    ),
                                  if (!isCompleted &&
                                      task['reminderAt'] != null &&
                                      reminderLabel.isNotEmpty)
                                    _BadgePill(
                                      bg: colors.blueBg,
                                      border: colors.blueBorder,
                                      icon: MdiIcons.bellRingOutline,
                                      iconColor: colors.blueLight,
                                      label: reminderLabel,
                                      textColor: colors.blueSoft,
                                    ),
                                  if (isCompleted)
                                    if (earnedPoints > 0)
                                      _BadgePill(
                                        bg: colors.greenBg,
                                        border: colors.greenBorder,
                                        icon: LucideIcons.check,
                                        iconColor: colors.greenSoft,
                                        label: '+$earnedPoints',
                                        textColor: colors.greenSoft,
                                      )
                                    else
                                      const SizedBox.shrink()
                                  else
                                    _BadgePill(
                                      bg: colors.goldBg,
                                      border: colors.goldBorder,
                                      icon: MdiIcons.star,
                                      iconColor: colors.gold,
                                      label: '+${pts.points}',
                                      textColor: colors.goldLight,
                                    ),
                                  if (subtasksTotal > 0)
                                    _BadgePill(
                                      bg: allSubtasksDone ? colors.greenBg : colors.blueBg,
                                      border: allSubtasksDone ? colors.greenBorder : colors.blueBorder,
                                      icon: LucideIcons.listChecks,
                                      iconColor: allSubtasksDone ? colors.greenSoft : colors.blueSoft,
                                      label: '$subtasksDone/$subtasksTotal',
                                      textColor: allSubtasksDone ? colors.greenSoft : colors.blueSoft,
                                    ),
                                  if (notes.trim().isNotEmpty)
                                    _BadgePill(
                                      bg: colors.pinkBg,
                                      border: colors.pinkBorder,
                                      icon: LucideIcons.stickyNote,
                                      iconColor: colors.pink,
                                      label: 'Notes',
                                      textColor: colors.pink,
                                    ),
                                  if (pendingSync)
                                    _BadgePill(
                                      bg: colors.goldBg,
                                      border: colors.goldBorder,
                                      icon: MdiIcons.cloudUploadOutline,
                                      iconColor: colors.gold,
                                      label: 'Pending Sync',
                                      textColor: colors.goldLight,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          InkWell(
                            onTap: onEdit,
                            borderRadius: BorderRadius.circular(10),
                            child: Padding(
                              padding: const EdgeInsets.all(9),
                              child: Icon(LucideIcons.pencil, size: 15, color: colors.textMuted),
                            ),
                          ),
                          InkWell(
                            onTap: onDelete,
                            borderRadius: BorderRadius.circular(10),
                            child: Padding(
                              padding: const EdgeInsets.all(9),
                              child: Icon(LucideIcons.trash2, size: 15, color: colors.red),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BadgePill extends StatelessWidget {
  final Color bg;
  final Color border;
  final IconData icon;
  final Color iconColor;
  final String label;
  final Color textColor;

  const _BadgePill({
    required this.bg,
    required this.border,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: iconColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
