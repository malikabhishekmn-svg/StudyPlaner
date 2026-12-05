import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../constants/game_config.dart';

String getTodayStr() {
  final now = DateTime.now();
  return getDateStrFromDate(now);
}

String getDateStrFromDate(DateTime date) {
  final y = date.year.toString();
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

String getTimeStrFromDate(DateTime date) {
  final h = date.hour.toString().padLeft(2, '0');
  final m = date.minute.toString().padLeft(2, '0');
  return '$h:$m';
}

DateTime? parseExamDateLocal(String? raw) {
  if (raw == null) return null;
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  final dateOnlyMatch = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(trimmed);
  if (dateOnlyMatch != null) {
    final y = int.tryParse(dateOnlyMatch.group(1)!);
    final m = int.tryParse(dateOnlyMatch.group(2)!);
    final d = int.tryParse(dateOnlyMatch.group(3)!);
    if (y != null && m != null && d != null) {
      return DateTime(y, m, d);
    }
  }
  final parsed = DateTime.tryParse(trimmed)?.toLocal();
  if (parsed == null) return null;
  return DateTime(parsed.year, parsed.month, parsed.day);
}

String normalizeExamDateStr(String? raw) {
  final dt = parseExamDateLocal(raw);
  if (dt == null) return '';
  return getDateStrFromDate(dt);
}

String? buildReminderIso(String? dateStr, [String timeStr = '09:00']) {
  if (dateStr == null || dateStr.isEmpty) return null;
  final parts = dateStr.split('-').map((e) => int.tryParse(e)).toList();
  if (parts.length < 3 || parts[0] == null || parts[1] == null || parts[2] == null) {
    return null;
  }
  final tParts = (timeStr.isEmpty ? '09:00' : timeStr).split(':').map((e) => int.tryParse(e)).toList();
  final hh = (tParts.isNotEmpty && tParts[0] != null) ? tParts[0]! : 9;
  final mm = (tParts.length > 1 && tParts[1] != null) ? tParts[1]! : 0;
  final dt = DateTime(parts[0]!, parts[1]!, parts[2]!, hh, mm, 0, 0);
  return dt.toUtc().toIso8601String();
}

({String reminderDate, String reminderTime}) splitReminderIso(String? reminderAt) {
  if (reminderAt == null || reminderAt.isEmpty) {
    return (reminderDate: '', reminderTime: '09:00');
  }
  final dt = DateTime.tryParse(reminderAt)?.toLocal();
  if (dt == null) return (reminderDate: '', reminderTime: '09:00');
  return (
    reminderDate: getDateStrFromDate(dt),
    reminderTime: getTimeStrFromDate(dt),
  );
}

DateTime? getTaskReminderDate(Map<String, dynamic>? task) {
  if (task == null) return null;
  final reminderAt = task['reminderAt'];
  if (reminderAt is String && reminderAt.isNotEmpty) {
    return DateTime.tryParse(reminderAt)?.toLocal();
  }
  if (!task.containsKey('reminderAt') &&
      task['deadline'] is String &&
      (task['deadline'] as String).isNotEmpty &&
      task['deadlineTime'] is String &&
      (task['deadlineTime'] as String).isNotEmpty) {
    final parts = (task['deadline'] as String).split('-').map((e) => int.tryParse(e)).toList();
    final tParts = (task['deadlineTime'] as String).split(':').map((e) => int.tryParse(e)).toList();
    if (parts.length < 3 || parts[0] == null || parts[1] == null || parts[2] == null) {
      return null;
    }
    final hh = (tParts.isNotEmpty && tParts[0] != null) ? tParts[0]! : 9;
    final mm = (tParts.length > 1 && tParts[1] != null) ? tParts[1]! : 0;
    return DateTime(parts[0]!, parts[1]!, parts[2]!, hh, mm, 0, 0);
  }
  return null;
}

String formatTimeDisplay(String? timeStr) {
  if (timeStr == null || timeStr.isEmpty) return '';
  final parts = timeStr.split(':');
  if (parts.length < 2) return timeStr;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null) return timeStr;
  final suffix = h >= 12 ? 'PM' : 'AM';
  final hour12 = h % 12 == 0 ? 12 : h % 12;
  return '$hour12:${m.toString().padLeft(2, '0')} $suffix';
}

String formatReminderDisplay(dynamic reminderAt) {
  if (reminderAt == null) return '';
  DateTime? dt;
  if (reminderAt is DateTime) {
    dt = reminderAt.toLocal();
  } else if (reminderAt is String && reminderAt.isNotEmpty) {
    dt = DateTime.tryParse(reminderAt)?.toLocal();
  }
  if (dt == null) return '';
  final dateStr = getDateStrFromDate(dt);
  final timeStr = formatTimeDisplay(getTimeStrFromDate(dt));
  return '${formatDateDisplay(dateStr)} • $timeStr';
}

({LevelTier currentLevel, LevelTier? nextLevel}) getLevelInfo([int points = 0]) {
  LevelTier currentLevel = levels[0];
  LevelTier? nextLevel;
  for (int i = 0; i < levels.length; i++) {
    if (points >= levels[i].minPoints) {
      currentLevel = levels[i];
      nextLevel = i + 1 < levels.length ? levels[i + 1] : null;
    } else {
      break;
    }
  }
  return (currentLevel: currentLevel, nextLevel: nextLevel);
}

int getDailyStreakBonus(int streak) {
  for (final tier in streakBonusTiers) {
    if (streak >= tier.minStreak) return tier.bonus;
  }
  return 0;
}

({int points, String label}) calculatePoints(String? deadlineStr) {
  if (deadlineStr == null || deadlineStr.isEmpty) {
    return (points: PointsConfig.noDeadline, label: 'No deadline');
  }
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final parsed = DateTime.tryParse('${deadlineStr}T00:00:00');
  if (parsed == null) {
    return (points: PointsConfig.noDeadline, label: 'No deadline');
  }
  final deadline = DateTime(parsed.year, parsed.month, parsed.day);
  final diffDays = deadline.difference(today).inDays;

  if (diffDays < 0) {
    final late = diffDays.abs();
    if (late == 1) return (points: PointsConfig.late1Day, label: '1 day late');
    if (late == 2) return (points: PointsConfig.late2Days, label: '2 days late');
    return (points: PointsConfig.late3Plus, label: '${late}d late (no bonus)');
  }
  if (diffDays == 0) return (points: PointsConfig.onTime, label: 'On time');
  if (diffDays == 1) return (points: PointsConfig.early1Day, label: '1 day early');
  if (diffDays == 2) return (points: PointsConfig.early2Days, label: '2 days early');
  if (diffDays == 3) return (points: PointsConfig.early3Days, label: '3 days early');
  return (points: PointsConfig.early1Week, label: '$diffDays days early');
}

String formatDateDisplay(String? dateStr) {
  if (dateStr == null || dateStr.isEmpty) return 'No deadline';
  final parsed = DateTime.tryParse('${dateStr}T00:00:00');
  if (parsed == null) return dateStr;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final date = DateTime(parsed.year, parsed.month, parsed.day);
  final diffDays = date.difference(today).inDays;
  if (diffDays == 0) return 'Today';
  if (diffDays == 1) return 'Tomorrow';
  if (diffDays == -1) return 'Yesterday';
  return DateFormat('MMM d').format(date);
}

({String label, String cls, int priority}) getDeadlineInfo(
  String? deadlineStr,
  String? deadlineTime,
) {
  if (deadlineStr == null || deadlineStr.isEmpty) {
    return (label: 'No deadline', cls: 'normal', priority: 9999999);
  }
  final parsed = DateTime.tryParse('${deadlineStr}T00:00:00');
  if (parsed == null) {
    return (label: 'No deadline', cls: 'normal', priority: 9999999);
  }
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final deadline = DateTime(parsed.year, parsed.month, parsed.day);
  final diffDays = deadline.difference(today).inDays;
  final timeSuffix =
      (deadlineTime != null && deadlineTime.isNotEmpty) ? ' • ${formatTimeDisplay(deadlineTime)}' : '';
  if (diffDays < 0) {
    return (label: 'Overdue ${diffDays.abs()}d$timeSuffix', cls: 'overdue', priority: diffDays);
  }
  if (diffDays == 0) return (label: 'Today$timeSuffix', cls: 'today', priority: 0);
  if (diffDays == 1) return (label: 'Tomorrow$timeSuffix', cls: 'soon', priority: 1);
  if (diffDays <= 3) return (label: '$diffDays days$timeSuffix', cls: 'soon', priority: diffDays);
  return (label: '${formatDateDisplay(deadlineStr)}$timeSuffix', cls: 'normal', priority: diffDays);
}

String formatNewsDate(String? isoStr) {
  if (isoStr == null || isoStr.isEmpty) return '';
  final dt = DateTime.tryParse(isoStr)?.toLocal();
  if (dt == null) return '';
  return DateFormat('MMM d, y').format(dt);
}

List<String> recalcAchievementsFromStats(Map<String, dynamic> stats) {
  final check = AchievementStatsCheck(
    completedTasks: (stats['completedTasks'] as num?)?.toInt() ?? 0,
    points: (stats['totalPoints'] as num?)?.toInt() ?? 0,
    bestStreak: (stats['bestStreak'] as num?)?.toInt() ?? 0,
  );
  final raw = (stats['unlockedAchievements'] as List?) ?? [];
  return raw
      .map((e) => e.toString())
      .where((id) {
        final idx = achievements.indexWhere((a) => a.id == id);
        return idx != -1 && achievements[idx].check(check);
      })
      .toList();
}

bool isPhotoAvatar(String? avatar, String? avatarType) {
  if (avatarType == 'photo') return true;
  if (avatar == null) return false;
  return avatar.startsWith('data:image') || avatar.startsWith('http');
}

({String name, Color color}) parseIconAvatar(String? avatar) {
  if (avatar != null && avatar.startsWith('icon:')) {
    final parts = avatar.split(':');
    final name = parts.length > 1 && parts[1].isNotEmpty ? parts[1] : 'book-open-page-variant';
    Color color = const Color(0xFF2563EB);
    if (parts.length > 2 && parts[2].isNotEmpty) {
      color = parseHexColor(parts[2], fallback: const Color(0xFF2563EB));
    }
    return (name: name, color: color);
  }
  return (name: 'book-open-page-variant', color: const Color(0xFF2563EB));
}

Color parseHexColor(String hex, {Color fallback = const Color(0xFF2563EB)}) {
  var cleaned = hex.trim().replaceAll('#', '');
  if (cleaned.length == 6) cleaned = 'FF$cleaned';
  final parsed = int.tryParse(cleaned, radix: 16);
  return parsed != null ? Color(parsed) : fallback;
}

String colorToHex(Color color) {
  final rgb = color.value & 0x00FFFFFF;
  return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

/// Compare two semantic version strings (e.g. "1.2.0" vs "1.3.0").
/// Returns -1 if current < latest, 0 if equal, 1 if current > latest.
int compareSemver(String? current, String? latest) {
  List<int> parse(String? v) {
    final clean = (v ?? '0').trim().replaceFirst(RegExp(r'^v', caseSensitive: false), '');
    return clean.split('.').map((part) {
      final digits = part.replaceAll(RegExp(r'[^0-9]'), '');
      return int.tryParse(digits) ?? 0;
    }).toList();
  }

  final a = parse(current);
  final b = parse(latest);
  final len = [a.length, b.length, 3].reduce((m, e) => e > m ? e : m);
  for (int i = 0; i < len; i++) {
    final numA = i < a.length ? a[i] : 0;
    final numB = i < b.length ? b[i] : 0;
    if (numA < numB) return -1;
    if (numA > numB) return 1;
  }
  return 0;
}

/// Shared task list comparator used across both TasksScreen and HomeWidget sync
/// so the home screen widget preserves the user's selected sort order.
void sortPendingTasks(List<Map<String, dynamic>> tasks, String sortBy) {
  tasks.sort((a, b) {
    switch (sortBy) {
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
            .toLowerCase()
            .compareTo((b['title']?.toString() ?? '').toLowerCase());
      case 'alpha-desc':
        return (b['title']?.toString() ?? '')
            .toLowerCase()
            .compareTo((a['title']?.toString() ?? '').toLowerCase());
      default:
        return 0;
    }
  });
}

/// Resolves a task's completion timestamp from `completedAt` (falling back to
/// `updatedAt` on legacy completed records).
DateTime? resolveCompletedAt(Map<String, dynamic> task) {
  final rawCompleted = task['completedAt']?.toString().trim() ?? '';
  if (rawCompleted.isNotEmpty) {
    final parsed = DateTime.tryParse(rawCompleted)?.toLocal();
    if (parsed != null) return parsed;
  }
  final rawUpdated = task['updatedAt']?.toString().trim() ?? '';
  if (rawUpdated.isNotEmpty) {
    final parsed = DateTime.tryParse(rawUpdated)?.toLocal();
    if (parsed != null) return parsed;
  }
  return null;
}

/// Returns true when a completed task is 7 or more days old and should be
/// pruned/archived from the active task list UI.
bool isCompletedTaskExpired(
  Map<String, dynamic> task, [
  DateTime? referenceNow,
]) {
  if (task['completed'] != true) return false;
  final completedAt = resolveCompletedAt(task);
  if (completedAt == null) return false;
  final now = referenceNow ?? DateTime.now();
  return now.difference(completedAt).inDays >= 7;
}
