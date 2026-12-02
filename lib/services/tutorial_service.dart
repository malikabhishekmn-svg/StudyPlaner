import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TutorialService {
  static const String hasSeenKey = 'has_seen_tutorial_video';

  static DocumentReference<Map<String, dynamic>> get _tutorialDoc =>
      FirebaseFirestore.instance.collection('app_config').doc('tutorial');

  static String _extractUrl(Map<String, dynamic>? data) {
    final raw = data?['youtube_url'];
    if (raw is! String) return '';
    return raw.trim();
  }

  /// Fetches `app_config/tutorial` (`youtube_url`) once.
  /// Returns `''` safely on missing doc, empty value, offline state, or permission errors.
  static Future<String> getTutorialVideoUrl() async {
    try {
      final snap = await _tutorialDoc.get().timeout(const Duration(seconds: 4));
      if (!snap.exists) return '';
      return _extractUrl(snap.data());
    } catch (_) {
      return '';
    }
  }

  /// Streams live updates from `app_config/tutorial` (`youtube_url`).
  /// Emits `''` cleanly on missing document or Firestore error without throwing.
  static Stream<String> watchTutorialVideoUrl() {
    try {
      return _tutorialDoc
          .snapshots()
          .map((snap) => snap.exists ? _extractUrl(snap.data()) : '')
          .handleError((_) {});
    } catch (_) {
      return Stream<String>.value('');
    }
  }

  /// Extracts an 11-character YouTube video ID from watch, share, shorts, or embed URLs.
  static String? extractYouTubeVideoId(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;

    final uri = Uri.tryParse(trimmed);
    if (uri == null) return null;

    final host = uri.host.toLowerCase();
    String? candidate;

    if (host == 'youtu.be' || host.endsWith('.youtu.be')) {
      if (uri.pathSegments.isNotEmpty) {
        candidate = uri.pathSegments.first;
      }
    } else if (host.contains('youtube.com') ||
        host.contains('youtube-nocookie.com')) {
      final segments = uri.pathSegments;
      if (segments.isEmpty || segments.first == 'watch') {
        candidate = uri.queryParameters['v'];
      } else if (segments.first == 'embed' ||
          segments.first == 'shorts' ||
          segments.first == 'live' ||
          segments.first == 'v') {
        if (segments.length >= 2) {
          candidate = segments[1];
        }
      }
    }

    if (candidate == null) return null;
    final valid = RegExp(r'^[a-zA-Z0-9_-]{11}$');
    return valid.hasMatch(candidate) ? candidate : null;
  }

  static Future<bool> hasSeenTutorialVideo() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(hasSeenKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> markTutorialVideoSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(hasSeenKey, true);
    } catch (_) {}
  }
}
