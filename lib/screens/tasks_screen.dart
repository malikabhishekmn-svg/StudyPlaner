import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import '../constants/game_config.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../utils/helpers.dart';
import '../widgets/add_task_wizard_modal.dart';
import '../widgets/exam_countdown_card.dart';
import '../widgets/glass_card.dart';
import '../widgets/task_card.dart';
import '../widgets/task_modals.dart';

const int _completedPreviewLimit = 10;

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  final _searchCtrl = TextEditingController();
  String _sortBy = 'deadline';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showSortModal(BuildContext context, AppProvider app) {
    final colors = app.colors;
    showDialog<void>(
      context: context,
      barrierColor: const Color.fromRGBO(15, 23, 42, 0.6),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: colors.bgCard,
              borderRadius: BorderRadius.circular(AppRadius.xl),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Sort Tasks',
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                ...sortOptions.map((opt) {
                  final active = _sortBy == opt.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      onTap: () {
                        setState(() => _sortBy = opt.value);
                        Navigator.of(ctx).pop();
                      },
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 46),
                        padding: const EdgeInsets.symmetric(
                            vertical: 12, horizontal: 14),
                        decoration: BoxDecoration(
                          color: active ? colors.blueBg : colors.bgInput,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(
                            color: active ? colors.blue : colors.border,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  resolveMdiIcon(opt.icon),
                                  size: 16,
                                  color: active ? colors.blue : colors.textMuted,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  opt.label,
                                  style: TextStyle(
                                    color: active
                                        ? colors.blue
                                        : colors.textSecondary,
                                    fontSize: 13,
                                    fontWeight: active
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            if (active)
                              Icon(LucideIcons.check,
                                  size: 14, color: colors.blue),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;

    if (app.addTaskModalVisible) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !app.addTaskModalVisible) return;
        final initial = app.prefilledDeadline;
        app.setAddTaskModalVisible(false);
        app.setPrefilledDeadline('');
        AddTaskWizardModal.show(context, initialDeadline: initial);
      });
    }

    final search = _searchCtrl.text;
    var filtered = List<Map<String, dynamic>>.from(app.allTasks);
    if (search.trim().isNotEmpty) {
      final s = search.toLowerCase().trim();
      filtered = filtered.where((t) {
        return (t['title']?.toString() ?? '').toLowerCase().contains(s) ||
            (t['className']?.toString() ?? '').toLowerCase().contains(s) ||
            (t['notes']?.toString() ?? '').toLowerCase().contains(s);
      }).toList();
    }

    final pendingList =
        filtered.where((t) => t['completed'] != true).toList();
    final completedList =
        filtered.where((t) => t['completed'] == true).toList();

    pendingList.sort((a, b) {
      switch (_sortBy) {
        case 'deadline':
          final aI = getDeadlineInfo(
            a['deadline']?.toString(),
            !a.containsKey('reminderAt') ? a['deadlineTime']?.toString() : null,
          );
          final bI = getDeadlineInfo(
            b['deadline']?.toString(),
            !b.containsKey('reminderAt') ? b['deadlineTime']?.toString() : null,
          );
          if (aI.priority != bI.priority) return aI.priority.compareTo(bI.priority);
          return (a['createdAt']?.toString() ?? '')
              .compareTo(b['createdAt']?.toString() ?? '');
        case 'created':
          return (b['createdAt']?.toString() ?? '')
              .compareTo(a['createdAt']?.toString() ?? '');
        case 'oldest':
          return (a['createdAt']?.toString() ?? '')
              .compareTo(b['createdAt']?.toString() ?? '');
        case 'points':
          return calculatePoints(b['deadline']?.toString())
              .points
              .compareTo(calculatePoints(a['deadline']?.toString()).points);
        case 'alpha':
          return (a['title']?.toString() ?? '')
              .compareTo(b['title']?.toString() ?? '');
        case 'alpha-desc':
          return (b['title']?.toString() ?? '')
              .compareTo(a['title']?.toString() ?? '');
        default:
          return 0;
      }
    });

    completedList.sort((a, b) {
      final bTime = DateTime.tryParse(
                  (b['completedAt'] ?? b['createdAt'] ?? '').toString())
              ?.millisecondsSinceEpoch ??
          0;
      final aTime = DateTime.tryParse(
                  (a['completedAt'] ?? a['createdAt'] ?? '').toString())
              ?.millisecondsSinceEpoch ??
          0;
      return bTime.compareTo(aTime);
    });

    final totalCount = app.allTasks.length;
    final completedCount =
        app.allTasks.where((t) => t['completed'] == true).length;
    final pendingCount = totalCount - completedCount;

    final visibleCompleted =
        completedList.take(_completedPreviewLimit).toList();
    final hasMoreCompleted = completedList.length > _completedPreviewLimit;
    final currentSort = sortOptions.firstWhere(
      (s) => s.value == _sortBy,
      orElse: () => sortOptions.first,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // PROMINENT PRIMARY ADD TASK CTA
        InkWell(
          onTap: () => AddTaskWizardModal.show(context),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            decoration: BoxDecoration(
              color: colors.blue,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              boxShadow: [
                BoxShadow(
                  color: colors.blue.withOpacity(0.25),
                  offset: const Offset(0, 6),
                  blurRadius: 12,
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: const Color.fromRGBO(255, 255, 255, 0.2),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(LucideIcons.plus, size: 16, color: Colors.white),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Add Task',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 1),
                      Text(
                        'Create study goal, set reminder & sub-tasks',
                        style: TextStyle(
                          color: Color.fromRGBO(255, 255, 255, 0.82),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  LucideIcons.chevronRight,
                  size: 16,
                  color: Color.fromRGBO(255, 255, 255, 0.85),
                ),
              ],
            ),
          ),
        ),

        // A/L EXAM COUNTDOWN & STUDY TREE
        const ExamCountdownCard(),

        // SEARCH & SORT CARD
        GlassCard(
          margin: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                style: TextStyle(color: colors.textPrimary, fontSize: 14),
                decoration: InputDecoration(
                  prefixIcon:
                      Icon(LucideIcons.search, size: 15, color: colors.textMuted),
                  suffixIcon: search.trim().isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() {});
                          },
                          icon: Icon(LucideIcons.x,
                              size: 15, color: colors.textMuted),
                        )
                      : null,
                  hintText: 'Search tasks by title or class...',
                  hintStyle: TextStyle(color: colors.textDim),
                  filled: true,
                  fillColor: colors.bgInput,
                  contentPadding: const EdgeInsets.symmetric(vertical: 11),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    borderSide: BorderSide(color: colors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    borderSide: BorderSide(color: colors.blue),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _showSortModal(context, app),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 44),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: colors.bgInput,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(color: colors.border),
                        ),
                        child: Row(
                          children: [
                            Icon(resolveMdiIcon(currentSort.icon),
                                size: 15, color: colors.blue),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                currentSort.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: colors.textSecondary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Icon(LucideIcons.chevronDown,
                                size: 13, color: colors.textMuted),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () => ManageClassesModal.show(context),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: colors.bgInput,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: colors.border),
                      ),
                      child: Row(
                        children: [
                          Icon(LucideIcons.graduationCap,
                              size: 13, color: colors.blue),
                          const SizedBox(width: 6),
                          Text(
                            'Classes',
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: app.clearCompletedTasks,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: colors.bgInput,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: colors.border),
                      ),
                      child: Row(
                        children: [
                          Icon(LucideIcons.checkCheck,
                              size: 13, color: colors.textSecondary),
                          const SizedBox(width: 6),
                          Text(
                            'Clear Done',
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (search.trim().isNotEmpty) ...[
                const SizedBox(height: 9),
                Row(
                  children: [
                    Icon(MdiIcons.informationOutline,
                        size: 13, color: colors.textMuted),
                    const SizedBox(width: 6),
                    Text(
                      '${filtered.length} result${filtered.length != 1 ? 's' : ''} for "$search"',
                      style: TextStyle(color: colors.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),

        // TASK LIST
        if (filtered.isEmpty)
          GlassCard(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
            child: Column(
              children: [
                Icon(
                  search.trim().isNotEmpty
                      ? MdiIcons.magnifyClose
                      : MdiIcons.clipboardCheckOutline,
                  size: 38,
                  color: colors.textDim,
                ),
                const SizedBox(height: 10),
                Text(
                  app.allTasks.isEmpty
                      ? 'No tasks yet! Tap "+ Add Task" above to start.'
                      : search.trim().isNotEmpty
                          ? 'No tasks found for "$search"'
                          : 'No tasks.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.textMuted, fontSize: 15),
                ),
              ],
            ),
          )
        else ...[
          ...pendingList.map((task) => TaskCard(
                task: task,
                search: search,
                onToggle: () => app.toggleTask(
                  task['id'].toString(),
                  task['completed'] == true,
                ),
                onView: () => ViewTaskModal.show(context, task),
                onEdit: () => EditTaskModal.show(context, task),
                onDelete: () => app.deleteTask(task['id'].toString()),
              )),
          if (completedList.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 8, bottom: 12),
              decoration: BoxDecoration(
                color: colors.bgCard,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: colors.greenBorder),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  InkWell(
                    onTap: app.toggleCompletedExpanded,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 48),
                      color: colors.greenBg,
                      padding: const EdgeInsets.symmetric(
                          vertical: 13, horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(LucideIcons.checkCircle2,
                                  size: 15, color: colors.green),
                              const SizedBox(width: 8),
                              Text(
                                'Completed Tasks',
                                style: TextStyle(
                                  color: colors.greenSoft,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: colors.bgCard,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.pill),
                                  border: Border.all(color: colors.greenBorder),
                                ),
                                child: Text(
                                  '${completedList.length}',
                                  style: TextStyle(
                                    color: colors.greenSoft,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Icon(
                            app.completedExpanded
                                ? LucideIcons.chevronUp
                                : LucideIcons.chevronDown,
                            size: 14,
                            color: colors.greenSoft,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (app.completedExpanded)
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        children: [
                          ...visibleCompleted.map((task) => TaskCard(
                                task: task,
                                search: search,
                                onToggle: () => app.toggleTask(
                                  task['id'].toString(),
                                  task['completed'] == true,
                                ),
                                onView: () => ViewTaskModal.show(context, task),
                                onEdit: () => EditTaskModal.show(context, task),
                                onDelete: () =>
                                    app.deleteTask(task['id'].toString()),
                              )),
                          if (hasMoreCompleted)
                            InkWell(
                              onTap: () => CompletedTasksModal.show(
                                context,
                                tasks: completedList,
                                onView: (t) => ViewTaskModal.show(context, t),
                                onEdit: (t) => EditTaskModal.show(context, t),
                              ),
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              child: Container(
                                constraints:
                                    const BoxConstraints(minHeight: 44),
                                margin: const EdgeInsets.only(top: 4),
                                decoration: BoxDecoration(
                                  color: colors.bgInput,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.md),
                                  border: Border.all(color: colors.border),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(MdiIcons.history,
                                        size: 16, color: colors.blue),
                                    const SizedBox(width: 8),
                                    Text(
                                      'View All Completed (${completedList.length})',
                                      style: TextStyle(
                                        color: colors.blue,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],

        // SUMMARY STATS BAR
        GlassCard(
          margin: const EdgeInsets.only(top: 4),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          child: Row(
            children: [
              _SummaryCell(
                  label: 'TOTAL',
                  value: '$totalCount',
                  valueColor: colors.textPrimary,
                  labelColor: colors.textMuted),
              _SummaryCell(
                  label: 'COMPLETED',
                  value: '$completedCount',
                  valueColor: colors.green,
                  labelColor: colors.textMuted),
              _SummaryCell(
                  label: 'POINTS',
                  value: '${app.totalEarnedPoints}',
                  valueColor: colors.gold,
                  labelColor: colors.textMuted),
              _SummaryCell(
                  label: 'PENDING',
                  value: '$pendingCount',
                  valueColor: colors.blue,
                  labelColor: colors.textMuted),
            ],
          ),
        ),
      ],
    );
  }
}

class _SummaryCell extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final Color labelColor;

  const _SummaryCell({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              color: labelColor,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
