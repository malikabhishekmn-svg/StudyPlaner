import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'helpers.dart';

class ExamDisplayModeOption {
  final String id;
  final String label;
  final String short;
  const ExamDisplayModeOption({
    required this.id,
    required this.label,
    required this.short,
  });
}

const List<ExamDisplayModeOption> examDisplayModes = [
  ExamDisplayModeOption(id: 'days', label: 'Days Left', short: 'Days'),
  ExamDisplayModeOption(id: 'exact', label: 'Exact (D:H:M)', short: 'D:H:M'),
  ExamDisplayModeOption(id: 'weeks', label: 'Weeks Left', short: 'Weeks'),
  ExamDisplayModeOption(id: 'months', label: 'Months & Days', short: 'Months'),
];

class StudyTreeStageInfo {
  final int stage;
  final int health;
  final String label;
  final String shortLabel;
  final Color color;
  final String prompt;

  const StudyTreeStageInfo({
    required this.stage,
    required this.health,
    required this.label,
    required this.shortLabel,
    required this.color,
    required this.prompt,
  });
}

const Map<int, StudyTreeStageInfo> studyTreeStages = {
  5: StudyTreeStageInfo(
    stage: 5,
    health: 100,
    label: 'Thriving Blooming Tree',
    shortLabel: 'Blooming',
    color: Color(0xFF10B981),
    prompt: 'Lush canopy & blossoms! Streak going strong.',
  ),
  4: StudyTreeStageInfo(
    stage: 4,
    health: 75,
    label: 'Healthy Growing Tree',
    shortLabel: 'Healthy',
    color: Color(0xFF22C55E),
    prompt: 'Great focus today! Keep building your streak.',
  ),
  3: StudyTreeStageInfo(
    stage: 3,
    health: 50,
    label: 'Growing Sapling',
    shortLabel: 'Sapling',
    color: Color(0xFF3B82F6),
    prompt: 'Complete a task today to grow your tree.',
  ),
  2: StudyTreeStageInfo(
    stage: 2,
    health: 25,
    label: 'Wilting Tree',
    shortLabel: 'Wilting',
    color: Color(0xFFF59E0B),
    prompt: 'No tasks for 48h+. Complete a task to water it!',
  ),
  1: StudyTreeStageInfo(
    stage: 1,
    health: 10,
    label: 'Withered Tree',
    shortLabel: 'Withered',
    color: Color(0xFFEF4444),
    prompt: 'Inactive for 72h+. Complete any task to revive it!',
  ),
};

class StudyTreeState {
  final int stage;
  final int health;
  final String label;
  final String shortLabel;
  final Color color;
  final String prompt;
  final int completedTodayCount;
  final double? hoursInactive;
  final String? lastActivityIso;

  const StudyTreeState({
    required this.stage,
    required this.health,
    required this.label,
    required this.shortLabel,
    required this.color,
    required this.prompt,
    required this.completedTodayCount,
    required this.hoursInactive,
    required this.lastActivityIso,
  });
}

StudyTreeState computeTreeState({
  List<Map<String, dynamic>> allTasks = const [],
  int currentStreak = 0,
  String? lastStudyActivityAt,
  int? storedHealth,
  int? nowMs,
}) {
  final currentMs = nowMs ?? DateTime.now().millisecondsSinceEpoch;
  final todayStr = getTodayStr();
  int completedTodayCount = 0;
  int latestCompletedMs = 0;

  for (final t in allTasks) {
    if (t['completed'] == true) {
      final completedAt = t['completedAt']?.toString();
      if (completedAt != null && completedAt.startsWith(todayStr)) {
        completedTodayCount += 1;
      }
      if (completedAt != null) {
        final dt = DateTime.tryParse(completedAt);
        if (dt != null && dt.millisecondsSinceEpoch > latestCompletedMs) {
          latestCompletedMs = dt.millisecondsSinceEpoch;
        }
      }
    }
  }

  final storedDt =
      lastStudyActivityAt != null ? DateTime.tryParse(lastStudyActivityAt) : null;
  final storedActivityMs = storedDt?.millisecondsSinceEpoch ?? 0;
  final lastActivityMs = math.max(storedActivityMs, latestCompletedMs);

  final double? hoursInactive = lastActivityMs > 0
      ? math.max(0.0, (currentMs - lastActivityMs) / (1000 * 60 * 60))
      : null;

  int stage = 3;
  int health = 50;

  if (completedTodayCount >= 1 && currentStreak >= 3) {
    stage = 5;
    health = 100;
  } else if (completedTodayCount >= 1) {
    stage = 4;
    health = math.max(75, math.min(100, storedHealth ?? 75));
  } else if (hoursInactive != null && hoursInactive >= 72) {
    stage = 1;
    health = 10;
  } else if (hoursInactive != null && hoursInactive >= 48) {
    stage = 2;
    health = 25;
  } else {
    stage = 3;
    health = 50;
  }

  final base = studyTreeStages[stage]!;
  return StudyTreeState(
    stage: base.stage,
    health: health,
    label: base.label,
    shortLabel: base.shortLabel,
    color: base.color,
    prompt: base.prompt,
    completedTodayCount: completedTodayCount,
    hoursInactive: hoursInactive,
    lastActivityIso: lastActivityMs > 0
        ? DateTime.fromMillisecondsSinceEpoch(lastActivityMs).toUtc().toIso8601String()
        : null,
  );
}

class ExamCountdownInfo {
  final bool isSet;
  final bool isPast;
  final String primaryText;
  final String secondaryText;
  final int days;
  final int hours;
  final int minutes;

  const ExamCountdownInfo({
    required this.isSet,
    required this.isPast,
    required this.primaryText,
    required this.secondaryText,
    required this.days,
    required this.hours,
    required this.minutes,
  });
}

ExamCountdownInfo formatExamCountdown(
  String? examDateIso, [
  String displayMode = 'days',
  int? nowMs,
]) {
  if (examDateIso == null || examDateIso.isEmpty) {
    return const ExamCountdownInfo(
      isSet: false,
      isPast: false,
      primaryText: 'Set Exam Date',
      secondaryText: 'Tap to set your G.C.E. A/L target date',
      days: 0,
      hours: 0,
      minutes: 0,
    );
  }

  final target = DateTime.tryParse(examDateIso)?.toLocal();
  if (target == null) {
    return const ExamCountdownInfo(
      isSet: false,
      isPast: false,
      primaryText: 'Set Exam Date',
      secondaryText: 'Invalid date — tap to update',
      days: 0,
      hours: 0,
      minutes: 0,
    );
  }

  final currentMs = nowMs ?? DateTime.now().millisecondsSinceEpoch;
  final diffMs = target.millisecondsSinceEpoch - currentMs;
  final dateLabel = DateFormat('MMM d, y').format(target);

  if (diffMs <= 0) {
    return ExamCountdownInfo(
      isSet: true,
      isPast: true,
      primaryText: 'Exam Time!',
      secondaryText: 'Target: $dateLabel',
      days: 0,
      hours: 0,
      minutes: 0,
    );
  }

  final totalMinutes = (diffMs / (1000 * 60)).floor();
  final totalHours = (totalMinutes / 60).floor();
  final totalDays = (totalHours / 24).floor();
  final remHours = totalHours % 24;
  final remMinutes = totalMinutes % 60;
  final ceilDays = math.max(1, (diffMs / (1000 * 60 * 60 * 24)).ceil());

  String primaryText;
  if (displayMode == 'exact') {
    final dd = totalDays.toString().padLeft(2, '0');
    final hh = remHours.toString().padLeft(2, '0');
    final mm = remMinutes.toString().padLeft(2, '0');
    primaryText = '${dd}d : ${hh}h : ${mm}m';
  } else if (displayMode == 'weeks') {
    final weeks = (totalDays / 7).floor();
    final days = totalDays % 7;
    primaryText = '$weeks Week${weeks != 1 ? 's' : ''}, $days Day${days != 1 ? 's' : ''}';
  } else if (displayMode == 'months') {
    final months = (totalDays / 30).floor();
    final days = totalDays % 30;
    primaryText = '$months Month${months != 1 ? 's' : ''}, $days Day${days != 1 ? 's' : ''}';
  } else {
    primaryText = '$ceilDays Day${ceilDays != 1 ? 's' : ''}';
  }

  return ExamCountdownInfo(
    isSet: true,
    isPast: false,
    primaryText: primaryText,
    secondaryText: 'G.C.E. A/L • $dateLabel',
    days: totalDays,
    hours: remHours,
    minutes: remMinutes,
  );
}
