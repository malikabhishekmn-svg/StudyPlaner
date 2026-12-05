import 'dart:convert';
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/helpers.dart';

class AppUpdateInfo {
  final String latestVersion;
  final String downloadUrl;
  final String releaseNotes;
  final bool forceUpdate;
  final String source;

  const AppUpdateInfo({
    required this.latestVersion,
    required this.downloadUrl,
    required this.releaseNotes,
    required this.forceUpdate,
    this.source = 'github',
  });
}

class AppUpdateService {
  static const String kGitHubLatestReleaseUrl =
      'https://api.github.com/repos/malikabhishekmn-svg/StudyPlaner/releases/latest';
  static const String kLastUpdateCheckKey = 'last_update_check_timestamp';
  static const String kCachedGitHubReleaseKey = 'cached_github_latest_release';
  static const Duration kGitHubCheckCooldown = Duration(hours: 6);
  static Future<AppUpdateInfo?>? _inFlightGitHubFetch;

  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 6),
      receiveTimeout: const Duration(minutes: 5),
      headers: const {
        'Accept': 'application/vnd.github+json',
        'User-Agent': 'StudyPlaner-App',
      },
    ),
  );

  static AppUpdateInfo? _readCachedRelease(SharedPreferences prefs) {
    try {
      final raw = prefs.getString(kCachedGitHubReleaseKey);
      if (raw == null || raw.isEmpty) return null;
      final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      final ver = _normalizeVersion(map['latestVersion']?.toString() ?? '');
      if (ver.isEmpty) return null;
      return AppUpdateInfo(
        latestVersion: ver,
        downloadUrl: map['downloadUrl']?.toString() ?? '',
        releaseNotes: map['releaseNotes']?.toString() ?? '',
        forceUpdate: map['forceUpdate'] == true,
        source: map['source']?.toString() ?? 'github',
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> _saveCachedRelease(
    SharedPreferences prefs,
    AppUpdateInfo? info,
  ) async {
    try {
      if (info == null || info.latestVersion.isEmpty) {
        await prefs.remove(kCachedGitHubReleaseKey);
        return;
      }
      await prefs.setString(
        kCachedGitHubReleaseKey,
        jsonEncode({
          'latestVersion': info.latestVersion,
          'downloadUrl': info.downloadUrl,
          'releaseNotes': info.releaseNotes,
          'forceUpdate': info.forceUpdate,
          'source': info.source,
        }),
      );
    } catch (_) {}
  }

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
    return '2.2.8';
  }

  static Future<bool> _deviceSupportsArm64() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return true;
    }
    try {
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      if (androidInfo.supportedAbis.isNotEmpty) {
        return androidInfo.supportedAbis.any(
          (abi) => abi.toLowerCase().contains('arm64-v8a'),
        );
      }
    } catch (_) {}

    final platformVer = Platform.version.toLowerCase();
    return platformVer.contains('arm64') || platformVer.contains('aarch64');
  }

  static Future<AppUpdateInfo?> fetchGitHubLatestRelease({
    bool forceRefresh = false,
  }) async {
    final pending = _inFlightGitHubFetch;
    if (pending != null) return pending;

    final future = _fetchGitHubLatestReleaseInternal(
      forceRefresh: forceRefresh,
    );
    _inFlightGitHubFetch = future;
    try {
      return await future;
    } finally {
      if (identical(_inFlightGitHubFetch, future)) {
        _inFlightGitHubFetch = null;
      }
    }
  }

  static Future<AppUpdateInfo?> _fetchGitHubLatestReleaseInternal({
    required bool forceRefresh,
  }) async {
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
      if (!forceRefresh) {
        final lastCheckMs = prefs.getInt(kLastUpdateCheckKey) ?? 0;
        final elapsedMs = DateTime.now().millisecondsSinceEpoch - lastCheckMs;
        if (lastCheckMs > 0 &&
            elapsedMs >= 0 &&
            elapsedMs < kGitHubCheckCooldown.inMilliseconds) {
          return _readCachedRelease(prefs);
        }
      }
    } catch (_) {}

    try {
      if (prefs != null) {
        await prefs.setInt(
          kLastUpdateCheckKey,
          DateTime.now().millisecondsSinceEpoch,
        );
      }

      final resp =
          await _dio.get<Map<String, dynamic>>(kGitHubLatestReleaseUrl);
      final data = resp.data;
      if (data == null) return null;

      final tagRaw =
          data['tag_name']?.toString() ?? data['name']?.toString() ?? '';
      final version = _normalizeVersion(tagRaw);
      if (version.isEmpty) return null;

      String? arm64Url;
      String? arm32Url;
      String? universalUrl;
      String? anyApkUrl;
      final assets = data['assets'];
      if (assets is List) {
        for (final asset in assets) {
          if (asset is Map) {
            final name = asset['name']?.toString().toLowerCase() ?? '';
            final url = asset['browser_download_url']?.toString() ?? '';
            if (!name.endsWith('.apk') || url.isEmpty) continue;
            anyApkUrl ??= url;
            if (name.contains('-arm64.apk') || name.contains('arm64-v8a')) {
              arm64Url ??= url;
            } else if (name.contains('-arm32.apk') ||
                name.contains('armeabi-v7a')) {
              arm32Url ??= url;
            } else if (!name.contains('arm') && !name.contains('x86')) {
              universalUrl ??= url;
            }
          }
        }
      }

      final isArm64 = await _deviceSupportsArm64();
      String apkUrl = isArm64
          ? (arm64Url ?? universalUrl ?? anyApkUrl ?? '')
          : (arm32Url ?? universalUrl ?? anyApkUrl ?? '');
      if (apkUrl.isEmpty) {
        apkUrl = data['html_url']?.toString() ?? '';
      }

      final parsed = AppUpdateInfo(
        latestVersion: version,
        downloadUrl: apkUrl,
        releaseNotes: data['body']?.toString().trim() ?? '',
        forceUpdate: false,
        source: 'github',
      );
      if (prefs != null) {
        await _saveCachedRelease(prefs, parsed);
      }
      return parsed;
    } catch (_) {
      return prefs != null ? _readCachedRelease(prefs) : null;
    }
  }

  static Future<AppUpdateInfo?> checkForUpdate({
    AppUpdateInfo? firestoreCandidate,
    bool forceRefresh = false,
  }) async {
    final installed = await getInstalledVersion();
    final githubCandidate = await fetchGitHubLatestRelease(
      forceRefresh: forceRefresh,
    );

    AppUpdateInfo? best;
    if (firestoreCandidate != null &&
        firestoreCandidate.latestVersion.isNotEmpty) {
      best = firestoreCandidate;
    }
    if (githubCandidate != null && githubCandidate.latestVersion.isNotEmpty) {
      if (best == null ||
          compareSemver(best.latestVersion, githubCandidate.latestVersion) < 0 ||
          (compareSemver(best.latestVersion, githubCandidate.latestVersion) == 0 &&
              best.downloadUrl.isEmpty &&
              githubCandidate.downloadUrl.isNotEmpty)) {
        best = AppUpdateInfo(
          latestVersion: githubCandidate.latestVersion,
          downloadUrl: githubCandidate.downloadUrl,
          releaseNotes: githubCandidate.releaseNotes.isNotEmpty
              ? githubCandidate.releaseNotes
              : (best?.releaseNotes ?? ''),
          forceUpdate: best?.forceUpdate ?? false,
          source: 'github',
        );
      }
    }

    if (best == null) return null;
    if (compareSemver(installed, best.latestVersion) >= 0) {
      return null;
    }
    return best;
  }

  static bool isDirectApkUrl(String url) {
    final lower = url.trim().toLowerCase();
    return lower.endsWith('.apk') || lower.contains('.apk?');
  }

  static Future<String> downloadApk(
    String url,
    String version, {
    required void Function(int received, int total) onProgress,
    CancelToken? cancelToken,
  }) async {
    Directory? baseDir;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      baseDir = await getExternalStorageDirectory();
    }
    baseDir ??= await getTemporaryDirectory();

    final safeVer = _normalizeVersion(version).replaceAll(RegExp(r'[^0-9A-Za-z._-]'), '_');
    final filePath = '${baseDir.path}/StudyPlaner-v$safeVer.apk';
    final file = File(filePath);
    if (await file.exists()) {
      await file.delete();
    }

    await _dio.download(
      url.trim(),
      filePath,
      cancelToken: cancelToken,
      onReceiveProgress: onProgress,
      options: Options(
        followRedirects: true,
        receiveTimeout: const Duration(minutes: 10),
        headers: const {'User-Agent': 'StudyPlaner-App'},
      ),
    );
    return filePath;
  }

  static Future<OpenResult> installApk(String filePath) async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        final status = await Permission.requestInstallPackages.status;
        if (!status.isGranted) {
          await Permission.requestInstallPackages.request();
        }
      } catch (_) {}
    }
    return OpenFilex.open(
      filePath,
      type: 'application/vnd.android.package-archive',
    );
  }
}
