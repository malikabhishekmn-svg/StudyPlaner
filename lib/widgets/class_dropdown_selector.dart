import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';

/// Shared Class / Subject Dropdown Selector with inline Add Class & Delete Class option.
class ClassDropdownSelector extends StatefulWidget {
  final String selectedClass;
  final ValueChanged<String> onChanged;
  final String label;

  const ClassDropdownSelector({
    super.key,
    required this.selectedClass,
    required this.onChanged,
    this.label = 'CLASS / SUBJECT',
  });

  @override
  State<ClassDropdownSelector> createState() => _ClassDropdownSelectorState();
}

class _ClassDropdownSelectorState extends State<ClassDropdownSelector> {
  bool _addingClass = false;
  bool _savingClass = false;
  final _newClassCtrl = TextEditingController();
  String _error = '';

  @override
  void dispose() {
    _newClassCtrl.dispose();
    super.dispose();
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
      widget.onChanged(clean);
      _newClassCtrl.clear();
      if (mounted) {
        setState(() => _addingClass = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _savingClass = false);
    }
  }

  Future<void> _confirmAndDeleteClass(
    BuildContext context,
    AppProvider app,
    Map<String, dynamic> cls,
  ) async {
    final colors = app.colors;
    final classId = cls['id']?.toString() ?? '';
    final className = cls['name']?.toString() ?? '';
    if (classId.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: const Color.fromRGBO(2, 6, 23, 0.72),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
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
                Text(
                  'Delete Class?',
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Remove "$className" from your classes? Existing tasks will not be deleted.',
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(44),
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
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size.fromHeight(44),
                          backgroundColor: colors.red,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        child: const Text(
                          'Delete',
                          style: TextStyle(fontWeight: FontWeight.w700),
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

    if (confirmed == true) {
      await app.deleteClassNow(classId);
      if (widget.selectedClass == className) {
        widget.onChanged('');
      }
    }
  }

  void _openClassDropdownDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      barrierColor: const Color.fromRGBO(2, 6, 23, 0.72),
      builder: (dialogCtx) => Consumer<AppProvider>(
        builder: (ctx, app, _) {
          final colors = app.colors;
          final classes = app.allClasses;
          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 400,
                maxHeight: MediaQuery.of(ctx).size.height * 0.75,
              ),
              child: Container(
                padding: const EdgeInsets.all(18),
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
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Select Class / Subject',
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        InkWell(
                          onTap: () => Navigator.of(dialogCtx).pop(),
                          borderRadius: BorderRadius.circular(14),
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
                    const SizedBox(height: 12),
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            InkWell(
                              onTap: () {
                                widget.onChanged('');
                                Navigator.of(dialogCtx).pop();
                              },
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 11),
                                decoration: BoxDecoration(
                                  color: widget.selectedClass.isEmpty
                                      ? colors.blueBg
                                      : colors.bgInput,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.md),
                                  border: Border.all(
                                    color: widget.selectedClass.isEmpty
                                        ? colors.blue
                                        : colors.border,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      MdiIcons.bookOutline,
                                      size: 16,
                                      color: widget.selectedClass.isEmpty
                                          ? colors.blue
                                          : colors.textMuted,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'No class',
                                        style: TextStyle(
                                          color: widget.selectedClass.isEmpty
                                              ? colors.blue
                                              : colors.textPrimary,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    if (widget.selectedClass.isEmpty)
                                      Icon(
                                        LucideIcons.check,
                                        size: 15,
                                        color: colors.blue,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            ...classes.map((cls) {
                              final name = cls['name']?.toString() ?? '';
                              final selected = widget.selectedClass == name;
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                decoration: BoxDecoration(
                                  color: selected ? colors.blueBg : colors.bgInput,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.md),
                                  border: Border.all(
                                    color: selected ? colors.blue : colors.border,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: InkWell(
                                        onTap: () {
                                          widget.onChanged(name);
                                          Navigator.of(dialogCtx).pop();
                                        },
                                        borderRadius: BorderRadius.circular(
                                            AppRadius.md),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 11),
                                          child: Row(
                                            children: [
                                              Icon(
                                                LucideIcons.graduationCap,
                                                size: 16,
                                                color: selected
                                                    ? colors.blue
                                                    : colors.blueLight,
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Text(
                                                  name,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: selected
                                                        ? colors.blue
                                                        : colors.textPrimary,
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                              if (selected)
                                                Icon(
                                                  LucideIcons.check,
                                                  size: 15,
                                                  color: colors.blue,
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    InkWell(
                                      onTap: () => _confirmAndDeleteClass(
                                          ctx, app, cls),
                                      borderRadius: BorderRadius.circular(8),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 11),
                                        child: Icon(
                                          LucideIcons.trash2,
                                          size: 15,
                                          color: colors.red,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              widget.label,
              style: TextStyle(
                color: colors.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
            InkWell(
              onTap: () => setState(() {
                _addingClass = !_addingClass;
                _error = '';
              }),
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
                      _addingClass ? 'Close' : 'Add Class',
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
                    hintText: 'e.g. Combined Maths',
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
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              _error,
              style: TextStyle(color: colors.redSoft, fontSize: 12),
            ),
          ],
        ],
        const SizedBox(height: 8),
        InkWell(
          onTap: () => _openClassDropdownDialog(context),
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Container(
            constraints: const BoxConstraints(minHeight: 46),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
            decoration: BoxDecoration(
              color: colors.bgInput,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: widget.selectedClass.isNotEmpty
                    ? colors.blueBorder
                    : colors.border,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  widget.selectedClass.isEmpty
                      ? MdiIcons.bookOutline
                      : LucideIcons.graduationCap,
                  size: 16,
                  color: widget.selectedClass.isEmpty
                      ? colors.textMuted
                      : colors.blue,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.selectedClass.isEmpty
                        ? 'No class'
                        : widget.selectedClass,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Icon(
                  LucideIcons.chevronDown,
                  size: 16,
                  color: colors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
