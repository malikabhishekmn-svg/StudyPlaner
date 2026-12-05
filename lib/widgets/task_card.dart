import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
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
      color: colors.textPrimary.withOpacity(isCompleted ? 0.58 : 1.0),
      fontSize: 15,
      fontWeight: FontWeight.w700,
      height: 1.32,
      decoration: isCompleted ? TextDecoration.lineThrough : TextDecoration.none,
    );

    final q = search.trim();
    if (q.isEmpty) {
      return Text(
        title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: baseStyle,
      );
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

    return RichText(
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(style: baseStyle, children: spans),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.watch<AppProvider>().colors;
    final isCompleted = task['completed'] == true;

    final className = task['className']?.toString().trim() ?? '';
    final deadline = task['deadline']?.toString().trim() ?? '';
    final info = getDeadlineInfo(
      deadline.isNotEmpty ? deadline : null,
      !task.containsKey('reminderAt') ? task['deadlineTime']?.toString() : null,
    );
    final reminderDateObj = getTaskReminderDate(task);
    final reminderLabel = reminderDateObj != null
        ? formatReminderDisplay(reminderDateObj)
        : '';

    final priority = task['priority']?.toString();
    final priorityColor = priority == 'high'
        ? colors.red
        : priority == 'low'
            ? colors.green
            : colors.blue;
    final leftBarColor = isCompleted ? colors.green : priorityColor;

    final subtasks = (task['subtasks'] as List?) ?? [];
    final subtasksTotal = subtasks.length;
    final subtasksDone =
        subtasks.where((s) => s is Map && s['done'] == true).length;
    final allSubtasksDone = subtasksTotal > 0 && subtasksDone == subtasksTotal;

    // Single compact subtitle line: Subject + primary date/time
    final subtitleParts = <String>[];
    if (className.isNotEmpty) {
      subtitleParts.add(className);
    }
    if (deadline.isNotEmpty) {
      subtitleParts.add(info.label);
    } else if (reminderLabel.isNotEmpty) {
      subtitleParts.add(reminderLabel);
    }
    final subtitleText = subtitleParts.join(' • ');
    final subtitleIsOverdue =
        !isCompleted && deadline.isNotEmpty && info.cls == 'overdue';

    return Opacity(
      opacity: isCompleted ? 0.68 : 1.0,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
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
                child: InkWell(
                  onTap: onView,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 12,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        InkWell(
                          onTap: onToggle,
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isCompleted
                                  ? colors.blue
                                  : Colors.transparent,
                              border: Border.all(
                                color: isCompleted
                                    ? colors.blue
                                    : colors.textDim,
                                width: 2,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: isCompleted
                                ? const Icon(
                                    LucideIcons.check,
                                    size: 13,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _buildTitle(colors, isCompleted),
                              if (subtitleText.isNotEmpty || subtasksTotal > 0) ...[
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    if (subtitleText.isNotEmpty)
                                      Flexible(
                                        child: Text(
                                          subtitleText,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: subtitleIsOverdue
                                                ? colors.redSoft
                                                : colors.textMuted,
                                            fontSize: 12,
                                            fontWeight: subtitleIsOverdue
                                                ? FontWeight.w600
                                                : FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    if (subtitleText.isNotEmpty &&
                                        subtasksTotal > 0)
                                      const SizedBox(width: 8),
                                    if (subtasksTotal > 0)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: allSubtasksDone
                                              ? colors.greenBg
                                              : colors.blueBg,
                                          borderRadius: BorderRadius.circular(
                                            AppRadius.pill,
                                          ),
                                          border: Border.all(
                                            color: allSubtasksDone
                                                ? colors.greenBorder
                                                : colors.blueBorder,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              LucideIcons.listChecks,
                                              size: 10.5,
                                              color: allSubtasksDone
                                                  ? colors.greenSoft
                                                  : colors.blueSoft,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              '$subtasksDone/$subtasksTotal',
                                              style: TextStyle(
                                                color: allSubtasksDone
                                                    ? colors.greenSoft
                                                    : colors.blueSoft,
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ],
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
                                padding: const EdgeInsets.all(8),
                                child: Icon(
                                  LucideIcons.pencil,
                                  size: 15,
                                  color: colors.textMuted,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: onDelete,
                              borderRadius: BorderRadius.circular(10),
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Icon(
                                  LucideIcons.trash2,
                                  size: 15,
                                  color: colors.red,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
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
