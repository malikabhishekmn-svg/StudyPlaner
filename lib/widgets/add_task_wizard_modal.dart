import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../utils/helpers.dart';

String _offsetDateStr(int daysFromToday) {
  final d = DateTime.now().add(Duration(days: daysFromToday));
  return getDateStrFromDate(d);
}

String _getDefaultReminderTime(String dateStr) {
  final today = getTodayStr();
  if (dateStr == today) {
    final now = DateTime.now();
    final next = DateTime(now.year, now.month, now.day, now.hour + 1, 0);
    if (getDateStrFromDate(next) == today) {
      return getTimeStrFromDate(next);
    }
  }
  return '09:00';
}

class AddTaskWizardModal extends StatefulWidget {
  final String initialDeadline;

  const AddTaskWizardModal({super.key, this.initialDeadline = ''});

  static Future<void> show(BuildContext context, {String initialDeadline = ''}) {
    return showDialog<void>(
      context: context,
      barrierColor: const Color.fromRGBO(2, 6, 23, 0.72),
      builder: (_) => AddTaskWizardModal(initialDeadline: initialDeadline),
    );
  }

  @override
  State<AddTaskWizardModal> createState() => _AddTaskWizardModalState();
}

class _AddTaskWizardModalState extends State<AddTaskWizardModal> {
  String _step = '1'; // '1' | '2' | 'success'
  final _titleCtrl = TextEditingController();
  final _titleFocus = FocusNode();
  bool _titleFocused = false;
  String _selectedClass = '';
  late String _deadline;

  bool _addingClass = false;
  final _newClassCtrl = TextEditingController();
  bool _savingClass = false;

  bool _reminderEnabled = false;
  late String _reminderDate;
  String _reminderTime = '09:00';
  final List<Map<String, dynamic>> _subtasks = [];
  final _newSubtaskCtrl = TextEditingController();

  String _error = '';
  bool _saving = false;
  String _savedSummary = '';
  Timer? _closeTimer;

  @override
  void initState() {
    super.initState();
    _deadline = widget.initialDeadline;
    _reminderDate = widget.initialDeadline.isNotEmpty ? widget.initialDeadline : getTodayStr();
    _titleFocus.addListener(() {
      if (mounted) setState(() => _titleFocused = _titleFocus.hasFocus);
    });
  }

  @override
  void dispose() {
    _closeTimer?.cancel();
    _titleCtrl.dispose();
    _titleFocus.dispose();
    _newClassCtrl.dispose();
    _newSubtaskCtrl.dispose();
    super.dispose();
  }

  void _handleGoNext() {
    if (_titleCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Please enter a task title to continue.');
      return;
    }
    setState(() {
      _error = '';
      _step = '2';
    });
  }

  void _handleGoBack() {
    setState(() {
      _error = '';
      _step = '1';
    });
  }

  void _handleEnableReminder() {
    final baseDate = _deadline.isNotEmpty ? _deadline : getTodayStr();
    setState(() {
      _reminderDate = baseDate;
      _reminderTime = _getDefaultReminderTime(baseDate);
      _reminderEnabled = true;
    });
  }

  Future<void> _handleQuickAddClass(AppProvider app) async {
    final clean = _newClassCtrl.text.trim();
    if (clean.isEmpty) return;
    setState(() {
      _savingClass = true;
      _error = '';
    });
    try {
      await app.addClass(clean);
      setState(() {
        _selectedClass = clean;
        _newClassCtrl.clear();
        _addingClass = false;
      });
    } catch (err) {
      setState(() => _error = err.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _savingClass = false);
    }
  }

  void _handleAddSubtask() {
    final clean = _newSubtaskCtrl.text.trim();
    if (clean.isEmpty) return;
    setState(() {
      _subtasks.add({'text': clean, 'done': false});
      _newSubtaskCtrl.clear();
    });
  }

  Future<void> _pickDeadlineDate() async {
    final initial = _deadline.isNotEmpty
        ? (DateTime.tryParse('${_deadline}T00:00:00') ?? DateTime.now())
        : DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _deadline = getDateStrFromDate(picked));
    }
  }

  Future<void> _pickReminderDate() async {
    final initial = _reminderDate.isNotEmpty
        ? (DateTime.tryParse('${_reminderDate}T00:00:00') ?? DateTime.now())
        : DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _reminderDate = getDateStrFromDate(picked));
    }
  }

  Future<void> _pickReminderTime() async {
    final parts = _reminderTime.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts.first) ?? 9,
      minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      setState(() => _reminderTime =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
    }
  }

  Future<void> _handleSaveTask(AppProvider app, {required bool skipExtras}) async {
    if (_titleCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Task title is required.');
      return;
    }
    setState(() {
      _saving = true;
      _error = '';
    });

    final reminderIso = !skipExtras && _reminderEnabled && _reminderDate.isNotEmpty
        ? buildReminderIso(_reminderDate, _reminderTime)
        : null;
    final finalSubtasks =
        !skipExtras ? List<Map<String, dynamic>>.from(_subtasks) : <Map<String, dynamic>>[];

    final ok = await app.addTask(
      title: _titleCtrl.text.trim(),
      className: _selectedClass.isNotEmpty ? _selectedClass : null,
      deadline: _deadline.isNotEmpty ? _deadline : null,
      reminderAt: reminderIso,
      subtasks: finalSubtasks,
    );

    if (!mounted) return;
    setState(() => _saving = false);

    if (ok) {
      final parts = <String>[];
      if (_deadline.isNotEmpty) parts.add('Due ${formatDateDisplay(_deadline)}');
      if (reminderIso != null) parts.add('Reminder ${formatTimeDisplay(_reminderTime)}');
      if (finalSubtasks.isNotEmpty) {
        parts.add(
            '${finalSubtasks.length} sub-task${finalSubtasks.length != 1 ? 's' : ''}');
      }
      setState(() {
        _savedSummary = parts.isNotEmpty ? parts.join(' • ') : 'Saved to your study plan';
        _step = 'success';
      });
      _closeTimer = Timer(const Duration(milliseconds: 900), () {
        if (mounted) Navigator.of(context).pop();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;

    final todayStr = _offsetDateStr(0);
    final tomorrowStr = _offsetDateStr(1);
    final nextWeekStr = _offsetDateStr(7);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 480,
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colors.bgCard,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: colors.border),
            boxShadow: const [
              BoxShadow(
                color: Color.fromRGBO(0, 0, 0, 0.28),
                offset: Offset(0, 12),
                blurRadius: 24,
              ),
            ],
          ),
          child: _step == 'success'
              ? _SuccessView(colors: colors, summary: _savedSummary)
              : SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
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
                                  'STEP $_step OF 2 • ${_step == '1' ? 'BASIC INFO' : 'OPTIONAL EXTRAS'}',
                                  style: TextStyle(
                                    color: colors.blue,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.9,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _step == '1' ? 'Add Study Task' : 'Reminders & Sub-tasks',
                                  style: TextStyle(
                                    color: colors.textPrimary,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          InkWell(
                            onTap: () => Navigator.of(context).pop(),
                            borderRadius: BorderRadius.circular(17),
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: colors.bgInput,
                                shape: BoxShape.circle,
                                border: Border.all(color: colors.border),
                              ),
                              alignment: Alignment.center,
                              child: Icon(LucideIcons.x, size: 15, color: colors.textMuted),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Container(
                        height: 4,
                        decoration: BoxDecoration(
                          color: colors.bgInput,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        clipBehavior: Clip.antiAlias,
                        alignment: Alignment.centerLeft,
                        child: AnimatedFractionallySizedBox(
                          duration: const Duration(milliseconds: 220),
                          widthFactor: _step == '2' ? 1.0 : 0.5,
                          child: Container(color: colors.blue),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_error.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: colors.redBg,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            border: Border.all(color: colors.redBorder),
                          ),
                          child: Row(
                            children: [
                              Icon(MdiIcons.alertCircleOutline, size: 16, color: colors.red),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _error,
                                  style: TextStyle(
                                    color: colors.redSoft,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (_step == '1') ...[
                        Text(
                          'TASK TITLE',
                          style: TextStyle(
                            color: colors.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 7),
                        TextField(
                          controller: _titleCtrl,
                          focusNode: _titleFocus,
                          maxLength: 120,
                          textInputAction: TextInputAction.next,
                          onSubmitted: (_) => _handleGoNext(),
                          onChanged: (_) {
                            if (_error.isNotEmpty) setState(() => _error = '');
                          },
                          style: TextStyle(color: colors.textPrimary, fontSize: 14),
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: 'What do you want to study?',
                            hintStyle: TextStyle(color: colors.textDim),
                            filled: true,
                            fillColor: colors.bgInput,
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              borderSide: BorderSide(
                                color: _titleFocused ? colors.blue : colors.border,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              borderSide: BorderSide(color: colors.blue),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'CLASS / SUBJECT',
                              style: TextStyle(
                                color: colors.textMuted,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                              ),
                            ),
                            InkWell(
                              onTap: () => setState(() => _addingClass = !_addingClass),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _addingClass ? LucideIcons.x : LucideIcons.plus,
                                      size: 12,
                                      color: colors.blue,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      _addingClass ? 'Close' : 'New class',
                                      style: TextStyle(
                                        color: colors.blue,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_addingClass) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _newClassCtrl,
                                  maxLength: 30,
                                  onSubmitted: (_) => _handleQuickAddClass(app),
                                  style: TextStyle(color: colors.textPrimary, fontSize: 14),
                                  decoration: InputDecoration(
                                    counterText: '',
                                    hintText: 'e.g. Physics',
                                    hintStyle: TextStyle(color: colors.textDim),
                                    filled: true,
                                    fillColor: colors.bgInput,
                                    contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 12),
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
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                onPressed:
                                    _savingClass ? null : () => _handleQuickAddClass(app),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: colors.blue,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(0, 46),
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(AppRadius.md),
                                  ),
                                ),
                                child: _savingClass
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text(
                                        'Add',
                                        style: TextStyle(
                                            fontSize: 13, fontWeight: FontWeight.w700),
                                      ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 8),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _ClassChip(
                                active: _selectedClass.isEmpty,
                                icon: MdiIcons.bookOutline,
                                label: 'No class',
                                colors: colors,
                                onTap: () => setState(() => _selectedClass = ''),
                              ),
                              ...app.allClasses.map((cls) {
                                final name = cls['name']?.toString() ?? '';
                                final active = _selectedClass == name;
                                return _ClassChip(
                                  active: active,
                                  icon: LucideIcons.graduationCap,
                                  label: name,
                                  colors: colors,
                                  iconColor: active ? Colors.white : colors.blueLight,
                                  onTap: () => setState(() => _selectedClass = name),
                                );
                              }),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'ENDING DATE (DEADLINE)',
                          style: TextStyle(
                            color: colors.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Row(
                          children: [
                            for (final preset in [
                              (label: 'Today', value: todayStr),
                              (label: 'Tomorrow', value: tomorrowStr),
                              (label: '+7 Days', value: nextWeekStr),
                            ])
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: InkWell(
                                  onTap: () => setState(() => _deadline = preset.value),
                                  borderRadius: BorderRadius.circular(AppRadius.pill),
                                  child: Container(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                                    decoration: BoxDecoration(
                                      color: _deadline == preset.value
                                          ? colors.blueBg
                                          : colors.bgInput,
                                      borderRadius: BorderRadius.circular(AppRadius.pill),
                                      border: Border.all(
                                        color: _deadline == preset.value
                                            ? colors.blue
                                            : colors.border,
                                      ),
                                    ),
                                    child: Text(
                                      preset.label,
                                      style: TextStyle(
                                        color: _deadline == preset.value
                                            ? colors.blue
                                            : colors.textSecondary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: _pickDeadlineDate,
                                borderRadius: BorderRadius.circular(AppRadius.md),
                                child: Container(
                                  constraints: const BoxConstraints(minHeight: 46),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 13, vertical: 11),
                                  decoration: BoxDecoration(
                                    color: colors.bgInput,
                                    borderRadius: BorderRadius.circular(AppRadius.md),
                                    border: Border.all(
                                      color: _deadline.isNotEmpty
                                          ? colors.blueBorder
                                          : colors.border,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(LucideIcons.calendar, size: 14, color: colors.blue),
                                      const SizedBox(width: 9),
                                      Expanded(
                                        child: Text(
                                          _deadline.isNotEmpty
                                              ? '${formatDateDisplay(_deadline)} ($_deadline)'
                                              : 'Select ending date (optional)',
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: _deadline.isNotEmpty
                                                ? colors.textPrimary
                                                : colors.textMuted,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            if (_deadline.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              InkWell(
                                onTap: () => setState(() => _deadline = ''),
                                borderRadius: BorderRadius.circular(AppRadius.md),
                                child: Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    color: colors.redBg,
                                    borderRadius: BorderRadius.circular(AppRadius.md),
                                    border: Border.all(color: colors.redBorder),
                                  ),
                                  alignment: Alignment.center,
                                  child: Icon(LucideIcons.x, size: 15, color: colors.red),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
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
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: ElevatedButton(
                                onPressed: _handleGoNext,
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(46),
                                  backgroundColor: colors.blue,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(AppRadius.md),
                                  ),
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'Next',
                                      style: TextStyle(
                                          fontSize: 14, fontWeight: FontWeight.w700),
                                    ),
                                    SizedBox(width: 8),
                                    Icon(LucideIcons.arrowRight, size: 15),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ] else ...[
                        Text(
                          'REMINDER DATE & TIME (OPTIONAL)',
                          style: TextStyle(
                            color: colors.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 7),
                        if (!_reminderEnabled)
                          InkWell(
                            onTap: _handleEnableReminder,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            child: Container(
                              padding: const EdgeInsets.all(13),
                              decoration: BoxDecoration(
                                color: colors.bgInput,
                                borderRadius: BorderRadius.circular(AppRadius.md),
                                border: Border.all(color: colors.border),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: colors.blueBg,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: colors.blueBorder),
                                    ),
                                    alignment: Alignment.center,
                                    child: Icon(MdiIcons.bellPlusOutline,
                                        size: 18, color: colors.blue),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Schedule a Reminder',
                                          style: TextStyle(
                                            color: colors.textPrimary,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Get a push notification at your chosen date & time',
                                          style: TextStyle(
                                            color: colors.textMuted,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(LucideIcons.plus, size: 15, color: colors.blue),
                                ],
                              ),
                            ),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.all(13),
                            decoration: BoxDecoration(
                              color: colors.bgInput,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              border: Border.all(color: colors.blueBorder),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(MdiIcons.bellRingOutline,
                                            size: 16, color: colors.blue),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Notification Scheduled',
                                          style: TextStyle(
                                            color: colors.textPrimary,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                    InkWell(
                                      onTap: () =>
                                          setState(() => _reminderEnabled = false),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 3),
                                        child: Text(
                                          'Remove',
                                          style: TextStyle(
                                            color: colors.red,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: InkWell(
                                        onTap: _pickReminderDate,
                                        borderRadius:
                                            BorderRadius.circular(AppRadius.sm),
                                        child: Container(
                                          height: 42,
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10),
                                          decoration: BoxDecoration(
                                            color: colors.bgCard,
                                            borderRadius:
                                                BorderRadius.circular(AppRadius.sm),
                                            border: Border.all(color: colors.border),
                                          ),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Icon(LucideIcons.calendar,
                                                  size: 13, color: colors.blue),
                                              const SizedBox(width: 7),
                                              Text(
                                                formatDateDisplay(_reminderDate),
                                                style: TextStyle(
                                                  color: colors.textPrimary,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: InkWell(
                                        onTap: _pickReminderTime,
                                        borderRadius:
                                            BorderRadius.circular(AppRadius.sm),
                                        child: Container(
                                          height: 42,
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10),
                                          decoration: BoxDecoration(
                                            color: colors.bgCard,
                                            borderRadius:
                                                BorderRadius.circular(AppRadius.sm),
                                            border: Border.all(color: colors.border),
                                          ),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Icon(MdiIcons.clockOutline,
                                                  size: 14, color: colors.blue),
                                              const SizedBox(width: 7),
                                              Text(
                                                formatTimeDisplay(_reminderTime),
                                                style: TextStyle(
                                                  color: colors.textPrimary,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 16),
                        Text(
                          'SUB-TASKS CHECKLIST (${_subtasks.length})',
                          style: TextStyle(
                            color: colors.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _newSubtaskCtrl,
                                maxLength: 80,
                                onSubmitted: (_) => _handleAddSubtask(),
                                style: TextStyle(color: colors.textPrimary, fontSize: 14),
                                decoration: InputDecoration(
                                  counterText: '',
                                  hintText: 'Add a sub-task item...',
                                  hintStyle: TextStyle(color: colors.textDim),
                                  filled: true,
                                  fillColor: colors.bgInput,
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 12),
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
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: _handleAddSubtask,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              child: Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: colors.blue,
                                  borderRadius: BorderRadius.circular(AppRadius.md),
                                  border: Border.all(color: colors.blue),
                                ),
                                alignment: Alignment.center,
                                child: const Icon(LucideIcons.plus,
                                    size: 16, color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (_subtasks.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colors.bgInput,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              border: Border.all(color: colors.border),
                            ),
                            child: Row(
                              children: [
                                Icon(MdiIcons.formatListChecks,
                                    size: 18, color: colors.textDim),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Break bigger study goals into smaller checklist steps',
                                    style: TextStyle(
                                        color: colors.textMuted, fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          Column(
                            children: List.generate(_subtasks.length, (idx) {
                              final st = _subtasks[idx];
                              final done = st['done'] == true;
                              return Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.symmetric(
                                    vertical: 9, horizontal: 12),
                                decoration: BoxDecoration(
                                  color: colors.bgInput,
                                  borderRadius: BorderRadius.circular(AppRadius.sm),
                                  border: Border.all(color: colors.border),
                                ),
                                child: Row(
                                  children: [
                                    InkWell(
                                      onTap: () => setState(
                                          () => _subtasks[idx]['done'] = !done),
                                      child: Icon(
                                        done
                                            ? MdiIcons.checkboxMarked
                                            : MdiIcons.checkboxBlankOutline,
                                        size: 18,
                                        color: done ? colors.blue : colors.textMuted,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        st['text']?.toString() ?? '',
                                        style: TextStyle(
                                          color: colors.textPrimary
                                              .withOpacity(done ? 0.6 : 1.0),
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          decoration: done
                                              ? TextDecoration.lineThrough
                                              : TextDecoration.none,
                                        ),
                                      ),
                                    ),
                                    InkWell(
                                      onTap: () =>
                                          setState(() => _subtasks.removeAt(idx)),
                                      child: Icon(MdiIcons.trashCanOutline,
                                          size: 17, color: colors.red),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            InkWell(
                              onTap: _saving ? null : _handleGoBack,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              child: Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: colors.bgInput,
                                  borderRadius: BorderRadius.circular(AppRadius.md),
                                  border: Border.all(color: colors.border),
                                ),
                                alignment: Alignment.center,
                                child: Icon(LucideIcons.arrowLeft,
                                    size: 16, color: colors.textSecondary),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _saving
                                    ? null
                                    : () => _handleSaveTask(app, skipExtras: true),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(46),
                                  backgroundColor: colors.bgInput,
                                  side: BorderSide(color: colors.border),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(AppRadius.md),
                                  ),
                                ),
                                child: Text(
                                  'Skip',
                                  style: TextStyle(
                                    color: colors.textSecondary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: ElevatedButton.icon(
                                onPressed: _saving
                                    ? null
                                    : () => _handleSaveTask(app, skipExtras: false),
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(46),
                                  backgroundColor: colors.blue,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(AppRadius.md),
                                  ),
                                ),
                                icon: _saving
                                    ? const SizedBox.shrink()
                                    : const Icon(LucideIcons.check, size: 15),
                                label: _saving
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text(
                                        'Done',
                                        style: TextStyle(
                                            fontSize: 14, fontWeight: FontWeight.w700),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class _ClassChip extends StatelessWidget {
  final bool active;
  final IconData icon;
  final String label;
  final AppColors colors;
  final Color? iconColor;
  final VoidCallback onTap;

  const _ClassChip({
    required this.active,
    required this.icon,
    required this.label,
    required this.colors,
    this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          decoration: BoxDecoration(
            color: active ? colors.blue : colors.bgInput,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: active ? colors.blue : colors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 13,
                color: iconColor ?? (active ? Colors.white : colors.textMuted),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: active ? Colors.white : colors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SuccessView extends StatelessWidget {
  final AppColors colors;
  final String summary;

  const _SuccessView({required this.colors, required this.summary});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.4, end: 1.0),
            duration: const Duration(milliseconds: 350),
            curve: Curves.elasticOut,
            builder: (context, val, child) => Transform.scale(scale: val, child: child),
            child: Container(
              width: 96,
              height: 96,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: colors.blueBg,
                shape: BoxShape.circle,
                border: Border.all(color: colors.blueBorder),
              ),
              alignment: Alignment.center,
              child: Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: colors.blue,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(LucideIcons.check, size: 30, color: Colors.white),
              ),
            ),
          ),
          Text(
            'Task Added',
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            summary,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.textMuted,
              fontSize: 13,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
