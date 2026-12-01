import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../services/notification_service.dart';

class NotificationToneModal extends StatefulWidget {
  const NotificationToneModal({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierColor: const Color.fromRGBO(2, 6, 23, 0.72),
      builder: (_) => const NotificationToneModal(),
    );
  }

  @override
  State<NotificationToneModal> createState() => _NotificationToneModalState();
}

class _NotificationToneModalState extends State<NotificationToneModal> {
  late String _selectedId;
  String? _previewingId;
  bool _saving = false;
  AudioPlayer? _player;
  Timer? _previewTimer;

  @override
  void initState() {
    super.initState();
    _selectedId = context.read<AppProvider>().notificationTone;
  }

  Future<void> _stopPreview() async {
    _previewTimer?.cancel();
    _previewTimer = null;
    if (_player != null) {
      try {
        await _player!.stop();
        await _player!.dispose();
      } catch (_) {}
      _player = null;
    }
    if (mounted) {
      setState(() => _previewingId = null);
    }
  }

  Future<void> _handlePreview(NotificationToneMeta tone) async {
    await _stopPreview();
    if (!mounted) return;
    setState(() => _previewingId = tone.id);
    try {
      final player = AudioPlayer();
      _player = player;
      await player.play(AssetSource(tone.assetPath));
      _previewTimer = Timer(const Duration(milliseconds: 1100), () {
        _stopPreview();
      });
    } catch (_) {
      if (mounted) setState(() => _previewingId = null);
    }
  }

  @override
  void dispose() {
    _previewTimer?.cancel();
    _player?.dispose();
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
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colors.bgCard,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: colors.border),
          ),
          child: Column(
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
                          'NOTIFICATION AUDIO',
                          style: TextStyle(
                            color: colors.blue,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.9,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Select Reminder Tone',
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
                    onTap: () async {
                      await _stopPreview();
                      if (context.mounted) Navigator.of(context).pop();
                    },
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
              ...notificationTones.map((tone) {
                final active = _selectedId == tone.id;
                final isPlaying = _previewingId == tone.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    onTap: () => setState(() => _selectedId = tone.id),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: active ? colors.blueBg : colors.bgInput,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: active ? colors.blue : colors.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: active ? colors.blue : colors.bgCard,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: active ? colors.blue : colors.border),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              active ? MdiIcons.check : MdiIcons.musicNoteOutline,
                              size: 16,
                              color: active ? Colors.white : colors.textMuted,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tone.label,
                                  style: TextStyle(
                                    color: colors.textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  tone.desc,
                                  style: TextStyle(color: colors.textMuted, fontSize: 11.5),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: () => _handlePreview(tone),
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                              decoration: BoxDecoration(
                                color: isPlaying ? colors.blue : colors.bgCard,
                                borderRadius: BorderRadius.circular(AppRadius.pill),
                                border: Border.all(color: isPlaying ? colors.blue : colors.border),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isPlaying ? MdiIcons.volumeHigh : MdiIcons.play,
                                    size: 14,
                                    color: isPlaying ? Colors.white : colors.blue,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    isPlaying ? 'Playing' : 'Preview',
                                    style: TextStyle(
                                      color: isPlaying ? Colors.white : colors.blue,
                                      fontSize: 11.5,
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
                  ),
                );
              }),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        await _stopPreview();
                        if (context.mounted) Navigator.of(context).pop();
                      },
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
                    flex: 1,
                    child: ElevatedButton.icon(
                      onPressed: _saving
                          ? null
                          : () async {
                              await _stopPreview();
                              setState(() => _saving = true);
                              try {
                                await app.selectNotificationTone(_selectedId);
                                if (context.mounted) Navigator.of(context).pop();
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
                        _saving ? 'Applying...' : 'Apply Tone',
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
    );
  }
}
