import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../utils/helpers.dart';

const String _taskNotifMapKey = 'studyPlannerTaskNotifIds';
const String _dailyMotivIdsKey = 'studyPlannerDailyMotivationIds';
const String _examAlertIdsKey = 'studyPlannerExamAlertIds';
const String notificationToneKey = 'studyPlannerNotificationTone';

class NotificationToneMeta {
  final String id;
  final String label;
  final String desc;
  final String channelSuffix;
  final String rawName;
  final String assetPath;

  const NotificationToneMeta({
    required this.id,
    required this.label,
    required this.desc,
    required this.channelSuffix,
    required this.rawName,
    required this.assetPath,
  });
}

const List<NotificationToneMeta> notificationTones = [
  NotificationToneMeta(
    id: 'notify.wav',
    label: 'Soft Chime',
    desc: 'Warm balanced chime (Default)',
    channelSuffix: 'notify',
    rawName: 'notify',
    assetPath: 'sounds/notify.wav',
  ),
  NotificationToneMeta(
    id: 'bell_spark.wav',
    label: 'Crystal Bell',
    desc: 'Bright crisp bell alert',
    channelSuffix: 'bell',
    rawName: 'bell_spark',
    assetPath: 'sounds/bell_spark.wav',
  ),
  NotificationToneMeta(
    id: 'calm_pulse.wav',
    label: 'Gentle Pulse',
    desc: 'Calm ascending triad tone',
    channelSuffix: 'pulse',
    rawName: 'calm_pulse',
    assetPath: 'sounds/calm_pulse.wav',
  ),
];

const List<String> _morningQuotes = [
  'Small consistent study sessions build unstoppable momentum. Check today’s tasks!',
  'Start strong today: complete your top-priority task early for bonus points.',
  'Discipline beats motivation. Protect your daily study streak!',
];

const List<String> _eveningQuotes = [
  'Evening check-in: finish any pending tasks before midnight to keep your streak alive!',
  'Review your study notes today and lock in those early-completion points.',
  'Finish strong tonight — every completed task moves you closer to the next level.',
];

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static bool _tzInitialized = false;

  static NotificationToneMeta getToneMeta(String? toneId) {
    return notificationTones.firstWhere(
      (t) => t.id == toneId,
      orElse: () => notificationTones[0],
    );
  }

  static String getChannelForTone(String baseChannel, String? toneId) {
    final tone = getToneMeta(toneId);
    if (tone.id == 'notify.wav') return baseChannel;
    return '${baseChannel}_${tone.channelSuffix}';
  }

  static Future<String> getSelectedNotificationTone() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(notificationToneKey);
      return getToneMeta(saved).id;
    } catch (_) {
      return notificationTones[0].id;
    }
  }

  static Future<String> saveSelectedNotificationTone(String toneId) async {
    final valid = getToneMeta(toneId).id;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(notificationToneKey, valid);
    } catch (_) {}
    return valid;
  }

  static Future<bool> ensureNotificationSetup() async {
    if (kIsWeb) return false;
    try {
      if (!_tzInitialized) {
        tz.initializeTimeZones();
        _tzInitialized = true;
      }

      if (!_initialized) {
        const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
        const darwinInit = DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: false,
          requestSoundPermission: true,
        );
        const initSettings = InitializationSettings(
          android: androidInit,
          iOS: darwinInit,
          macOS: darwinInit,
        );
        await _plugin.initialize(initSettings);

        final androidPlugin = _plugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        if (androidPlugin != null) {
          await androidPlugin.requestNotificationsPermission();

          for (final tone in notificationTones) {
            final studyChannelId = tone.id == 'notify.wav'
                ? 'study_reminders'
                : 'study_reminders_${tone.channelSuffix}';
            await androidPlugin.createNotificationChannel(
              AndroidNotificationChannel(
                studyChannelId,
                tone.id == 'notify.wav'
                    ? 'Study Reminders'
                    : 'Study Reminders (${tone.label})',
                importance: Importance.high,
                sound: RawResourceAndroidNotificationSound(tone.rawName),
                enableVibration: true,
                vibrationPattern: Int64List.fromList([0, 220, 120, 220]),
                enableLights: true,
                ledColor: const Color(0xFF3B82F6),
              ),
            );

            final examChannelId = tone.id == 'notify.wav'
                ? 'exam_alerts'
                : 'exam_alerts_${tone.channelSuffix}';
            await androidPlugin.createNotificationChannel(
              AndroidNotificationChannel(
                examChannelId,
                tone.id == 'notify.wav'
                    ? 'Exam Alerts'
                    : 'Exam Alerts (${tone.label})',
                importance: Importance.high,
                sound: RawResourceAndroidNotificationSound(tone.rawName),
                enableVibration: true,
                vibrationPattern: Int64List.fromList([0, 260, 140, 260]),
                enableLights: true,
                ledColor: const Color(0xFF2563EB),
              ),
            );
          }

          await androidPlugin.createNotificationChannel(
            AndroidNotificationChannel(
              'task-reminders',
              'Legacy Task Reminders',
              importance: Importance.high,
              sound: const RawResourceAndroidNotificationSound('notify'),
              enableVibration: true,
              vibrationPattern: Int64List.fromList([0, 220, 120, 220]),
              enableLights: true,
              ledColor: const Color(0xFF3B82F6),
            ),
          );

          await androidPlugin.createNotificationChannel(
            const AndroidNotificationChannel(
              'daily-motivation',
              'Daily Motivation',
              importance: Importance.defaultImportance,
              sound: RawResourceAndroidNotificationSound('notify'),
              enableLights: true,
              ledColor: Color(0xFF3B82F6),
            ),
          );

          await androidPlugin.createNotificationChannel(
            const AndroidNotificationChannel(
              'news-updates',
              'News & Announcements',
              importance: Importance.high,
              sound: RawResourceAndroidNotificationSound('notify'),
              enableLights: true,
              ledColor: Color(0xFF4F46E5),
            ),
          );
        }

        _initialized = true;
      }

      return true;
    } catch (e) {
      debugPrint('Notification setup error: $e');
      return false;
    }
  }

  static Future<Map<String, List<int>>> _getTaskNotifMap() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_taskNotifMapKey);
      if (raw == null || raw.isEmpty) return {};
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (k, v) => MapEntry(k, (v as List).map((e) => (e as num).toInt()).toList()),
      );
    } catch (_) {
      return {};
    }
  }

  static Future<void> _saveTaskNotifMap(Map<String, List<int>> map) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_taskNotifMapKey, jsonEncode(map));
    } catch (_) {}
  }

  static int _idFromKey(String key) {
    return key.hashCode & 0x7FFFFFFF;
  }

  static Future<void> cancelTaskReminders(String? taskId) async {
    if (kIsWeb || taskId == null || taskId.isEmpty) return;
    try {
      final map = await _getTaskNotifMap();
      final ids = map[taskId];
      if (ids != null) {
        for (final id in ids) {
          await _plugin.cancel(id).catchError((_) {});
        }
        map.remove(taskId);
        await _saveTaskNotifMap(map);
      }
    } catch (_) {}
  }

  static Future<void> scheduleTaskReminders(
    Map<String, dynamic> task, [
    String? explicitToneId,
  ]) async {
    final taskId = task['id']?.toString();
    if (kIsWeb || taskId == null || taskId.isEmpty) return;
    await cancelTaskReminders(taskId);
    if (task['completed'] == true) return;

    final reminderDate = getTaskReminderDate(task);
    if (reminderDate == null) return;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (reminderDate.millisecondsSinceEpoch <= nowMs + 5000) return;

    final granted = await ensureNotificationSetup();
    if (!granted) return;

    final toneId = explicitToneId != null
        ? getToneMeta(explicitToneId).id
        : await getSelectedNotificationTone();
    final tone = getToneMeta(toneId);
    final channelId = getChannelForTone('study_reminders', toneId);

    final className = task['className']?.toString() ?? '';
    final deadline = task['deadline']?.toString() ?? '';
    final title = task['title']?.toString() ?? 'Study Task';
    final classTag = className.isNotEmpty ? ' ($className)' : '';
    final dueTag = deadline.isNotEmpty ? ' • Due ${formatDateDisplay(deadline)}' : '';

    try {
      final notifId = _idFromKey('task_$taskId');
      final scheduledAt = tz.TZDateTime.from(reminderDate, tz.local);
      await _plugin.zonedSchedule(
        notifId,
        'Study Task Reminder',
        '"$title"$classTag$dueTag',
        scheduledAt,
        NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            tone.id == 'notify.wav'
                ? 'Study Reminders'
                : 'Study Reminders (${tone.label})',
            importance: Importance.high,
            priority: Priority.high,
            sound: RawResourceAndroidNotificationSound(tone.rawName),
          ),
          iOS: DarwinNotificationDetails(sound: tone.id),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: jsonEncode({'taskId': taskId, 'type': 'task-reminder'}),
      );

      final map = await _getTaskNotifMap();
      map[taskId] = [notifId];
      await _saveTaskNotifMap(map);
    } catch (e) {
      debugPrint('Schedule task reminder failed: $e');
    }
  }

  static Future<void> scheduleExamAlerts(
    String? examDateIso, [
    String? explicitToneId,
  ]) async {
    if (kIsWeb) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_examAlertIdsKey);
      if (raw != null && raw.isNotEmpty) {
        final oldIds = (jsonDecode(raw) as List).map((e) => (e as num).toInt());
        for (final id in oldIds) {
          await _plugin.cancel(id).catchError((_) {});
        }
        await prefs.remove(_examAlertIdsKey);
      }

      if (examDateIso == null || examDateIso.isEmpty) return;
      final examDate = DateTime.tryParse(examDateIso)?.toLocal();
      if (examDate == null) return;

      final granted = await ensureNotificationSetup();
      if (!granted) return;

      final toneId = explicitToneId != null
          ? getToneMeta(explicitToneId).id
          : await getSelectedNotificationTone();
      final tone = getToneMeta(toneId);
      final channelId = getChannelForTone('exam_alerts', toneId);
      final nowMs = DateTime.now().millisecondsSinceEpoch;

      final milestones = [
        (
          key: 'exam_7d',
          date: examDate.subtract(const Duration(days: 7)),
          title: 'G.C.E. A/L Exam in 7 Days',
          body: 'Final week sprint! Review past papers and keep your Study Tree blooming.',
        ),
        (
          key: 'exam_1d',
          date: examDate.subtract(const Duration(days: 1)),
          title: 'G.C.E. A/L Exam Tomorrow',
          body: 'Stay calm, review key summaries, and get good rest tonight.',
        ),
        (
          key: 'exam_day',
          date: examDate,
          title: 'G.C.E. A/L Exam Day',
          body: 'You have prepared well. Stay confident and do your best!',
        ),
      ];

      final newIds = <int>[];
      for (final item in milestones) {
        if (item.date.millisecondsSinceEpoch > nowMs + 5000) {
          final id = _idFromKey(item.key);
          await _plugin.zonedSchedule(
            id,
            item.title,
            item.body,
            tz.TZDateTime.from(item.date, tz.local),
            NotificationDetails(
              android: AndroidNotificationDetails(
                channelId,
                tone.id == 'notify.wav'
                    ? 'Exam Alerts'
                    : 'Exam Alerts (${tone.label})',
                importance: Importance.high,
                priority: Priority.high,
                sound: RawResourceAndroidNotificationSound(tone.rawName),
              ),
              iOS: DarwinNotificationDetails(sound: tone.id),
            ),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            payload: jsonEncode({'type': 'exam-alert'}),
          );
          newIds.add(id);
        }
      }

      if (newIds.isNotEmpty) {
        await prefs.setString(_examAlertIdsKey, jsonEncode(newIds));
      }
    } catch (e) {
      debugPrint('Exam alert schedule error: $e');
    }
  }

  static Future<void> syncDailyMotivationalNotifications(bool enabled) async {
    if (kIsWeb) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_dailyMotivIdsKey);
      if (raw != null && raw.isNotEmpty) {
        final oldIds = (jsonDecode(raw) as List).map((e) => (e as num).toInt());
        for (final id in oldIds) {
          await _plugin.cancel(id).catchError((_) {});
        }
        await prefs.remove(_dailyMotivIdsKey);
      }

      if (!enabled) return;

      final granted = await ensureNotificationSetup();
      if (!granted) return;

      final dayIdx = DateTime.now().day;
      final morningQuote = _morningQuotes[dayIdx % _morningQuotes.length];
      final eveningQuote = _eveningQuotes[dayIdx % _eveningQuotes.length];

      final now = tz.TZDateTime.now(tz.local);
      var morningTime = tz.TZDateTime(tz.local, now.year, now.month, now.day, 8, 0);
      if (morningTime.isBefore(now)) {
        morningTime = morningTime.add(const Duration(days: 1));
      }
      var eveningTime = tz.TZDateTime(tz.local, now.year, now.month, now.day, 18, 0);
      if (eveningTime.isBefore(now)) {
        eveningTime = eveningTime.add(const Duration(days: 1));
      }

      const morningId = 900101;
      const eveningId = 900102;

      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'daily-motivation',
          'Daily Motivation',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          sound: RawResourceAndroidNotificationSound('notify'),
        ),
        iOS: DarwinNotificationDetails(sound: 'notify.wav'),
      );

      await _plugin.zonedSchedule(
        morningId,
        'Morning Study Boost',
        morningQuote,
        morningTime,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: jsonEncode({'type': 'daily-motivation'}),
      );

      await _plugin.zonedSchedule(
        eveningId,
        'Evening Study Check-In',
        eveningQuote,
        eveningTime,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: jsonEncode({'type': 'daily-motivation'}),
      );

      await prefs.setString(_dailyMotivIdsKey, jsonEncode([morningId, eveningId]));
    } catch (e) {
      debugPrint('Daily motivation schedule error: $e');
    }
  }

  static Future<void> sendNewsNotification(Map<String, dynamic> newsItem) async {
    if (kIsWeb) return;
    try {
      final granted = await ensureNotificationSetup();
      if (!granted) return;
      final title = newsItem['title']?.toString() ?? 'Update';
      final content = newsItem['content']?.toString() ?? '';
      final body = content.isNotEmpty
          ? (content.length > 120 ? content.substring(0, 120) : content)
          : 'Tap to read in News tab.';

      await _plugin.show(
        _idFromKey('news_${newsItem['id'] ?? title}'),
        'New Announcement: $title',
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'news-updates',
            'News & Announcements',
            importance: Importance.high,
            priority: Priority.high,
            sound: RawResourceAndroidNotificationSound('notify'),
          ),
          iOS: DarwinNotificationDetails(sound: 'notify.wav'),
        ),
      );
    } catch (e) {
      debugPrint('News notification error: $e');
    }
  }

  static Future<void> sendAppUpdateNotification({
    required String latestVersion,
    String? releaseNotes,
  }) async {
    if (kIsWeb || latestVersion.isEmpty) return;
    try {
      final granted = await ensureNotificationSetup();
      if (!granted) return;
      final notes = releaseNotes ?? '';
      final extra = notes.isNotEmpty
          ? ' ${notes.length > 110 ? notes.substring(0, 110) : notes}'
          : '';

      await _plugin.show(
        _idFromKey('update_$latestVersion'),
        'New Study Planner Update Available!',
        'Version $latestVersion is out now.$extra',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'news-updates',
            'News & Announcements',
            importance: Importance.high,
            priority: Priority.high,
            sound: RawResourceAndroidNotificationSound('notify'),
          ),
          iOS: DarwinNotificationDetails(sound: 'notify.wav'),
        ),
      );
    } catch (e) {
      debugPrint('App update notification error: $e');
    }
  }
}
