import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/game_config.dart';
import '../utils/helpers.dart';
import '../utils/study_tree.dart';
import 'notification_service.dart';

const String widgetTasksSnapshotKey = 'studyPlannerWidgetSnapshot';
const String tasksCacheKey = 'studyPlannerTasks';
const String statsCacheKey = 'studyPlannerStats';
const String offlineQueueKey = 'studyPlannerOfflineQueue';
const String examConfigKey = 'studyPlannerExamConfig';
const String treeStateKey = 'studyPlannerTreeState';
const String widgetAppearanceKey = 'studyPlannerWidgetAppearance';

@pragma('vm:entry-point')
Future<void> widgetBackgroundCallback(Uri? uri) async {
  if (uri == null) return;
  if (uri.host == 'toggle_task' || uri.pathSegments.contains('toggle_task')) {
    final taskId = uri.queryParameters['taskId'];
    if (taskId != null && taskId.isNotEmpty) {
      await WidgetService.handleWidgetToggleTask(taskId);
    }
  }
}

class WidgetService {
  static bool _registered = false;
  static const MethodChannel _nativeWidgetChannel =
      MethodChannel('com.roxyofficial.studyplan/widgets');

  static const String _tasksProviderQualified =
      'com.roxyofficial.studyplan.TasksWidgetProvider';
  static const String _countdownProviderQualified =
      'com.roxyofficial.studyplan.ALCountdownWidgetProvider';
  static const String _calendarProviderQualified =
      'com.roxyofficial.studyplan.CalendarWidgetProvider';

  static Future<void> initialize() async {
    if (kIsWeb || _registered) return;
    _registered = true;
    try {
      await HomeWidget.registerInteractivityCallback(widgetBackgroundCallback);
    } catch (e) {
      debugPrint('HomeWidget callback registration error: $e');
    }
  }

  static Map<String, dynamic> buildCalendarWeeks(List<Map<String, dynamic>> allTasks) {
    final now = DateTime.now();
    final year = now.year;
    final month = now.month;
    final todayStr = getTodayStr();

    final firstWeekday = DateTime(year, month, 1).weekday; // 1=Mon..7=Sun
    final firstDaySunIndex = firstWeekday % 7; // 0=Sun..6=Sat
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final daysInPrevMonth = DateTime(year, month, 0).day;

    final byDate = <String, List<Map<String, dynamic>>>{};
    for (final t in allTasks) {
      final dl = t['deadline']?.toString();
      if (dl == null || dl.isEmpty) continue;
      byDate.putIfAbsent(dl, () => []).add(t);
    }

    final cells = <Map<String, dynamic>>[];
    for (int i = firstDaySunIndex - 1; i >= 0; i--) {
      cells.add({'day': daysInPrevMonth - i, 'otherMonth': true});
    }

    for (int d = 1; d <= daysInMonth; d++) {
      final dateStr =
          '$year-${month.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';
      final list = byDate[dateStr] ?? [];
      String? dotColor;
      if (list.isNotEmpty) {
        final hasOverdue =
            list.any((t) => t['completed'] != true && dateStr.compareTo(todayStr) < 0);
        final allDone = list.every((t) => t['completed'] == true);
        dotColor = hasOverdue
            ? '#EF4444'
            : allDone
                ? '#10B981'
                : '#F59E0B';
      }
      cells.add({
        'day': d,
        'otherMonth': false,
        'isToday': dateStr == todayStr,
        'dotColor': dotColor,
      });
    }

    final rem = (7 - (cells.length % 7)) % 7;
    for (int i = 1; i <= rem; i++) {
      cells.add({'day': i, 'otherMonth': true});
    }

    final weeks = <List<Map<String, dynamic>>>[];
    for (int i = 0; i < cells.length; i += 7) {
      weeks.add(cells.sublist(i, math.min(i + 7, cells.length)));
    }

    final taskDates = <String, String>{};
    for (final entry in byDate.entries) {
      final dateStr = entry.key;
      final list = entry.value;
      if (list.isEmpty) continue;
      final hasOverdue =
          list.any((t) => t['completed'] != true && dateStr.compareTo(todayStr) < 0);
      final allDone = list.every((t) => t['completed'] == true);
      taskDates[dateStr] = hasOverdue
          ? 'red'
          : allDone
              ? 'green'
              : 'amber';
    }

    return {
      'monthTitle': DateFormat('MMMM y').format(now),
      'todayDayLabel': DateFormat('EEE d').format(now),
      'weeks': weeks,
      'taskDates': taskDates,
    };
  }

  static bool _syncInProgress = false;
  static Future<void> Function()? _queuedSyncRunner;
  static final List<Completer<void>> _queuedWaiters = [];

  static Future<void> _enqueueSync(Future<void> Function() task) async {
    if (_syncInProgress) {
      final completer = Completer<void>();
      _queuedSyncRunner = task;
      _queuedWaiters.add(completer);
      return completer.future;
    }

    _syncInProgress = true;
    try {
      await task();
      while (_queuedSyncRunner != null) {
        final nextTask = _queuedSyncRunner!;
        final waiters = List<Completer<void>>.from(_queuedWaiters);
        _queuedSyncRunner = null;
        _queuedWaiters.clear();
        try {
          await nextTask();
          for (final w in waiters) {
            if (!w.isCompleted) w.complete();
          }
        } catch (e, st) {
          for (final w in waiters) {
            if (!w.isCompleted) w.completeError(e, st);
          }
        }
      }
    } finally {
      _syncInProgress = false;
      if (_queuedWaiters.isNotEmpty) {
        for (final w in _queuedWaiters) {
          if (!w.isCompleted) w.complete();
        }
        _queuedWaiters.clear();
      }
    }
  }

  static Future<void> syncTasksToHomeWidget(
    List<Map<String, dynamic>> allTasks, {
    String? examDate,
    String examDisplayMode = 'days',
    int currentStreak = 0,
    String? lastStudyActivityAt,
    int? treeHealth,
    String? widgetTheme,
    int? widgetOpacity,
    String? widgetAccent,
    String? widgetStyle,
    String? appThemeMode,
    String? taskSortOrder,
    int archivedCompletedCount = 0,
  }) {
    return syncAllWidgets(
      allTasks,
      examDate: examDate,
      examDisplayMode: examDisplayMode,
      currentStreak: currentStreak,
      lastStudyActivityAt: lastStudyActivityAt,
      treeHealth: treeHealth,
      widgetTheme: widgetTheme,
      widgetOpacity: widgetOpacity,
      widgetAccent: widgetAccent,
      widgetStyle: widgetStyle,
      appThemeMode: appThemeMode,
      taskSortOrder: taskSortOrder,
      archivedCompletedCount: archivedCompletedCount,
    );
  }

  static Map<String, dynamic> buildWidgetPayload(
    List<Map<String, dynamic>> allTasks, {
    String? examDate,
    String examDisplayMode = 'days',
    int currentStreak = 0,
    String? lastStudyActivityAt,
    int? treeHealth,
    String taskSortOrder = 'deadline',
    int archivedCompletedCount = 0,
  }) {
    final todayStr = getTodayStr();
    final dateLabel = DateFormat('EEE, MMM d').format(DateTime.now());

    final pending = allTasks.where((t) => t['completed'] != true).toList();
    sortPendingTasks(pending, taskSortOrder);

    final mappedTasks = pending.take(25).map((t) {
      final deadline = t['deadline']?.toString() ?? '';
      final reminderAt = t['reminderAt']?.toString();
      final deadlineTime = t['deadlineTime']?.toString();
      final className = t['className']?.toString() ?? '';
      final createdAt = t['createdAt']?.toString() ?? '';

      String meta = '';
      if (reminderAt != null && reminderAt.isNotEmpty) {
        meta = formatReminderDisplay(reminderAt);
      } else if (deadlineTime != null && deadlineTime.isNotEmpty) {
        meta = formatTimeDisplay(deadlineTime);
      } else if (className.isNotEmpty) {
        meta = className;
      } else if (deadline.isNotEmpty) {
        meta = formatDateDisplay(deadline);
      }

      return {
        'id': t['id']?.toString() ?? '',
        'title': t['title']?.toString() ?? 'Untitled Task',
        'completed': t['completed'] == true,
        'deadline': deadline,
        if (deadlineTime != null && deadlineTime.isNotEmpty)
          'deadlineTime': deadlineTime,
        if (reminderAt != null && reminderAt.isNotEmpty)
          'reminderAt': reminderAt,
        if (className.isNotEmpty) 'className': className,
        'createdAt': createdAt,
        'points': calculatePoints(deadline).points,
        'isOverdue': deadline.isNotEmpty && deadline.compareTo(todayStr) < 0,
        'meta': meta,
      };
    }).toList();

    final countdown = formatExamCountdown(examDate, examDisplayMode);
    final tree = computeTreeState(
      allTasks: allTasks,
      currentStreak: currentStreak,
      lastStudyActivityAt: lastStudyActivityAt,
      storedHealth: treeHealth,
    );
    final calendar = buildCalendarWeeks(allTasks);
    final parsedExamDate = parseExamDateLocal(examDate);
    final examDateStr =
        parsedExamDate != null ? getDateStrFromDate(parsedExamDate) : '';
    calendar['examDateStr'] = examDateStr;

    final completedCount =
        math.max(0, allTasks.length - pending.length) + archivedCompletedCount;

    return {
      'tasks': mappedTasks,
      'taskSortOrder': taskSortOrder,
      'dateLabel': dateLabel,
      'totalCount': allTasks.length + archivedCompletedCount,
      'completedCount': completedCount,
      'pendingCount': pending.length,
      'taskDates': calendar['taskDates'],
      'countdown': {
        'primaryText': countdown.primaryText,
        'secondaryText': countdown.secondaryText,
        'examDateIso': examDateStr,
        'examYear': parsedExamDate?.year ?? 0,
        'examMonth': parsedExamDate?.month ?? 0,
        'examDay': parsedExamDate?.day ?? 0,
        'examDisplayMode': examDisplayMode,
        'treeStage': tree.stage,
        'treeHealth': tree.health,
        'treeShortLabel': tree.shortLabel,
        'treeColor': colorToHex(tree.color),
        'treeIsWilted': tree.isWilted,
      },
      'calendar': calendar,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    };
  }

  static Future<void> syncAllWidgets(
    List<Map<String, dynamic>> allTasks, {
    String? examDate,
    String examDisplayMode = 'days',
    int currentStreak = 0,
    String? lastStudyActivityAt,
    int? treeHealth,
    String? widgetTheme,
    int? widgetOpacity,
    String? widgetAccent,
    String? widgetStyle,
    String? appThemeMode,
    String? taskSortOrder,
    int archivedCompletedCount = 0,
  }) {
    final snapshotTasks = allTasks
        .map((t) => Map<String, dynamic>.from(t))
        .toList();
    return _enqueueSync(() => _performSyncAllWidgets(
          snapshotTasks,
          examDate: examDate,
          examDisplayMode: examDisplayMode,
          currentStreak: currentStreak,
          lastStudyActivityAt: lastStudyActivityAt,
          treeHealth: treeHealth,
          widgetTheme: widgetTheme,
          widgetOpacity: widgetOpacity,
          widgetAccent: widgetAccent,
          widgetStyle: widgetStyle,
          appThemeMode: appThemeMode,
          taskSortOrder: taskSortOrder,
          archivedCompletedCount: archivedCompletedCount,
        ));
  }

  static Future<void> _performSyncAllWidgets(
    List<Map<String, dynamic>> allTasks, {
    String? examDate,
    String examDisplayMode = 'days',
    int currentStreak = 0,
    String? lastStudyActivityAt,
    int? treeHealth,
    String? widgetTheme,
    int? widgetOpacity,
    String? widgetAccent,
    String? widgetStyle,
    String? appThemeMode,
    String? taskSortOrder,
    int archivedCompletedCount = 0,
  }) async {
    SharedPreferences? prefs;
    String resolvedSortOrder = taskSortOrder ?? 'deadline';
    String resolvedThemeMode = appThemeMode == 'light' ? 'light' : 'dark';
    try {
      prefs = await SharedPreferences.getInstance();
      if (taskSortOrder == null) {
        final savedSort = prefs.getString('task_sort_order');
        if (savedSort != null && savedSort.isNotEmpty) {
          resolvedSortOrder = savedSort;
        }
      }
      if (appThemeMode == null) {
        resolvedThemeMode =
            prefs.getString('studyPlannerThemeMode') == 'light' ? 'light' : 'dark';
      }
    } catch (_) {}

    final payload = buildWidgetPayload(
      allTasks,
      examDate: examDate,
      examDisplayMode: examDisplayMode,
      currentStreak: currentStreak,
      lastStudyActivityAt: lastStudyActivityAt,
      treeHealth: treeHealth,
      taskSortOrder: resolvedSortOrder,
      archivedCompletedCount: archivedCompletedCount,
    );

    Map<String, dynamic> appearance = {
      'theme': widgetTheme ?? (resolvedThemeMode == 'light' ? 'light' : 'amoled'),
      'opacity': widgetOpacity ?? 96,
      'accent': widgetAccent ?? 'blue',
      'style': widgetStyle ?? 'modern',
    };

    final countdownMap = Map<String, dynamic>.from(payload['countdown'] as Map);
    final examYear = (countdownMap['examYear'] as num?)?.toInt() ?? 0;
    final examMonth = (countdownMap['examMonth'] as num?)?.toInt() ?? 0;
    final examDay = (countdownMap['examDay'] as num?)?.toInt() ?? 0;
    final examDateIsoOnly = countdownMap['examDateIso']?.toString() ?? '';

    try {
      prefs ??= await SharedPreferences.getInstance();
      await prefs.setString(widgetTasksSnapshotKey, jsonEncode(payload));
      await prefs.setInt('exam_year', examYear);
      await prefs.setInt('exam_month', examMonth);
      await prefs.setInt('exam_day', examDay);
      await prefs.setString('exam_date_iso', examDateIsoOnly);
      if (widgetTheme == null || widgetOpacity == null || widgetAccent == null || widgetStyle == null) {
        final rawApp = prefs.getString(widgetAppearanceKey);
        if (rawApp != null && rawApp.isNotEmpty) {
          final parsed = Map<String, dynamic>.from(jsonDecode(rawApp) as Map);
          appearance = {
            'theme': widgetTheme ?? parsed['theme']?.toString() ?? (resolvedThemeMode == 'light' ? 'light' : 'amoled'),
            'opacity': widgetOpacity ?? (parsed['opacity'] as num?)?.toInt() ?? 96,
            'accent': widgetAccent ?? parsed['accent']?.toString() ?? 'blue',
            'style': widgetStyle ?? parsed['style']?.toString() ?? 'modern',
          };
        }
      }
    } catch (_) {}

    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

    try {
      final countdownMap = Map<String, dynamic>.from(payload['countdown'] as Map);
      await Future.wait([
        HomeWidget.saveWidgetData<String>(
          'task_sort_order',
          resolvedSortOrder,
        ),
        HomeWidget.saveWidgetData<int>(
          'widget_total_tasks_count',
          (payload['totalCount'] as num).toInt(),
        ),
        HomeWidget.saveWidgetData<int>(
          'widget_completed_tasks_count',
          (payload['completedCount'] as num).toInt(),
        ),
        HomeWidget.saveWidgetData<int>(
          'widget_pending_tasks_count',
          (payload['pendingCount'] as num).toInt(),
        ),
        HomeWidget.saveWidgetData<String>(
          'widget_task_dates_json',
          jsonEncode(payload['taskDates'] ?? <String, String>{}),
        ),
        HomeWidget.saveWidgetData<String>(
          'widget_exam_date_iso',
          examDateIsoOnly,
        ),
        HomeWidget.saveWidgetData<String>(
          'exam_date_iso',
          examDateIsoOnly,
        ),
        HomeWidget.saveWidgetData<int>(
          'exam_year',
          examYear,
        ),
        HomeWidget.saveWidgetData<int>(
          'exam_month',
          examMonth,
        ),
        HomeWidget.saveWidgetData<int>(
          'exam_day',
          examDay,
        ),
        HomeWidget.saveWidgetData<int>(
          'widget_tree_health',
          (countdownMap['treeHealth'] as num).toInt(),
        ),
        HomeWidget.saveWidgetData<int>(
          'widget_tree_stage',
          (countdownMap['treeStage'] as num).toInt(),
        ),
        HomeWidget.saveWidgetData<bool>(
          'widget_tree_wilted',
          countdownMap['treeIsWilted'] == true,
        ),
        HomeWidget.saveWidgetData<String>(
          'widget_theme_mode',
          resolvedThemeMode,
        ),
        HomeWidget.saveWidgetData<String>(
          'widget_payload',
          jsonEncode(payload),
        ),
        HomeWidget.saveWidgetData<String>(
          'widget_appearance_json',
          jsonEncode(appearance),
        ),
        HomeWidget.saveWidgetData<String>(
          'widget_tasks_json',
          jsonEncode({
            'tasks': payload['tasks'],
            'taskSortOrder': resolvedSortOrder,
            'dateLabel': payload['dateLabel'],
            'totalCount': payload['totalCount'],
            'completedCount': payload['completedCount'],
            'pendingCount': payload['pendingCount'],
          }),
        ),
        HomeWidget.saveWidgetData<String>(
          'widget_countdown_json',
          jsonEncode(countdownMap),
        ),
        HomeWidget.saveWidgetData<String>(
          'widget_calendar_json',
          jsonEncode(payload['calendar']),
        ),
      ]);

      await Future.wait([
        HomeWidget.updateWidget(qualifiedAndroidName: _tasksProviderQualified),
        HomeWidget.updateWidget(qualifiedAndroidName: _countdownProviderQualified),
        HomeWidget.updateWidget(qualifiedAndroidName: _calendarProviderQualified),
      ]);

      try {
        await _nativeWidgetChannel.invokeMethod<bool>('refreshAllWidgets');
      } catch (_) {}
    } catch (e) {
      debugPrint('Widget sync error: $e');
    }
  }

  static Future<Map<String, dynamic>?> handleWidgetToggleTask(String taskId) async {
    if (taskId.isEmpty) return null;
    final prefs = await SharedPreferences.getInstance();

    List<Map<String, dynamic>> allTasks = [];
    try {
      final raw = prefs.getString(tasksCacheKey);
      if (raw != null && raw.isNotEmpty) {
        allTasks = (jsonDecode(raw) as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      }
    } catch (_) {}

    Map<String, dynamic> statsNow = {};
    try {
      final raw = prefs.getString(statsCacheKey);
      if (raw != null && raw.isNotEmpty) {
        statsNow = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      }
    } catch (_) {}

    Map<String, dynamic> examCfg = {};
    try {
      final raw = prefs.getString(examConfigKey);
      if (raw != null && raw.isNotEmpty) {
        examCfg = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      }
    } catch (_) {}

    Map<String, dynamic> treeState = {};
    try {
      final raw = prefs.getString(treeStateKey);
      if (raw != null && raw.isNotEmpty) {
        treeState = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      }
    } catch (_) {}

    final targetIdx = allTasks.indexWhere((t) => t['id']?.toString() == taskId);
    if (targetIdx == -1 || allTasks[targetIdx]['completed'] == true) {
      return null;
    }

    final target = allTasks[targetIdx];
    final today = getTodayStr();
    final yesterdayStr = getDateStrFromDate(
      DateTime.now().subtract(const Duration(days: 1)),
    );

    int newStreak = (statsNow['currentStreak'] as num?)?.toInt() ?? 0;
    bool isFirstToday = false;
    if (statsNow['lastCompletedDate'] == today) {
      isFirstToday = false;
    } else if (statsNow['lastCompletedDate'] == yesterdayStr) {
      newStreak += 1;
      isFirstToday = true;
    } else {
      newStreak = 1;
      isFirstToday = true;
    }

    final basePoints = calculatePoints(target['deadline']?.toString()).points;
    final streakBonus = isFirstToday ? getDailyStreakBonus(newStreak) : 0;
    final totalAddedPoints = basePoints + streakBonus;
    final newBest =
        math.max((statsNow['bestStreak'] as num?)?.toInt() ?? 0, newStreak);
    final currentUnlocked = ((statsNow['unlockedAchievements'] as List?) ?? [])
        .map((e) => e.toString())
        .toList();

    final statsCheck = AchievementStatsCheck(
      completedTasks: ((statsNow['completedTasks'] as num?)?.toInt() ?? 0) + 1,
      points: ((statsNow['totalPoints'] as num?)?.toInt() ?? 0) + totalAddedPoints,
      bestStreak: newBest,
    );
    for (final a in achievements) {
      if (!currentUnlocked.contains(a.id) && a.check(statsCheck)) {
        currentUnlocked.add(a.id);
      }
    }

    final nowIso = DateTime.now().toUtc().toIso8601String();
    final prevHealth = (treeState['treeHealth'] as num?)?.toInt() ??
        (statsNow['treeHealth'] as num?)?.toInt() ??
        50;
    final nextHealth = math.min(100, prevHealth + 25);

    final taskPatch = {
      'completed': true,
      'earnedPoints': totalAddedPoints,
      'completedAt': nowIso,
    };

    allTasks[targetIdx] = {
      ...target,
      ...taskPatch,
      '_pendingSync': true,
    };

    final updatedStats = {
      ...statsNow,
      'totalPoints': ((statsNow['totalPoints'] as num?)?.toInt() ?? 0) + totalAddedPoints,
      'completedTasks': ((statsNow['completedTasks'] as num?)?.toInt() ?? 0) + 1,
      'currentStreak': newStreak,
      'bestStreak': newBest,
      'lastCompletedDate': today,
      'unlockedAchievements': currentUnlocked,
      'lastStudyActivityAt': nowIso,
      'treeHealth': nextHealth,
      'updatedAt': nowIso,
    };

    final updatedTree = {
      'treeHealth': nextHealth,
      'lastStudyActivityAt': nowIso,
    };

    await prefs.setString(tasksCacheKey, jsonEncode(allTasks));
    await prefs.setString(statsCacheKey, jsonEncode(updatedStats));
    await prefs.setString(treeStateKey, jsonEncode(updatedTree));
    await NotificationService.cancelTaskReminders(taskId);

    List<dynamic> queue = [];
    try {
      final rawQ = prefs.getString(offlineQueueKey);
      if (rawQ != null && rawQ.isNotEmpty) {
        queue = jsonDecode(rawQ) as List;
      }
    } catch (_) {}

    queue.add({
      'type': 'TOGGLE_TASK',
      'taskId': taskId,
      'taskPatch': taskPatch,
      'statsDelta': {
        'pointsDelta': totalAddedPoints,
        'completedDelta': 1,
        'currentStreak': newStreak,
        'bestStreak': newBest,
        'lastCompletedDate': today,
        'unlockedAchievements': currentUnlocked,
        'lastStudyActivityAt': nowIso,
        'treeHealth': nextHealth,
      },
      'queuedAt': nowIso,
    });
    await prefs.setString(offlineQueueKey, jsonEncode(queue));

    await syncAllWidgets(
      allTasks,
      examDate: examCfg['examDate']?.toString(),
      examDisplayMode: examCfg['examDisplayMode']?.toString() ?? 'days',
      currentStreak: newStreak,
      lastStudyActivityAt: nowIso,
      treeHealth: nextHealth,
    );

    return updatedStats;
  }
}
