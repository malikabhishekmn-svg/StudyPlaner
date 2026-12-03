import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../utils/helpers.dart';
import '../utils/study_tree.dart';
import '../widgets/glass_card.dart';

class WidgetSettingsScreen extends StatefulWidget {
  const WidgetSettingsScreen({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const WidgetSettingsScreen(),
      ),
    );
  }

  @override
  State<WidgetSettingsScreen> createState() => _WidgetSettingsScreenState();
}

class _WidgetSettingsScreenState extends State<WidgetSettingsScreen> {
  late String _dateStr;
  late String _timeStr;
  late String _displayMode;
  late String _theme;
  late int _opacity;
  late String _accent;
  bool _hasDate = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final app = context.read<AppProvider>();
    final dt = app.examDate != null && app.examDate!.isNotEmpty
        ? DateTime.tryParse(app.examDate!)?.toLocal()
        : null;
    if (dt != null) {
      _hasDate = true;
      _dateStr = getDateStrFromDate(dt);
      _timeStr = getTimeStrFromDate(dt);
    } else {
      _hasDate = false;
      final now = DateTime.now();
      final future = DateTime(now.year, now.month + 4, now.day);
      _dateStr = getDateStrFromDate(future);
      _timeStr = '08:30';
    }
    _displayMode = app.examDisplayMode;
    _theme = app.widgetTheme;
    _opacity = app.widgetOpacity;
    _accent = app.widgetAccent;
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
      setState(() {
        _dateStr = getDateStrFromDate(picked);
        _hasDate = true;
      });
    }
  }

  Future<void> _pickTime() async {
    final parts = _timeStr.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts.first) ?? 8,
      minute: int.tryParse(parts.length > 1 ? parts[1] : '30') ?? 30,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      setState(() {
        _timeStr =
            '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
        _hasDate = true;
      });
    }
  }

  Future<void> _saveAndRefresh(AppProvider app) async {
    setState(() => _saving = true);
    try {
      final iso = _hasDate ? buildReminderIso(_dateStr, _timeStr) : null;
      await app.updateExamConfig(
        examDateValue: iso,
        updateDate: true,
        examDisplayModeValue: _displayMode,
      );
      await app.updateWidgetAppearance(
        theme: _theme,
        opacity: _opacity,
        accent: _accent,
        showSuccessToast: false,
      );
      await app.refreshAllWidgetsNow();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;

    final previewIso = _hasDate ? buildReminderIso(_dateStr, _timeStr) : null;
    final countdown = formatExamCountdown(previewIso, _displayMode);
    final tree = app.studyTree;

    final isLightPreview = _theme == 'light';
    final previewBgBase = switch (_theme) {
      'slate' => const Color(0xFF111114),
      'glass' => const Color(0xFF18181B),
      'light' => const Color(0xFFFFFFFF),
      _ => const Color(0xFF000000),
    };
    final effectiveAlpha =
        (_theme == 'glass' ? _opacity.clamp(40, 82) : _opacity) / 100.0;
    final previewCardBg =
        isLightPreview ? const Color(0xFFF4F4F5) : const Color(0xFF16161A);
    final previewBorder =
        isLightPreview ? const Color(0xFFE4E4E7) : const Color(0xFF26262A);
    final previewTextPrimary =
        isLightPreview ? const Color(0xFF09090B) : const Color(0xFFFAFAFA);
    final previewTextMuted =
        isLightPreview ? const Color(0xFF71717A) : const Color(0xFF9CA3AF);

    final previewAccent = switch (_accent) {
      'emerald' => const Color(0xFF10B981),
      'purple' => const Color(0xFF8B5CF6),
      'gold' => const Color(0xFFF59E0B),
      _ => const Color(0xFF3B82F6),
    };

    return Scaffold(
      backgroundColor: colors.bg,
      appBar: AppBar(
        backgroundColor: colors.bgCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(LucideIcons.arrowLeft, color: colors.textPrimary, size: 20),
        ),
        title: Text(
          'Widget Settings',
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh Widgets',
            onPressed: app.refreshAllWidgetsNow,
            icon: Icon(LucideIcons.refreshCw, color: colors.blue, size: 18),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: colors.border),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 30),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // LIVE PREVIEW
                  Text(
                    'LIVE WIDGET PREVIEW',
                    style: TextStyle(
                      color: colors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.9,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          colors.blue.withOpacity(0.16),
                          colors.purple.withOpacity(0.16),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                      border: Border.all(color: colors.border),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: previewBgBase.withOpacity(effectiveAlpha),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: previewBorder),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: previewAccent.withOpacity(0.18),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: previewAccent.withOpacity(0.42),
                                    ),
                                  ),
                                  child: Text(
                                    'G.C.E. A/L COUNTDOWN',
                                    style: TextStyle(
                                      color: previewAccent,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    countdown.primaryText,
                                    maxLines: 1,
                                    style: TextStyle(
                                      color: previewTextPrimary,
                                      fontSize: 28,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.6,
                                      height: 1.05,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  countdown.secondaryText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: previewTextMuted,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 9, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: previewCardBg,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: previewBorder),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 7,
                                        height: 7,
                                        decoration: BoxDecoration(
                                          color: tree.color,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Study Tree • ${tree.health}% (${tree.shortLabel})',
                                        style: TextStyle(
                                          color: previewTextPrimary,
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
                          const SizedBox(width: 10),
                          Container(
                            width: 92,
                            height: 98,
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: previewCardBg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: previewBorder),
                            ),
                            child: Image.asset(
                              (tree.stage == 4 && tree.isWilted)
                                  ? 'assets/widget_trees/tree_stage_4_wilted.png'
                                  : 'assets/widget_trees/tree_stage_${tree.stage.clamp(1, 5)}.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // A/L EXAM DATE SECTION
                  GlassCard(
                    margin: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(MdiIcons.schoolOutline,
                                    size: 16, color: colors.blue),
                                const SizedBox(width: 8),
                                Text(
                                  'A/L Exam Countdown',
                                  style: TextStyle(
                                    color: colors.textPrimary,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            if (_hasDate)
                              TextButton.icon(
                                onPressed: () => setState(() => _hasDate = false),
                                icon: Icon(MdiIcons.trashCanOutline,
                                    size: 14, color: colors.red),
                                label: Text(
                                  'Clear',
                                  style: TextStyle(
                                      color: colors.red,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'TARGET EXAM DATE & TIME',
                          style: TextStyle(
                            color: colors.textMuted,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: _pickDate,
                                borderRadius: BorderRadius.circular(AppRadius.md),
                                child: Container(
                                  constraints: const BoxConstraints(minHeight: 46),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: colors.bgInput,
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.md),
                                    border: Border.all(color: colors.border),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(LucideIcons.calendar,
                                          size: 15, color: colors.blue),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          _hasDate
                                              ? '${formatDateDisplay(_dateStr)} ($_dateStr)'
                                              : 'Tap to set A/L exam date',
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: _hasDate
                                                ? colors.textPrimary
                                                : colors.textMuted,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: _pickTime,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              child: Container(
                                constraints: const BoxConstraints(minHeight: 46),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: colors.blueBg,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.md),
                                  border: Border.all(color: colors.blueBorder),
                                ),
                                child: Row(
                                  children: [
                                    Icon(MdiIcons.clockOutline,
                                        size: 15, color: colors.blue),
                                    const SizedBox(width: 6),
                                    Text(
                                      formatTimeDisplay(_timeStr),
                                      style: TextStyle(
                                        color: colors.blueSoft,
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
                        const SizedBox(height: 14),
                        Text(
                          'COUNTDOWN DISPLAY UNIT',
                          style: TextStyle(
                            color: colors.textMuted,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: examDisplayModes.map((opt) {
                            final active = _displayMode == opt.id;
                            return InkWell(
                              onTap: () =>
                                  setState(() => _displayMode = opt.id),
                              borderRadius:
                                  BorderRadius.circular(AppRadius.pill),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 13, vertical: 8),
                                decoration: BoxDecoration(
                                  color: active ? colors.blue : colors.bgInput,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.pill),
                                  border: Border.all(
                                    color: active ? colors.blue : colors.border,
                                  ),
                                ),
                                child: Text(
                                  opt.label,
                                  style: TextStyle(
                                    color: active
                                        ? Colors.white
                                        : colors.textSecondary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),

                  // APPEARANCE & TRANSPARENCY SECTION
                  GlassCard(
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(LucideIcons.sliders,
                                size: 16, color: colors.blue),
                            const SizedBox(width: 8),
                            Text(
                              'Widget Theme & Style',
                              style: TextStyle(
                                color: colors.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Applies to Countdown, Study Tasks, and Calendar widgets',
                          style: TextStyle(
                            color: colors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'SURFACE THEME',
                          style: TextStyle(
                            color: colors.textMuted,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 8),
                        GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: 2.8,
                          children: [
                            _ThemeChoiceChip(
                              label: 'AMOLED Black',
                              swatch: const Color(0xFF000000),
                              active: _theme == 'amoled',
                              colors: colors,
                              onTap: () => setState(() => _theme = 'amoled'),
                            ),
                            _ThemeChoiceChip(
                              label: 'Dark Slate',
                              swatch: const Color(0xFF111114),
                              active: _theme == 'slate',
                              colors: colors,
                              onTap: () => setState(() => _theme = 'slate'),
                            ),
                            _ThemeChoiceChip(
                              label: 'Frosted Glass',
                              swatch: const Color(0xFF27272A),
                              active: _theme == 'glass',
                              colors: colors,
                              onTap: () => setState(() => _theme = 'glass'),
                            ),
                            _ThemeChoiceChip(
                              label: 'Clean Light',
                              swatch: const Color(0xFFFFFFFF),
                              active: _theme == 'light',
                              colors: colors,
                              onTap: () => setState(() => _theme = 'light'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'BACKGROUND OPACITY',
                              style: TextStyle(
                                color: colors.textMuted,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 3),
                              decoration: BoxDecoration(
                                color: colors.blueBg,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.pill),
                                border: Border.all(color: colors.blueBorder),
                              ),
                              child: Text(
                                '$_opacity%',
                                style: TextStyle(
                                  color: colors.blue,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: _opacity.toDouble(),
                          min: 40,
                          max: 100,
                          divisions: 12,
                          activeColor: colors.blue,
                          inactiveColor: colors.border,
                          onChanged: (val) =>
                              setState(() => _opacity = val.round()),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'ACCENT COLOR',
                          style: TextStyle(
                            color: colors.textMuted,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            _AccentChoice(
                              id: 'blue',
                              label: 'Blue',
                              color: const Color(0xFF3B82F6),
                              active: _accent == 'blue',
                              colors: colors,
                              onTap: () => setState(() => _accent = 'blue'),
                            ),
                            const SizedBox(width: 8),
                            _AccentChoice(
                              id: 'emerald',
                              label: 'Emerald',
                              color: const Color(0xFF10B981),
                              active: _accent == 'emerald',
                              colors: colors,
                              onTap: () => setState(() => _accent = 'emerald'),
                            ),
                            const SizedBox(width: 8),
                            _AccentChoice(
                              id: 'purple',
                              label: 'Purple',
                              color: const Color(0xFF8B5CF6),
                              active: _accent == 'purple',
                              colors: colors,
                              onTap: () => setState(() => _accent = 'purple'),
                            ),
                            const SizedBox(width: 8),
                            _AccentChoice(
                              id: 'gold',
                              label: 'Gold',
                              color: const Color(0xFFF59E0B),
                              active: _accent == 'gold',
                              colors: colors,
                              onTap: () => setState(() => _accent = 'gold'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // SAVE & REFRESH CTA
                  ElevatedButton.icon(
                    onPressed: _saving ? null : () => _saveAndRefresh(app),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      backgroundColor: colors.blue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                    icon: _saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(LucideIcons.refreshCw, size: 16),
                    label: Text(
                      _saving
                          ? 'Saving & Refreshing...'
                          : 'Save & Refresh Widgets',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemeChoiceChip extends StatelessWidget {
  final String label;
  final Color swatch;
  final bool active;
  final AppColors colors;
  final VoidCallback onTap;

  const _ThemeChoiceChip({
    required this.label,
    required this.swatch,
    required this.active,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: active ? colors.blueBg : colors.bgInput,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: active ? colors.blue : colors.border,
            width: active ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: swatch,
                shape: BoxShape.circle,
                border: Border.all(color: colors.border),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: active ? colors.blue : colors.textPrimary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccentChoice extends StatelessWidget {
  final String id;
  final String label;
  final Color color;
  final bool active;
  final AppColors colors;
  final VoidCallback onTap;

  const _AccentChoice({
    required this.id,
    required this.label,
    required this.color,
    required this.active,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? color.withOpacity(0.16) : colors.bgInput,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: active ? color : colors.border,
              width: active ? 1.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                label,
                style: TextStyle(
                  color: active ? color : colors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
