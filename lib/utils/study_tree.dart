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
    label: 'Blooming & Fruiting Tree',
    shortLabel: 'Blooming',
    color: Color(0xFF10B981),
    prompt: 'Flourishing blossoms & ripe fruits! Streak going strong.',
  ),
  4: StudyTreeStageInfo(
    stage: 4,
    health: 75,
    label: 'Healthy Full Tree',
    shortLabel: 'Healthy',
    color: Color(0xFF22C55E),
    prompt: 'Lush full canopy active! Keep your consistency going.',
  ),
  3: StudyTreeStageInfo(
    stage: 3,
    health: 50,
    label: 'Growing Tree',
    shortLabel: 'Growing',
    color: Color(0xFF3B82F6),
    prompt: 'Complete tasks today to grow your canopy further.',
  ),
  2: StudyTreeStageInfo(
    stage: 2,
    health: 30,
    label: 'Young Sapling',
    shortLabel: 'Sapling',
    color: Color(0xFF38BDF8),
    prompt: 'Your sapling is branching out. Keep completing tasks!',
  ),
  1: StudyTreeStageInfo(
    stage: 1,
    health: 15,
    label: 'Tiny Sprout',
    shortLabel: 'Sprout',
    color: Color(0xFF4ADE80),
    prompt: 'Fresh sprout! Complete any study task to water and grow it.',
  ),
};

class StudyTreeState {
  final int stage;
  final int health;
  final String label;
  final String shortLabel;
  final Color color;
  final String prompt;
  final bool isWilted;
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
    this.isWilted = false,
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

  int completedTotal = 0;
  bool hasOverduePending = false;
  for (final t in allTasks) {
    if (t['completed'] == true) {
      completedTotal += 1;
    } else {
      final dl = t['deadline']?.toString() ?? '';
      if (dl.isNotEmpty && dl.compareTo(todayStr) < 0) {
        hasOverduePending = true;
      }
    }
  }
  final double completionRatio =
      allTasks.isEmpty ? 0.5 : (completedTotal / allTasks.length).clamp(0.0, 1.0);

  int stage = 3;
  int health = 50;
  bool isWilted = false;

  if (completedTodayCount >= 1 && (currentStreak >= 3 || completionRatio >= 0.9)) {
    stage = 5;
    health = 100;
  } else if ((hoursInactive != null && hoursInactive >= 48 && completedTodayCount == 0) ||
      (hasOverduePending && completedTodayCount == 0 && (hoursInactive == null || hoursInactive >= 24))) {
    stage = 4;
    health = 72;
    isWilted = true;
  } else if (completedTodayCount >= 1) {
    stage = 4;
    health = math.max(75, math.min(89, storedHealth ?? 75));
  } else if (allTasks.isEmpty) {
    stage = 3;
    health = 50;
  } else {
    final pct = (completionRatio * 100).round();
    if (pct >= 90) {
      stage = 5;
      health = pct;
    } else if (pct >= 71) {
      stage = 4;
      health = pct;
    } else if (pct >= 46) {
      stage = 3;
      health = pct;
    } else if (pct >= 21) {
      stage = 2;
      health = pct;
    } else {
      stage = 1;
      health = math.max(10, pct);
    }
  }

  final base = studyTreeStages[stage]!;
  return StudyTreeState(
    stage: base.stage,
    health: health,
    label: isWilted ? 'Thirsty Full Tree' : base.label,
    shortLabel: isWilted ? 'Thirsty' : base.shortLabel,
    color: isWilted ? const Color(0xFFF59E0B) : base.color,
    prompt: isWilted
        ? 'No recent activity — complete a task to water & revive it!'
        : base.prompt,
    isWilted: isWilted,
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

  final parsedTarget = parseExamDateLocal(examDateIso);
  if (parsedTarget == null) {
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

  final now = nowMs != null
      ? DateTime.fromMillisecondsSinceEpoch(nowMs)
      : DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(parsedTarget.year, parsedTarget.month, parsedTarget.day);
  final rawDiffDays = target.difference(today).inDays;
  final remainingDays = rawDiffDays.clamp(0, 99999);
  final dateLabel = DateFormat('MMM d, y').format(target);

  if (remainingDays <= 0) {
    return ExamCountdownInfo(
      isSet: true,
      isPast: rawDiffDays < 0,
      primaryText: rawDiffDays == 0 ? 'Exam Day!' : 'Exam Completed',
      secondaryText: 'G.C.E. A/L • $dateLabel',
      days: 0,
      hours: 0,
      minutes: 0,
    );
  }

  final diffFromNowMs = math.max(0, target.millisecondsSinceEpoch - now.millisecondsSinceEpoch);
  final totalMinutes = (diffFromNowMs / (1000 * 60)).floor();
  final totalHours = (totalMinutes / 60).floor();
  final exactDays = (totalHours / 24).floor();
  final remHours = totalHours % 24;
  final remMinutes = totalMinutes % 60;

  String primaryText;
  if (displayMode == 'exact') {
    final dd = exactDays.toString().padLeft(2, '0');
    final hh = remHours.toString().padLeft(2, '0');
    final mm = remMinutes.toString().padLeft(2, '0');
    primaryText = '${dd}d : ${hh}h : ${mm}m';
  } else if (displayMode == 'weeks') {
    final weeks = remainingDays ~/ 7;
    final days = remainingDays % 7;
    primaryText = '$weeks Week${weeks != 1 ? 's' : ''}, $days Day${days != 1 ? 's' : ''}';
  } else if (displayMode == 'months') {
    final months = remainingDays ~/ 30;
    final days = remainingDays % 30;
    primaryText = '$months Month${months != 1 ? 's' : ''}, $days Day${days != 1 ? 's' : ''}';
  } else {
    primaryText = '$remainingDays Day${remainingDays != 1 ? 's' : ''}';
  }

  return ExamCountdownInfo(
    isSet: true,
    isPast: false,
    primaryText: primaryText,
    secondaryText: 'G.C.E. A/L • $dateLabel',
    days: remainingDays,
    hours: remHours,
    minutes: remMinutes,
  );
}
