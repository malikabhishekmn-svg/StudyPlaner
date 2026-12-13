import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../utils/helpers.dart';

class AppUpdateInfo {
  final String latestVersion;
  final String playStoreUrl;
  final String releaseNotes;
  final bool forceUpdate;
  final bool immediateUpdateAllowed;
  final bool flexibleUpdateAllowed;
  final int? availableVersionCode;
  final String source;

  const AppUpdateInfo({
    required this.latestVersion,
    this.playStoreUrl = AppUpdateService.kDefaultPlayStoreUrl,
    this.releaseNotes = '',
    this.forceUpdate = false,
    this.immediateUpdateAllowed = false,
    this.flexibleUpdateAllowed = false,
    this.availableVersionCode,
    this.source = 'play_store',
  });
}

class AppUpdateService {
  static const String kDefaultPackageId = 'com.roxyofficial.studyplan';
  static const String kDefaultPlayStoreUrl =
      'https://play.google.com/store/apps/details?id=$kDefaultPackageId';

  static String _normalizeVersion(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    return trimmed.replaceFirst(RegExp(r'^[vV]+'), '').split('+').first.trim();
  }

  static Future<String> getInstalledVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (info.version.isNotEmpty) return _normalizeVersion(info.version);
    } catch (_) {}
    return '2.3.0';
  }

  static Future<int> getInstalledBuildNumber() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return int.tryParse(info.buildNumber.trim()) ?? 25;
    } catch (_) {
      return 25;
    }
  }

  static Future<String> getPlayStoreUrl() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final pkg = info.packageName.trim();
      if (pkg.isNotEmpty) {
        return 'https://play.google.com/store/apps/details?id=$pkg';
      }
    } catch (_) {}
    return kDefaultPlayStoreUrl;
  }

  /// Checks Google Play Store availability safely (wrapped in try/catch so
  /// debug, non-Play, or unsupported devices never crash), optionally combining
  /// with a remote Play-Store-only version candidate from Firestore.
  static Future<AppUpdateInfo?> checkForUpdate({
    AppUpdateInfo? firestoreCandidate,
    bool forceRefresh = false,
  }) async {
    final installed = await getInstalledVersion();
    final playUrl = await getPlayStoreUrl();

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        final playInfo = await InAppUpdate.checkForUpdate();
        if (playInfo.updateAvailability ==
            UpdateAvailability.updateAvailable) {
          final isImmediate = playInfo.immediateUpdateAllowed;
          final availableCode = playInfo.availableVersionCode;
          final firestoreVer = firestoreCandidate?.latestVersion ?? '';
          final displayVersion =
              (firestoreVer.isNotEmpty &&
                      compareSemver(installed, firestoreVer) < 0)
                  ? firestoreVer
                  : (availableCode != null ? 'build $availableCode' : 'Latest');
          return AppUpdateInfo(
            latestVersion: displayVersion,
            playStoreUrl: playUrl,
            releaseNotes: firestoreCandidate?.releaseNotes ?? '',
            forceUpdate: firestoreCandidate?.forceUpdate ??
                (playInfo.clientVersionStalenessDays != null &&
                    playInfo.clientVersionStalenessDays! >= 7 &&
                    isImmediate),
            immediateUpdateAllowed: isImmediate,
            flexibleUpdateAllowed: playInfo.flexibleUpdateAllowed,
            availableVersionCode: availableCode,
            source: 'play_store',
          );
        }
      } catch (e) {
        debugPrint('[AppUpdateService] Play InAppUpdate check skipped: $e');
      }
    }

    if (firestoreCandidate != null &&
        firestoreCandidate.latestVersion.isNotEmpty &&
        compareSemver(installed, firestoreCandidate.latestVersion) < 0) {
      return AppUpdateInfo(
        latestVersion: firestoreCandidate.latestVersion,
        playStoreUrl: playUrl,
        releaseNotes: firestoreCandidate.releaseNotes,
        forceUpdate: firestoreCandidate.forceUpdate,
        immediateUpdateAllowed: false,
        flexibleUpdateAllowed: false,
        source: 'firestore',
      );
    }

    return null;
  }

  /// Triggers the official Google Play In-App Update flow (`Immediate` or
  /// `Flexible`). Returns true if Play Core handled the update flow, or false
  /// so callers can fall back cleanly to opening the Play Store listing.
  static Future<bool> performPlayStoreUpdate(AppUpdateInfo info) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }
    try {
      final latestInfo = await InAppUpdate.checkForUpdate();
      if (latestInfo.updateAvailability !=
          UpdateAvailability.updateAvailable) {
        return false;
      }

      if (latestInfo.immediateUpdateAllowed || info.forceUpdate) {
        final res = await InAppUpdate.performImmediateUpdate();
        return res == AppUpdateResult.success;
      }

      if (latestInfo.flexibleUpdateAllowed) {
        final res = await InAppUpdate.startFlexibleUpdate();
        if (res == AppUpdateResult.success) {
          await InAppUpdate.completeFlexibleUpdate();
          return true;
        }
      }
    } catch (e) {
      debugPrint('[AppUpdateService] Play InAppUpdate flow unavailable: $e');
    }
    return false;
  }

  /// Opens the official Google Play Store listing using `url_launcher`.
  static Future<bool> openPlayStoreListing([String? explicitUrl]) async {
    final target = (explicitUrl != null && explicitUrl.trim().isNotEmpty)
        ? explicitUrl.trim()
        : await getPlayStoreUrl();
    final uri = Uri.tryParse(target);
    if (uri == null) return false;
    try {
      if (await canLaunchUrl(uri)) {
        return await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
      return await launchUrl(uri, mode: LaunchMode.platformDefault);
    } catch (e) {
      debugPrint('[AppUpdateService] Failed to open Play Store listing: $e');
      return false;
    }
  }
}
