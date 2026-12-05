import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:open_filex/open_filex.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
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
  bool _downloading = false;
  bool _installing = false;
  double? _progress;
  int _receivedBytes = 0;
  int _totalBytes = 0;
  String? _errorMsg;
  CancelToken? _cancelToken;

  @override
  void dispose() {
    _cancelToken?.cancel();
    super.dispose();
  }

  String _formatMb(int bytes) {
    if (bytes <= 0) return '0.0 MB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _startUpdate() async {
    setState(() {
      _downloading = true;
      _installing = false;
      _progress = null;
      _receivedBytes = 0;
      _totalBytes = 0;
      _errorMsg = null;
      _cancelToken = CancelToken();
    });

    try {
      final url = await AppUpdateService.resolveFreshDownloadUrl(widget.info);
      if (!mounted) return;
      if (url.isEmpty) {
        setState(() {
          _downloading = false;
          _errorMsg = 'Download link is not available yet.';
        });
        return;
      }

      if (!AppUpdateService.isDirectApkUrl(url)) {
        setState(() => _downloading = false);
        final uri = Uri.tryParse(url);
        if (uri != null && await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        } else {
          setState(() => _errorMsg = 'Unable to open release page ($url).');
        }
        return;
      }

      setState(() => _progress = 0.0);

      final apkPath = await AppUpdateService.downloadApk(
        url,
        widget.info.latestVersion,
        cancelToken: _cancelToken,
        onProgress: (received, total) {
          if (!mounted) return;
          setState(() {
            _receivedBytes = received;
            _totalBytes = total;
            _progress = total > 0 ? (received / total).clamp(0.0, 1.0) : null;
          });
        },
      );

      if (!mounted) return;
      setState(() {
        _downloading = false;
        _installing = true;
        _progress = 1.0;
      });

      final res = await AppUpdateService.installApk(apkPath);
      if (!mounted) return;
      setState(() => _installing = false);

      if (res.type != ResultType.done) {
        setState(() {
          _errorMsg = res.message.isNotEmpty
              ? res.message
              : 'Could not launch Android installer. Please allow app installs from this source.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      if (e is DioException && e.type == DioExceptionType.cancel) {
        setState(() {
          _downloading = false;
          _installing = false;
        });
        return;
      }
      await AppUpdateService.invalidateCachedRelease(markDownloadFailed: true);
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _installing = false;
        _errorMsg = AppUpdateService.formatDownloadError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;
    final pct = _progress != null ? (_progress! * 100).round() : null;

    return PopScope(
      canPop: !widget.info.forceUpdate && !_downloading,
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
                        LucideIcons.downloadCloud,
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
                            'v${widget.installedVersion} -> v${widget.info.latestVersion}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: colors.blueSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!widget.info.forceUpdate && !_downloading)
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

                if (widget.info.releaseNotes.isNotEmpty)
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
                        widget.info.releaseNotes,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.45,
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.bgInput,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: colors.border),
                    ),
                    child: Text(
                      'A new StudyPlaner update is ready to download and install directly.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),

                if (_downloading || _installing) ...[
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _installing
                            ? 'Launching installer...'
                            : 'Downloading update...',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: colors.textPrimary,
                        ),
                      ),
                      Text(
                        pct != null ? '$pct%' : '...',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: colors.blueSoft,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: _progress,
                      minHeight: 8,
                      backgroundColor: colors.bgInput,
                      valueColor: AlwaysStoppedAnimation<Color>(colors.blue),
                    ),
                  ),
                  if (_totalBytes > 0) ...[
                    const SizedBox(height: 6),
                    Text(
                      '${_formatMb(_receivedBytes)} / ${_formatMb(_totalBytes)}',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.textMuted,
                      ),
                    ),
                  ],
                ],

                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.bgInput,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: colors.border),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        LucideIcons.shieldCheck,
                        size: 14,
                        color: colors.blueSoft,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          "If Google Play Protect prompts, tap 'Scan app' (or 'More details -> Install anyway') to complete the update.",
                          style: TextStyle(
                            fontSize: 11.5,
                            color: colors.textMuted,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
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
                Row(
                  children: [
                    if (!widget.info.forceUpdate) ...[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _downloading
                              ? () => _cancelToken?.cancel()
                              : () {
                                  app.dismissUpdateBanner(
                                      widget.info.latestVersion);
                                  Navigator.of(context).pop();
                                },
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: colors.border),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                          ),
                          child: Text(
                            _downloading ? 'Cancel' : 'Later',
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
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed:
                            (_downloading || _installing) ? null : _startUpdate,
                        icon: Icon(
                          AppUpdateService.isDirectApkUrl(
                                  widget.info.downloadUrl)
                              ? LucideIcons.download
                              : LucideIcons.externalLink,
                          size: 16,
                        ),
                        label: Text(
                          _downloading
                              ? 'Downloading...'
                              : _installing
                                  ? 'Installing...'
                                  : 'Update Now',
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
