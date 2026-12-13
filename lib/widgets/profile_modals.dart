import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import '../constants/game_config.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../utils/helpers.dart';
import 'avatar_view.dart';

class EmojiPickerModal extends StatefulWidget {
  const EmojiPickerModal({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierColor: const Color.fromRGBO(15, 23, 42, 0.6),
      builder: (_) => const EmojiPickerModal(),
    );
  }

  @override
  State<EmojiPickerModal> createState() => _EmojiPickerModalState();
}

class _EmojiPickerModalState extends State<EmojiPickerModal> {
  late String _selectedIcon;
  late Color _selectedColor;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = context.read<AppProvider>().userProfile;
    final av = profile['avatar']?.toString();
    final avType = profile['avatarType']?.toString();
    final initial =
        (av != null && !isPhotoAvatar(av, avType)) ? av : defaultAvatar;
    final parsed = parseIconAvatar(initial);
    _selectedIcon = parsed.name;
    _selectedColor = parsed.color;
  }

  Future<void> _handlePickPhoto(AppProvider app) async {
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
      final base64Uri = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      if (base64Uri.length > 900000) {
        app.showToast('Photo too large! Try cropping smaller.', type: 'error');
        return;
      }
      setState(() => _saving = true);
      await app.updateAvatar(base64Uri, 'photo');
      if (mounted) Navigator.of(context).pop();
    } catch (err) {
      app.showToast('Error: $err', type: 'error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;
    final previewAvatarStr =
        'icon:$_selectedIcon:${colorToHex(_selectedColor)}';

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 460,
          maxHeight: MediaQuery.of(context).size.height * 0.92,
        ),
        child: Container(
          padding: const EdgeInsets.all(22),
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
                      child: Icon(MdiIcons.paletteOutline,
                          size: 26, color: colors.blue),
                    ),
                    Text(
                      'Choose Your Avatar',
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pick an icon or upload your photo',
                      style: TextStyle(color: colors.textMuted, fontSize: 13),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: colors.bgInput,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: colors.border),
                  ),
                  child: Row(
                    children: [
                      AvatarView(
                        avatar: previewAvatarStr,
                        avatarType: 'icon',
                        size: 58,
                        borderColor: _selectedColor,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'PREVIEW',
                              style: TextStyle(
                                color: colors.textMuted,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Profile Avatar Icon',
                              style: TextStyle(
                                color: colors.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _saving ? null : () => _handlePickPhoto(app),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    backgroundColor: colors.blue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                  icon: const Icon(LucideIcons.image, size: 15),
                  label: Text(
                    _saving ? 'Uploading...' : 'Choose Photo from Gallery',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'ACCENT COLOR',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: avatarColors.map((c) {
                    final selected = _selectedColor.value == c.value;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: InkWell(
                        onTap: () => setState(() => _selectedColor = c),
                        borderRadius: BorderRadius.circular(14),
                        child: AnimatedScale(
                          scale: selected ? 1.12 : 1.0,
                          duration: const Duration(milliseconds: 120),
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: c,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: selected
                                    ? colors.textPrimary
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Text(
                  'OR PICK AN ICON',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 210,
                  child: GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 6,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    itemCount: iconAvatars.length,
                    itemBuilder: (context, idx) {
                      final name = iconAvatars[idx];
                      final selected = name == _selectedIcon;
                      return InkWell(
                        onTap: () => setState(() => _selectedIcon = name),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          decoration: BoxDecoration(
                            color: selected
                                ? _selectedColor.withOpacity(0.14)
                                : colors.bgInput,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected ? _selectedColor : colors.border,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            resolveMdiIcon(name),
                            size: 22,
                            color: selected
                                ? _selectedColor
                                : colors.textSecondary,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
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
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _saving
                            ? null
                            : () async {
                                setState(() => _saving = true);
                                try {
                                  await app.updateAvatar(previewAvatarStr, 'icon');
                                  if (context.mounted) Navigator.of(context).pop();
                                } catch (err) {
                                  app.showToast('Error: $err', type: 'error');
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
                        label: const Text(
                          'Save',
                          style: TextStyle(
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

class EditNameModal extends StatefulWidget {
  const EditNameModal({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierColor: const Color.fromRGBO(15, 23, 42, 0.6),
      builder: (_) => const EditNameModal(),
    );
  }

  @override
  State<EditNameModal> createState() => _EditNameModalState();
}

class _EditNameModalState extends State<EditNameModal> {
  late final TextEditingController _ctrl;
  String _error = '';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
      text: context.read<AppProvider>().user?.displayName ?? '',
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: colors.bgCard,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
                    child: Icon(LucideIcons.userCheck,
                        size: 22, color: colors.blue),
                  ),
                  Text(
                    'Edit Display Name',
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "This is how you'll appear in the app",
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
              TextField(
                controller: _ctrl,
                maxLength: 40,
                style: TextStyle(color: colors.textPrimary, fontSize: 14),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: 'Your name',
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
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _saving
                          ? null
                          : () async {
                              final clean = _ctrl.text.trim();
                              if (clean.isEmpty) {
                                setState(
                                    () => _error = 'Name cannot be empty!');
                                return;
                              }
                              if (clean.length > 40) {
                                setState(
                                    () => _error = 'Name too long (max 40)');
                                return;
                              }
                              setState(() {
                                _saving = true;
                                _error = '';
                              });
                              try {
                                await app.updateDisplayName(clean);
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
                      child: Text(
                        _saving ? 'Saving...' : 'Save',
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
    );
  }
}

class EditNicknameModal extends StatefulWidget {
  const EditNicknameModal({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierColor: const Color.fromRGBO(15, 23, 42, 0.6),
      builder: (_) => const EditNicknameModal(),
    );
  }

  @override
  State<EditNicknameModal> createState() => _EditNicknameModalState();
}

class _EditNicknameModalState extends State<EditNicknameModal> {
  late final TextEditingController _ctrl;
  String _error = '';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
      text: context.read<AppProvider>().userProfile['nickname']?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: colors.bgCard,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
                    child: Icon(LucideIcons.penTool,
                        size: 22, color: colors.blue),
                  ),
                  Text(
                    'Edit Nickname',
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'This name shows on the leaderboard',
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
              TextField(
                controller: _ctrl,
                maxLength: 20,
                style: TextStyle(color: colors.textPrimary, fontSize: 14),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: 'Your nickname (max 20)',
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
              const SizedBox(height: 10),
              Text(
                '3-20 characters. Letters, numbers, and _ only.',
                style: TextStyle(color: colors.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 14),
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
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _saving
                          ? null
                          : () async {
                              final clean = _ctrl.text.trim();
                              if (clean.length < 3) {
                                setState(() => _error =
                                    'Nickname must be at least 3 characters.');
                                return;
                              }
                              if (clean.length > 20) {
                                setState(() =>
                                    _error = 'Nickname max 20 characters.');
                                return;
                              }
                              if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(clean)) {
                                setState(() => _error =
                                    'Only letters, numbers, and _ allowed.');
                                return;
                              }
                              setState(() {
                                _saving = true;
                                _error = '';
                              });
                              try {
                                await app.updateNickname(clean);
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
                      child: Text(
                        _saving ? 'Saving...' : 'Save',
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
    );
  }
}

class ChangePasswordModal extends StatefulWidget {
  const ChangePasswordModal({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierColor: const Color.fromRGBO(15, 23, 42, 0.6),
      builder: (_) => const ChangePasswordModal(),
    );
  }

  @override
  State<ChangePasswordModal> createState() => _ChangePasswordModalState();
}

class _ChangePasswordModalState extends State<ChangePasswordModal> {
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _showCurrent = false;
  bool _showNew = false;
  bool _showConfirm = false;
  String _error = '';
  bool _saving = false;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: colors.bgCard,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: colors.border),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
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
                      child: Icon(LucideIcons.key, size: 22, color: colors.blue),
                    ),
                    Text(
                      'Change Password',
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Verify your current password to set a new one',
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
                _PasswordInput(
                  controller: _currentCtrl,
                  hint: 'Current password',
                  visible: _showCurrent,
                  onToggle: () => setState(() => _showCurrent = !_showCurrent),
                  colors: colors,
                ),
                const SizedBox(height: 12),
                _PasswordInput(
                  controller: _newCtrl,
                  hint: 'New password (min 6 chars)',
                  visible: _showNew,
                  onToggle: () => setState(() => _showNew = !_showNew),
                  colors: colors,
                ),
                const SizedBox(height: 12),
                _PasswordInput(
                  controller: _confirmCtrl,
                  hint: 'Confirm new password',
                  visible: _showConfirm,
                  onToggle: () => setState(() => _showConfirm = !_showConfirm),
                  colors: colors,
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
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _saving
                            ? null
                            : () async {
                                if (_newCtrl.text.length < 6) {
                                  setState(() => _error =
                                      'New password must be at least 6 characters.');
                                  return;
                                }
                                if (_newCtrl.text != _confirmCtrl.text) {
                                  setState(
                                      () => _error = 'Passwords do not match!');
                                  return;
                                }
                                if (_newCtrl.text == _currentCtrl.text) {
                                  setState(() => _error =
                                      'New password must be different.');
                                  return;
                                }
                                setState(() {
                                  _saving = true;
                                  _error = '';
                                });
                                try {
                                  await app.changePassword(
                                      _currentCtrl.text, _newCtrl.text);
                                  if (context.mounted) Navigator.of(context).pop();
                                } catch (err) {
                                  final s = err.toString();
                                  String msg = s;
                                  if (s.contains('wrong-password') ||
                                      s.contains('invalid-credential')) {
                                    msg = 'Current password is incorrect.';
                                  } else if (s.contains('weak-password')) {
                                    msg = 'New password too weak.';
                                  } else if (s.contains('requires-recent-login')) {
                                    msg = 'Logout and login again.';
                                  }
                                  setState(() => _error = msg);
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
                        child: Text(
                          _saving ? 'Updating...' : 'Update',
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

class _PasswordInput extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final bool visible;
  final VoidCallback onToggle;
  final AppColors colors;

  const _PasswordInput({
    required this.controller,
    required this.hint,
    required this.visible,
    required this.onToggle,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: !visible,
      style: TextStyle(color: colors.textPrimary, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: colors.textDim),
        filled: true,
        fillColor: colors.bgInput,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        suffixIcon: IconButton(
          onPressed: onToggle,
          icon: Icon(
            visible ? LucideIcons.eyeOff : LucideIcons.eye,
            size: 16,
            color: colors.blue,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: colors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: colors.blue),
        ),
      ),
    );
  }
}

class DailySummaryModal extends StatelessWidget {
  const DailySummaryModal({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierColor: const Color.fromRGBO(15, 23, 42, 0.6),
      builder: (_) => const DailySummaryModal(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;
    final todayStr = getTodayStr();

    final todayTasks =
        app.allTasks.where((t) => t['deadline'] == todayStr).toList();
    final completedToday = app.allTasks.where((t) {
      if (t['completed'] != true || t['completedAt'] == null) return false;
      final dt = DateTime.tryParse(t['completedAt'].toString())?.toLocal();
      final key = dt != null
          ? getDateStrFromDate(dt)
          : t['completedAt'].toString().split('T').first;
      return key == todayStr;
    }).toList();
    final overdue = app.allTasks.where((t) {
      final dl = t['deadline']?.toString() ?? '';
      return t['completed'] != true &&
          dl.isNotEmpty &&
          dl.compareTo(todayStr) < 0;
    }).toList();
    final pointsToday = completedToday.fold<int>(
      0,
      (sum, t) => sum + ((t['earnedPoints'] as num?)?.toInt() ?? 0),
    );
    final dateLabel = DateFormat('EEEE, MMMM d, y').format(DateTime.now());

    final rows = [
      (
        icon: MdiIcons.calendarToday,
        label: 'Tasks Due Today',
        value: '${todayTasks.length}',
        color: colors.textPrimary,
        iconColor: colors.blue,
        bg: colors.blueBg,
        danger: false,
      ),
      (
        icon: MdiIcons.checkCircleOutline,
        label: 'Completed Today',
        value: '${completedToday.length}',
        color: colors.greenSoft,
        iconColor: colors.green,
        bg: colors.greenBg,
        danger: false,
      ),
      (
        icon: MdiIcons.starOutline,
        label: 'Points Today',
        value: '+$pointsToday',
        color: colors.goldLight,
        iconColor: colors.gold,
        bg: colors.goldBg,
        danger: false,
      ),
      if (overdue.isNotEmpty)
        (
          icon: MdiIcons.alertCircleOutline,
          label: 'Overdue Tasks',
          value: '${overdue.length}',
          color: colors.redSoft,
          iconColor: colors.red,
          bg: colors.redBg,
          danger: true,
        ),
      (
        icon: MdiIcons.fire,
        label: 'Current Streak',
        value: '${(app.userStats['currentStreak'] as num?)?.toInt() ?? 0} days',
        color: colors.orange,
        iconColor: colors.orange,
        bg: colors.orangeBg,
        danger: false,
      ),
    ];

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: colors.bgCard,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: colors.border),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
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
                      child: Icon(MdiIcons.chartBoxOutline,
                          size: 28, color: colors.blue),
                    ),
                    Text(
                      'Daily Summary',
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dateLabel,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colors.textMuted, fontSize: 13),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ...rows.map((r) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: r.danger ? colors.redBg : colors.bgInput,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(
                          color: r.danger ? colors.redBorder : colors.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: r.bg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignment: Alignment.center,
                            child: Icon(r.icon, size: 22, color: r.iconColor),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  r.label.toUpperCase(),
                                  style: TextStyle(
                                    color: colors.textMuted,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  r.value,
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: r.color,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )),
                const SizedBox(height: 8),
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
      ),
    );
  }
}

class DeleteAccountFlowDialog extends StatefulWidget {
  const DeleteAccountFlowDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: const Color.fromRGBO(15, 23, 42, 0.6),
      builder: (_) => const DeleteAccountFlowDialog(),
    );
  }

  @override
  State<DeleteAccountFlowDialog> createState() =>
      _DeleteAccountFlowDialogState();
}

class _DeleteAccountFlowDialogState extends State<DeleteAccountFlowDialog> {
  int _step = 1;
  final _pwCtrl = TextEditingController();
  final _confirmWordCtrl = TextEditingController();
  bool _showPw = false;
  String _step2Error = '';
  bool _verifying = false;
  int _progress = 0;
  String _progressText = 'Please wait';

  @override
  void dispose() {
    _pwCtrl.dispose();
    _confirmWordCtrl.dispose();
    super.dispose();
  }

  Future<void> _verifyPassword(AppProvider app) async {
    if (_pwCtrl.text.isEmpty) {
      setState(() => _step2Error = 'Please enter your password');
      return;
    }
    setState(() {
      _verifying = true;
      _step2Error = '';
    });
    try {
      await app.verifyDeletePassword(_pwCtrl.text);
      _pwCtrl.clear();
      if (mounted) setState(() => _step = 3);
    } catch (err) {
      final s = err.toString();
      String msg = 'Incorrect password. Please try again.';
      if (s.contains('wrong-password') || s.contains('invalid-credential')) {
        msg = 'Incorrect password.';
      }
      if (mounted) setState(() => _step2Error = msg);
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _verifyGoogle(AppProvider app) async {
    setState(() {
      _verifying = true;
      _step2Error = '';
    });
    try {
      await app.reauthenticateWithGoogle();
      if (mounted) setState(() => _step = 3);
    } catch (err) {
      final clean = err.toString().replaceFirst('Exception: ', '').trim();
      if (mounted) {
        setState(() {
          _step2Error = clean.isNotEmpty
              ? clean
              : 'Google verification failed. Please try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _finalDelete(AppProvider app) async {
    setState(() => _step = 4);
    try {
      await app.deleteAccountForever((pct, txt) {
        if (mounted) {
          setState(() {
            _progress = pct;
            _progressText = txt;
          });
        }
      });
      if (mounted) {
        Navigator.of(context, rootNavigator: true)
            .popUntil((route) => route.isFirst);
      }
    } catch (err) {
      final s = err.toString();
      if (s.contains('requires-recent-login')) {
        if (mounted) {
          setState(() {
            _step = 2;
            _step2Error =
                'For security, please re-authenticate before deleting your account.';
          });
        }
        return;
      }
      if (mounted) Navigator.of(context).pop();
      String msg = 'Failed to delete account. Please try again.';
      if (s.contains('permission-denied')) {
        msg = 'Permission denied. Please contact support.';
      }
      app.showConfirm(
        ConfirmOptions(
          title: 'Deletion Failed',
          message: msg,
          icon: 'alert-circle-outline',
          confirmText: 'OK',
          cancelText: '',
          danger: true,
        ),
      );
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
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: colors.bgCard,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(
              color: _step == 1 ? colors.goldBorder : colors.redBorder,
            ),
          ),
          child: _buildStep(app, colors),
        ),
      ),
    );
  }

  Widget _buildStep(AppProvider app, AppColors colors) {
    if (_step == 1) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 54,
                height: 54,
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: colors.goldBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.goldBorder),
                ),
                alignment: Alignment.center,
                child: Icon(MdiIcons.databaseExportOutline,
                    size: 28, color: colors.gold),
              ),
              Text(
                'Backup Your Data First',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'We recommend downloading your data before deleting your account.',
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.textMuted, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: colors.goldBg,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: colors.goldBorder),
            ),
            child: Text(
              'All your study tasks, classes, study streaks, leaderboard profile, points, and account records will be permanently deleted.',
              style:
                  TextStyle(color: colors.goldLight, fontSize: 12, height: 1.5),
            ),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              await app.exportStudyReportPdf();
              if (mounted) setState(() => _step = 2);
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
            icon: const Icon(LucideIcons.download, size: 14),
            label: const Text(
              'Download My Data',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => setState(() => _step = 2),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(46),
              backgroundColor: colors.bgInput,
              side: BorderSide(color: colors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
            ),
            icon: Icon(LucideIcons.arrowRight,
                size: 14, color: colors.textSecondary),
            label: Text(
              'Skip & Continue',
              style: TextStyle(
                color: colors.textSecondary,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Cancel',
              style: TextStyle(color: colors.textMuted, fontSize: 13),
            ),
          ),
        ],
      );
    }

    if (_step == 2) {
      final hasPassword = app.currentUserHasPasswordProvider;
      final hasGoogle = app.currentUserHasGoogleProvider;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 54,
                height: 54,
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: colors.redBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.redBorder),
                ),
                alignment: Alignment.center,
                child: Icon(MdiIcons.lockCheckOutline,
                    size: 28, color: colors.red),
              ),
              Text(
                hasPassword ? 'Confirm Password' : 'Verify Your Identity',
                style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                hasPassword
                    ? "Enter your password to verify it's really you."
                    : 'Re-authenticate with Google before permanent account deletion.',
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.textMuted, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_step2Error.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colors.redBg,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(color: colors.redBorder),
              ),
              child: Text(
                _step2Error,
                style: TextStyle(color: colors.redSoft, fontSize: 13),
              ),
            ),
          if (hasPassword) ...[
            _PasswordInput(
              controller: _pwCtrl,
              hint: 'Your password',
              visible: _showPw,
              onToggle: () => setState(() => _showPw = !_showPw),
              colors: colors,
            ),
            const SizedBox(height: 16),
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
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _verifying ? null : () => _verifyPassword(app),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                      backgroundColor: colors.red,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                    child: Text(
                      _verifying ? 'Verifying...' : 'Continue',
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                  ),
                ),
              ],
            ),
            if (hasGoogle) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _verifying ? null : () => _verifyGoogle(app),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  side: BorderSide(color: colors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
                icon: Icon(LucideIcons.shieldCheck, size: 15, color: colors.blue),
                label: Text(
                  'Or Verify with Google',
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ] else ...[
            ElevatedButton.icon(
              onPressed: _verifying
                  ? null
                  : (hasGoogle
                      ? () => _verifyGoogle(app)
                      : () => setState(() => _step = 3)),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(46),
                backgroundColor: colors.red,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
              icon: const Icon(LucideIcons.shieldCheck, size: 16),
              label: Text(
                _verifying
                    ? 'Verifying...'
                    : (hasGoogle ? 'Verify with Google' : 'Continue'),
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
            ),
            const SizedBox(height: 10),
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
                'Cancel',
                style: TextStyle(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ],
      );
    }

    if (_step == 3) {
      final canDelete =
          _confirmWordCtrl.text.trim().toUpperCase() == 'DELETE';
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 54,
                height: 54,
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: colors.redBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.redBorder),
                ),
                alignment: Alignment.center,
                child: Icon(MdiIcons.alertOctagonOutline,
                    size: 28, color: colors.red),
              ),
              Text(
                'Are You Absolutely Sure?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: colors.redSoft,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: TextStyle(color: colors.textMuted, fontSize: 13),
                  children: [
                    const TextSpan(
                        text: 'This will permanently delete everything. Type '),
                    TextSpan(
                      text: 'DELETE',
                      style: TextStyle(
                          color: colors.red, fontWeight: FontWeight.w800),
                    ),
                    const TextSpan(text: ' to confirm.'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: colors.redBg,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: colors.redBorder),
            ),
            child: Text(
              'This action cannot be undone. Your account, tasks, classes, points, and all data will be permanently deleted.',
              style: TextStyle(color: colors.redSoft, fontSize: 12, height: 1.5),
            ),
          ),
          TextField(
            controller: _confirmWordCtrl,
            textCapitalization: TextCapitalization.characters,
            onChanged: (_) => setState(() {}),
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w800,
              letterSpacing: 2,
            ),
            decoration: InputDecoration(
              hintText: 'Type "DELETE"',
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
                borderSide: BorderSide(color: colors.red),
              ),
            ),
          ),
          const SizedBox(height: 12),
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
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Opacity(
                  opacity: canDelete ? 1.0 : 0.4,
                  child: ElevatedButton.icon(
                    onPressed: canDelete ? () => _finalDelete(app) : null,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                      backgroundColor: colors.red,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                    icon: const Icon(LucideIcons.trash2, size: 14),
                    label: const Text(
                      'Delete Forever',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircularProgressIndicator(color: colors.red),
        const SizedBox(height: 14),
        Text(
          'Deleting Account...',
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _progressText,
          style: TextStyle(color: colors.textMuted, fontSize: 13),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          height: 8,
          decoration: BoxDecoration(
            color: colors.bgInput,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: colors.redBorder),
          ),
          clipBehavior: Clip.antiAlias,
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: (_progress / 100.0).clamp(0.0, 1.0),
            child: Container(color: colors.red),
          ),
        ),
      ],
    );
  }
}
