import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import '../constants/game_config.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../utils/helpers.dart';
import '../widgets/add_task_wizard_modal.dart';
import '../widgets/al_profile_editor_modal.dart';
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
  String _selectedSubject = '';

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
                  final active = app.taskSortOrder == opt.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      onTap: () {
                        app.setTaskSortOrder(opt.value);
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

    final now = DateTime.now();
    final subjectOptions = <String>[];
    final seenSubjectsLower = <String>{};
    void addSubjectCandidate(String? raw) {
      final clean = raw?.trim() ?? '';
      if (clean.isEmpty) return;
      if (seenSubjectsLower.add(clean.toLowerCase())) {
        subjectOptions.add(clean);
      }
    }

    for (final c in app.allClasses) {
      addSubjectCandidate(c['name']?.toString());
    }
    for (final t in app.allTasks) {
      if (t['completed'] == true && isCompletedTaskExpired(t, now)) continue;
      addSubjectCandidate(t['className']?.toString());
    }

    final activeSubject = _selectedSubject.isNotEmpty &&
            seenSubjectsLower.contains(_selectedSubject.toLowerCase())
        ? _selectedSubject
        : '';

    final filtered = activeSubject.isEmpty
        ? List<Map<String, dynamic>>.from(app.allTasks)
        : app.allTasks
            .where((t) =>
                (t['className']?.toString().trim().toLowerCase() ?? '') ==
                activeSubject.toLowerCase())
            .toList();

    final pendingList =
        filtered.where((t) => t['completed'] != true).toList();
    final completedList = filtered
        .where((t) => t['completed'] == true && !isCompletedTaskExpired(t, now))
        .toList();

    sortPendingTasks(pendingList, app.taskSortOrder);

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

    final totalCount = pendingList.length + completedList.length;
    final completedCount = completedList.length;
    final pendingCount = pendingList.length;

    final visibleCompleted =
        completedList.take(_completedPreviewLimit).toList();
    final hasMoreCompleted = completedList.length > _completedPreviewLimit;
    final currentSort = sortOptions.firstWhere(
      (s) => s.value == app.taskSortOrder,
      orElse: () => sortOptions.first,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const CompleteProfileHomeCard(),
        // COMPACT QUICK CONTROLS BAR
        GlassCard(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => _showSortModal(context, app),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 42),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 9),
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
                  constraints: const BoxConstraints(minHeight: 42),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 9),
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
            ],
          ),
        ),

        // QUICK SUBJECT FILTER CHIPS
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 1 + subjectOptions.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final isAll = index == 0;
                final label = isAll ? 'All' : subjectOptions[index - 1];
                final selected = isAll
                    ? activeSubject.isEmpty
                    : activeSubject.toLowerCase() == label.toLowerCase();
                return InkWell(
                  onTap: () {
                    setState(() {
                      _selectedSubject = isAll ? '' : label;
                    });
                  },
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color:
                          selected ? const Color(0xFF3B82F6) : colors.bgCard,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(
                        color:
                            selected ? const Color(0xFF3B82F6) : colors.border,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      label,
                      style: TextStyle(
                        color: selected ? Colors.white : colors.textSecondary,
                        fontSize: 12.5,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),

        // TASK LIST
        if (pendingList.isEmpty && completedList.isEmpty)
          GlassCard(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
            child: Column(
              children: [
                Icon(
                  MdiIcons.clipboardCheckOutline,
                  size: 40,
                  color: colors.textDim,
                ),
                const SizedBox(height: 10),
                Text(
                  activeSubject.isEmpty
                      ? 'No tasks yet! Tap + below to add your first study goal.'
                      : 'No tasks for "$activeSubject" yet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.textMuted, fontSize: 14.5),
                ),
                if (activeSubject.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () => setState(() => _selectedSubject = ''),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: const Color(0xFF3B82F6),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: const Text(
                        'Show All Tasks',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          )
        else ...[
          ...pendingList.map((task) => TaskCard(
                task: task,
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
        const SizedBox(height: 74),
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
