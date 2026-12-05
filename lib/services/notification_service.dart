import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../utils/helpers.dart';

const String _taskNotifMapKey = 'studyPlannerTaskNotifIds';
const String _dailyMotivIdsKey = 'studyPlannerDailyMotivationIds';
const String _examAlertIdsKey = 'studyPlannerExamAlertIds';
const String notificationToneKey = 'studyPlannerNotificationTone';
const String notificationSoundEnabledKey = 'studyPlannerNotificationSoundEnabled';
const String taskDefaultChannelId = 'studyplan_alerts_headsup_v2';
const String taskDefaultChannelName = 'Study Task Reminders';
const String focusAlarmChannelId = 'studyplan_focus_alarm_v2';
const String studyAlertsBaseChannelId = 'studyplan_study_alerts_v2';
const String examAlertsBaseChannelId = 'studyplan_exam_alerts_v2';
const String dailyMotivationChannelId = 'studyplan_daily_motivation_v2';
const String newsAlertsChannelId = 'studyplan_news_alerts_v2';
const String timerOngoingChannelId = 'studyplan_timer_ongoing_v2';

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
  static const MethodChannel _taskReminderChannel =
      MethodChannel('com.roxyofficial.studyplan/task_reminders');
  static bool _initialized = false;
  static bool _tzInitialized = false;

  static NotificationToneMeta getToneMeta(String? toneId) {
    return notificationTones.firstWhere(
      (t) => t.id == toneId,
      orElse: () => notificationTones[0],
    );
  }

  static String getChannelForTone(
    String baseChannel,
    String? toneId, {
    bool soundEnabled = true,
  }) {
    if (!soundEnabled) return '${baseChannel}_silent';
    final tone = getToneMeta(toneId);
    if (tone.id == 'notify.wav') return baseChannel;
    return '${baseChannel}_${tone.channelSuffix}';
  }

  static Future<bool> isNotificationSoundEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(notificationSoundEnabledKey) ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<bool> saveNotificationSoundEnabled(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(notificationSoundEnabledKey, enabled);
    } catch (_) {}
    return enabled;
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

  static Future<bool> requestReminderPermissions({bool askExactAlarm = false}) async {
    if (kIsWeb) return false;
    try {
      var notifStatus = await Permission.notification.status;
      if (!notifStatus.isGranted) {
        notifStatus = await Permission.notification.request();
      }
      if (askExactAlarm && defaultTargetPlatform == TargetPlatform.android) {
        final exactStatus = await Permission.scheduleExactAlarm.status;
        if (!exactStatus.isGranted) {
          await Permission.scheduleExactAlarm.request();
        }
      }
      return notifStatus.isGranted;
    } catch (_) {
      return true;
    }
  }

  static int taskNotificationId(String taskId) {
    final positive = taskId.hashCode & 0x7FFFFFFF;
    return positive == 0 ? 1 : positive;
  }

  static Future<void> ensureTimeZoneInitialized() async {
    if (kIsWeb || _tzInitialized) return;
    tz.initializeTimeZones();
    const Map<String, String> aliasMap = {
      'Asia/Calcutta': 'Asia/Kolkata',
      'UTC': 'Asia/Colombo',
      'Etc/UTC': 'Asia/Colombo',
      'GMT': 'Asia/Colombo',
    };
    bool setOk = false;
    try {
      final rawTz = (await FlutterTimezone.getLocalTimezone()).trim();
      final candidate = aliasMap[rawTz] ?? rawTz;
      if (candidate.isNotEmpty) {
        tz.setLocalLocation(tz.getLocation(candidate));
        setOk = true;
      }
    } catch (_) {
      setOk = false;
    }

    if (!setOk) {
      try {
        tz.setLocalLocation(tz.getLocation('Asia/Colombo'));
      } catch (_) {}
    }
    _tzInitialized = true;
  }

  static Future<bool> ensureNotificationSetup() async {
    if (kIsWeb) return false;
    try {
      await ensureTimeZoneInitialized();

      if (!_initialized) {
        const androidInit = AndroidInitializationSettings('@drawable/ic_stat_notify');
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

          // WhatsApp-style heads-up task reminder channel using system default notification sound
          await androidPlugin.createNotificationChannel(
            AndroidNotificationChannel(
              taskDefaultChannelId,
              taskDefaultChannelName,
              importance: Importance.max,
              playSound: true,
              sound: null,
              enableVibration: true,
              vibrationPattern: Int64List.fromList([0, 250, 120, 250]),
              enableLights: true,
              ledColor: const Color(0xFF3B82F6),
              showBadge: true,
            ),
          );

          await androidPlugin.createNotificationChannel(
            AndroidNotificationChannel(
              '${taskDefaultChannelId}_silent',
              'Study Reminders (Silent)',
              importance: Importance.high,
              playSound: false,
              enableVibration: true,
              vibrationPattern: Int64List.fromList([0, 220, 120, 220]),
              enableLights: true,
              ledColor: const Color(0xFF3B82F6),
              showBadge: true,
            ),
          );

          // Low-importance smooth live Pomodoro timer channel (no heads-up popup spam)
          await androidPlugin.createNotificationChannel(
            const AndroidNotificationChannel(
              timerOngoingChannelId,
              'Pomodoro Live Timer',
              importance: Importance.low,
              playSound: false,
              enableVibration: false,
              showBadge: false,
            ),
          );

          for (final tone in notificationTones) {
            final studyChannelId = tone.id == 'notify.wav'
                ? studyAlertsBaseChannelId
                : '${studyAlertsBaseChannelId}_${tone.channelSuffix}';
            await androidPlugin.createNotificationChannel(
              AndroidNotificationChannel(
                studyChannelId,
                tone.id == 'notify.wav'
                    ? 'Study Reminders'
                    : 'Study Reminders (${tone.label})',
                importance: Importance.max,
                playSound: true,
                sound: RawResourceAndroidNotificationSound(tone.rawName),
                enableVibration: true,
                vibrationPattern: Int64List.fromList([0, 220, 120, 220]),
                enableLights: true,
                ledColor: const Color(0xFF3B82F6),
              ),
            );

            final examChannelId = tone.id == 'notify.wav'
                ? examAlertsBaseChannelId
                : '${examAlertsBaseChannelId}_${tone.channelSuffix}';
            await androidPlugin.createNotificationChannel(
              AndroidNotificationChannel(
                examChannelId,
                tone.id == 'notify.wav'
                    ? 'Exam Alerts'
                    : 'Exam Alerts (${tone.label})',
                importance: Importance.max,
                playSound: true,
                sound: RawResourceAndroidNotificationSound(tone.rawName),
                enableVibration: true,
                vibrationPattern: Int64List.fromList([0, 260, 140, 260]),
                enableLights: true,
                ledColor: const Color(0xFF3B82F6),
              ),
            );

            final focusChannelId = tone.id == 'notify.wav'
                ? focusAlarmChannelId
                : '${focusAlarmChannelId}_${tone.channelSuffix}';
            await androidPlugin.createNotificationChannel(
              AndroidNotificationChannel(
                focusChannelId,
                tone.id == 'notify.wav'
                    ? 'Focus Timer Alerts'
                    : 'Focus Timer Alerts (${tone.label})',
                importance: Importance.max,
                playSound: true,
                sound: RawResourceAndroidNotificationSound(tone.rawName),
                enableVibration: true,
                vibrationPattern: Int64List.fromList([0, 220, 120, 220]),
                enableLights: true,
                ledColor: const Color(0xFF3B82F6),
              ),
            );
          }

          await androidPlugin.createNotificationChannel(
            AndroidNotificationChannel(
              '${studyAlertsBaseChannelId}_silent',
              'Study Alerts (Silent)',
              importance: Importance.high,
              playSound: false,
              enableVibration: true,
              vibrationPattern: Int64List.fromList([0, 220, 120, 220]),
              enableLights: true,
              ledColor: const Color(0xFF3B82F6),
            ),
          );

          await androidPlugin.createNotificationChannel(
            AndroidNotificationChannel(
              '${examAlertsBaseChannelId}_silent',
              'Exam Alerts (Silent)',
              importance: Importance.high,
              playSound: false,
              enableVibration: true,
              vibrationPattern: Int64List.fromList([0, 260, 140, 260]),
              enableLights: true,
              ledColor: const Color(0xFF3B82F6),
            ),
          );

          await androidPlugin.createNotificationChannel(
            AndroidNotificationChannel(
              '${focusAlarmChannelId}_silent',
              'Focus Timer Alerts (Silent)',
              importance: Importance.high,
              playSound: false,
              enableVibration: true,
              vibrationPattern: Int64List.fromList([0, 220, 120, 220]),
              enableLights: true,
              ledColor: const Color(0xFF3B82F6),
            ),
          );

          await androidPlugin.createNotificationChannel(
            AndroidNotificationChannel(
              dailyMotivationChannelId,
              'Daily Motivation',
              importance: Importance.max,
              playSound: true,
              sound: const RawResourceAndroidNotificationSound('notify'),
              enableVibration: true,
              vibrationPattern: Int64List.fromList([0, 180, 100, 180]),
              enableLights: true,
              ledColor: const Color(0xFF3B82F6),
            ),
          );

          await androidPlugin.createNotificationChannel(
            const AndroidNotificationChannel(
              '${dailyMotivationChannelId}_silent',
              'Daily Motivation (Silent)',
              importance: Importance.high,
              playSound: false,
              enableVibration: true,
              enableLights: true,
              ledColor: Color(0xFF3B82F6),
            ),
          );

          await androidPlugin.createNotificationChannel(
            AndroidNotificationChannel(
              newsAlertsChannelId,
              'News & Announcements',
              importance: Importance.max,
              playSound: true,
              sound: const RawResourceAndroidNotificationSound('notify'),
              enableVibration: true,
              vibrationPattern: Int64List.fromList([0, 200, 100, 200]),
              enableLights: true,
              ledColor: const Color(0xFF3B82F6),
            ),
          );

          await androidPlugin.createNotificationChannel(
            const AndroidNotificationChannel(
              '${newsAlertsChannelId}_silent',
              'News & Announcements (Silent)',
              importance: Importance.high,
              playSound: false,
              enableVibration: true,
              enableLights: true,
              ledColor: Color(0xFF3B82F6),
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
    final deterministicId = taskNotificationId(taskId);
    final legacyId = _idFromKey('task_$taskId');
    try {
      await _plugin.cancel(deterministicId).catchError((_) {});
      if (legacyId != deterministicId) {
        await _plugin.cancel(legacyId).catchError((_) {});
      }
      final map = await _getTaskNotifMap();
      final ids = map[taskId];
      if (ids != null) {
        for (final id in ids) {
          await _plugin.cancel(id).catchError((_) {});
        }
        map.remove(taskId);
        await _saveTaskNotifMap(map);
      }
      if (defaultTargetPlatform == TargetPlatform.android) {
        await _taskReminderChannel.invokeMethod('cancelTaskReminder', {
          'notifId': deterministicId,
          'taskId': taskId,
        }).catchError((_) => null);
      }
    } catch (_) {}
  }

  static AndroidNotificationDetails _androidHeadsUpDetails({
    required String channelId,
    required String channelName,
    required bool soundEnabled,
    AndroidNotificationSound? sound,
    StyleInformation? styleInformation,
    Importance importance = Importance.max,
    Priority priority = Priority.max,
    AndroidNotificationCategory category = AndroidNotificationCategory.reminder,
    bool ongoing = false,
    bool onlyAlertOnce = false,
  }) {
    return AndroidNotificationDetails(
      channelId,
      channelName,
      icon: '@drawable/ic_stat_notify',
      largeIcon: const DrawableResourceAndroidBitmap('ic_launcher_notif'),
      color: const Color(0xFF3B82F6),
      colorized: false,
      importance: importance,
      priority: priority,
      ticker: 'Study Planner',
      category: category,
      visibility: NotificationVisibility.public,
      channelShowBadge: true,
      fullScreenIntent: false,
      playSound: soundEnabled,
      sound: sound,
      enableVibration: true,
      enableLights: true,
      ledColor: const Color(0xFF3B82F6),
      ledOnMs: 700,
      ledOffMs: 1400,
      ongoing: ongoing,
      onlyAlertOnce: onlyAlertOnce,
      styleInformation: styleInformation,
    );
  }

  static Future<void> scheduleTaskReminders(
    Map<String, dynamic> task, [
    String? explicitToneId,
    bool askExactPermission = false,
  ]) async {
    final taskId = task['id']?.toString();
    if (kIsWeb || taskId == null || taskId.isEmpty) return;
    await cancelTaskReminders(taskId);
    if (task['completed'] == true) return;

    final reminderDate = getTaskReminderDate(task);
    if (reminderDate == null) return;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (reminderDate.millisecondsSinceEpoch <= nowMs + 1000) return;

    final granted = await ensureNotificationSetup();
    if (!granted) return;

    if (askExactPermission) {
      await requestReminderPermissions(askExactAlarm: true);
    }

    final soundEnabled = await isNotificationSoundEnabled();
    final channelId = soundEnabled ? taskDefaultChannelId : '${taskDefaultChannelId}_silent';
    final channelName =
        soundEnabled ? taskDefaultChannelName : 'Study Reminders (Silent)';

    final className = task['className']?.toString() ?? '';
    final deadline = task['deadline']?.toString() ?? '';
    final notes = task['notes']?.toString().trim() ?? '';
    final title = task['title']?.toString() ?? 'Study Task';
    final classTag = className.isNotEmpty ? ' ($className)' : '';
    final dueDisplay = deadline.isNotEmpty ? formatDateDisplay(deadline) : '';
    final dueTag = dueDisplay.isNotEmpty ? ' • Due $dueDisplay' : '';

    bool exactAllowed = false;
    try {
      exactAllowed = await Permission.scheduleExactAlarm.isGranted;
      if (!exactAllowed) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        exactAllowed = await androidPlugin?.canScheduleExactNotifications() ?? false;
      }
    } catch (_) {
      exactAllowed = false;
    }

    final notifId = taskNotificationId(taskId);
    final scheduledAt = tz.TZDateTime(
      tz.local,
      reminderDate.year,
      reminderDate.month,
      reminderDate.day,
      reminderDate.hour,
      reminderDate.minute,
      reminderDate.second,
    );
    final details = NotificationDetails(
      android: _androidHeadsUpDetails(
        channelId: channelId,
        channelName: channelName,
        soundEnabled: soundEnabled,
        sound: null, // System default notification sound
      ),
      iOS: DarwinNotificationDetails(
        presentSound: soundEnabled,
      ),
    );
    final payload = jsonEncode({'taskId': taskId, 'type': 'task-reminder'});

    // Schedule MIUI-proof native AlarmManager.setAlarmClock backup
    if (defaultTargetPlatform == TargetPlatform.android) {
      await _taskReminderChannel.invokeMethod('scheduleTaskReminder', {
        'notifId': notifId,
        'taskId': taskId,
        'title': title,
        'className': className,
        'notes': notes,
        'dueDisplay': dueDisplay,
        'triggerAtEpochMs': reminderDate.millisecondsSinceEpoch,
        'soundEnabled': soundEnabled,
      }).catchError((_) => null);
    }

    try {
      await _plugin.zonedSchedule(
        notifId,
        'Study Reminder: $title',
        '"$title"$classTag$dueTag',
        scheduledAt,
        details,
        androidScheduleMode: exactAllowed
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: payload,
      );

      final map = await _getTaskNotifMap();
      map[taskId] = [notifId];
      await _saveTaskNotifMap(map);
    } catch (e) {
      if (exactAllowed) {
        try {
          await _plugin.zonedSchedule(
            notifId,
            'Study Reminder: $title',
            '"$title"$classTag$dueTag',
            scheduledAt,
            details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            payload: payload,
          );
          final map = await _getTaskNotifMap();
          map[taskId] = [notifId];
          await _saveTaskNotifMap(map);
          return;
        } catch (_) {}
      }
      debugPrint('Schedule task reminder failed: $e');
    }
  }

  static Future<void> rescheduleAllActiveReminders(
    List<Map<String, dynamic>> allTasks,
  ) async {
    if (kIsWeb) return;
    await ensureNotificationSetup();
    for (final t in allTasks) {
      final tid = t['id']?.toString();
      if (tid == null || tid.isEmpty) continue;
      if (t['completed'] == true) {
        await cancelTaskReminders(tid);
        continue;
      }
      final remDate = getTaskReminderDate(t);
      if (remDate != null &&
          remDate.millisecondsSinceEpoch >
              DateTime.now().millisecondsSinceEpoch + 1000) {
        await scheduleTaskReminders(t);
      } else {
        await cancelTaskReminders(tid);
      }
    }
  }

  static Future<bool> sendTestNotification() async {
    if (kIsWeb) return false;
    try {
      final setupOk = await ensureNotificationSetup();
      if (!setupOk) return false;
      await requestReminderPermissions(askExactAlarm: true);
      final soundEnabled = await isNotificationSoundEnabled();
      await _plugin.show(
        900999,
        'StudyPlaner Test Reminder',
        soundEnabled
            ? 'Task reminder notifications & default sound are active!'
            : 'Notification delivered (currently muted in Settings).',
        NotificationDetails(
          android: _androidHeadsUpDetails(
            channelId: soundEnabled ? taskDefaultChannelId : '${taskDefaultChannelId}_silent',
            channelName: soundEnabled ? taskDefaultChannelName : 'Study Reminders (Silent)',
            soundEnabled: soundEnabled,
            sound: null,
          ),
          iOS: DarwinNotificationDetails(presentSound: soundEnabled),
        ),
        payload: jsonEncode({'type': 'test-notification'}),
      );
      return true;
    } catch (e) {
      debugPrint('Test notification failed: $e');
      return false;
    }
  }

  static Future<void> _cancelAllExamCountdownNotifications(
    SharedPreferences prefs,
  ) async {
    final idsToCancel = <int>{};
    final raw = prefs.getString(_examAlertIdsKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final oldIds = (jsonDecode(raw) as List).map((e) => (e as num).toInt());
        idsToCancel.addAll(oldIds);
      } catch (_) {}
    }

    // Cancel deterministic countdown IDs (8800..8835 including 8801)
    for (int id = 8800; id <= 8835; id++) {
      idsToCancel.add(id);
    }

    // Cancel legacy hashed countdown & milestone IDs from older builds
    idsToCancel.addAll([
      _idFromKey('exam_daily'),
      _idFromKey('exam_daily_countdown'),
      _idFromKey('exam_countdown'),
      _idFromKey('exam_7d'),
      _idFromKey('exam_1d'),
      _idFromKey('exam_day'),
    ]);
    for (int offset = 0; offset <= 31; offset++) {
      idsToCancel.add(_idFromKey('exam_daily_$offset'));
    }

    // Also sweep any pending zombie countdown notifications from older installs
    try {
      final pending = await _plugin.pendingNotificationRequests();
      for (final req in pending) {
        final payload = req.payload ?? '';
        final title = req.title ?? '';
        if (payload.contains('exam-daily-countdown') ||
            payload.contains('exam-alert') ||
            title.contains('Left for G.C.E. A/L') ||
            title.startsWith('G.C.E. A/L Exam')) {
          idsToCancel.add(req.id);
        }
      }
    } catch (_) {}

    for (final id in idsToCancel) {
      await _plugin.cancel(id).catchError((_) {});
    }
    await prefs.remove(_examAlertIdsKey);
  }

  static Future<void> scheduleExamAlerts(
    String? examDateIso, [
    String? explicitToneId,
  ]) async {
    if (kIsWeb) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await _cancelAllExamCountdownNotifications(prefs);

      if (examDateIso == null || examDateIso.trim().isEmpty) return;
      final parsedDay = parseExamDateLocal(examDateIso);
      if (parsedDay == null) return;
      final examDate = DateTime(parsedDay.year, parsedDay.month, parsedDay.day, 8, 30);

      final granted = await ensureNotificationSetup();
      if (!granted) return;

      final toneId = explicitToneId != null
          ? getToneMeta(explicitToneId).id
          : await getSelectedNotificationTone();
      final tone = getToneMeta(toneId);
      final soundEnabled = await isNotificationSoundEnabled();
      final channelId = getChannelForTone(
        examAlertsBaseChannelId,
        toneId,
        soundEnabled: soundEnabled,
      );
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
              android: _androidHeadsUpDetails(
                channelId: channelId,
                channelName: !soundEnabled
                    ? 'Exam Alerts (Silent)'
                    : (tone.id == 'notify.wav'
                        ? 'Exam Alerts'
                        : 'Exam Alerts (${tone.label})'),
                soundEnabled: soundEnabled,
                sound: soundEnabled
                    ? RawResourceAndroidNotificationSound(tone.rawName)
                    : null,
              ),
              iOS: DarwinNotificationDetails(
                presentSound: soundEnabled,
                sound: soundEnabled ? tone.id : null,
              ),
            ),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            payload: jsonEncode({'type': 'exam-alert'}),
          );
          newIds.add(id);
        }
      }

      // Daily 7:30 AM A/L Exam Countdown Notification: strictly 1 unique
      // deterministic ID per future calendar day (8800 + dayOffset), never
      // repeating stale frozen day counts across subsequent days.
      final localNow = tz.TZDateTime.now(tz.local);
      final examLocalMidnight = DateTime(examDate.year, examDate.month, examDate.day);
      for (int offset = 0; offset < 7; offset++) {
        final morning = tz.TZDateTime(
          tz.local,
          localNow.year,
          localNow.month,
          localNow.day,
          7,
          30,
        ).add(Duration(days: offset));
        if (!morning.isAfter(localNow.add(const Duration(seconds: 5)))) {
          continue;
        }
        final morningMidnight = DateTime(morning.year, morning.month, morning.day);
        final daysLeft = examLocalMidnight.difference(morningMidnight).inDays;
        if (daysLeft < 0) continue;

        final dailyTitle = daysLeft == 0
            ? 'G.C.E. A/L Exam Day!'
            : '$daysLeft Day${daysLeft == 1 ? '' : 's'} Left for G.C.E. A/L';
        final dailyBody = daysLeft == 0
            ? 'Today is your G.C.E. A/L exam. Stay calm and give it your best!'
            : '$daysLeft Days Left for G.C.E. A/L — Stay consistent and complete today\'s study goals!';

        final dailyId = 8800 + offset;
        final bigPicture = BigPictureStyleInformation(
          const DrawableResourceAndroidBitmap('exam_daily_banner'),
          largeIcon: const DrawableResourceAndroidBitmap('exam_daily_banner'),
          contentTitle: dailyTitle,
          summaryText: dailyBody,
        );

        await _plugin.zonedSchedule(
          dailyId,
          dailyTitle,
          dailyBody,
          morning,
          NotificationDetails(
            android: _androidHeadsUpDetails(
              channelId: channelId,
              channelName: !soundEnabled
                  ? 'Exam Alerts (Silent)'
                  : (tone.id == 'notify.wav'
                      ? 'Exam Alerts'
                      : 'Exam Alerts (${tone.label})'),
              soundEnabled: soundEnabled,
              sound: soundEnabled
                  ? RawResourceAndroidNotificationSound(tone.rawName)
                  : null,
              styleInformation: bigPicture,
            ),
            iOS: DarwinNotificationDetails(
              presentSound: soundEnabled,
              sound: soundEnabled ? tone.id : null,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: jsonEncode({'type': 'exam-daily-countdown'}),
        );
        newIds.add(dailyId);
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
      final soundEnabled = await isNotificationSoundEnabled();

      final details = NotificationDetails(
        android: _androidHeadsUpDetails(
          channelId: soundEnabled
              ? dailyMotivationChannelId
              : '${dailyMotivationChannelId}_silent',
          channelName: soundEnabled
              ? 'Daily Motivation'
              : 'Daily Motivation (Silent)',
          soundEnabled: soundEnabled,
          sound: soundEnabled
              ? const RawResourceAndroidNotificationSound('notify')
              : null,
        ),
        iOS: DarwinNotificationDetails(
          presentSound: soundEnabled,
          sound: soundEnabled ? 'notify.wav' : null,
        ),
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
      final soundEnabled = await isNotificationSoundEnabled();

      await _plugin.show(
        _idFromKey('news_${newsItem['id'] ?? title}'),
        'New Announcement: $title',
        body,
        NotificationDetails(
          android: _androidHeadsUpDetails(
            channelId: soundEnabled
                ? newsAlertsChannelId
                : '${newsAlertsChannelId}_silent',
            channelName: soundEnabled
                ? 'News & Announcements'
                : 'News & Announcements (Silent)',
            soundEnabled: soundEnabled,
            sound: soundEnabled
                ? const RawResourceAndroidNotificationSound('notify')
                : null,
          ),
          iOS: DarwinNotificationDetails(
            presentSound: soundEnabled,
            sound: soundEnabled ? 'notify.wav' : null,
          ),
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
      final soundEnabled = await isNotificationSoundEnabled();

      await _plugin.show(
        _idFromKey('update_$latestVersion'),
        'New Study Planner Update Available!',
        'Version $latestVersion is out now.$extra',
        NotificationDetails(
          android: _androidHeadsUpDetails(
            channelId: soundEnabled
                ? newsAlertsChannelId
                : '${newsAlertsChannelId}_silent',
            channelName: soundEnabled
                ? 'News & Announcements'
                : 'News & Announcements (Silent)',
            soundEnabled: soundEnabled,
            sound: soundEnabled
                ? const RawResourceAndroidNotificationSound('notify')
                : null,
          ),
          iOS: DarwinNotificationDetails(
            presentSound: soundEnabled,
            sound: soundEnabled ? 'notify.wav' : null,
          ),
        ),
      );
    } catch (e) {
      debugPrint('App update notification error: $e');
    }
  }

  static Future<void> sendFocusCompleteNotification({
    required String modeLabel,
    String? taskTitle,
  }) async {
    if (kIsWeb) return;
    try {
      final granted = await ensureNotificationSetup();
      if (!granted) return;
      final soundEnabled = await isNotificationSoundEnabled();
      final toneId = await getSelectedNotificationTone();
      final tone = getToneMeta(toneId);
      final channelId = getChannelForTone(
        focusAlarmChannelId,
        toneId,
        soundEnabled: soundEnabled,
      );
      final body = taskTitle != null && taskTitle.isNotEmpty
          ? '$modeLabel finished while working on "$taskTitle".'
          : '$modeLabel finished. Great focus session!';

      await _plugin.show(
        900201,
        'Focus Timer Complete',
        body,
        NotificationDetails(
          android: _androidHeadsUpDetails(
            channelId: channelId,
            channelName: !soundEnabled
                ? 'Focus Timer Alerts (Silent)'
                : (tone.id == 'notify.wav'
                    ? 'Focus Timer Alerts'
                    : 'Focus Timer Alerts (${tone.label})'),
            soundEnabled: soundEnabled,
            sound: soundEnabled
                ? RawResourceAndroidNotificationSound(tone.rawName)
                : null,
          ),
          iOS: DarwinNotificationDetails(
            presentSound: soundEnabled,
            sound: soundEnabled ? tone.id : null,
          ),
        ),
        payload: jsonEncode({'type': 'focus-complete'}),
      );
    } catch (e) {
      debugPrint('Focus notification error: $e');
    }
  }
}
