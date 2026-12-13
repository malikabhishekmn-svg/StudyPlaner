import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../services/app_update_service.dart';

class AppUpdateModal extends StatefulWidget {
  final AppUpdateInfo info;
  final String installedVersion;

  const AppUpdateModal({
    super.key,
    required this.info,
    required this.installedVersion,
  });

  static Future<void> show(
    BuildContext context, {
    required AppUpdateInfo info,
    required String installedVersion,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: !info.forceUpdate,
      builder: (_) => AppUpdateModal(
        info: info,
        installedVersion: installedVersion,
      ),
    );
  }

  @override
  State<AppUpdateModal> createState() => _AppUpdateModalState();
}

class _AppUpdateModalState extends State<AppUpdateModal> {
  bool _updating = false;
  String? _errorMsg;

  Future<void> _startPlayUpdate() async {
    if (_updating) return;
    setState(() {
      _updating = true;
      _errorMsg = null;
    });

    try {
      final handled =
          await AppUpdateService.performPlayStoreUpdate(widget.info);
      if (!mounted) return;
      if (handled) {
        Navigator.of(context).pop();
        return;
      }

      final opened =
          await AppUpdateService.openPlayStoreListing(widget.info.playStoreUrl);
      if (!mounted) return;
      if (opened) {
        Navigator.of(context).pop();
      } else {
        setState(() {
          _errorMsg =
              'Could not open Google Play Store on this device. Please update from the Play Store app.';
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMsg =
            'Play Store in-app update is unavailable. Tap "Open Play Store" below to update.';
      });
    } finally {
      if (mounted) {
        setState(() => _updating = false);
      }
    }
  }

  Future<void> _openStoreFallback() async {
    final opened =
        await AppUpdateService.openPlayStoreListing(widget.info.playStoreUrl);
    if (!mounted) return;
    if (!opened) {
      setState(() {
        _errorMsg = 'Unable to launch Google Play Store.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;

    return PopScope(
      canPop: !widget.info.forceUpdate && !_updating,
      child: Dialog(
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
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: colors.blueBg,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: colors.blueBorder),
                      ),
                      child: Icon(
                        LucideIcons.sparkles,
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
                            'Update Available',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'v${widget.installedVersion} -> ${widget.info.latestVersion}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: colors.blueSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!widget.info.forceUpdate && !_updating)
                      IconButton(
                        onPressed: () {
                          app.dismissUpdateBanner(widget.info.latestVersion);
                          Navigator.of(context).pop();
                        },
                        icon: Icon(
                          LucideIcons.x,
                          size: 18,
                          color: colors.textMuted,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  constraints: const BoxConstraints(maxHeight: 170),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.bgInput,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: colors.border),
                  ),
                  child: SingleChildScrollView(
                    child: Text(
                      widget.info.releaseNotes.isNotEmpty
                          ? widget.info.releaseNotes
                          : 'A new StudyPlaner update is available on Google Play with the latest improvements and fixes.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.45,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ),
                if (_errorMsg != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.redBg,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      border: Border.all(color: colors.redBorder),
                    ),
                    child: Text(
                      _errorMsg!,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.redSoft,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _updating ? null : _startPlayUpdate,
                  icon: _updating
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(LucideIcons.downloadCloud, size: 16),
                  label: Text(
                    _updating ? 'Checking Google Play...' : 'Update on Google Play',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (!widget.info.forceUpdate) ...[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _updating
                              ? null
                              : () {
                                  app.dismissUpdateBanner(
                                      widget.info.latestVersion);
                                  Navigator.of(context).pop();
                                },
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: colors.border),
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                          ),
                          child: Text(
                            'Later',
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _updating ? null : _openStoreFallback,
                        icon: Icon(
                          LucideIcons.externalLink,
                          size: 14,
                          color: colors.blueSoft,
                        ),
                        label: Text(
                          'Play Store Page',
                          style: TextStyle(
                            color: colors.blueSoft,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: colors.blueBorder),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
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
