import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import '../constants/game_config.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../utils/helpers.dart';
import '../utils/study_tree.dart';
import '../utils/uni_selector_data.dart';
import '../utils/z_score_calculator.dart';
import 'avatar_view.dart';
import 'glass_card.dart';

/// Shared Sri Lankan A/L profile inputs used in both Sign-Up and Profile Edit modals.
class ALProfileFieldsSection extends StatelessWidget {
  final String birthday;
  final String examDate;
  final String streamId;
  final List<String> subjectIds;
  final String districtId;
  final ValueChanged<String> onPickBirthday;
  final ValueChanged<String> onPickExamDate;
  final ValueChanged<String> onChangeStream;
  final void Function(int slotIndex, String subjectId) onChangeSubject;
  final ValueChanged<String> onChangeDistrict;
  final AppColors colors;

  const ALProfileFieldsSection({
    super.key,
    required this.birthday,
    required this.examDate,
    required this.streamId,
    required this.subjectIds,
    required this.districtId,
    required this.onPickBirthday,
    required this.onPickExamDate,
    required this.onChangeStream,
    required this.onChangeSubject,
    required this.onChangeDistrict,
    required this.colors,
  });

  Future<void> _selectDate(
    BuildContext context, {
    required String current,
    required DateTime fallbackInitial,
    required DateTime firstDate,
    required DateTime lastDate,
    required ValueChanged<String> onSelected,
  }) async {
    final initial = current.isNotEmpty
        ? (parseExamDateLocal(current) ?? fallbackInitial)
        : fallbackInitial;
    final clamped = initial.isBefore(firstDate)
        ? firstDate
        : (initial.isAfter(lastDate) ? lastDate : initial);
    final picked = await showDatePicker(
      context: context,
      initialDate: clamped,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked != null) {
      onSelected(getDateStrFromDate(picked));
    }
  }

  InputDecoration _dropdownDecoration() {
    return InputDecoration(
      filled: true,
      fillColor: colors.bgInput,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: colors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: colors.blue),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stream = resolveALStream(streamId);
    final resolvedSubjects = resolveUserALSubjects(stream.id, subjectIds);
    final effectiveDistrict = sriLankaDistricts.any((d) => d.id == districtId)
        ? districtId
        : sriLankaDistricts.first.id;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'BIRTHDAY',
                    style: TextStyle(
                      color: colors.textMuted,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: () => _selectDate(
                      context,
                      current: birthday,
                      fallbackInitial: DateTime(2007, 1, 15),
                      firstDate: DateTime(1990),
                      lastDate: DateTime.now().subtract(const Duration(days: 365 * 12)),
                      onSelected: onPickBirthday,
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 46),
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
                      decoration: BoxDecoration(
                        color: colors.bgInput,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(
                          color: birthday.isNotEmpty ? colors.blueBorder : colors.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(MdiIcons.cakeVariantOutline, size: 15, color: colors.blue),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              birthday.isNotEmpty ? birthday : 'Select date',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: birthday.isNotEmpty
                                    ? colors.textPrimary
                                    : colors.textMuted,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'TARGET A/L EXAM',
                    style: TextStyle(
                      color: colors.textMuted,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: () => _selectDate(
                      context,
                      current: examDate,
                      fallbackInitial: DateTime(
                        DateTime.now().year + 1,
                        8,
                        1,
                      ),
                      firstDate: DateTime(2024),
                      lastDate: DateTime(2035),
                      onSelected: onPickExamDate,
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 46),
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
                      decoration: BoxDecoration(
                        color: colors.bgInput,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(
                          color: examDate.isNotEmpty ? colors.blueBorder : colors.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(LucideIcons.calendar, size: 14, color: colors.blue),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              examDate.isNotEmpty ? examDate : 'Select date',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: examDate.isNotEmpty
                                    ? colors.textPrimary
                                    : colors.textMuted,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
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
        const SizedBox(height: 12),
        Text(
          'SRI LANKAN EXAM DISTRICT',
          style: TextStyle(
            color: colors.textMuted,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          value: effectiveDistrict,
          isExpanded: true,
          dropdownColor: colors.bgCard,
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
          icon: Icon(LucideIcons.chevronDown, size: 16, color: colors.textMuted),
          decoration: _dropdownDecoration(),
          items: sriLankaDistricts
              .map(
                (d) => DropdownMenuItem<String>(
                  value: d.id,
                  child: Text(d.name, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: (val) {
            if (val != null) onChangeDistrict(val);
          },
        ),
        const SizedBox(height: 12),
        Text(
          'G.C.E. A/L STREAM',
          style: TextStyle(
            color: colors.textMuted,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          value: stream.id,
          isExpanded: true,
          dropdownColor: colors.bgCard,
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
          icon: Icon(LucideIcons.chevronDown, size: 16, color: colors.textMuted),
          decoration: _dropdownDecoration(),
          items: alStreams
              .map(
                (s) => DropdownMenuItem<String>(
                  value: s.id,
                  child: Text(s.label, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: (val) {
            if (val != null) onChangeStream(val);
          },
        ),
        const SizedBox(height: 12),
        Text(
          '3 A/L SUBJECTS (${stream.short.toUpperCase()})',
          style: TextStyle(
            color: colors.textMuted,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 6),
        for (int i = 0; i < 3; i++) ...[
          DropdownButtonFormField<String>(
            value: resolvedSubjects[i].id,
            isExpanded: true,
            dropdownColor: colors.bgCard,
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
            icon: Icon(LucideIcons.chevronDown, size: 15, color: colors.textMuted),
            decoration: _dropdownDecoration(),
            items: stream.subjects
                .map(
                  (sub) => DropdownMenuItem<String>(
                    value: sub.id,
                    child: Text(
                      'Subject ${i + 1}: ${sub.name}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (val) {
              if (val != null) onChangeSubject(i, val);
            },
          ),
          if (i < 2) const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class CompleteProfileHomeCard extends StatelessWidget {
  const CompleteProfileHomeCard({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    if (!app.isProfileIncomplete) return const SizedBox.shrink();
    final colors = app.colors;
    final missing = app.missingProfileFields;

    return GlassCard(
      variant: 'blue',
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: colors.blueBg,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: colors.blueBorder),
            ),
            alignment: Alignment.center,
            child: Icon(MdiIcons.schoolOutline, size: 19, color: colors.blue),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Complete Your A/L Profile',
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Add your ${missing.take(3).join(', ')}${missing.length > 3 ? ' & more' : ''} to unlock stream-locked Z-Score predictions and widgets.',
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                InkWell(
                  onTap: () => ALProfileEditorModal.show(
                    context,
                    title: 'Complete Your A/L Profile',
                    subtitle: 'Set your Sri Lankan G.C.E. A/L profile details once.',
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: colors.blue,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(LucideIcons.sparkles, size: 13, color: Colors.white),
                        SizedBox(width: 6),
                        Text(
                          'Complete Now',
                          style: TextStyle(
                            color: Colors.white,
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
          ),
        ],
      ),
    );
  }
}

class ALProfileEditorModal extends StatefulWidget {
  final String title;
  final String subtitle;

  const ALProfileEditorModal({
    super.key,
    this.title = 'Edit Profile & A/L Details',
    this.subtitle = 'Changes sync across Countdown, Widgets & Z-Score Calculator.',
  });

  static Future<void> show(
    BuildContext context, {
    String title = 'Edit Profile & A/L Details',
    String subtitle = 'Changes sync across Countdown, Widgets & Z-Score Calculator.',
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color.fromRGBO(2, 6, 23, 0.76),
      builder: (_) => ALProfileEditorModal(
        title: title,
        subtitle: subtitle,
      ),
    );
  }

  @override
  State<ALProfileEditorModal> createState() => _ALProfileEditorModalState();
}

class _ALProfileEditorModalState extends State<ALProfileEditorModal> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _nicknameCtrl;
  late final TextEditingController _bioSchoolCtrl;
  late final TextEditingController _targetGoalCtrl;
  late String _avatar;
  late String _avatarType;
  late String _birthday;
  late String _examDate;
  late String _streamId;
  late List<String> _subjectIds;
  late String _districtId;
  bool _saving = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    final app = context.read<AppProvider>();
    final profile = app.userProfile;
    _nameCtrl = TextEditingController(
      text: (app.user?.displayName?.trim().isNotEmpty == true)
          ? app.user!.displayName!.trim()
          : (profile['displayName']?.toString() ?? ''),
    );
    _nicknameCtrl = TextEditingController(
      text: profile['nickname']?.toString() ?? '',
    );
    _bioSchoolCtrl = TextEditingController(
      text: profile['school']?.toString() ?? profile['bio']?.toString() ?? '',
    );
    _targetGoalCtrl = TextEditingController(
      text: profile['targetGoal']?.toString() ?? '',
    );
    _avatar = profile['avatar']?.toString() ?? defaultAvatar;
    _avatarType = profile['avatarType']?.toString() ?? 'icon';
    _birthday = profile['birthday']?.toString() ?? '';
    _examDate = normalizeExamDateStr(
      app.examDate ?? profile['examDate']?.toString(),
    );
    final stream = resolveALStream(profile['stream']?.toString() ?? app.uniStreamId);
    _streamId = stream.id;
    _subjectIds = resolveUserALSubjects(
      stream.id,
      profile['subjects'] as List<dynamic>?,
    ).map((s) => s.id).toList();
    final dist = profile['district']?.toString() ?? app.uniDistrictId;
    _districtId = sriLankaDistricts.any((d) => d.id == dist)
        ? dist
        : sriLankaDistricts.first.id;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _nicknameCtrl.dispose();
    _bioSchoolCtrl.dispose();
    _targetGoalCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(AppProvider app) async {
    try {
      final picker = ImagePicker();
      final xfile = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 45,
      );
      if (xfile == null) return;
      final bytes = await xfile.readAsBytes();
      final dataUri = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      if (dataUri.length > 900000) {
        if (mounted) setState(() => _error = 'Photo too large. Choose a smaller photo.');
        return;
      }
      setState(() {
        _avatar = dataUri;
        _avatarType = 'photo';
        _error = '';
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not load photo: $e');
    }
  }

  void _handleChangeStream(String nextStreamId) {
    final stream = resolveALStream(nextStreamId);
    setState(() {
      _streamId = stream.id;
      _subjectIds = List<String>.from(stream.defaultSubjects);
    });
  }

  void _handleChangeSubject(int slotIdx, String subjectId) {
    setState(() {
      final updated = List<String>.from(_subjectIds);
      final existingIdx = updated.indexOf(subjectId);
      if (existingIdx != -1 && existingIdx != slotIdx) {
        final prev = updated[slotIdx];
        updated[existingIdx] = prev;
      }
      updated[slotIdx] = subjectId;
      _subjectIds = updated;
    });
  }

  Future<void> _save(AppProvider app) async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Display name is required.');
      return;
    }
    if (_birthday.isEmpty) {
      setState(() => _error = 'Please choose your birthday.');
      return;
    }
    if (_examDate.isEmpty) {
      setState(() => _error = 'Please choose your target A/L exam date.');
      return;
    }
    setState(() {
      _saving = true;
      _error = '';
    });
    try {
      await app.updateALProfile(
        displayName: name,
        nickname: _nicknameCtrl.text.trim().isNotEmpty
            ? _nicknameCtrl.text.trim()
            : name,
        bioOrSchool: _bioSchoolCtrl.text.trim(),
        avatar: _avatar,
        avatarType: _avatarType,
        birthday: _birthday,
        examDateValue: _examDate,
        streamId: _streamId,
        subjects: _subjectIds,
        districtId: _districtId,
        targetGoal: _targetGoalCtrl.text.trim(),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _error = 'Error: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _inputDecoration(
    AppColors colors, {
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: colors.textDim, fontSize: 13),
      filled: true,
      fillColor: colors.bgInput,
      prefixIcon: Icon(icon, size: 15, color: colors.textMuted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: colors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: colors.blue),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;
    final email = app.user?.email ?? 'No email linked';
    final stream = resolveALStream(_streamId);
    final examYearLabel =
        _examDate.length >= 4 ? '${_examDate.substring(0, 4)} Batch' : 'A/L Candidate';
    final countdownPreview = _examDate.isNotEmpty
        ? formatExamCountdown(_examDate, 'days')
        : null;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.92,
      ),
      decoration: BoxDecoration(
        color: colors.bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border.all(color: colors.border),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: colors.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: TextStyle(
                              color: colors.textPrimary,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.subtitle,
                            style: TextStyle(color: colors.textMuted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      borderRadius: BorderRadius.circular(16),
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
                const SizedBox(height: 16),

                // CARD 1: PROFILE CARD
                GlassCard(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(LucideIcons.userCheck, size: 14, color: colors.blue),
                          const SizedBox(width: 7),
                          Text(
                            'PROFILE CARD',
                            style: TextStyle(
                              color: colors.textMuted,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.9,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          InkWell(
                            onTap: _saving ? null : () => _pickPhoto(app),
                            borderRadius: BorderRadius.circular(40),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                AvatarView(
                                  avatar: _avatar,
                                  avatarType: _avatarType,
                                  size: 72,
                                  borderColor: colors.blueBorder,
                                ),
                                Positioned(
                                  bottom: -2,
                                  right: -2,
                                  child: Container(
                                    width: 26,
                                    height: 26,
                                    decoration: BoxDecoration(
                                      color: colors.blue,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: colors.bgCard,
                                        width: 2,
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      LucideIcons.camera,
                                      size: 12,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _nameCtrl.text.trim().isNotEmpty
                                      ? _nameCtrl.text.trim()
                                      : 'Student',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: colors.textPrimary,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: colors.textMuted,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.blueBg,
                                    borderRadius: BorderRadius.circular(AppRadius.pill),
                                    border: Border.all(color: colors.blueBorder),
                                  ),
                                  child: Text(
                                    '${stream.short} • $examYearLabel',
                                    style: TextStyle(
                                      color: colors.blueSoft,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'DISPLAY NAME',
                        style: TextStyle(
                          color: colors.textMuted,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _nameCtrl,
                        onChanged: (_) => setState(() {}),
                        style: TextStyle(color: colors.textPrimary, fontSize: 14),
                        decoration: _inputDecoration(
                          colors,
                          hint: 'Your full name',
                          icon: LucideIcons.user,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'LEADERBOARD NICKNAME',
                        style: TextStyle(
                          color: colors.textMuted,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _nicknameCtrl,
                        style: TextStyle(color: colors.textPrimary, fontSize: 14),
                        decoration: _inputDecoration(
                          colors,
                          hint: 'Name shown on leaderboard',
                          icon: LucideIcons.penTool,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'BIO / SCHOOL',
                        style: TextStyle(
                          color: colors.textMuted,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _bioSchoolCtrl,
                        style: TextStyle(color: colors.textPrimary, fontSize: 14),
                        decoration: _inputDecoration(
                          colors,
                          hint: 'e.g., Royal College • Aiming for Island Rank',
                          icon: LucideIcons.building2,
                        ),
                      ),
                    ],
                  ),
                ),

                // CARD 2: A/L ACADEMIC & EXAM CARD
                GlassCard(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(MdiIcons.schoolOutline, size: 15, color: colors.purpleSoft),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              'A/L ACADEMIC & EXAM CARD',
                              style: TextStyle(
                                color: colors.textMuted,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.9,
                              ),
                            ),
                          ),
                          if (countdownPreview != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3.5,
                              ),
                              decoration: BoxDecoration(
                                color: colors.greenBg,
                                borderRadius: BorderRadius.circular(AppRadius.pill),
                                border: Border.all(color: colors.greenBorder),
                              ),
                              child: Text(
                                countdownPreview.primaryText,
                                style: TextStyle(
                                  color: colors.greenSoft,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ALProfileFieldsSection(
                        birthday: _birthday,
                        examDate: _examDate,
                        streamId: _streamId,
                        subjectIds: _subjectIds,
                        districtId: _districtId,
                        colors: colors,
                        onPickBirthday: (d) => setState(() => _birthday = d),
                        onPickExamDate: (d) => setState(() => _examDate = d),
                        onChangeStream: _handleChangeStream,
                        onChangeSubject: _handleChangeSubject,
                        onChangeDistrict: (d) => setState(() => _districtId = d),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'TARGET Z-SCORE / UNIVERSITY',
                        style: TextStyle(
                          color: colors.textMuted,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _targetGoalCtrl,
                        style: TextStyle(color: colors.textPrimary, fontSize: 14),
                        decoration: _inputDecoration(
                          colors,
                          hint: 'e.g., 2.100 • University of Moratuwa',
                          icon: LucideIcons.target,
                        ),
                      ),
                    ],
                  ),
                ),

                if (_error.isNotEmpty) ...[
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
                      style: TextStyle(color: colors.redSoft, fontSize: 12.5),
                    ),
                  ),
                ],
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _saving ? null : () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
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
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: _saving ? null : () => _save(app),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          backgroundColor: colors.blue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        icon: const Icon(LucideIcons.check, size: 16),
                        label: Text(
                          _saving ? 'Saving...' : 'Save Changes',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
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
