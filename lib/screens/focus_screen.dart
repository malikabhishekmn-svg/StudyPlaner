import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';

const String _hasSeenPomodoroGuideKey = 'has_seen_pomodoro_guide';

class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key});

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeShowFirstTimeGuide();
    });
  }

  Future<void> _maybeShowFirstTimeGuide() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final seen = prefs.getBool(_hasSeenPomodoroGuideKey) ?? false;
      if (!seen && mounted) {
        await _showPomodoroGuide(markSeenOnClose: true);
      }
    } catch (_) {}
  }

  Future<void> _showPomodoroGuide({bool markSeenOnClose = true}) async {
    final colors = context.read<AppProvider>().colors;
    const steps = [
      (
        icon: LucideIcons.target,
        title: '1. Pick a Study Task',
        desc: 'Select an active task below or run a free study sprint.',
      ),
      (
        icon: LucideIcons.flame,
        title: '2. Focus for 25 Mins',
        desc: 'Stay completely focused until your Pomodoro alarm rings.',
      ),
      (
        icon: LucideIcons.coffee,
        title: '3. Take a 5-Min Break',
        desc: 'Step away, stretch, and rest your mind between sprints.',
      ),
      (
        icon: LucideIcons.repeat,
        title: '4. Repeat 4 Cycles for 15 Mins',
        desc: 'After 4 focus sessions, enjoy a refreshing 15-minute long break.',
      ),
    ];

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: colors.bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: BorderSide(color: colors.border),
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: colors.blueBg,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: colors.blueBorder),
                      ),
                      child: Icon(
                        LucideIcons.timer,
                        size: 20,
                        color: colors.blue,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'How Pomodoro Works',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: colors.textPrimary,
                            ),
                          ),
                          Text(
                            'Deep focus in structured intervals',
                            style: TextStyle(
                              fontSize: 12,
                              color: colors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                for (final st in steps)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.bgInput,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: colors.border),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: colors.blueBg,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          child: Icon(st.icon, size: 17, color: colors.blueSoft),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                st.title,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: colors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                st.desc,
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.35,
                                  color: colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 6),
                ElevatedButton.icon(
                  onPressed: () async {
                    if (markSeenOnClose) {
                      try {
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.setBool(_hasSeenPomodoroGuideKey, true);
                      } catch (_) {}
                    }
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                  icon: const Icon(LucideIcons.play, size: 16),
                  label: const Text(
                    'Start Focusing',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (markSeenOnClose) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_hasSeenPomodoroGuideKey, true);
      } catch (_) {}
    }
  }

  String _formatClock(int totalSeconds) {
    final safe = totalSeconds.clamp(0, 99 * 60 + 59);
    final mins = safe ~/ 60;
    final secs = safe % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  Color _modeAccent(String mode, AppColors colors) {
    switch (mode) {
      case 'short':
        return colors.green;
      case 'long':
        return colors.purple;
      default:
        return colors.blue;
    }
  }

  void _openTaskPicker(BuildContext context, AppProvider app) {
    final colors = app.colors;
    final pending = app.allTasks.where((t) => t['completed'] != true).toList();

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Link Focus Task',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Choose a study task for this Pomodoro session.',
                style: TextStyle(fontSize: 12, color: colors.textMuted),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      leading: Icon(
                        LucideIcons.sparkles,
                        size: 18,
                        color: app.focusTaskId == null
                            ? colors.blue
                            : colors.textMuted,
                      ),
                      title: Text(
                        'Free Study Session',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: colors.textPrimary,
                        ),
                      ),
                      trailing: app.focusTaskId == null
                          ? Icon(LucideIcons.check,
                              size: 18, color: colors.blue)
                          : null,
                      onTap: () {
                        app.setFocusTaskId(null);
                        Navigator.of(ctx).pop();
                      },
                    ),
                    for (final task in pending)
                      ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        leading: Icon(
                          LucideIcons.checkCircle2,
                          size: 18,
                          color: app.focusTaskId == task['id']?.toString()
                              ? colors.blue
                              : colors.textMuted,
                        ),
                        title: Text(
                          task['title']?.toString() ?? 'Untitled Task',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: colors.textPrimary,
                          ),
                        ),
                        subtitle: (task['className']?.toString() ?? '')
                                .isNotEmpty
                            ? Text(
                                task['className'].toString(),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: colors.textMuted,
                                ),
                              )
                            : null,
                        trailing: app.focusTaskId == task['id']?.toString()
                            ? Icon(LucideIcons.check,
                                size: 18, color: colors.blue)
                            : null,
                        onTap: () {
                          app.setFocusTaskId(task['id']?.toString());
                          Navigator.of(ctx).pop();
                        },
                      ),
                    if (pending.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: Text(
                          'No pending tasks right now. Enjoy a free study sprint!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.textMuted,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;
    final accent = _modeAccent(app.focusMode, colors);

    Map<String, dynamic>? linkedTask;
    if (app.focusTaskId != null) {
      for (final t in app.allTasks) {
        if (t['id']?.toString() == app.focusTaskId && t['completed'] != true) {
          linkedTask = t;
          break;
        }
      }
    }

    final cycleCount = app.todayFocusSessions % 4;
    final adjustStep = app.focusMode == 'short' ? 1 : 5;
    final alert = app.focusCompletionAlert;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Focus Header with ? Guide Icon
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pomodoro Focus',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: colors.textPrimary,
                      ),
                    ),
                    Text(
                      'Structured study sprints & mindful breaks',
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Tooltip(
                message: 'Pomodoro Guide',
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  onTap: () => _showPomodoroGuide(markSeenOnClose: true),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: colors.bgCard,
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.border),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      LucideIcons.helpCircle,
                      size: 17,
                      color: colors.blueSoft,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        if (alert != null) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.greenBg,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: colors.greenBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(LucideIcons.bellRing,
                        size: 18, color: colors.greenSoft),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        alert.title,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: app.dismissFocusCompletionAlert,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          LucideIcons.x,
                          size: 16,
                          color: colors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  alert.message,
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: () {
                        app.dismissFocusCompletionAlert();
                        if (!app.focusRunning) {
                          app.toggleFocusRunning();
                        }
                      },
                      icon: const Icon(LucideIcons.play, size: 14),
                      label: Text(
                        'Start ${alert.nextModeLabel}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: app.dismissFocusCompletionAlert,
                      child: Text(
                        'Dismiss',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: colors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],

        // Preset Mode Segmented Bar
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: colors.bgCard,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              _ModeChip(
                label: 'Focus',
                active: app.focusMode == 'focus',
                accent: colors.blue,
                colors: colors,
                onTap: () => app.setFocusMode('focus'),
              ),
              const SizedBox(width: 4),
              _ModeChip(
                label: 'Short Break',
                active: app.focusMode == 'short',
                accent: colors.green,
                colors: colors,
                onTap: () => app.setFocusMode('short'),
              ),
              const SizedBox(width: 4),
              _ModeChip(
                label: 'Long Break',
                active: app.focusMode == 'long',
                accent: colors.purple,
                colors: colors,
                onTap: () => app.setFocusMode('long'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Main Timer Ring Card
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          decoration: BoxDecoration(
            color: colors.bgCard,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: accent.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(color: accent.withOpacity(0.35)),
                    ),
                    child: Text(
                      app.focusModeLabel.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                        color: accent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Circular Progress Ring & Countdown (Isolated ValueListenableBuilder — zero full-tree rebuilds!)
              SizedBox(
                width: 232,
                height: 232,
                child: ValueListenableBuilder<int>(
                  valueListenable: app.focusSecondsNotifier,
                  builder: (context, remainingSecs, _) {
                    final totalSecs = app.focusTotalSeconds;
                    final progress = totalSecs <= 0
                        ? 0.0
                        : (1.0 - (remainingSecs / totalSecs)).clamp(0.0, 1.0);
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        CustomPaint(
                          size: const Size(232, 232),
                          painter: _RingPainter(
                            progress: progress,
                            trackColor: colors.border,
                            progressColor: accent,
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _formatClock(remainingSecs),
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 52,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -1.5,
                                color: colors.textPrimary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _DurationStepBtn(
                                  icon: LucideIcons.minus,
                                  enabled: !app.focusRunning,
                                  colors: colors,
                                  onTap: () =>
                                      app.adjustFocusMinutes(-adjustStep),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  '${app.focusDurationMinutes} min',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: colors.textMuted,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                _DurationStepBtn(
                                  icon: LucideIcons.plus,
                                  enabled: !app.focusRunning,
                                  colors: colors,
                                  onTap: () =>
                                      app.adjustFocusMinutes(adjustStep),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 22),

              // Controls: Reset, Play/Pause, Skip
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _RoundIconBtn(
                    icon: LucideIcons.rotateCcw,
                    tooltip: 'Reset Timer',
                    colors: colors,
                    onTap: app.resetFocusTimer,
                  ),
                  const SizedBox(width: 16),
                  Material(
                    color: accent,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      onTap: app.toggleFocusRunning,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 28, vertical: 14),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              app.focusRunning
                                  ? LucideIcons.pause
                                  : LucideIcons.play,
                              size: 18,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              app.focusRunning ? 'Pause' : 'Start',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  _RoundIconBtn(
                    icon: LucideIcons.skipForward,
                    tooltip: 'Skip Session',
                    colors: colors,
                    onTap: app.skipFocusSession,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Linked Task Selector
        InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: () => _openTaskPicker(context, app),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: colors.bgCard,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: colors.blueBg,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(color: colors.blueBorder),
                  ),
                  child: Icon(
                    LucideIcons.target,
                    size: 18,
                    color: colors.blueSoft,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Working On',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: colors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        linkedTask != null
                            ? (linkedTask['title']?.toString() ??
                                'Selected Task')
                            : 'Free Study Session',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: colors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  LucideIcons.chevronRight,
                  size: 18,
                  color: colors.textDim,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Today's Focus Sessions Summary Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.bgCard,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.greenBg,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(color: colors.greenBorder),
                ),
                child: Icon(
                  MdiIcons.timerCheckOutline,
                  size: 20,
                  color: colors.greenSoft,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Today's Focus Sessions",
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${app.todayFocusSessions} sessions • ${app.todayFocusMinutes} min studied',
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: List.generate(4, (idx) {
                  final filled = idx < cycleCount;
                  return Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(left: 5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled ? colors.green : colors.border,
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ModeChip extends StatelessWidget {
  final String label;
  final bool active;
  final Color accent;
  final AppColors colors;
  final VoidCallback onTap;

  const _ModeChip({
    required this.label,
    required this.active,
    required this.accent,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? accent.withOpacity(0.16) : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(
              color: active ? accent.withOpacity(0.45) : Colors.transparent,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: active ? FontWeight.w700 : FontWeight.w600,
              color: active ? accent : colors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _DurationStepBtn extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final AppColors colors;
  final VoidCallback onTap;

  const _DurationStepBtn({
    required this.icon,
    required this.enabled,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      onTap: enabled ? onTap : null,
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: colors.bgInput,
          shape: BoxShape.circle,
          border: Border.all(color: colors.borderSubtle),
        ),
        child: Icon(
          icon,
          size: 13,
          color: enabled ? colors.textSecondary : colors.textDim,
        ),
      ),
    );
  }
}

class _RoundIconBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final AppColors colors;
  final VoidCallback onTap;

  const _RoundIconBtn({
    required this.icon,
    required this.tooltip,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        onTap: onTap,
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: colors.bgInput,
            shape: BoxShape.circle,
            border: Border.all(color: colors.border),
          ),
          child: Icon(
            icon,
            size: 19,
            color: colors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;

  const _RingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 10.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final progressPaint = Paint()
      ..color = progressColor
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress.clamp(0.0, 1.0),
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor;
  }
}
