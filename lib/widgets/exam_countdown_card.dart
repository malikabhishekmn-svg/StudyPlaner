import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../utils/helpers.dart';
import '../utils/study_tree.dart';
import 'exam_countdown_share_card.dart';
import 'glass_card.dart';
import 'study_tree_svg.dart';

class ExamCountdownCard extends StatefulWidget {
  const ExamCountdownCard({super.key});

  @override
  State<ExamCountdownCard> createState() => _ExamCountdownCardState();
}

class _ExamCountdownCardState extends State<ExamCountdownCard> {
  late int _nowMs;
  Timer? _timer;
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    _nowMs = DateTime.now().millisecondsSinceEpoch;
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) {
        setState(() {
          _nowMs = DateTime.now().millisecondsSinceEpoch;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _handleShareCountdown(
    BuildContext context,
    AppProvider app,
    ExamCountdownInfo countdown,
  ) async {
    if (_sharing) return;
    if (!countdown.isSet) {
      _openConfigModal(context, app);
      return;
    }
    setState(() => _sharing = true);
    try {
      await shareExamCountdownCard(context: context, app: app);
    } catch (e) {
      app.showToast('Unable to share countdown card: $e', type: 'error');
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  void _openConfigModal(BuildContext context, AppProvider app) {
    showDialog<void>(
      context: context,
      barrierColor: const Color.fromRGBO(2, 6, 23, 0.72),
      builder: (_) => _ExamConfigDialog(
        initialExamDate: app.examDate,
        initialMode: app.examDisplayMode,
        onSave: (iso, mode) => app.updateExamConfig(
          examDateValue: iso,
          updateDate: true,
          examDisplayModeValue: mode,
        ),
        onClear: () => app.updateExamConfig(
          examDateValue: null,
          updateDate: true,
          examDisplayModeValue: app.examDisplayMode,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;
    final countdown = formatExamCountdown(app.examDate, app.examDisplayMode, _nowMs);
    final tree = app.studyTree;

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: colors.blueBg,
                                borderRadius: BorderRadius.circular(AppRadius.pill),
                                border: Border.all(color: colors.blueBorder),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(MdiIcons.schoolOutline, size: 12, color: colors.blue),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      'A/L EXAM COUNTDOWN',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: colors.blue,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Tooltip(
                                message: 'Share Countdown',
                                child: InkWell(
                                  onTap: () => _handleShareCountdown(
                                      context, app, countdown),
                                  borderRadius: BorderRadius.circular(9),
                                  child: Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: colors.blueBg,
                                      borderRadius: BorderRadius.circular(9),
                                      border: Border.all(color: colors.blueBorder),
                                    ),
                                    alignment: Alignment.center,
                                    child: _sharing
                                        ? SizedBox(
                                            width: 12,
                                            height: 12,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 1.8,
                                              color: colors.blue,
                                            ),
                                          )
                                        : Icon(
                                            LucideIcons.share2,
                                            size: 13.5,
                                            color: colors.blue,
                                          ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Tooltip(
                                message: 'Exam Countdown Settings',
                                child: InkWell(
                                  onTap: () => _openConfigModal(context, app),
                                  borderRadius: BorderRadius.circular(9),
                                  child: Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: colors.bgInput,
                                      borderRadius: BorderRadius.circular(9),
                                      border: Border.all(color: colors.border),
                                    ),
                                    alignment: Alignment.center,
                                    child: Icon(
                                      MdiIcons.tuneVariant,
                                      size: 14,
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: () => _openConfigModal(context, app),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                countdown.primaryText,
                                maxLines: 1,
                                style: TextStyle(
                                  color: countdown.isSet ? colors.textPrimary : colors.blue,
                                  fontSize: 23,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              countdown.secondaryText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: colors.textMuted,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: examDisplayModes.map((opt) {
                            final active = app.examDisplayMode == opt.id;
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: InkWell(
                                onTap: () => app.updateExamConfig(
                                  examDisplayModeValue: opt.id,
                                ),
                                borderRadius: BorderRadius.circular(AppRadius.pill),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: active ? colors.blue : colors.bgInput,
                                    borderRadius: BorderRadius.circular(AppRadius.pill),
                                    border: Border.all(
                                      color: active ? colors.blue : colors.border,
                                    ),
                                  ),
                                  child: Text(
                                    opt.short,
                                    style: TextStyle(
                                      color: active ? Colors.white : colors.textMuted,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 104,
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                  decoration: BoxDecoration(
                    color: colors.bgInput,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: colors.border),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      StudyTreeSvg(
                        stage: tree.stage,
                        isWilted: tree.isWilted,
                        size: 74,
                        pulseKey: app.treePulseKey,
                      ),
                      const SizedBox(height: 2),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: tree.color.withOpacity(0.125),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(color: tree.color.withOpacity(0.33)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: tree.color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${tree.health}%',
                              style: TextStyle(
                                color: tree.color,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        tree.shortLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 11),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
            decoration: BoxDecoration(
              color: colors.bgInput,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: [
                Icon(
                  tree.stage <= 2 ? MdiIcons.waterAlertOutline : MdiIcons.sproutOutline,
                  size: 14,
                  color: tree.color,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${tree.label}: ${tree.prompt}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.textSecondary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      height: 1.38,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExamConfigDialog extends StatefulWidget {
  final String? initialExamDate;
  final String initialMode;
  final Future<void> Function(String? iso, String mode) onSave;
  final Future<void> Function() onClear;

  const _ExamConfigDialog({
    required this.initialExamDate,
    required this.initialMode,
    required this.onSave,
    required this.onClear,
  });

  @override
  State<_ExamConfigDialog> createState() => _ExamConfigDialogState();
}

class _ExamConfigDialogState extends State<_ExamConfigDialog> {
  late String _dateStr;
  late String _mode;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final dt = parseExamDateLocal(widget.initialExamDate);
    if (dt != null) {
      _dateStr = getDateStrFromDate(dt);
    } else {
      final def = DateTime.now();
      final future = DateTime(def.year, def.month + 4, def.day);
      _dateStr = getDateStrFromDate(future);
    }
    _mode = widget.initialMode;
  }

  Future<void> _pickDate() async {
    final initial = DateTime.tryParse('${_dateStr}T00:00:00') ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _dateStr = getDateStrFromDate(picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.watch<AppProvider>().colors;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colors.bgCard,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: colors.border),
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'G.C.E. A/L EXAM',
                            style: TextStyle(
                              color: colors.blue,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.9,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Exam Countdown Settings',
                            style: TextStyle(
                              color: colors.textPrimary,
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: colors.bgInput,
                          shape: BoxShape.circle,
                          border: Border.all(color: colors.border),
                        ),
                        alignment: Alignment.center,
                        child: Icon(LucideIcons.x, size: 14, color: colors.textMuted),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'TARGET EXAM DATE',
                  style: TextStyle(
                    color: colors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 7),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 46),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: colors.bgInput,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: colors.border),
                    ),
                    child: Row(
                      children: [
                        Icon(LucideIcons.calendar, size: 14, color: colors.blue),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${formatDateDisplay(_dateStr)} ($_dateStr)',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: colors.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'DISPLAY UNIT',
                  style: TextStyle(
                    color: colors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: examDisplayModes.map((opt) {
                    final active = _mode == opt.id;
                    return FractionallySizedBox(
                      widthFactor: 0.485,
                      child: InkWell(
                        onTap: () => setState(() => _mode = opt.id),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 10),
                          decoration: BoxDecoration(
                            color: active ? colors.blueBg : colors.bgInput,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(color: active ? colors.blue : colors.border),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            opt.label,
                            style: TextStyle(
                              color: active ? colors.blue : colors.textSecondary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    if (widget.initialExamDate != null &&
                        widget.initialExamDate!.isNotEmpty) ...[
                      InkWell(
                        onTap: () async {
                          final navigator = Navigator.of(context);
                          await widget.onClear();
                          if (mounted) navigator.pop();
                        },
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        child: Container(
                          height: 46,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: colors.redBg,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(color: colors.redBorder),
                          ),
                          alignment: Alignment.center,
                          child: Icon(MdiIcons.trashCanOutline, size: 17, color: colors.red),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          backgroundColor: colors.bgInput,
                          side: BorderSide(color: colors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 1,
                      child: ElevatedButton.icon(
                        onPressed: _saving
                            ? null
                            : () async {
                                final navigator = Navigator.of(context);
                                setState(() => _saving = true);
                                try {
                                  await widget.onSave(_dateStr, _mode);
                                  if (mounted) navigator.pop();
                                } finally {
                                  if (mounted) setState(() => _saving = false);
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          backgroundColor: colors.blue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        icon: const Icon(LucideIcons.check, size: 14),
                        label: Text(
                          _saving ? 'Saving...' : 'Save',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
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
    );
  }
}
