import 'dart:convert';
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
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
  static const String kLastDownloadFailedKey = 'last_update_download_failed';
  static const Duration kGitHubCheckCooldown = Duration(hours: 6);
  static const String kUserAgent = 'StudyPlaner-Updater';
  static const int kMinValidApkBytes = 5 * 1024 * 1024;
  static Future<AppUpdateInfo?>? _inFlightGitHubFetch;

  static bool _isTrustedGitHubHost(String host) {
    final lower = host.trim().toLowerCase();
    return lower == 'github.com' ||
        lower.endsWith('.github.com') ||
        lower == 'githubusercontent.com' ||
        lower.endsWith('.githubusercontent.com');
  }

  static Dio _createUpdaterDio(BaseOptions baseOptions) {
    final dio = Dio(baseOptions);
    if (!kIsWeb) {
      dio.httpClientAdapter = IOHttpClientAdapter(
        createHttpClient: () {
          final client = HttpClient();
          client.userAgent = kUserAgent;
          client.badCertificateCallback =
              (X509Certificate cert, String host, int port) {
            return _isTrustedGitHubHost(host);
          };
          return client;
        },
      );
    }
    return dio;
  }

  static final Dio _apiDio = _createUpdaterDio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      followRedirects: true,
      maxRedirects: 5,
      headers: const {
        'Accept': 'application/vnd.github+json',
        'User-Agent': kUserAgent,
      },
    ),
  );

  static final Dio _downloadDio = _createUpdaterDio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(minutes: 10),
      followRedirects: true,
      maxRedirects: 5,
      headers: const {
        'User-Agent': kUserAgent,
        'Accept': 'application/octet-stream, */*',
      },
    ),
  );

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
    return '2.2.12';
  }

  static AppUpdateInfo? _readCachedRelease(SharedPreferences prefs) {
    try {
      if (prefs.getBool(kLastDownloadFailedKey) == true) return null;
      final raw = prefs.getString(kCachedGitHubReleaseKey);
      if (raw == null || raw.isEmpty) return null;
      final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      final ver = _normalizeVersion(map['latestVersion']?.toString() ?? '');
      final url = map['downloadUrl']?.toString().trim() ?? '';
      if (ver.isEmpty || url.isEmpty) return null;
      return AppUpdateInfo(
        latestVersion: ver,
        downloadUrl: url,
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
      await prefs.setBool(kLastDownloadFailedKey, false);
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

  static Future<void> invalidateCachedRelease({
    bool markDownloadFailed = true,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(kCachedGitHubReleaseKey);
      await prefs.remove(kLastUpdateCheckKey);
      if (markDownloadFailed) {
        await prefs.setBool(kLastDownloadFailedKey, true);
      }
    } catch (_) {}
  }

  static Future<List<String>> _getDeviceAbiPriority() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        final androidInfo = await DeviceInfoPlugin().androidInfo;
        final abis = androidInfo.supportedAbis
            .map((e) => e.trim().toLowerCase())
            .where((e) => e.isNotEmpty)
            .toList();
        if (abis.isNotEmpty) return abis;
      } catch (_) {}
    }

    final platformVer = Platform.version.toLowerCase();
    if (platformVer.contains('arm64') || platformVer.contains('aarch64')) {
      return const ['arm64-v8a', 'armeabi-v7a'];
    }
    return const ['armeabi-v7a'];
  }

  static String? _selectApkAssetUrl(
    List<dynamic> assets,
    List<String> abiPriority,
  ) {
    final apkAssets = <({String lowerName, String url})>[];
    for (final asset in assets) {
      if (asset is Map) {
        final name = asset['name']?.toString().trim() ?? '';
        final url = asset['browser_download_url']?.toString().trim() ?? '';
        final lowerName = name.toLowerCase();
        if (lowerName.endsWith('.apk') && url.isNotEmpty) {
          apkAssets.add((lowerName: lowerName, url: url));
        }
      }
    }
    if (apkAssets.isEmpty) return null;
    if (apkAssets.length == 1) return apkAssets.first.url;

    // 1. Check device's supportedAbis in exact priority order when multiple APKs exist
    for (final abi in abiPriority) {
      final tokens = <String>[
        abi,
        if (abi == 'arm64-v8a' || abi.contains('arm64')) 'arm64',
        if (abi == 'armeabi-v7a' || abi.contains('armeabi')) ...[
          'armeabi-v7a',
          'arm32',
          'armeabi',
        ],
      ];
      for (final token in tokens) {
        for (final item in apkAssets) {
          if (item.lowerName.contains(token)) {
            return item.url;
          }
        }
      }
    }

    // 2. Fall back to universal .apk asset if present
    for (final item in apkAssets) {
      final n = item.lowerName;
      final isArchSpecific = n.contains('arm64') ||
          n.contains('armeabi') ||
          n.contains('arm32') ||
          n.contains('x86');
      if (!isArchSpecific) {
        return item.url;
      }
    }

    // 3. Final fallback to first available .apk asset
    return apkAssets.first.url;
  }

  static Future<AppUpdateInfo?> fetchGitHubLatestRelease({
    bool forceRefresh = false,
  }) async {
    final pending = _inFlightGitHubFetch;
    if (pending != null && !forceRefresh) return pending;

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
    bool previousDownloadFailed = false;
    try {
      prefs = await SharedPreferences.getInstance();
      previousDownloadFailed = prefs.getBool(kLastDownloadFailedKey) == true;
      if (!forceRefresh && !previousDownloadFailed) {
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
          await _apiDio.get<Map<String, dynamic>>(kGitHubLatestReleaseUrl);
      final data = resp.data;
      if (data == null) return null;

      final tagRaw =
          data['tag_name']?.toString() ?? data['name']?.toString() ?? '';
      final version = _normalizeVersion(tagRaw);
      if (version.isEmpty) return null;

      final abiPriority = await _getDeviceAbiPriority();
      final rawAssets =
          (data['assets'] is List) ? (data['assets'] as List) : const [];
      String apkUrl = _selectApkAssetUrl(rawAssets, abiPriority) ?? '';
      if (apkUrl.isEmpty) {
        apkUrl = data['html_url']?.toString().trim() ?? '';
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
    } catch (e) {
      debugPrint('[AppUpdateService] Failed to fetch GitHub release: $e');
      if (forceRefresh || previousDownloadFailed || prefs == null) {
        return null;
      }
      return _readCachedRelease(prefs);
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
          compareSemver(best.latestVersion, githubCandidate.latestVersion) == 0 ||
          (best.downloadUrl.isEmpty && githubCandidate.downloadUrl.isNotEmpty)) {
        // Always prefer fresh GitHub browser_download_url when GitHub release matches or is newer
        if (best == null ||
            compareSemver(best.latestVersion, githubCandidate.latestVersion) <= 0) {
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
    }

    if (best == null) return null;
    if (compareSemver(installed, best.latestVersion) >= 0) {
      return null;
    }
    return best;
  }

  /// Always resolves a fresh browser_download_url directly from GitHub Releases
  /// API before starting a download so stale cached URLs are never reused.
  static Future<String> resolveFreshDownloadUrl(AppUpdateInfo info) async {
    final fresh = await fetchGitHubLatestRelease(forceRefresh: true);
    if (fresh != null && fresh.downloadUrl.trim().isNotEmpty) {
      if (compareSemver(info.latestVersion, fresh.latestVersion) <= 0 ||
          isDirectApkUrl(fresh.downloadUrl)) {
        return fresh.downloadUrl.trim();
      }
    }
    return info.downloadUrl.trim();
  }

  static bool isDirectApkUrl(String url) {
    final lower = url.trim().toLowerCase();
    return lower.endsWith('.apk') || lower.contains('.apk?');
  }

  static String formatDownloadError(Object error) {
    if (error is DioException) {
      final status = error.response?.statusCode;
      final reason = error.response?.statusMessage?.trim();
      if (status != null) {
        final statusText =
            (reason != null && reason.isNotEmpty) ? '$status $reason' : '$status';
        return 'Download failed (HTTP $statusText). Please retry.';
      }
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return 'Download timed out (${error.type.name}). Please check your connection and retry.';
        case DioExceptionType.connectionError:
          final detail = error.error?.toString().trim();
          return (detail != null && detail.isNotEmpty)
              ? 'Connection error: $detail'
              : 'Connection error. Please check your internet and retry.';
        default:
          final msg = error.message?.trim();
          if (msg != null && msg.isNotEmpty) {
            return 'Download error: $msg';
          }
      }
    }
    final raw = error.toString().replaceFirst('Exception: ', '').trim();
    return raw.isNotEmpty
        ? 'Download failed: $raw'
        : 'Download failed. Please retry.';
  }

  static Future<void> _validateApkFile(File file) async {
    if (!await file.exists()) {
      throw Exception('Downloaded APK file is missing.');
    }
    final size = await file.length();
    if (size <= kMinValidApkBytes) {
      throw Exception(
        'Downloaded APK is incomplete ($size bytes; expected > 5 MB).',
      );
    }
    final raf = await file.open();
    List<int> header;
    try {
      header = await raf.read(2);
    } finally {
      await raf.close();
    }
    if (header.length < 2 || header[0] != 0x50 || header[1] != 0x4B) {
      throw Exception('Downloaded file does not have a valid APK signature.');
    }
  }

  static Future<String> downloadApk(
    String url,
    String version, {
    required void Function(int received, int total) onProgress,
    CancelToken? cancelToken,
  }) async {
    final tmpDir = await getTemporaryDirectory();
    final filePath = '${tmpDir.path}/studyplaner_update.apk';
    final file = File(filePath);
    if (await file.exists()) {
      await file.delete();
    }

    try {
      final response = await _downloadDio.download(
        url.trim(),
        filePath,
        cancelToken: cancelToken,
        onReceiveProgress: onProgress,
        deleteOnError: true,
        options: Options(
          followRedirects: true,
          maxRedirects: 5,
          receiveTimeout: const Duration(minutes: 10),
          headers: const {
            'User-Agent': kUserAgent,
            'Accept': 'application/octet-stream, */*',
          },
        ),
      );

      final status = response.statusCode ?? 0;
      if (status < 200 || status >= 300) {
        throw Exception('Unexpected HTTP status $status while downloading APK.');
      }

      await _validateApkFile(file);

      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(kLastDownloadFailedKey, false);
      } catch (_) {}

      return filePath;
    } catch (e, st) {
      debugPrint('[AppUpdateService] downloadApk error for $url: $e\n$st');
      await invalidateCachedRelease(markDownloadFailed: true);
      if (await file.exists()) {
        try {
          await file.delete();
        } catch (_) {}
      }
      rethrow;
    }
  }

  static Future<OpenResult> installApk(String filePath) async {
    await _validateApkFile(File(filePath));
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
