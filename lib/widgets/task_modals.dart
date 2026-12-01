import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../utils/helpers.dart';
import 'task_card.dart';

class ViewTaskModal extends StatelessWidget {
  final Map<String, dynamic> task;

  const ViewTaskModal({super.key, required this.task});

  static Future<void> show(BuildContext context, Map<String, dynamic> task) {
    return showDialog<void>(
      context: context,
      barrierColor: const Color.fromRGBO(15, 23, 42, 0.6),
      builder: (_) => ViewTaskModal(task: task),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.watch<AppProvider>().colors;
    final info = getDeadlineInfo(
      task['deadline']?.toString(),
      !task.containsKey('reminderAt') ? task['deadlineTime']?.toString() : null,
    );
    final reminderDateObj = getTaskReminderDate(task);
    final reminderText =
        reminderDateObj != null ? formatReminderDisplay(reminderDateObj) : '';
    final subtasks = (task['subtasks'] as List?) ?? [];
    final doneCount =
        subtasks.where((s) => s is Map && s['done'] == true).length;
    final className = task['className']?.toString() ?? '';
    final notes = task['notes']?.toString() ?? '';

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
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Column(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: colors.blueBg,
                        shape: BoxShape.circle,
                        border: Border.all(color: colors.blueBorder),
                      ),
                      alignment: Alignment.center,
                      child: Icon(MdiIcons.eyeOutline, size: 26, color: colors.blue),
                    ),
                    Text(
                      task['title']?.toString() ?? '',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Text(
                          info.label,
                          style: TextStyle(color: colors.textMuted, fontSize: 13),
                        ),
                        if (className.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: colors.purpleBg,
                              borderRadius: BorderRadius.circular(AppRadius.pill),
                              border: Border.all(color: colors.purpleBorder),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(LucideIcons.graduationCap,
                                    size: 11, color: colors.purpleSoft),
                                const SizedBox(width: 4),
                                Text(
                                  className,
                                  style: TextStyle(
                                    color: colors.purpleSoft,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    if (reminderText.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: colors.blueBg,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(color: colors.blueBorder),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(MdiIcons.bellRingOutline,
                                size: 12, color: colors.blue),
                            const SizedBox(width: 4),
                            Text(
                              'Reminder: $reminderText',
                              style: TextStyle(
                                color: colors.blueSoft,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                if (notes.trim().isNotEmpty) ...[
                  Text(
                    'NOTES',
                    style: TextStyle(
                      color: colors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.bgInput,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: colors.border),
                    ),
                    child: Text(
                      notes,
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 14,
                        height: 1.43,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (subtasks.isNotEmpty) ...[
                  Text(
                    'SUBTASKS ($doneCount/${subtasks.length})',
                    style: TextStyle(
                      color: colors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...subtasks.map((s) {
                    final st = Map<String, dynamic>.from(s as Map);
                    final done = st['done'] == true;
                    return Opacity(
                      opacity: done ? 0.6 : 1.0,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: colors.bgInput,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: Border.all(color: colors.border),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              done ? MdiIcons.checkCircle : MdiIcons.circleOutline,
                              size: 16,
                              color: done ? colors.green : colors.blue,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                st['text']?.toString() ?? '',
                                style: TextStyle(
                                  color: colors.textPrimary,
                                  fontSize: 13,
                                  decoration: done
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 10),
                ],
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    backgroundColor: colors.bgInput,
                    side: BorderSide(color: colors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                  icon: Icon(LucideIcons.x, size: 14, color: colors.textSecondary),
                  label: Text(
                    'Close',
                    style: TextStyle(
                      color: colors.textSecondary,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class EditTaskModal extends StatefulWidget {
  final Map<String, dynamic> task;

  const EditTaskModal({super.key, required this.task});

  static Future<void> show(BuildContext context, Map<String, dynamic> task) {
    return showDialog<void>(
      context: context,
      barrierColor: const Color.fromRGBO(15, 23, 42, 0.6),
      builder: (_) => EditTaskModal(task: task),
    );
  }

  @override
  State<EditTaskModal> createState() => _EditTaskModalState();
}

class _EditTaskModalState extends State<EditTaskModal> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _notesCtrl;
  final _newSubtaskCtrl = TextEditingController();

  late String _className;
  late String _deadline;
  late bool _reminderEnabled;
  late String _reminderDate;
  late String _reminderTime;
  late List<Map<String, dynamic>> _subtasks;
  String _error = '';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final t = widget.task;
    _titleCtrl = TextEditingController(text: t['title']?.toString() ?? '');
    _notesCtrl = TextEditingController(text: t['notes']?.toString() ?? '');
    _className = t['className']?.toString() ?? '';
    _deadline = t['deadline']?.toString() ?? '';

    if (t['reminderAt'] is String && (t['reminderAt'] as String).isNotEmpty) {
      final split = splitReminderIso(t['reminderAt']?.toString());
      _reminderEnabled = split.reminderDate.isNotEmpty;
      _reminderDate = split.reminderDate;
      _reminderTime = split.reminderTime;
    } else if (!t.containsKey('reminderAt') &&
        t['deadline'] is String &&
        (t['deadline'] as String).isNotEmpty &&
        t['deadlineTime'] is String &&
        (t['deadlineTime'] as String).isNotEmpty) {
      _reminderEnabled = true;
      _reminderDate = t['deadline'].toString();
      _reminderTime = t['deadlineTime'].toString();
    } else {
      _reminderEnabled = false;
      _reminderDate = _deadline.isNotEmpty ? _deadline : getTodayStr();
      _reminderTime = '09:00';
    }

    final rawSubs = (t['subtasks'] as List?) ?? [];
    _subtasks = rawSubs
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    _newSubtaskCtrl.dispose();
    super.dispose();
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

  void _addSubtask() {
    final clean = _newSubtaskCtrl.text.trim();
    if (clean.isEmpty) return;
    setState(() {
      _subtasks.add({'text': clean, 'done': false});
      _newSubtaskCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;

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
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Column(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: colors.blueBg,
                        shape: BoxShape.circle,
                        border: Border.all(color: colors.blueBorder),
                      ),
                      alignment: Alignment.center,
                      child: Icon(MdiIcons.pencilOutline, size: 26, color: colors.blue),
                    ),
                    Text(
                      'Edit Task',
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Update task details, reminder time, notes & subtasks',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colors.textMuted, fontSize: 13),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (_error.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.redBg,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      border: Border.all(color: colors.redBorder),
                    ),
                    child: Text(
                      _error,
                      style: TextStyle(color: colors.redSoft, fontSize: 13),
                    ),
                  ),
                Text(
                  'TITLE',
                  style: TextStyle(
                    color: colors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _titleCtrl,
                  maxLength: 100,
                  style: TextStyle(color: colors.textPrimary, fontSize: 14),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: 'Task title',
                    hintStyle: TextStyle(color: colors.textDim),
                    filled: true,
                    fillColor: colors.bgInput,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                const SizedBox(height: 12),
                Text(
                  'CLASS',
                  style: TextStyle(
                    color: colors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _EditClassChip(
                        active: _className.isEmpty,
                        icon: MdiIcons.bookOutline,
                        label: 'No class',
                        colors: colors,
                        onTap: () => setState(() => _className = ''),
                      ),
                      ...app.allClasses.map((cls) {
                        final name = cls['name']?.toString() ?? '';
                        final active = _className == name;
                        return _EditClassChip(
                          active: active,
                          icon: LucideIcons.graduationCap,
                          label: name,
                          colors: colors,
                          iconColor: active ? Colors.white : colors.purpleSoft,
                          onTap: () => setState(() => _className = name),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'ENDING DATE (DEADLINE)',
                  style: TextStyle(
                    color: colors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: _pickDeadlineDate,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 46),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: colors.bgInput,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(color: colors.border),
                          ),
                          child: Row(
                            children: [
                              Icon(LucideIcons.calendar,
                                  size: 14, color: colors.blue),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _deadline.isNotEmpty
                                      ? '${formatDateDisplay(_deadline)} ($_deadline)'
                                      : 'No ending date',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: _deadline.isNotEmpty
                                        ? colors.textPrimary
                                        : colors.textDim,
                                    fontSize: 13,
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
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'REMINDER DATE & TIME',
                      style: TextStyle(
                        color: colors.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    if (_reminderEnabled)
                      InkWell(
                        onTap: () => setState(() => _reminderEnabled = false),
                        child: Text(
                          'Clear',
                          style: TextStyle(
                            color: colors.red,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                if (!_reminderEnabled)
                  InkWell(
                    onTap: () => setState(() {
                      _reminderDate =
                          _deadline.isNotEmpty ? _deadline : getTodayStr();
                      _reminderEnabled = true;
                    }),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 46),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: colors.bgInput,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: colors.border),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(MdiIcons.bellPlusOutline,
                                  size: 16, color: colors.blue),
                              const SizedBox(width: 8),
                              Text(
                                'Add reminder date & time',
                                style: TextStyle(
                                    color: colors.textMuted, fontSize: 13),
                              ),
                            ],
                          ),
                          Icon(LucideIcons.plus, size: 14, color: colors.blue),
                        ],
                      ),
                    ),
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: _pickReminderDate,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 46),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: colors.bgInput,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              border: Border.all(color: colors.border),
                            ),
                            child: Row(
                              children: [
                                Icon(LucideIcons.calendar,
                                    size: 13, color: colors.blue),
                                const SizedBox(width: 8),
                                Text(
                                  formatDateDisplay(_reminderDate),
                                  style: TextStyle(
                                    color: colors.textPrimary,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: _pickReminderTime,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 46),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: colors.blueBg,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(color: colors.blueBorder),
                          ),
                          child: Row(
                            children: [
                              Icon(MdiIcons.bellRingOutline,
                                  size: 15, color: colors.blue),
                              const SizedBox(width: 6),
                              Text(
                                formatTimeDisplay(_reminderTime),
                                style: TextStyle(
                                  color: colors.blueSoft,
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
                const SizedBox(height: 12),
                Text(
                  'NOTES (OPTIONAL)',
                  style: TextStyle(
                    color: colors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _notesCtrl,
                  maxLines: 3,
                  maxLength: 1000,
                  style: TextStyle(color: colors.textPrimary, fontSize: 14),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: 'Add notes about this task...',
                    hintStyle: TextStyle(color: colors.textDim),
                    filled: true,
                    fillColor: colors.bgInput,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                const SizedBox(height: 12),
                Text(
                  'SUBTASKS (OPTIONAL)',
                  style: TextStyle(
                    color: colors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 6),
                if (_subtasks.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(
                      'No subtasks yet',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colors.textMuted, fontSize: 13),
                    ),
                  )
                else
                  ...List.generate(_subtasks.length, (idx) {
                    final st = _subtasks[idx];
                    final done = st['done'] == true;
                    return Opacity(
                      opacity: done ? 0.6 : 1.0,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: colors.bgInput,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: Border.all(color: colors.border),
                        ),
                        child: Row(
                          children: [
                            InkWell(
                              onTap: () =>
                                  setState(() => _subtasks[idx]['done'] = !done),
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: Icon(
                                  done
                                      ? MdiIcons.checkboxMarked
                                      : MdiIcons.checkboxBlankOutline,
                                  size: 18,
                                  color: done ? colors.blue : colors.textMuted,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                st['text']?.toString() ?? '',
                                style: TextStyle(
                                  color: colors.textPrimary,
                                  fontSize: 13,
                                  decoration: done
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () =>
                                  setState(() => _subtasks.removeAt(idx)),
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: Icon(LucideIcons.x,
                                    size: 14, color: colors.red),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _newSubtaskCtrl,
                        maxLength: 80,
                        onSubmitted: (_) => _addSubtask(),
                        style: TextStyle(color: colors.textPrimary, fontSize: 14),
                        decoration: InputDecoration(
                          counterText: '',
                          hintText: 'Add a subtask...',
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
                      onTap: _addSubtask,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: colors.blueBg,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(color: colors.blueBorder),
                        ),
                        alignment: Alignment.center,
                        child: Icon(LucideIcons.plus, size: 15, color: colors.blue),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          backgroundColor: colors.bgInput,
                          side: BorderSide(color: colors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        icon: Icon(LucideIcons.x,
                            size: 14, color: colors.textSecondary),
                        label: Text(
                          'Cancel',
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _saving
                            ? null
                            : () async {
                                if (_titleCtrl.text.trim().isEmpty) {
                                  setState(
                                      () => _error = 'Task title cannot be empty!');
                                  return;
                                }
                                setState(() {
                                  _saving = true;
                                  _error = '';
                                });
                                try {
                                  final reminderIso = _reminderEnabled &&
                                          _reminderDate.isNotEmpty
                                      ? buildReminderIso(
                                          _reminderDate, _reminderTime)
                                      : null;
                                  await app.updateTask(
                                    widget.task['id'].toString(),
                                    title: _titleCtrl.text,
                                    className: _className.isNotEmpty
                                        ? _className
                                        : null,
                                    deadline:
                                        _deadline.isNotEmpty ? _deadline : null,
                                    reminderAt: reminderIso,
                                    notes: _notesCtrl.text,
                                    subtasks: _subtasks,
                                  );
                                  if (context.mounted) Navigator.of(context).pop();
                                } catch (err) {
                                  setState(() => _error = err.toString());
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
                          _saving ? 'Saving...' : 'Update',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14),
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

class _EditClassChip extends StatelessWidget {
  final bool active;
  final IconData icon;
  final String label;
  final AppColors colors;
  final Color? iconColor;
  final VoidCallback onTap;

  const _EditClassChip({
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

class ManageClassesModal extends StatefulWidget {
  const ManageClassesModal({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierColor: const Color.fromRGBO(15, 23, 42, 0.6),
      builder: (_) => const ManageClassesModal(),
    );
  }

  @override
  State<ManageClassesModal> createState() => _ManageClassesModalState();
}

class _ManageClassesModalState extends State<ManageClassesModal> {
  final _nameCtrl = TextEditingController();
  String _error = '';
  bool _adding = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleAdd(AppProvider app) async {
    if (_nameCtrl.text.trim().isEmpty) return;
    setState(() {
      _error = '';
      _adding = true;
    });
    try {
      await app.addClass(_nameCtrl.text);
      _nameCtrl.clear();
    } catch (err) {
      setState(() => _error = err.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colors.bgCard,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Column(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: colors.purpleBg,
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.purpleBorder),
                    ),
                    alignment: Alignment.center,
                    child: Icon(LucideIcons.graduationCap,
                        size: 24, color: colors.purpleSoft),
                  ),
                  Text(
                    'My Classes',
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Add your classes / subjects to organize tasks',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.textMuted, fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (_error.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.redBg,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(color: colors.redBorder),
                  ),
                  child: Text(
                    _error,
                    style: TextStyle(color: colors.redSoft, fontSize: 13),
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _nameCtrl,
                      maxLength: 30,
                      onSubmitted: (_) => _handleAdd(app),
                      style: TextStyle(color: colors.textPrimary, fontSize: 14),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: 'e.g. Mathematics',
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
                  ElevatedButton.icon(
                    onPressed: _adding ? null : () => _handleAdd(app),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 46),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      backgroundColor: colors.blue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                    icon: const Icon(LucideIcons.plus, size: 14),
                    label: const Text(
                      'Add',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'YOUR CLASSES (${app.allClasses.length})',
                style: TextStyle(
                  color: colors.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 240),
                child: app.allClasses.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: Text(
                          'No classes yet. Add one above!',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: colors.textMuted, fontSize: 13),
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: app.allClasses.length,
                        itemBuilder: (context, idx) {
                          final cls = app.allClasses[idx];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                                vertical: 11, horizontal: 14),
                            decoration: BoxDecoration(
                              color: colors.purpleBg,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              border: Border.all(color: colors.purpleBorder),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(LucideIcons.bookmark,
                                        size: 14, color: colors.purpleSoft),
                                    const SizedBox(width: 10),
                                    Text(
                                      cls['name']?.toString() ?? '',
                                      style: TextStyle(
                                        color: colors.purpleSoft,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                InkWell(
                                  onTap: () =>
                                      app.deleteClass(cls['id'].toString()),
                                  child: Padding(
                                    padding: const EdgeInsets.all(6),
                                    child: Icon(LucideIcons.trash2,
                                        size: 15, color: colors.red),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(46),
                  backgroundColor: colors.bgInput,
                  side: BorderSide(color: colors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
                icon: Icon(LucideIcons.check,
                    size: 14, color: colors.textSecondary),
                label: Text(
                  'Done',
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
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

class CompletedTasksModal extends StatefulWidget {
  final List<Map<String, dynamic>> tasks;
  final void Function(Map<String, dynamic> task) onView;
  final void Function(Map<String, dynamic> task) onEdit;

  const CompletedTasksModal({
    super.key,
    required this.tasks,
    required this.onView,
    required this.onEdit,
  });

  static Future<void> show(
    BuildContext context, {
    required List<Map<String, dynamic>> tasks,
    required void Function(Map<String, dynamic> task) onView,
    required void Function(Map<String, dynamic> task) onEdit,
  }) {
    return showDialog<void>(
      context: context,
      barrierColor: const Color.fromRGBO(15, 23, 42, 0.6),
      builder: (_) => CompletedTasksModal(
        tasks: tasks,
        onView: onView,
        onEdit: onEdit,
      ),
    );
  }

  @override
  State<CompletedTasksModal> createState() => _CompletedTasksModalState();
}

class _CompletedTasksModalState extends State<CompletedTasksModal> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;
    final completedList = app.allTasks.where((t) => t['completed'] == true).toList()
      ..sort((a, b) {
        final bStr = (b['completedAt'] ?? b['createdAt'] ?? '').toString();
        final aStr = (a['completedAt'] ?? a['createdAt'] ?? '').toString();
        return bStr.compareTo(aStr);
      });

    final q = _searchCtrl.text.toLowerCase().trim();
    final filtered = q.isEmpty
        ? completedList
        : completedList.where((t) {
            return (t['title']?.toString() ?? '').toLowerCase().contains(q) ||
                (t['className']?.toString() ?? '').toLowerCase().contains(q);
          }).toList();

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
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Completed History',
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${completedList.length} completed task${completedList.length != 1 ? 's' : ''} total',
                          style: TextStyle(color: colors.textMuted, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: colors.bgInput,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: colors.border),
                      ),
                      alignment: Alignment.center,
                      child: Icon(LucideIcons.x, size: 15, color: colors.textMuted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                style: TextStyle(color: colors.textPrimary, fontSize: 13),
                decoration: InputDecoration(
                  prefixIcon: Icon(LucideIcons.search, size: 14, color: colors.textMuted),
                  suffixIcon: _searchCtrl.text.trim().isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() {});
                          },
                          icon: Icon(LucideIcons.x, size: 14, color: colors.textMuted),
                        )
                      : null,
                  hintText: 'Search completed tasks...',
                  hintStyle: TextStyle(color: colors.textDim),
                  filled: true,
                  fillColor: colors.bgInput,
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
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
              const SizedBox(height: 12),
              Flexible(
                child: filtered.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          'No matching completed tasks',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: colors.textMuted, fontSize: 13),
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: filtered.length,
                        itemBuilder: (context, idx) {
                          final task = filtered[idx];
                          return TaskCard(
                            task: task,
                            search: _searchCtrl.text,
                            onToggle: () => app.toggleTask(
                              task['id'].toString(),
                              task['completed'] == true,
                            ),
                            onView: () {
                              Navigator.of(context).pop();
                              widget.onView(task);
                            },
                            onEdit: () {
                              Navigator.of(context).pop();
                              widget.onEdit(task);
                            },
                            onDelete: () => app.deleteTask(task['id'].toString()),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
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
                  'Close',
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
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
