import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:audioplayers/audioplayers.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:intl/intl.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/game_config.dart';
import '../constants/theme.dart';
import '../services/app_update_service.dart';
import '../services/notification_service.dart';
import '../services/pdf_report_service.dart';
import '../services/widget_service.dart';
import '../utils/helpers.dart';
import '../utils/study_tree.dart';
import '../utils/z_score_calculator.dart';

export '../services/app_update_service.dart' show AppUpdateInfo;

class StorageKeys {
  static const String tasksCache = 'studyPlannerTasks';
  static const String classesCache = 'studyPlannerClasses';
  static const String statsCache = 'studyPlannerStats';
  static const String offlineQueue = 'studyPlannerOfflineQueue';
  static const String sessionEmail = 'studyPlannerSession';
  static const String lastSeenNews = 'lastSeenNews';
  static const String readNewsIds = 'studyPlannerReadNewsIds';
  static const String completedExpanded = 'completedSectionExpanded';
  static const String dailyMotivation = 'studyPlannerDailyMotivation';
  static const String themeMode = 'studyPlannerThemeMode';
  static const String notifiedUpdateVersion = 'studyPlannerNotifiedUpdateVersion';
  static const String examConfig = 'studyPlannerExamConfig';
  static const String treeState = 'studyPlannerTreeState';
  static const String savedDegrees = 'studyPlannerSavedDegrees';
  static const String uniConfig = 'studyPlannerUniConfig';
  static const String widgetAppearance = 'studyPlannerWidgetAppearance';
  static const String notificationSoundEnabled =
      'studyPlannerNotificationSoundEnabled';
  static const String focusProgress = 'studyPlannerFocusProgress';
  static const String pomodoroSession = 'studyPlannerPomodoroSession';
  static const String userReview = 'studyPlannerUserReview';
  static const String communityReviewsCache = 'studyPlannerCommunityReviewsCache';
  static const String leaderboardCache = 'studyPlannerLeaderboardCache';
  static const String taskSortOrder = 'task_sort_order';
}

class ToastMessage {
  final int id;
  final String message;
  final String type;
  final int duration;

  const ToastMessage({
    required this.id,
    required this.message,
    this.type = 'success',
    this.duration = 3600,
  });
}

class ConfirmOptions {
  final String title;
  final String message;
  final String icon;
  final String confirmText;
  final String cancelText;
  final bool danger;
  final FutureOr<void> Function()? onConfirm;

  const ConfirmOptions({
    this.title = 'Are you sure?',
    this.message = 'This action cannot be undone.',
    this.icon = 'alert-circle-outline',
    this.confirmText = 'Confirm',
    this.cancelText = 'Cancel',
    this.danger = false,
    this.onConfirm,
  });
}

class LeaderboardRow {
  final String uid;
  final String nickname;
  final String avatar;
  final String avatarType;
  final int points;
  final int completedTasks;
  final int bestStreak;
  final String? latestBadgeId;

  const LeaderboardRow({
    required this.uid,
    required this.nickname,
    required this.avatar,
    required this.avatarType,
    required this.points,
    required this.completedTasks,
    required this.bestStreak,
    this.latestBadgeId,
  });

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'nickname': nickname,
        'avatar': avatar,
        'avatarType': avatarType,
        'points': points,
        'completedTasks': completedTasks,
        'bestStreak': bestStreak,
        if (latestBadgeId != null) 'latestBadgeId': latestBadgeId,
      };

  factory LeaderboardRow.fromJson(Map<String, dynamic> map) => LeaderboardRow(
        uid: map['uid']?.toString() ?? '',
        nickname: map['nickname']?.toString() ?? 'Anonymous',
        avatar: map['avatar']?.toString() ?? defaultAvatar,
        avatarType: map['avatarType']?.toString() ?? 'auto',
        points: (map['points'] as num?)?.toInt() ?? 0,
        completedTasks: (map['completedTasks'] as num?)?.toInt() ?? 0,
        bestStreak: (map['bestStreak'] as num?)?.toInt() ?? 0,
        latestBadgeId: map['latestBadgeId']?.toString(),
      );
}

class ReviewsSummary {
  final double averageRating;
  final int totalCount;
  final List<Map<String, dynamic>> recentReviews;

  const ReviewsSummary({
    required this.averageRating,
    required this.totalCount,
    required this.recentReviews,
  });
}

class FocusCompletionAlert {
  final String title;
  final String message;
  final String completedMode;
  final int completedMinutes;
  final int todaySessions;
  final String nextMode;
  final int nextMinutes;
  final String nextModeLabel;
  final String? taskTitle;

  const FocusCompletionAlert({
    required this.title,
    required this.message,
    this.completedMode = 'focus',
    this.completedMinutes = 25,
    this.todaySessions = 1,
    this.nextMode = 'short',
    this.nextMinutes = 5,
    required this.nextModeLabel,
    this.taskTitle,
  });
}

bool _isNetworkFailure(Object err) {
  if (err is FirebaseException) {
    if (err.code == 'unavailable' || err.code == 'failed-precondition') {
      return true;
    }
  }
  final msg = err.toString().toLowerCase();
  return msg.contains('offline') || msg.contains('network') || msg.contains('unavailable');
}

class AppProvider extends ChangeNotifier with WidgetsBindingObserver {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  User? user;
  bool authLoading = true;
  bool accountDeleted = false;

  List<Map<String, dynamic>> allTasks = [];
  List<Map<String, dynamic>> allClasses = [];
  List<Map<String, dynamic>> allNews = [];
  Map<String, dynamic> userStats = {};
  Map<String, dynamic> userProfile = {};
  int totalEarnedPoints = 0;
  List<String> unlockedAchievements = [];
  bool hasUnreadNews = false;
  List<String> readNewsIds = [];
  bool _userProfileLoaded = false;

  bool isOffline = false;
  int pendingSyncCount = 0;
  bool isSyncing = false;
  bool dailyMotivationEnabled = true;
  bool notificationSoundEnabled = true;
  String notificationTone = 'notify.wav';
  String themeMode = 'dark';
  String taskSortOrder = 'deadline';
  String installedAppVersion = '2.3.0';
  bool checkingForUpdates = false;

  String focusMode = 'focus';
  int focusCustomFocusMins = 25;
  int focusCustomShortMins = 5;
  int focusCustomLongMins = 15;
  int focusRemainingSeconds = 25 * 60;
  bool focusRunning = false;
  String? focusTaskId;
  int todayFocusSessions = 0;
  int todayFocusMinutes = 0;
  String _focusDateKey = '';
  DateTime? _focusEndTime;
  Timer? _focusTicker;
  AudioPlayer? _focusAudioPlayer;
  FocusCompletionAlert? focusCompletionAlert;
  final ValueNotifier<int> focusSecondsNotifier = ValueNotifier<int>(25 * 60);
  static const MethodChannel _pomodoroChannel =
      MethodChannel('com.roxyofficial.studyplan/pomodoro');
  static const MethodChannel _authChannel =
      MethodChannel('com.roxyofficial.studyplan/auth');

  Map<String, dynamic>? cachedUserReview;
  ReviewsSummary cachedCommunityReviews = const ReviewsSummary(
    averageRating: 0.0,
    totalCount: 0,
    recentReviews: [],
  );
  String? examDate;
  String examDisplayMode = 'days';
  int treeHealth = 50;
  String? lastStudyActivityAt;
  int treePulseKey = 0;
  AppUpdateInfo? updateInfo;
  String? dismissedUpdateVersion;
  List<String> savedDegreeIds = [];
  String uniStreamId = 'commerce';
  String uniDistrictId = 'colombo';
  double uniZScore = 1.5000;

  String widgetTheme = 'amoled';
  int widgetOpacity = 96;
  String widgetAccent = 'blue';
  String widgetStyle = 'modern';

  ToastMessage? toast;
  ConfirmOptions? confirmState;

  String activeTab = 'dashboard';
  bool showProfile = false;
  String prefilledDeadline = '';
  bool addTaskModalVisible = false;
  bool completedExpanded = false;

  Timer? _toastTimer;
  final Set<String> _processingTasks = {};
  final Map<String, Timer> _taskWriteDebounceTimers = {};
  final Map<String, Map<String, dynamic>> _pendingDebouncedTaskPatches = {};
  final Map<String, String> _lastSyncedTaskPayloadHashes = {};
  int archivedCompletedCount = 0;
  Map<String, int> archivedCompletedBySubject = {};
  int totalFocusMinutesAccumulated = 0;
  List<LeaderboardRow> cachedLeaderboardRows = const [];
  DateTime? _leaderboardLastFetchedAt;
  static const Duration kLeaderboardCooldown = Duration(minutes: 5);
  bool _pruningExpiredTasks = false;
  bool _isDisposed = false;
  bool _isDeletingAccount = false;
  bool _syncing = false;
  bool _newsInitialized = false;
  final Set<String> _knownNewsIds = {};

  StreamSubscription<User?>? _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _tasksSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _classesSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _statsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _newsSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _versionSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _updateDocSub;
  StreamSubscription<List<ConnectivityResult>>? _netSub;
  AppUpdateInfo? _firestoreVersionCandidate;
  AppUpdateInfo? _firestoreUpdateCandidate;

  AchievementDef? get latestUnlockedBadge {
    if (unlockedAchievements.isEmpty) return null;
    for (int i = unlockedAchievements.length - 1; i >= 0; i--) {
      final id = unlockedAchievements[i];
      final idx = achievements.indexWhere((a) => a.id == id);
      if (idx != -1) return achievements[idx];
    }
    return null;
  }

  Map<String, dynamic>? get latestUnreadNews {
    for (final n in allNews) {
      final id = n['id']?.toString() ?? '';
      if (id.isNotEmpty && !readNewsIds.contains(id)) {
        return n;
      }
    }
    return null;
  }

  List<String> get missingProfileFields {
    if (user == null || !_userProfileLoaded) return const [];
    final missing = <String>[];
    if ((userProfile['birthday']?.toString().trim() ?? '').isEmpty) {
      missing.add('Birthday');
    }
    final resolvedExam = normalizeExamDateStr(
      examDate ?? userProfile['examDate']?.toString(),
    );
    if (resolvedExam.isEmpty) {
      missing.add('Target A/L Exam Date');
    }
    if ((userProfile['stream']?.toString().trim() ?? '').isEmpty) {
      missing.add('A/L Stream');
    }
    final subs = (userProfile['subjects'] as List?) ?? const [];
    if (subs.length != 3) {
      missing.add('3 A/L Subjects');
    }
    if ((userProfile['district']?.toString().trim() ?? '').isEmpty) {
      missing.add('Exam District');
    }
    return missing;
  }

  bool get isProfileIncomplete => missingProfileFields.isNotEmpty;

  bool get shouldRefreshLeaderboard =>
      _leaderboardLastFetchedAt == null ||
      DateTime.now().difference(_leaderboardLastFetchedAt!) >=
          kLeaderboardCooldown;

  int get activeCompletedCount =>
      allTasks.where((t) => t['completed'] == true).length;

  int get totalCompletedTasksCount =>
      archivedCompletedCount + activeCompletedCount;

  int get totalTasksIncludingArchivedCount =>
      allTasks.length + archivedCompletedCount;

  int get completionRatePercent => totalTasksIncludingArchivedCount > 0
      ? ((totalCompletedTasksCount / totalTasksIncludingArchivedCount) * 100)
          .round()
      : 0;

  void _hydrateCumulativeStatsFromMap(Map<String, dynamic> st) {
    final archived = (st['archivedCompletedCount'] as num?)?.toInt() ?? 0;
    archivedCompletedCount = archived < 0 ? 0 : archived;

    final rawBySubj = st['archivedCompletedBySubject'];
    if (rawBySubj is Map) {
      final parsed = <String, int>{};
      rawBySubj.forEach((k, v) {
        final key = k.toString().trim();
        final count = (v as num?)?.toInt() ?? 0;
        if (key.isNotEmpty && count > 0) {
          parsed[key] = count;
        }
      });
      archivedCompletedBySubject = parsed;
    }

    final totalFocus = (st['totalFocusMinutes'] as num?)?.toInt();
    if (totalFocus != null && totalFocus >= 0) {
      totalFocusMinutesAccumulated = totalFocus;
    }
  }

  AppColors get colors => AppColors.fromMode(themeMode);
  bool get isAdmin => user?.email != null && user!.email == adminEmail;

  int get focusDurationMinutes => focusMode == 'short'
      ? focusCustomShortMins
      : focusMode == 'long'
          ? focusCustomLongMins
          : focusCustomFocusMins;
  int get focusTotalSeconds => focusDurationMinutes * 60;
  String get focusModeLabel => focusMode == 'short'
      ? 'Short Break'
      : focusMode == 'long'
          ? 'Long Break'
          : 'Focus Session';
  double get focusProgress => focusTotalSeconds <= 0
      ? 0.0
      : (1.0 - (focusRemainingSeconds / focusTotalSeconds)).clamp(0.0, 1.0);

  StudyTreeState get studyTree => computeTreeState(
        allTasks: allTasks,
        currentStreak: (userStats['currentStreak'] as num?)?.toInt() ?? 0,
        lastStudyActivityAt: lastStudyActivityAt,
        storedHealth: treeHealth,
      );

  AppProvider() {
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  Future<void> _init() async {
    await WidgetService.initialize();
    await _loadPersistedPreferences();
    await _loadCachedStudyDataForStartup();
    await NotificationService.requestReminderPermissions(askExactAlarm: false);
    if (allTasks.isNotEmpty) {
      unawaited(NotificationService.rescheduleAllActiveReminders(allTasks));
    }
    unawaited(_refreshSmartStudyNudges());
    _syncWidgetsNow();
    _listenConnectivity();
    _listenVersionCheck();
    _listenAuthState();
  }

  Future<void> _loadCachedStudyDataForStartup() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedTasksRaw = prefs.getString(StorageKeys.tasksCache);
      final cachedStatsRaw = prefs.getString(StorageKeys.statsCache);
      if (cachedTasksRaw != null && cachedTasksRaw.isNotEmpty) {
        final parsed = jsonDecode(cachedTasksRaw);
        if (parsed is List && allTasks.isEmpty) {
          allTasks = parsed.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        }
      }
      if (cachedStatsRaw != null && cachedStatsRaw.isNotEmpty) {
        final st = Map<String, dynamic>.from(jsonDecode(cachedStatsRaw) as Map);
        if (userStats.isEmpty) {
          userStats = st;
          totalEarnedPoints = (st['totalPoints'] as num?)?.toInt() ?? 0;
          unlockedAchievements = ((st['unlockedAchievements'] as List?) ?? [])
              .map((e) => e.toString())
              .toList();
          _hydrateCumulativeStatsFromMap(st);
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _isDisposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _toastTimer?.cancel();
    _focusTicker?.cancel();
    _focusAudioPlayer?.dispose();
    focusSecondsNotifier.dispose();
    unawaited(_flushDebouncedTaskWrites());
    for (final timer in _taskWriteDebounceTimers.values) {
      timer.cancel();
    }
    _taskWriteDebounceTimers.clear();
    _cleanupUserListeners();
    _authSub?.cancel();
    _versionSub?.cancel();
    _updateDocSub?.cancel();
    _netSub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _onAppResumed();
    } else if (state == AppLifecycleState.paused) {
      unawaited(_flushDebouncedTaskWrites());
      _syncWidgetsNow();
    }
  }

  Future<void> _onAppResumed() async {
    // App Resume Guard: rely on active cached streams & local state; never
    // re-query Firestore collections or re-fetch updates on lifecycle resume.
    try {
      final prefs = await SharedPreferences.getInstance();
      final q = await _readQueue();

      if (allTasks.isEmpty) {
        final cachedTasksRaw = prefs.getString(StorageKeys.tasksCache);
        if (cachedTasksRaw != null && cachedTasksRaw.isNotEmpty) {
          final parsed = jsonDecode(cachedTasksRaw);
          if (parsed is List) {
            allTasks = parsed
                .map((e) => Map<String, dynamic>.from(e as Map))
                .toList();
          }
        }
      }
      if (userStats.isEmpty) {
        final cachedStatsRaw = prefs.getString(StorageKeys.statsCache);
        if (cachedStatsRaw != null && cachedStatsRaw.isNotEmpty) {
          final st =
              Map<String, dynamic>.from(jsonDecode(cachedStatsRaw) as Map);
          userStats = st;
          totalEarnedPoints = (st['totalPoints'] as num?)?.toInt() ?? 0;
          unlockedAchievements = ((st['unlockedAchievements'] as List?) ?? [])
              .map((e) => e.toString())
              .toList();
          _hydrateCumulativeStatsFromMap(st);
        }
      }
      final treeRaw = prefs.getString(StorageKeys.treeState);
      if (treeRaw != null && treeRaw.isNotEmpty) {
        final tr = Map<String, dynamic>.from(jsonDecode(treeRaw) as Map);
        if (tr['treeHealth'] != null) {
          treeHealth = (tr['treeHealth'] as num).toInt();
        }
        if (tr['lastStudyActivityAt'] != null) {
          lastStudyActivityAt = tr['lastStudyActivityAt']?.toString();
        }
      }
      pendingSyncCount = q.length;
      await _syncFromNativePomodoroState();
      if (!_isDisposed) notifyListeners();
      _syncWidgetsNow();
      if (allTasks.isNotEmpty) {
        unawaited(NotificationService.rescheduleAllActiveReminders(allTasks));
      }
      if (examDate != null && examDate!.isNotEmpty) {
        unawaited(NotificationService.scheduleExamAlerts(examDate));
      }
      unawaited(_refreshSmartStudyNudges());
      if (!isOffline && q.isNotEmpty) {
        syncOfflineQueue();
      }
    } catch (_) {}
  }

  Future<void> _refreshSmartStudyNudges({bool markActivityCompleted = false}) {
    final streamId = userProfile['stream']?.toString() ?? uniStreamId;
    final streakDays = (userStats['currentStreak'] as num?)?.toInt() ?? 0;
    final pendingCount = allTasks.where((t) => t['completed'] != true).length;
    if (markActivityCompleted) {
      return NotificationService.onStudyActivityCompleted(
        examDateIso: examDate,
        streamId: streamId,
        streakDays: streakDays,
        pendingCount: pendingCount,
      );
    }
    return NotificationService.scheduleSmartIdleNudges(
      examDateIso: examDate,
      streamId: streamId,
      streakDays: streakDays,
      pendingCount: pendingCount,
      explicitToneId: notificationTone,
    );
  }

  void _syncWidgetsNow() {
    unawaited(syncTasksToHomeWidget());
  }

  Future<void> syncTasksToHomeWidget() => _syncWidgetsAsync();

  Future<void> _syncWidgetsAsync() {
    return WidgetService.syncTasksToHomeWidget(
      allTasks,
      examDate: examDate,
      examDisplayMode: examDisplayMode,
      currentStreak: (userStats['currentStreak'] as num?)?.toInt() ?? 0,
      lastStudyActivityAt: lastStudyActivityAt,
      treeHealth: treeHealth,
      widgetTheme: widgetTheme,
      widgetOpacity: widgetOpacity,
      widgetAccent: widgetAccent,
      widgetStyle: widgetStyle,
      appThemeMode: themeMode,
      taskSortOrder: taskSortOrder,
      archivedCompletedCount: archivedCompletedCount,
    );
  }

  Future<void> setTaskSortOrder(String nextOrder) async {
    final valid = sortOptions.any((s) => s.value == nextOrder)
        ? nextOrder
        : 'deadline';
    if (taskSortOrder == valid) return;
    taskSortOrder = valid;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(StorageKeys.taskSortOrder, valid);
    } catch (_) {}
    notifyListeners();
    await syncTasksToHomeWidget();
  }

  Future<void> _loadPersistedPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getString(StorageKeys.completedExpanded) == '1') {
        completedExpanded = true;
      }

      final motivVal = prefs.getString(StorageKeys.dailyMotivation);
      final motivEnabled = motivVal != '0';
      dailyMotivationEnabled = motivEnabled;
      await NotificationService.ensureNotificationSetup();
      await NotificationService.syncDailyMotivationalNotifications(motivEnabled);

      final savedTheme = prefs.getString(StorageKeys.themeMode);
      if (savedTheme == 'dark' || savedTheme == 'light') {
        themeMode = savedTheme!;
      }
      final savedSortOrder = prefs.getString(StorageKeys.taskSortOrder);
      if (savedSortOrder != null &&
          sortOptions.any((s) => s.value == savedSortOrder)) {
        taskSortOrder = savedSortOrder;
      }

      notificationTone = await NotificationService.getSelectedNotificationTone();
      notificationSoundEnabled =
          await NotificationService.isNotificationSoundEnabled();
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        unawaited(_pomodoroChannel
            .invokeMethod('updateSoundEnabled', {'enabled': notificationSoundEnabled})
            .catchError((_) => null));
      }

      final todayKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
      _focusDateKey = todayKey;
      final focusRaw = prefs.getString(StorageKeys.focusProgress);
      if (focusRaw != null && focusRaw.isNotEmpty) {
        final parsed = Map<String, dynamic>.from(jsonDecode(focusRaw) as Map);
        if (parsed['date'] == todayKey) {
          todayFocusSessions = (parsed['sessions'] as num?)?.toInt() ?? 0;
          todayFocusMinutes = (parsed['minutes'] as num?)?.toInt() ?? 0;
        }
      }

      final userRevRaw = prefs.getString(StorageKeys.userReview);
      if (userRevRaw != null && userRevRaw.isNotEmpty) {
        cachedUserReview = Map<String, dynamic>.from(jsonDecode(userRevRaw) as Map);
      }
      final commRevRaw = prefs.getString(StorageKeys.communityReviewsCache);
      if (commRevRaw != null && commRevRaw.isNotEmpty) {
        final parsedComm = Map<String, dynamic>.from(jsonDecode(commRevRaw) as Map);
        cachedCommunityReviews = ReviewsSummary(
          averageRating: (parsedComm['averageRating'] as num?)?.toDouble() ?? 0.0,
          totalCount: (parsedComm['totalCount'] as num?)?.toInt() ?? 0,
          recentReviews: ((parsedComm['recentReviews'] as List?) ?? [])
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList(),
        );
      }

      final lbRaw = prefs.getString(StorageKeys.leaderboardCache);
      if (lbRaw != null && lbRaw.isNotEmpty) {
        final parsedLb = Map<String, dynamic>.from(jsonDecode(lbRaw) as Map);
        final fetchedAtMs = (parsedLb['fetchedAtMs'] as num?)?.toInt() ?? 0;
        if (fetchedAtMs > 0) {
          _leaderboardLastFetchedAt =
              DateTime.fromMillisecondsSinceEpoch(fetchedAtMs);
        }
        final rowsList = (parsedLb['rows'] as List?) ?? const [];
        cachedLeaderboardRows = rowsList
            .whereType<Map>()
            .map((m) => LeaderboardRow.fromJson(Map<String, dynamic>.from(m)))
            .where((r) => r.uid.isNotEmpty)
            .toList();
      }

      await _restoreLocalAndNativePomodoro(prefs);

      final examRaw = prefs.getString(StorageKeys.examConfig);
      if (examRaw != null && examRaw.isNotEmpty) {
        final parsed = Map<String, dynamic>.from(jsonDecode(examRaw) as Map);
        if (parsed.containsKey('examDate')) {
          final norm = normalizeExamDateStr(parsed['examDate']?.toString());
          examDate = norm.isNotEmpty ? norm : null;
        }
        if (parsed['examDisplayMode'] != null) {
          examDisplayMode = parsed['examDisplayMode'].toString();
        }
        if (examDate != null && examDate!.isNotEmpty) {
          unawaited(NotificationService.scheduleExamAlerts(examDate));
        }
      }

      final readNewsRaw = prefs.getString(StorageKeys.readNewsIds);
      if (readNewsRaw != null && readNewsRaw.isNotEmpty) {
        final parsedRead = jsonDecode(readNewsRaw);
        if (parsedRead is List) {
          readNewsIds = parsedRead.map((e) => e.toString()).toList();
        }
      }

      final treeRaw = prefs.getString(StorageKeys.treeState);
      if (treeRaw != null && treeRaw.isNotEmpty) {
        final parsed = Map<String, dynamic>.from(jsonDecode(treeRaw) as Map);
        if (parsed['treeHealth'] != null) {
          treeHealth = (parsed['treeHealth'] as num).toInt();
        }
        if (parsed['lastStudyActivityAt'] != null) {
          lastStudyActivityAt = parsed['lastStudyActivityAt']?.toString();
        }
      }

      final savedDegRaw = prefs.getString(StorageKeys.savedDegrees);
      if (savedDegRaw != null && savedDegRaw.isNotEmpty) {
        final parsed = jsonDecode(savedDegRaw);
        if (parsed is List) {
          savedDegreeIds = parsed.map((e) => e.toString()).toList();
        }
      }

      final uniRaw = prefs.getString(StorageKeys.uniConfig);
      if (uniRaw != null && uniRaw.isNotEmpty) {
        final parsed = Map<String, dynamic>.from(jsonDecode(uniRaw) as Map);
        if (parsed['streamId'] != null) uniStreamId = parsed['streamId'].toString();
        if (parsed['districtId'] != null) uniDistrictId = parsed['districtId'].toString();
        if (parsed['zScore'] != null) {
          uniZScore = (parsed['zScore'] as num).toDouble();
        }
      }

      final widgetAppRaw = prefs.getString(StorageKeys.widgetAppearance);
      if (widgetAppRaw != null && widgetAppRaw.isNotEmpty) {
        final parsed = Map<String, dynamic>.from(jsonDecode(widgetAppRaw) as Map);
        if (parsed['theme'] != null) widgetTheme = parsed['theme'].toString();
        if (parsed['opacity'] != null) {
          widgetOpacity = (parsed['opacity'] as num).toInt().clamp(35, 100);
        }
        if (parsed['accent'] != null) widgetAccent = parsed['accent'].toString();
        if (parsed['style'] != null) widgetStyle = parsed['style'].toString();
      }

      final q = await _readQueue();
      pendingSyncCount = q.length;
      notifyListeners();
    } catch (_) {}
  }

  void _listenConnectivity() {
    Connectivity().checkConnectivity().then((results) {
      final offline = results.isEmpty || results.every((r) => r == ConnectivityResult.none);
      isOffline = offline;
      notifyListeners();
    }).catchError((_) {});

    _netSub = Connectivity().onConnectivityChanged.listen((results) {
      final offline = results.isEmpty || results.every((r) => r == ConnectivityResult.none);
      final prev = isOffline;
      isOffline = offline;
      if (prev != offline) {
        if (offline) {
          showToast('You are offline. Changes will be saved locally.', type: 'info');
        } else if (prev == true) {
          showToast('Back online! Syncing your data...', type: 'success');
        }
      }
      notifyListeners();
      if (!offline) {
        Future.delayed(const Duration(milliseconds: 400), syncOfflineQueue);
      }
    });
  }

  AppUpdateInfo? _parseFirestoreUpdateDoc(Map<String, dynamic>? data) {
    if (data == null) return null;
    final latestVersion =
        (data['latestVersion'] ?? data['latest_version'] ?? data['version'] ?? '')
            .toString()
            .trim()
            .replaceFirst(RegExp(r'^[vV]'), '');
    if (latestVersion.isEmpty) return null;
    return AppUpdateInfo(
      latestVersion: latestVersion,
      playStoreUrl: AppUpdateService.kDefaultPlayStoreUrl,
      releaseNotes:
          (data['releaseNotes'] ?? data['release_notes'] ?? '').toString().trim(),
      forceUpdate: data['forceUpdate'] == true || data['force_update'] == true,
      source: 'firestore',
    );
  }

  AppUpdateInfo? _bestFirestoreCandidate() {
    final a = _firestoreUpdateCandidate;
    final b = _firestoreVersionCandidate;
    if (a == null) return b;
    if (b == null) return a;
    return compareSemver(a.latestVersion, b.latestVersion) >= 0 ? a : b;
  }

  Future<void> _refreshAvailableUpdate({bool forceRefresh = false}) async {
    final detected = await AppUpdateService.checkForUpdate(
      firestoreCandidate: _bestFirestoreCandidate(),
      forceRefresh: forceRefresh,
    );
    updateInfo = detected;
    if (!_isDisposed) notifyListeners();

    if (detected != null) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final notifiedVersion = prefs.getString(StorageKeys.notifiedUpdateVersion);
        if (notifiedVersion != detected.latestVersion) {
          await prefs.setString(
            StorageKeys.notifiedUpdateVersion,
            detected.latestVersion,
          );
          await NotificationService.sendAppUpdateNotification(
            latestVersion: detected.latestVersion,
            releaseNotes: detected.releaseNotes,
          );
        }
      } catch (_) {}
    }
  }

  Future<AppUpdateInfo?> checkForUpdatesManually() async {
    checkingForUpdates = true;
    notifyListeners();
    try {
      await _refreshAvailableUpdate(forceRefresh: true);
      return updateInfo;
    } finally {
      checkingForUpdates = false;
      if (!_isDisposed) notifyListeners();
    }
  }

  Future<bool> sendTestReminderNotification() async {
    final ok = await NotificationService.sendTestNotification();
    if (ok) {
      showToast('Test notification sent! Check your status bar.', type: 'success');
    } else {
      showToast(
        'Please allow notification permission in system settings.',
        type: 'error',
      );
    }
    return ok;
  }

  Future<void> _listenVersionCheck() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (info.version.isNotEmpty) {
        installedAppVersion = info.version;
      }
    } catch (_) {}

    unawaited(_refreshAvailableUpdate());

    _updateDocSub = _db.collection('app_config').doc('update').snapshots().listen(
      (snap) {
        _firestoreUpdateCandidate =
            snap.exists ? _parseFirestoreUpdateDoc(snap.data()) : null;
        unawaited(_refreshAvailableUpdate());
      },
      onError: (_) {},
    );

    _versionSub = _db.collection('app_config').doc('version').snapshots().listen(
      (snap) {
        _firestoreVersionCandidate =
            snap.exists ? _parseFirestoreUpdateDoc(snap.data()) : null;
        unawaited(_refreshAvailableUpdate());
      },
      onError: (_) {},
    );
  }

  void _cleanupUserListeners() {
    _tasksSub?.cancel();
    _tasksSub = null;
    _classesSub?.cancel();
    _classesSub = null;
    _statsSub?.cancel();
    _statsSub = null;
    _newsSub?.cancel();
    _newsSub = null;
    _newsInitialized = false;
    _knownNewsIds.clear();
  }

  void _listenAuthState() {
    _authSub = _auth.authStateChanges().listen((firebaseUser) async {
      _cleanupUserListeners();

      if (firebaseUser != null) {
        accountDeleted = false;
        try {
          if (!isOffline) await firebaseUser.reload();
        } catch (_) {}
        final currentUser = _auth.currentUser ?? firebaseUser;
        user = currentUser;
        authLoading = false;
        notifyListeners();
        if (cachedCommunityReviews.totalCount == 0) {
          unawaited(
              fetchCommunityReviews().catchError((_) => cachedCommunityReviews));
        }

        try {
          final prefs = await SharedPreferences.getInstance();
          final cachedTasksRaw = prefs.getString(StorageKeys.tasksCache);
          final cachedClassesRaw = prefs.getString(StorageKeys.classesCache);
          final cachedStatsRaw = prefs.getString(StorageKeys.statsCache);

          if (cachedTasksRaw != null && cachedTasksRaw.isNotEmpty) {
            final parsed = jsonDecode(cachedTasksRaw);
            if (parsed is List) {
              allTasks = _deduplicateTasks(
                parsed.map((e) => Map<String, dynamic>.from(e as Map)).toList(),
              );
            }
          }
          if (cachedClassesRaw != null && cachedClassesRaw.isNotEmpty) {
            final parsed = jsonDecode(cachedClassesRaw);
            if (parsed is List) {
              allClasses = parsed.map((e) => Map<String, dynamic>.from(e as Map)).toList();
            }
          }
          if (cachedStatsRaw != null && cachedStatsRaw.isNotEmpty) {
            final st = Map<String, dynamic>.from(jsonDecode(cachedStatsRaw) as Map);
            userStats = st;
            totalEarnedPoints = (st['totalPoints'] as num?)?.toInt() ?? 0;
            unlockedAchievements = ((st['unlockedAchievements'] as List?) ?? [])
                .map((e) => e.toString())
                .toList();
            _hydrateCumulativeStatsFromMap(st);
          }
          notifyListeners();
          _syncWidgetsNow();
        } catch (_) {}

        syncOfflineQueue();

        _tasksSub = _db
            .collection('tasks')
            .where('userId', isEqualTo: currentUser.uid)
            .limit(300)
            .snapshots()
            .listen(
          (snapshot) async {
            final nowIso = DateTime.now().toUtc().toIso8601String();
            final rawList = snapshot.docs
                .map((d) => <String, dynamic>{'id': d.id, ...d.data()})
                .toList();
            final list = <Map<String, dynamic>>[];
            for (final item in rawList) {
              final isDone =
                  item['completed'] == true || item['isCompleted'] == true;
              final existingCompletedAt =
                  item['completedAt']?.toString().trim() ?? '';
              final resolvedCompletedAt = isDone && existingCompletedAt.isEmpty
                  ? (item['updatedAt']?.toString().trim().isNotEmpty == true
                      ? item['updatedAt'].toString().trim()
                      : nowIso)
                  : item['completedAt'];
              final wasHiddenCompleted = isDone &&
                  (item['isCleared'] == true ||
                      item['cleared'] == true ||
                      item['isArchived'] == true ||
                      item['archived'] == true ||
                      item['deleted'] == true ||
                      item['isDeleted'] == true);
              if (wasHiddenCompleted) {
                list.add({
                  ...item,
                  'completed': true,
                  'isCompleted': true,
                  if (resolvedCompletedAt != null)
                    'completedAt': resolvedCompletedAt,
                  'isCleared': false,
                  'cleared': false,
                  'isArchived': false,
                  'archived': false,
                  'deleted': false,
                  'isDeleted': false,
                });
              } else if (isDone &&
                  existingCompletedAt.isEmpty &&
                  resolvedCompletedAt != null) {
                list.add({
                  ...item,
                  'completedAt': resolvedCompletedAt,
                });
              } else {
                list.add(item);
              }
            }

            final queue = await _readQueue();
            final merged = _mergeRemoteAndQueuedTasks(list, queue);

            allTasks = merged;
            _saveJsonPref(StorageKeys.tasksCache, merged);

            unawaited(NotificationService.rescheduleAllActiveReminders(merged));
            unawaited(_pruneExpiredCompletedTasks(currentUser.uid));

            if (userStats['totalPoints'] != null) {
              totalEarnedPoints = (userStats['totalPoints'] as num).toInt();
            } else {
              totalEarnedPoints = merged.fold<int>(
                0,
                (acc, t) =>
                    acc +
                    (t['completed'] == true && t['earnedPoints'] != null
                        ? (t['earnedPoints'] as num).toInt()
                        : 0),
              );
            }
            notifyListeners();
            _syncWidgetsNow();
          },
          onError: (err) {
            debugPrint('Tasks error: $err');
            if (err is FirebaseException && err.code == 'permission-denied') {
              showToast('Check Firebase Firestore rules!', type: 'error');
            }
          },
        );

        _classesSub = _db
            .collection('classes')
            .where('userId', isEqualTo: currentUser.uid)
            .limit(100)
            .snapshots()
            .listen(
          (snapshot) {
            final rawList = snapshot.docs
                .map((d) => <String, dynamic>{'id': d.id, ...d.data()})
                .toList();
            final list = <Map<String, dynamic>>[];
            for (final item in rawList) {
              final wasHiddenCompleted = (item['completed'] == true ||
                      item['isCompleted'] == true) &&
                  (item['isCleared'] == true ||
                      item['cleared'] == true ||
                      item['isArchived'] == true ||
                      item['archived'] == true ||
                      item['deleted'] == true ||
                      item['isDeleted'] == true);
              if (wasHiddenCompleted) {
                list.add({
                  ...item,
                  'completed': true,
                  'isCompleted': true,
                  'isCleared': false,
                  'cleared': false,
                  'isArchived': false,
                  'archived': false,
                  'deleted': false,
                  'isDeleted': false,
                });
              } else {
                list.add(item);
              }
            }
            list.sort((a, b) => (a['name']?.toString() ?? '')
                .compareTo(b['name']?.toString() ?? ''));
            allClasses = list;
            _saveJsonPref(StorageKeys.classesCache, list);
            notifyListeners();
          },
          onError: (err) => debugPrint('Classes error: $err'),
        );

        _statsSub = _db.collection('userStats').doc(currentUser.uid).snapshots().listen(
          (snap) async {
            if (_isDeletingAccount) return;
            if (snap.exists && snap.data() != null) {
              final data = Map<String, dynamic>.from(snap.data()!);
              userStats = data;
              totalEarnedPoints = (data['totalPoints'] as num?)?.toInt() ?? 0;
              unlockedAchievements = ((data['unlockedAchievements'] as List?) ?? [])
                  .map((e) => e.toString())
                  .toList();
              _hydrateCumulativeStatsFromMap(data);
              if (data.containsKey('examDate')) {
                examDate = data['examDate']?.toString();
              }
              if (data['examDisplayMode'] != null) {
                examDisplayMode = data['examDisplayMode'].toString();
              }
              if (data['treeHealth'] != null) {
                treeHealth = (data['treeHealth'] as num).toInt();
              }
              if (data['lastStudyActivityAt'] != null) {
                lastStudyActivityAt = data['lastStudyActivityAt']?.toString();
              }
              if (data['savedDegreeIds'] is List) {
                savedDegreeIds = (data['savedDegreeIds'] as List)
                    .map((e) => e.toString())
                    .toList();
                _saveJsonPref(StorageKeys.savedDegrees, savedDegreeIds);
              }
              _saveJsonPref(StorageKeys.statsCache, data);
              if (data.containsKey('examDate') || data['examDisplayMode'] != null) {
                _saveJsonPref(StorageKeys.examConfig, {
                  'examDate': data['examDate'],
                  'examDisplayMode': data['examDisplayMode'] ?? 'days',
                });
                if (examDate != null && examDate!.isNotEmpty) {
                  unawaited(NotificationService.scheduleExamAlerts(examDate));
                }
              }
              if (data['treeHealth'] != null || data['lastStudyActivityAt'] != null) {
                _saveJsonPref(StorageKeys.treeState, {
                  'treeHealth': (data['treeHealth'] as num?)?.toInt() ?? 50,
                  'lastStudyActivityAt': data['lastStudyActivityAt'],
                });
              }
              notifyListeners();
              _syncWidgetsNow();
            } else {
              final initial = <String, dynamic>{
                'totalPoints': 0,
                'completedTasks': 0,
                'currentStreak': 0,
                'bestStreak': 0,
                'lastCompletedDate': null,
                'unlockedAchievements': <String>[],
                'createdAt': DateTime.now().toUtc().toIso8601String(),
              };
              userStats = initial;
              totalEarnedPoints = 0;
              unlockedAchievements = [];
              _saveJsonPref(StorageKeys.statsCache, initial);
              notifyListeners();
              if (!isOffline) {
                _db
                    .collection('userStats')
                    .doc(currentUser.uid)
                    .set(initial, SetOptions(merge: true))
                    .catchError((_) {});
              }
            }
          },
          onError: (err) => debugPrint('userStats error: $err'),
        );

        _newsSub = _db
            .collection('news')
            .orderBy('createdAt', descending: true)
            .limit(50)
            .snapshots()
            .listen(
          (snapshot) {
            final rawList = snapshot.docs
                .map((d) => <String, dynamic>{'id': d.id, ...d.data()})
                .toList();
            final list = <Map<String, dynamic>>[];
            for (final item in rawList) {
              final wasHiddenCompleted = (item['completed'] == true ||
                      item['isCompleted'] == true) &&
                  (item['isCleared'] == true ||
                      item['cleared'] == true ||
                      item['isArchived'] == true ||
                      item['archived'] == true ||
                      item['deleted'] == true ||
                      item['isDeleted'] == true);
              if (wasHiddenCompleted) {
                list.add({
                  ...item,
                  'completed': true,
                  'isCompleted': true,
                  'isCleared': false,
                  'cleared': false,
                  'isArchived': false,
                  'archived': false,
                  'deleted': false,
                  'isDeleted': false,
                });
              } else {
                list.add(item);
              }
            }
            if (!_newsInitialized) {
              for (final n in list) {
                _knownNewsIds.add(n['id'].toString());
              }
              _newsInitialized = true;
            } else {
              for (final n in list) {
                final id = n['id'].toString();
                if (!_knownNewsIds.contains(id)) {
                  _knownNewsIds.add(id);
                  NotificationService.sendNewsNotification(n);
                }
              }
            }
            allNews = list;
            _updateNewsBadge(list);
            notifyListeners();
          },
          onError: (err) => debugPrint('News error: $err'),
        );

        await loadUserProfile(currentUser.uid);
        unawaited(_runCompletedTasksRecoveryMigration(currentUser.uid));
      } else {
        user = null;
        authLoading = false;
        _userProfileLoaded = false;
        allTasks = [];
        allClasses = [];
        allNews = [];
        userStats = {};
        userProfile = {};
        totalEarnedPoints = 0;
        unlockedAchievements = [];
        showProfile = false;
        activeTab = 'dashboard';
        notifyListeners();
      }
    });
  }

  Future<void> _saveJsonPref(String key, Object value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, jsonEncode(value));
    } catch (_) {}
  }

  Future<List<Map<String, dynamic>>> _readQueue() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(StorageKeys.offlineQueue);
      if (raw == null || raw.isEmpty) return [];
      final parsed = jsonDecode(raw);
      if (parsed is List) {
        return parsed.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  List<Map<String, dynamic>> _deduplicateTasks(
    List<Map<String, dynamic>> source,
  ) {
    final byId = <String, Map<String, dynamic>>{};
    for (final t in source) {
      final id = t['id']?.toString() ?? '';
      if (id.isEmpty) continue;
      if (!byId.containsKey(id)) {
        byId[id] = t;
      } else {
        final existing = byId[id]!;
        final existingPending = existing['_pendingSync'] == true;
        final nextPending = t['_pendingSync'] == true;
        if (existingPending && !nextPending) {
          byId[id] = t;
        }
      }
    }
    return byId.values.toList();
  }

  List<Map<String, dynamic>> _mergeRemoteAndQueuedTasks(
    List<Map<String, dynamic>> remoteList,
    List<Map<String, dynamic>> queue,
  ) {
    final byId = <String, Map<String, dynamic>>{};
    final orderedIds = <String>[];

    void upsert(Map<String, dynamic> task, {bool prepend = false}) {
      final id = task['id']?.toString() ?? '';
      if (id.isEmpty) return;
      if (!byId.containsKey(id)) {
        if (prepend) {
          orderedIds.insert(0, id);
        } else {
          orderedIds.add(id);
        }
      }
      byId[id] = task;
    }

    for (final item in remoteList) {
      upsert(item);
    }

    // Apply queued local mutations strictly by canonical task ID
    final deletedIds = <String>{};
    for (final q in queue) {
      final type = q['type']?.toString();
      if (type == 'ADD_TASK') {
        final id = (q['taskId'] ?? q['tempId'])?.toString() ?? '';
        if (id.isEmpty || byId.containsKey(id)) continue;
        final payload = q['payload'] is Map
            ? Map<String, dynamic>.from(q['payload'] as Map)
            : <String, dynamic>{};
        upsert(
          <String, dynamic>{
            'id': id,
            ...payload,
            '_pendingSync': true,
          },
          prepend: true,
        );
      } else if (type == 'UPDATE_TASK') {
        final id = q['taskId']?.toString() ?? '';
        if (id.isNotEmpty && byId.containsKey(id) && q['payload'] is Map) {
          byId[id] = <String, dynamic>{
            ...byId[id]!,
            ...Map<String, dynamic>.from(q['payload'] as Map),
            '_pendingSync': true,
          };
        }
      } else if (type == 'TOGGLE_TASK') {
        final id = q['taskId']?.toString() ?? '';
        if (id.isNotEmpty && byId.containsKey(id) && q['taskPatch'] is Map) {
          byId[id] = <String, dynamic>{
            ...byId[id]!,
            ...Map<String, dynamic>.from(q['taskPatch'] as Map),
            '_pendingSync': true,
          };
        }
      } else if (type == 'DELETE_TASK') {
        final id = q['taskId']?.toString() ?? '';
        if (id.isNotEmpty) {
          deletedIds.add(id);
        }
      }
    }

    return [
      for (final id in orderedIds)
        if (!deletedIds.contains(id) && byId.containsKey(id)) byId[id]!,
    ];
  }

  Future<void> _writeQueue(List<Map<String, dynamic>> queue) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(StorageKeys.offlineQueue, jsonEncode(queue));
      pendingSyncCount = queue.length;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _enqueueOfflineAction(Map<String, dynamic> action) async {
    final queue = await _readQueue();
    queue.add({
      ...action,
      'queuedAt': DateTime.now().toUtc().toIso8601String(),
    });
    await _writeQueue(queue);
  }

  Future<void> syncOfflineQueue() async {
    final current = _auth.currentUser;
    if (current == null || isOffline || _syncing) return;

    final queue = await _readQueue();
    if (queue.isEmpty) {
      pendingSyncCount = 0;
      notifyListeners();
      return;
    }

    _syncing = true;
    isSyncing = true;
    notifyListeners();

    final idMap = <String, String>{};
    final syncedTaskIds = <String>{};
    final workingQueue = List<Map<String, dynamic>>.from(queue);
    int syncedCount = 0;

    try {
      while (workingQueue.isNotEmpty) {
        final item = workingQueue.first;
        try {
          final type = item['type']?.toString();
          if (type == 'ADD_TASK') {
            final payload = Map<String, dynamic>.from(item['payload'] as Map);
            final canonicalId =
                (item['taskId'] ?? item['tempId'])?.toString() ?? '';
            if (canonicalId.isNotEmpty && !canonicalId.startsWith('local_')) {
              await _db.collection('tasks').doc(canonicalId).set(
                {
                  ...payload,
                  'userId': current.uid,
                  'userEmail': current.email,
                },
                SetOptions(merge: true),
              );
              syncedTaskIds.add(canonicalId);
            } else {
              // Legacy pre-v2.2.8 local_ item migration: create doc & deduplicate local entry
              final ref = await _db.collection('tasks').add({
                ...payload,
                'userId': current.uid,
                'userEmail': current.email,
              });
              if (canonicalId.isNotEmpty) {
                idMap[canonicalId] = ref.id;
                allTasks = _deduplicateTasks(
                  allTasks
                      .map((t) => t['id'] == canonicalId
                          ? <String, dynamic>{...t, 'id': ref.id}
                          : t)
                      .toList(),
                );
              }
              syncedTaskIds.add(ref.id);
            }
            syncedCount++;
          } else if (type == 'UPDATE_TASK') {
            final rawId = item['taskId']?.toString() ?? '';
            final realId = idMap[rawId] ?? rawId;
            if (realId.isNotEmpty && !realId.startsWith('local_')) {
              await _db.collection('tasks').doc(realId).set(
                {
                  ...Map<String, dynamic>.from(item['payload'] as Map),
                  'userId': current.uid,
                  'userEmail': current.email,
                },
                SetOptions(merge: true),
              );
              syncedTaskIds.add(realId);
              syncedCount++;
            }
          } else if (type == 'TOGGLE_TASK') {
            final rawId = item['taskId']?.toString() ?? '';
            final realId = idMap[rawId] ?? rawId;
            if (realId.isNotEmpty && !realId.startsWith('local_')) {
              await _db.collection('tasks').doc(realId).set(
                {
                  ...Map<String, dynamic>.from(item['taskPatch'] as Map),
                  'userId': current.uid,
                  'userEmail': current.email,
                },
                SetOptions(merge: true),
              );
              if (item['statsDelta'] is Map) {
                final sd = Map<String, dynamic>.from(item['statsDelta'] as Map);
                await _db.collection('userStats').doc(current.uid).set(
                  {
                    'totalPoints': FieldValue.increment((sd['pointsDelta'] as num?)?.toInt() ?? 0),
                    'completedTasks':
                        FieldValue.increment((sd['completedDelta'] as num?)?.toInt() ?? 0),
                    'currentStreak': sd['currentStreak'],
                    'bestStreak': sd['bestStreak'],
                    'lastCompletedDate': sd['lastCompletedDate'],
                    'unlockedAchievements': sd['unlockedAchievements'],
                    if (sd['lastStudyActivityAt'] != null)
                      'lastStudyActivityAt': sd['lastStudyActivityAt'],
                    if (sd['treeHealth'] != null) 'treeHealth': sd['treeHealth'],
                    'updatedAt': DateTime.now().toUtc().toIso8601String(),
                  },
                  SetOptions(merge: true),
                );
              }
              syncedTaskIds.add(realId);
              syncedCount++;
            }
          } else if (type == 'DELETE_TASK') {
            final rawId = item['taskId']?.toString() ?? '';
            final realId = idMap[rawId] ?? rawId;
            if (realId.isNotEmpty && !realId.startsWith('local_')) {
              await _db.collection('tasks').doc(realId).delete();
              syncedCount++;
            }
          } else if (type == 'ADD_CLASS') {
            final payload = Map<String, dynamic>.from(item['payload'] as Map);
            await _db.collection('classes').add({
              ...payload,
              'userId': current.uid,
            });
            syncedCount++;
          } else if (type == 'DELETE_CLASS') {
            final classId = item['classId']?.toString() ?? '';
            if (!classId.startsWith('local_')) {
              await _db.collection('classes').doc(classId).delete();
              syncedCount++;
            }
          }
          // Remove succeeded entry immediately so Firestore snapshot listeners
          // never merge a committed entry alongside the live Firestore document.
          workingQueue.removeAt(0);
          await _writeQueue(workingQueue);
        } catch (err) {
          if (_isNetworkFailure(err)) {
            await _writeQueue(workingQueue);
            break;
          }
          debugPrint('Skipping failed queued item: ${item['type']} $err');
          workingQueue.removeAt(0);
          await _writeQueue(workingQueue);
        }
      }

      if (syncedTaskIds.isNotEmpty) {
        final queuedRemainingIds = workingQueue
            .map((q) => (q['taskId'] ?? q['tempId'])?.toString() ?? '')
            .where((id) => id.isNotEmpty)
            .toSet();
        allTasks = _deduplicateTasks(
          allTasks.map((t) {
            final tid = t['id']?.toString() ?? '';
            if (syncedTaskIds.contains(tid) &&
                !queuedRemainingIds.contains(tid) &&
                t['_pendingSync'] == true) {
              final copy = Map<String, dynamic>.from(t);
              copy.remove('_pendingSync');
              return copy;
            }
            return t;
          }).toList(),
        );
        await _saveJsonPref(StorageKeys.tasksCache, allTasks);
      }

      if (syncedCount > 0 && workingQueue.isEmpty) {
        showToast(
          'Synced $syncedCount offline change${syncedCount != 1 ? 's' : ''} to cloud.',
          type: 'success',
        );
      }
    } finally {
      _syncing = false;
      isSyncing = false;
      notifyListeners();
    }
  }

  void showToast(String message, {String type = 'success', int duration = 3600}) {
    _toastTimer?.cancel();
    toast = ToastMessage(
      id: DateTime.now().millisecondsSinceEpoch,
      message: message,
      type: type,
      duration: duration,
    );
    notifyListeners();
    _toastTimer = Timer(Duration(milliseconds: duration), () {
      toast = null;
      notifyListeners();
    });
  }

  void dismissToast() {
    _toastTimer?.cancel();
    toast = null;
    notifyListeners();
  }

  void showConfirm(ConfirmOptions options) {
    confirmState = options;
    notifyListeners();
  }

  void closeConfirm() {
    confirmState = null;
    notifyListeners();
  }

  void setActiveTab(String tab) {
    activeTab = tab;
    if (tab == 'news') {
      markNewsSeen();
    }
    notifyListeners();
  }

  Future<void> toggleSavedDegree(String degreeId) async {
    final next = List<String>.from(savedDegreeIds);
    final added = !next.contains(degreeId);
    if (added) {
      next.add(degreeId);
    } else {
      next.remove(degreeId);
    }
    savedDegreeIds = next;
    notifyListeners();
    await _saveJsonPref(StorageKeys.savedDegrees, next);

    final current = _auth.currentUser;
    if (current != null && !isOffline) {
      await _db
          .collection('userStats')
          .doc(current.uid)
          .set(
            {
              'savedDegreeIds': next,
              'updatedAt': DateTime.now().toUtc().toIso8601String(),
            },
            SetOptions(merge: true),
          )
          .catchError((_) {});
    }

    showToast(
      added
          ? 'Target degree bookmarked!'
          : 'Removed from saved target degrees.',
      type: added ? 'success' : 'info',
    );
  }

  Future<void> updateUniSelectorFilters({
    String? streamId,
    String? districtId,
    double? zScore,
  }) async {
    if (streamId != null) uniStreamId = streamId;
    if (districtId != null) uniDistrictId = districtId;
    if (zScore != null) uniZScore = zScore;
    notifyListeners();
    await _saveJsonPref(StorageKeys.uniConfig, {
      'streamId': uniStreamId,
      'districtId': uniDistrictId,
      'zScore': uniZScore,
    });
  }

  Future<void> openUniSelectorWithZScore({
    required String zScoreStreamId,
    required double zScore,
  }) async {
    String mappedStream = uniStreamId;
    switch (zScoreStreamId) {
      case 'physical_science':
        mappedStream = 'physical_science';
        break;
      case 'bio_science':
        mappedStream = 'bio_science';
        break;
      case 'commerce':
        mappedStream = 'commerce';
        break;
      case 'arts':
        mappedStream = 'arts';
        break;
      case 'engineering_tech':
        mappedStream = 'engineering_tech';
        break;
      case 'biosystems_tech':
        mappedStream = 'biosystems_tech';
        break;
      case 'technology':
        if (uniStreamId != 'engineering_tech' && uniStreamId != 'biosystems_tech') {
          mappedStream = 'engineering_tech';
        }
        break;
    }
    await updateUniSelectorFilters(streamId: mappedStream, zScore: zScore);
    showProfile = false;
    activeTab = 'uniselector';
    notifyListeners();
  }

  void setShowProfile(bool value) {
    showProfile = value;
    notifyListeners();
  }

  void setAccountDeleted(bool value) {
    accountDeleted = value;
    notifyListeners();
  }

  void setPrefilledDeadline(String value) {
    prefilledDeadline = value;
    notifyListeners();
  }

  void setAddTaskModalVisible(bool value) {
    addTaskModalVisible = value;
    notifyListeners();
  }

  Future<void> toggleCompletedExpanded() async {
    completedExpanded = !completedExpanded;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(StorageKeys.completedExpanded, completedExpanded ? '1' : '0');
    } catch (_) {}
  }

  Future<void> toggleDailyMotivation() async {
    final next = !dailyMotivationEnabled;
    dailyMotivationEnabled = next;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(StorageKeys.dailyMotivation, next ? '1' : '0');
    } catch (_) {}
    await NotificationService.syncDailyMotivationalNotifications(
      next,
      pendingCount: allTasks.where((t) => t['completed'] != true).length,
      streakDays: (userStats['currentStreak'] as num?)?.toInt() ?? 0,
      examDateIso: examDate,
    );
    showToast(
      next
          ? 'Daily motivational reminders enabled (8:00 AM & 6:00 PM).'
          : 'Daily motivational reminders turned off.',
      type: next ? 'success' : 'info',
    );
  }

  void toggleThemeMode() {
    themeMode = themeMode == 'light' ? 'dark' : 'light';
    widgetTheme = themeMode == 'light' ? 'light' : 'amoled';
    notifyListeners();
    SharedPreferences.getInstance()
        .then((prefs) => prefs.setString(StorageKeys.themeMode, themeMode))
        .catchError((_) => false);
    _saveJsonPref(StorageKeys.widgetAppearance, {
      'theme': widgetTheme,
      'opacity': widgetOpacity,
      'accent': widgetAccent,
      'style': widgetStyle,
    });
    _syncWidgetsNow();
  }

  Future<void> toggleNotificationSound() async {
    final next = !notificationSoundEnabled;
    notificationSoundEnabled = next;
    notifyListeners();
    await NotificationService.saveNotificationSoundEnabled(next);
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      unawaited(_pomodoroChannel
          .invokeMethod('updateSoundEnabled', {'enabled': next})
          .catchError((_) => null));
    }

    for (final t in allTasks) {
      if (t['completed'] != true) {
        final remDate = getTaskReminderDate(t);
        if (remDate != null &&
            remDate.millisecondsSinceEpoch >
                DateTime.now().millisecondsSinceEpoch + 5000) {
          await NotificationService.scheduleTaskReminders(t, notificationTone);
        }
      }
    }
    if (examDate != null && examDate!.isNotEmpty) {
      await NotificationService.scheduleExamAlerts(examDate, notificationTone);
    }
    await NotificationService.syncDailyMotivationalNotifications(
      dailyMotivationEnabled,
      pendingCount: allTasks.where((t) => t['completed'] != true).length,
      streakDays: (userStats['currentStreak'] as num?)?.toInt() ?? 0,
      examDateIso: examDate,
    );
    unawaited(_refreshSmartStudyNudges());

    showToast(
      next ? 'Notification sounds enabled.' : 'Notifications set to silent.',
      type: next ? 'success' : 'info',
    );
  }

  Future<void> updateExamConfig({
    String? examDateValue,
    bool updateDate = false,
    String? examDisplayModeValue,
  }) async {
    final resolvedDate = updateDate ? examDateValue : examDate;
    final resolvedMode = examDisplayModeValue ?? examDisplayMode;

    examDate = resolvedDate;
    examDisplayMode = resolvedMode;
    notifyListeners();
    _syncWidgetsNow();

    await _saveJsonPref(StorageKeys.examConfig, {
      'examDate': resolvedDate,
      'examDisplayMode': resolvedMode,
    });

    await NotificationService.scheduleExamAlerts(resolvedDate);
    unawaited(_refreshSmartStudyNudges());

    final current = _auth.currentUser;
    if (current != null && !isOffline) {
      await _db
          .collection('userStats')
          .doc(current.uid)
          .set(
            {
              'examDate': resolvedDate,
              'examDisplayMode': resolvedMode,
              'updatedAt': DateTime.now().toUtc().toIso8601String(),
            },
            SetOptions(merge: true),
          )
          .catchError((_) {});
    }

    showToast('A/L Exam countdown updated!', type: 'success');
  }

  Future<void> updateWidgetAppearance({
    String? theme,
    int? opacity,
    String? accent,
    String? style,
    bool showSuccessToast = true,
  }) async {
    if (theme != null) widgetTheme = theme;
    if (opacity != null) widgetOpacity = opacity.clamp(35, 100);
    if (accent != null) widgetAccent = accent;
    if (style != null) widgetStyle = style;
    notifyListeners();

    await _saveJsonPref(StorageKeys.widgetAppearance, {
      'theme': widgetTheme,
      'opacity': widgetOpacity,
      'accent': widgetAccent,
      'style': widgetStyle,
    });

    await syncTasksToHomeWidget();

    if (showSuccessToast) {
      showToast('Widget settings saved & refreshed!', type: 'success');
    }
  }

  Future<void> refreshAllWidgetsNow() async {
    await syncTasksToHomeWidget();
    showToast('All home screen widgets refreshed!', type: 'success');
  }

  Future<void> selectNotificationTone(String toneId) async {
    final saved = await NotificationService.saveSelectedNotificationTone(toneId);
    notificationTone = saved;
    notifyListeners();
    final meta = NotificationService.getToneMeta(saved);

    for (final t in allTasks) {
      if (t['completed'] != true) {
        final remDate = getTaskReminderDate(t);
        if (remDate != null &&
            remDate.millisecondsSinceEpoch >
                DateTime.now().millisecondsSinceEpoch + 5000) {
          await NotificationService.scheduleTaskReminders(t, saved);
        }
      }
    }
    if (examDate != null && examDate!.isNotEmpty) {
      await NotificationService.scheduleExamAlerts(examDate, saved);
    }
    unawaited(_refreshSmartStudyNudges());

    showToast('Notification tone set to ${meta.label}', type: 'success');
  }

  void dismissUpdateBanner(String? version) {
    dismissedUpdateVersion = version;
    notifyListeners();
  }

  Future<void> _updateNewsBadge(List<Map<String, dynamic>> newsList) async {
    if (newsList.isEmpty) {
      hasUnreadNews = false;
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final localIdsRaw = prefs.getString(StorageKeys.readNewsIds);
      final mergedIds = <String>{...readNewsIds};
      if (localIdsRaw != null && localIdsRaw.isNotEmpty) {
        final decoded = jsonDecode(localIdsRaw);
        if (decoded is List) {
          for (final id in decoded) {
            mergedIds.add(id.toString());
          }
        }
      }
      final remoteIds = userProfile['readNewsIds'];
      if (remoteIds is List) {
        for (final id in remoteIds) {
          mergedIds.add(id.toString());
        }
      }

      // Migrate legacy timestamp-based read check once into ID list if needed
      final lastSeen = prefs.getString(StorageKeys.lastSeenNews);
      if (lastSeen != null && lastSeen.isNotEmpty) {
        final lastDt = DateTime.tryParse(lastSeen);
        if (lastDt != null) {
          for (final n in newsList) {
            final id = n['id']?.toString() ?? '';
            final dt = DateTime.tryParse(n['createdAt']?.toString() ?? '');
            if (id.isNotEmpty && dt != null && !dt.isAfter(lastDt)) {
              mergedIds.add(id);
            }
          }
        }
      }

      readNewsIds = mergedIds.toList();
      hasUnreadNews = newsList.any((n) {
        final id = n['id']?.toString() ?? '';
        return id.isNotEmpty && !mergedIds.contains(id);
      });
    } catch (_) {
      hasUnreadNews = false;
    }
  }

  Future<void> markNewsItemRead(String newsId) async {
    final cleanId = newsId.trim();
    if (cleanId.isEmpty) return;
    if (!readNewsIds.contains(cleanId)) {
      readNewsIds = [...readNewsIds, cleanId];
    }
    hasUnreadNews = latestUnreadNews != null;
    notifyListeners();

    try {
      await _saveJsonPref(StorageKeys.readNewsIds, readNewsIds);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        StorageKeys.lastSeenNews,
        DateTime.now().toUtc().toIso8601String(),
      );
      final current = _auth.currentUser;
      if (current != null && !isOffline) {
        await _db.collection('users').doc(current.uid).set(
          {
            'readNewsIds': FieldValue.arrayUnion([cleanId]),
            'updatedAt': DateTime.now().toUtc().toIso8601String(),
          },
          SetOptions(merge: true),
        ).catchError((_) {});
      }
      userProfile = {
        ...userProfile,
        'readNewsIds': readNewsIds,
      };
    } catch (_) {}
  }

  Future<void> markNewsSeen() async {
    final allIds = allNews
        .map((n) => n['id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toList();
    if (allIds.isNotEmpty) {
      readNewsIds = {...readNewsIds, ...allIds}.toList();
      await _saveJsonPref(StorageKeys.readNewsIds, readNewsIds);
      final current = _auth.currentUser;
      if (current != null && !isOffline) {
        unawaited(
          _db.collection('users').doc(current.uid).set(
            {
              'readNewsIds': FieldValue.arrayUnion(allIds),
              'updatedAt': DateTime.now().toUtc().toIso8601String(),
            },
            SetOptions(merge: true),
          ).catchError((_) {}),
        );
      }
    }
    hasUnreadNews = false;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        StorageKeys.lastSeenNews,
        DateTime.now().toUtc().toIso8601String(),
      );
    } catch (_) {}
  }

  Future<void> loadUserProfile(String userId) async {
    try {
      final snap = await _db.collection('users').doc(userId).get();
      if (snap.exists && snap.data() != null) {
        userProfile = Map<String, dynamic>.from(snap.data()!);
      } else {
        userProfile = {
          'avatar': defaultAvatar,
          'avatarType': 'icon',
          'showInLeaderboard': false,
        };
      }
      final profileExam = normalizeExamDateStr(userProfile['examDate']?.toString());
      if ((examDate == null || examDate!.isEmpty) && profileExam.isNotEmpty) {
        examDate = profileExam;
        unawaited(_saveJsonPref(StorageKeys.examConfig, {
          'examDate': examDate,
          'examDisplayMode': examDisplayMode,
        }));
      }
      final profStream = userProfile['stream']?.toString().trim() ?? '';
      if (profStream.isNotEmpty) {
        uniStreamId = resolveALStream(profStream).id;
      }
      final profDist = userProfile['district']?.toString().trim() ?? '';
      if (profDist.isNotEmpty) {
        uniDistrictId = profDist;
      }
      await _updateNewsBadge(allNews);
    } catch (e) {
      debugPrint('Profile load error: $e');
      userProfile = {
        'avatar': defaultAvatar,
        'avatarType': 'icon',
        'showInLeaderboard': false,
      };
    }
    _userProfileLoaded = true;
    notifyListeners();
    _syncWidgetsNow();
  }

  // Auth Actions
  Future<void> login(String email, String password, [bool remember = true]) async {
    await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
    final prefs = await SharedPreferences.getInstance();
    if (remember) {
      await prefs.setString(
        StorageKeys.sessionEmail,
        jsonEncode({'email': email.trim()}),
      );
    } else {
      await prefs.remove(StorageKeys.sessionEmail);
    }
    showToast('Welcome back!', type: 'success');
  }

  Future<String> getSavedEmail() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(StorageKeys.sessionEmail);
      if (saved != null && saved.isNotEmpty) {
        final decoded = jsonDecode(saved) as Map<String, dynamic>;
        return decoded['email']?.toString() ?? '';
      }
    } catch (_) {}
    return '';
  }

  Future<String?> _resolveGoogleServerClientId() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      final id = await _authChannel.invokeMethod<String>('getGoogleServerClientId');
      if (id != null && id.trim().isNotEmpty) return id.trim();
    } catch (_) {}
    return null;
  }

  String _friendlyGoogleAuthError(Object err) {
    if (err is FirebaseAuthException) {
      return err.message ?? 'Google authentication failed (${err.code}).';
    }
    final raw = err.toString();
    final lower = raw.toLowerCase();
    if (lower.contains('apiexception: 10') ||
        lower.contains('sign_in_failed') ||
        lower.contains('developer_error')) {
      return 'Google Sign-In is not configured for this build yet (SHA-1 / Web Client ID mismatch). Please sign in with Email & Password or use an official release.';
    }
    if (lower.contains('apiexception: 7') || lower.contains('network_error')) {
      return 'Network error while connecting to Google. Please check your internet connection.';
    }
    if (lower.contains('play services') ||
        lower.contains('service_missing') ||
        lower.contains('service_version_update_required')) {
      return 'Google Play Services is unavailable or needs updating on this device.';
    }
    if (lower.contains('12500') || lower.contains('sign_in_required')) {
      return 'Could not complete Google Sign-In. Please check your Google account on this device and try again.';
    }
    if (err is PlatformException) {
      return err.message?.trim().isNotEmpty == true
          ? err.message!.trim()
          : 'Google Sign-In could not be completed. Please try again.';
    }
    return 'Google Sign-In failed. Please try again or use Email & Password.';
  }

  Future<User?> signInWithGoogle() async {
    try {
      final serverClientId = await _resolveGoogleServerClientId();
      final googleSignIn = GoogleSignIn(
        scopes: const ['email', 'profile'],
        serverClientId: serverClientId,
      );
      final googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        return null;
      }
      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      final uc = await _auth.signInWithCredential(credential);
      final signedUser = uc.user;
      if (signedUser != null) {
        final uid = signedUser.uid;
        final nowIso = DateTime.now().toUtc().toIso8601String();
        final userRef = _db.collection('users').doc(uid);
        final userSnap = await userRef.get();
        if (!userSnap.exists || userSnap.data() == null) {
          final baseName =
              (signedUser.displayName ?? googleUser.displayName ?? 'Student').trim();
          final firstPart =
              baseName.split(' ').first.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
          final prefix = firstPart.isNotEmpty ? firstPart : 'Student';
          final autoNickname = '$prefix${math.Random().nextInt(1000)}';
          final photoUrl = (signedUser.photoURL ?? googleUser.photoUrl ?? '').trim();
          await userRef.set(
            {
              'avatar': photoUrl.isNotEmpty ? photoUrl : defaultAvatar,
              'avatarType': photoUrl.isNotEmpty ? 'photo' : 'icon',
              'nickname': autoNickname,
              'displayName': baseName.isNotEmpty ? baseName : autoNickname,
              'email': signedUser.email ?? googleUser.email,
              'showInLeaderboard': false,
              'emailVerified': true,
              'authProvider': 'google',
              'createdAt': nowIso,
            },
            SetOptions(merge: true),
          );
        }
        final statsRef = _db.collection('userStats').doc(uid);
        final statsSnap = await statsRef.get();
        if (!statsSnap.exists) {
          await statsRef.set(
            {
              'totalPoints': 0,
              'completedTasks': 0,
              'currentStreak': 0,
              'bestStreak': 0,
              'lastCompletedDate': null,
              'unlockedAchievements': <String>[],
              'createdAt': nowIso,
            },
            SetOptions(merge: true),
          );
        }
        await loadUserProfile(uid);
      }
      showToast('Signed in with Google!', type: 'success');
      return signedUser;
    } catch (err) {
      final lower = err.toString().toLowerCase();
      if (lower.contains('12501') || lower.contains('sign_in_canceled')) {
        return null;
      }
      throw Exception(_friendlyGoogleAuthError(err));
    }
  }

  Future<User?> signup(
    String name,
    String email,
    String password, {
    String? birthday,
    String? examDateValue,
    String? streamId,
    List<String>? subjects,
    String? districtId,
    String? avatarDataUri,
  }) async {
    final trimmedName = name.trim();
    final trimmedEmail = email.trim();
    final uc = await _auth.createUserWithEmailAndPassword(
      email: trimmedEmail,
      password: password,
    );
    await uc.user?.updateDisplayName(trimmedName);
    try {
      await uc.user?.sendEmailVerification();
    } catch (_) {}

    final firstPart =
        trimmedName.split(' ').first.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    final prefix = firstPart.isNotEmpty ? firstPart : 'Student';
    final autoNickname = '$prefix${math.Random().nextInt(1000)}';
    final uid = uc.user!.uid;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final normalizedExam = normalizeExamDateStr(examDateValue);
    final hasPhoto = avatarDataUri != null && avatarDataUri.trim().isNotEmpty;

    final userDoc = <String, dynamic>{
      'avatar': hasPhoto ? avatarDataUri.trim() : defaultAvatar,
      'avatarType': hasPhoto ? 'photo' : 'icon',
      'nickname': autoNickname,
      'displayName': trimmedName,
      'email': trimmedEmail,
      'showInLeaderboard': false,
      'emailVerified': false,
      'authProvider': 'password',
      if (birthday != null && birthday.trim().isNotEmpty) 'birthday': birthday.trim(),
      if (normalizedExam.isNotEmpty) 'examDate': normalizedExam,
      if (streamId != null && streamId.trim().isNotEmpty) 'stream': streamId.trim(),
      if (subjects != null && subjects.length == 3) 'subjects': subjects,
      if (districtId != null && districtId.trim().isNotEmpty) 'district': districtId.trim(),
      'createdAt': nowIso,
    };

    await _db.collection('users').doc(uid).set(
      userDoc,
      SetOptions(merge: true),
    );
    await _db.collection('userStats').doc(uid).set(
      {
        'totalPoints': 0,
        'completedTasks': 0,
        'currentStreak': 0,
        'bestStreak': 0,
        'lastCompletedDate': null,
        'unlockedAchievements': <String>[],
        if (normalizedExam.isNotEmpty) 'examDate': normalizedExam,
        'examDisplayMode': examDisplayMode,
        'createdAt': nowIso,
      },
      SetOptions(merge: true),
    );

    if (normalizedExam.isNotEmpty) {
      examDate = normalizedExam;
      await _saveJsonPref(StorageKeys.examConfig, {
        'examDate': normalizedExam,
        'examDisplayMode': examDisplayMode,
      });
      unawaited(NotificationService.scheduleExamAlerts(normalizedExam));
      unawaited(_refreshSmartStudyNudges());
    }
    if (streamId != null && streamId.isNotEmpty) {
      uniStreamId = resolveALStream(streamId).id;
    }
    if (districtId != null && districtId.isNotEmpty) {
      uniDistrictId = districtId;
    }
    userProfile = userDoc;
    _userProfileLoaded = true;

    await uc.user?.reload();
    user = _auth.currentUser;
    notifyListeners();
    _syncWidgetsNow();
    showToast('Account created! Check Inbox & Spam for verification link.', type: 'success');
    return uc.user;
  }

  Future<void> updateALProfile({
    String? displayName,
    String? nickname,
    String? bioOrSchool,
    String? avatar,
    String? avatarType,
    String? birthday,
    String? examDateValue,
    String? streamId,
    List<String>? subjects,
    String? districtId,
    String? targetGoal,
    String toastMessage = 'Profile updated!',
  }) async {
    final current = _auth.currentUser;
    if (current == null) return;

    final nowIso = DateTime.now().toUtc().toIso8601String();
    final patch = <String, dynamic>{
      'updatedAt': nowIso,
    };

    if (displayName != null && displayName.trim().isNotEmpty) {
      final cleanName = displayName.trim();
      await current.updateDisplayName(cleanName);
      await current.reload();
      user = _auth.currentUser;
      patch['displayName'] = cleanName;
    }
    if (nickname != null && nickname.trim().isNotEmpty) {
      patch['nickname'] = nickname.trim();
    }
    if (bioOrSchool != null) {
      patch['school'] = bioOrSchool.trim();
    }
    if (targetGoal != null) {
      patch['targetGoal'] = targetGoal.trim();
    }
    if (avatar != null && avatar.isNotEmpty) {
      patch['avatar'] = avatar;
      patch['avatarType'] = avatarType ?? (avatar.startsWith('icon:') ? 'icon' : 'photo');
    }
    if (birthday != null && birthday.trim().isNotEmpty) {
      patch['birthday'] = birthday.trim();
    }
    final normalizedExam = normalizeExamDateStr(examDateValue);
    if (examDateValue != null && normalizedExam.isNotEmpty) {
      patch['examDate'] = normalizedExam;
      examDate = normalizedExam;
      await _saveJsonPref(StorageKeys.examConfig, {
        'examDate': normalizedExam,
        'examDisplayMode': examDisplayMode,
      });
      unawaited(NotificationService.scheduleExamAlerts(normalizedExam));
      unawaited(_refreshSmartStudyNudges());
    }
    if (streamId != null && streamId.trim().isNotEmpty) {
      final resolved = resolveALStream(streamId).id;
      patch['stream'] = resolved;
      uniStreamId = resolved;
    }
    if (subjects != null && subjects.length == 3) {
      patch['subjects'] = subjects;
    }
    if (districtId != null && districtId.trim().isNotEmpty) {
      patch['district'] = districtId.trim();
      uniDistrictId = districtId.trim();
    }

    final mirrorKeys = ['nickname', 'avatar', 'avatarType', 'examDate', 'showInLeaderboard'];
    final statsMirror = <String, dynamic>{
      for (final k in mirrorKeys)
        if (patch.containsKey(k)) k: patch[k],
      if (normalizedExam.isNotEmpty) 'examDisplayMode': examDisplayMode,
    };

    userProfile = {...userProfile, ...patch};
    if (statsMirror.isNotEmpty) {
      userStats = {...userStats, ...statsMirror};
      await _saveJsonPref(StorageKeys.statsCache, userStats);
    }
    notifyListeners();
    _syncWidgetsNow();

    if (!isOffline) {
      final batch = _db.batch();
      batch.set(
        _db.collection('users').doc(current.uid),
        patch,
        SetOptions(merge: true),
      );
      if (statsMirror.isNotEmpty) {
        batch.set(
          _db.collection('userStats').doc(current.uid),
          {...statsMirror, 'updatedAt': nowIso},
          SetOptions(merge: true),
        );
      }
      await batch.commit();
    }
    await _saveJsonPref(StorageKeys.uniConfig, {
      'streamId': uniStreamId,
      'districtId': uniDistrictId,
      'zScore': uniZScore,
    });
    showToast(toastMessage, type: 'success');
  }

  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
    showToast('Reset link sent! Check inbox + spam.', type: 'success');
  }

  Future<void> resendVerification() async {
    final current = _auth.currentUser;
    if (current == null) {
      showToast('Please login first', type: 'error');
      return;
    }
    try {
      await current.sendEmailVerification();
      showToast('Verification email sent!', type: 'success');
    } on FirebaseAuthException catch (err) {
      if (err.code == 'too-many-requests') {
        showToast('Too many requests. Try again later.', type: 'error');
      } else {
        showToast('Error: ${err.message ?? err.code}', type: 'error');
      }
    } catch (err) {
      showToast('Error: $err', type: 'error');
    }
  }

  Future<void> refreshUser() async {
    if (_auth.currentUser == null) return;
    await _auth.currentUser!.reload();
    user = _auth.currentUser;
    notifyListeners();
    await loadUserProfile(_auth.currentUser!.uid);
  }

  Future<void> logout() async {
    await _auth.signOut();
    showToast('Logged out successfully.', type: 'info');
  }

  // Tasks Actions (Offline-First + Reminders)
  Future<bool> addTask({
    required String title,
    String? className,
    String? deadline,
    String? reminderAt,
    List<Map<String, dynamic>> subtasks = const [],
    String notes = '',
  }) async {
    final current = _auth.currentUser;
    if (current == null) {
      showToast('Please login first!', type: 'error');
      return false;
    }
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) {
      showToast('Please enter a task!', type: 'error');
      return false;
    }

    final sanitizedSubtasks = subtasks
        .where((s) => s['text'] is String && (s['text'] as String).trim().isNotEmpty)
        .map((s) => {'text': (s['text'] as String).trim(), 'done': s['done'] == true})
        .toList();

    final payload = <String, dynamic>{
      'title': cleanTitle,
      'category': 'Study',
      'priority': 'medium',
      'className': (className != null && className.isNotEmpty) ? className : null,
      'deadline': (deadline != null && deadline.isNotEmpty) ? deadline : null,
      'deadlineTime': null,
      'reminderAt': (reminderAt != null && reminderAt.isNotEmpty) ? reminderAt : null,
      'notes': notes.trim(),
      'subtasks': sanitizedSubtasks,
      'userId': current.uid,
      'userEmail': current.email,
      'completed': false,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    };

    // Generate the canonical Firestore document ID upfront so local cache,
    // offline queue, reminders, and Firestore always share one deterministic ID.
    final canonicalDocRef = _db.collection('tasks').doc();
    final taskId = canonicalDocRef.id;

    Future<bool> saveOffline() async {
      final localTask = <String, dynamic>{
        'id': taskId,
        ...payload,
        '_pendingSync': true,
      };
      allTasks = _deduplicateTasks([localTask, ...allTasks]);
      await _saveJsonPref(StorageKeys.tasksCache, allTasks);
      await _enqueueOfflineAction({
        'type': 'ADD_TASK',
        'taskId': taskId,
        'payload': payload,
      });
      await NotificationService.scheduleTaskReminders(
        localTask,
        null,
        reminderAt != null && reminderAt.isNotEmpty,
      );
      notifyListeners();
      await syncTasksToHomeWidget();
      showToast('Task saved offline. Will sync automatically.', type: 'task-added');
      return true;
    }

    if (isOffline) return await saveOffline();

    try {
      await canonicalDocRef.set(payload);
      final addedTask = <String, dynamic>{'id': taskId, ...payload};
      allTasks = _deduplicateTasks([addedTask, ...allTasks]);
      await _saveJsonPref(StorageKeys.tasksCache, allTasks);
      notifyListeners();
      await NotificationService.scheduleTaskReminders(
        addedTask,
        null,
        reminderAt != null && reminderAt.isNotEmpty,
      );
      await syncTasksToHomeWidget();
      showToast('Task added to your study plan!', type: 'task-added');
      return true;
    } catch (err) {
      if (_isNetworkFailure(err)) return await saveOffline();
      showToast('Error: $err', type: 'error');
      return false;
    }
  }

  Future<void> updateTask(
    String taskId, {
    required String title,
    String? className,
    String? deadline,
    String? reminderAt,
    String notes = '',
    List<Map<String, dynamic>> subtasks = const [],
  }) async {
    final sanitizedSubtasks = subtasks
        .where((s) => s['text'] is String && (s['text'] as String).trim().isNotEmpty)
        .map((s) => {'text': (s['text'] as String).trim(), 'done': s['done'] == true})
        .toList();

    final patch = <String, dynamic>{
      'title': title.trim(),
      'className': (className != null && className.isNotEmpty) ? className : null,
      'deadline': (deadline != null && deadline.isNotEmpty) ? deadline : null,
      'deadlineTime': null,
      'reminderAt': (reminderAt != null && reminderAt.isNotEmpty) ? reminderAt : null,
      'notes': notes.trim(),
      'subtasks': sanitizedSubtasks,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    };

    final existingIdx = allTasks.indexWhere((t) => t['id'] == taskId);
    final existing = existingIdx != -1 ? allTasks[existingIdx] : null;

    Future<void> saveOffline() async {
      allTasks = allTasks
          .map((t) => t['id'] == taskId ? {...t, ...patch, '_pendingSync': true} : t)
          .toList();
      await _saveJsonPref(StorageKeys.tasksCache, allTasks);
      await _enqueueOfflineAction({
        'type': 'UPDATE_TASK',
        'taskId': taskId,
        'payload': patch,
      });
      await NotificationService.scheduleTaskReminders(
        {...?existing, 'id': taskId, ...patch},
        null,
        reminderAt != null && reminderAt.isNotEmpty,
      );
      notifyListeners();
      await syncTasksToHomeWidget();
      showToast('Updated offline. Will sync when online.', type: 'info');
    }

    _clearPendingTaskDebounce(taskId);

    if (isOffline || taskId.startsWith('local_')) {
      await saveOffline();
      return;
    }

    try {
      final fullPayload = <String, dynamic>{
        ...?existing,
        ...patch,
        if (user?.uid != null) 'userId': user!.uid,
        if (user?.email != null) 'userEmail': user!.email,
      };
      await _db.collection('tasks').doc(taskId).set(
            fullPayload,
            SetOptions(merge: true),
          );
      _lastSyncedTaskPayloadHashes[taskId] = _taskSyncHash(fullPayload);
      allTasks = _deduplicateTasks(
        allTasks.map((t) => t['id'] == taskId ? {...t, ...patch} : t).toList(),
      );
      await _saveJsonPref(StorageKeys.tasksCache, allTasks);
      notifyListeners();
      await syncTasksToHomeWidget();
      await NotificationService.scheduleTaskReminders(
        {...?existing, 'id': taskId, ...patch},
        null,
        reminderAt != null && reminderAt.isNotEmpty,
      );
      showToast('Task updated!', type: 'success');
    } catch (err) {
      if (_isNetworkFailure(err)) {
        await saveOffline();
      } else {
        rethrow;
      }
    }
  }

  String _taskSyncHash(Map<String, dynamic> taskData) {
    final normalized = <String, dynamic>{};
    final keys = taskData.keys.toList()..sort();
    for (final k in keys) {
      if (k == 'updatedAt' || k == '_pendingSync') continue;
      normalized[k] = taskData[k];
    }
    return jsonEncode(normalized);
  }

  void _clearPendingTaskDebounce(String taskId) {
    _taskWriteDebounceTimers.remove(taskId)?.cancel();
    _pendingDebouncedTaskPatches.remove(taskId);
  }

  void _scheduleDebouncedTaskSync(String taskId, Map<String, dynamic> payload) {
    _pendingDebouncedTaskPatches[taskId] = payload;
    _taskWriteDebounceTimers.remove(taskId)?.cancel();
    _taskWriteDebounceTimers[taskId] = Timer(
      const Duration(seconds: 2),
      () => unawaited(_flushSingleDebouncedTask(taskId)),
    );
  }

  Future<void> _flushSingleDebouncedTask(String taskId) async {
    _taskWriteDebounceTimers.remove(taskId)?.cancel();
    final payload = _pendingDebouncedTaskPatches.remove(taskId);
    if (payload == null) return;

    final hash = _taskSyncHash(payload);
    if (_lastSyncedTaskPayloadHashes[taskId] == hash) return;

    if (isOffline || taskId.startsWith('local_')) {
      await _enqueueOfflineAction({
        'type': 'UPDATE_TASK',
        'taskId': taskId,
        'payload': {
          'subtasks': payload['subtasks'],
          'updatedAt': payload['updatedAt'],
        },
      });
      return;
    }

    try {
      await _db
          .collection('tasks')
          .doc(taskId)
          .set(payload, SetOptions(merge: true));
      _lastSyncedTaskPayloadHashes[taskId] = hash;
    } catch (e) {
      if (_isNetworkFailure(e)) {
        isOffline = true;
        await _enqueueOfflineAction({
          'type': 'UPDATE_TASK',
          'taskId': taskId,
          'payload': {
            'subtasks': payload['subtasks'],
            'updatedAt': payload['updatedAt'],
          },
        });
        if (!_isDisposed) notifyListeners();
      }
    }
  }

  Future<void> _flushDebouncedTaskWrites() async {
    final pendingIds = _pendingDebouncedTaskPatches.keys.toList();
    if (pendingIds.isEmpty) return;
    await Future.wait(pendingIds.map(_flushSingleDebouncedTask));
  }

  Future<void> _pruneExpiredCompletedTasks(String uid) async {
    if (_pruningExpiredTasks || _isDeletingAccount || _isDisposed || isOffline) {
      return;
    }
    if (_auth.currentUser?.uid != uid) return;

    final now = DateTime.now();
    final expired = allTasks
        .where(
          (t) =>
              t['_pendingSync'] != true &&
              isCompletedTaskExpired(t, now),
        )
        .take(400)
        .toList();
    if (expired.isEmpty) return;

    _pruningExpiredTasks = true;
    try {
      final expiredIds = <String>{};
      final nextBySubject = Map<String, int>.from(archivedCompletedBySubject);
      for (final task in expired) {
        final id = task['id']?.toString() ?? '';
        if (id.isEmpty) continue;
        expiredIds.add(id);
        _clearPendingTaskDebounce(id);
        _lastSyncedTaskPayloadHashes.remove(id);
        final rawSubj = task['className']?.toString().trim() ?? '';
        final subjKey = rawSubj.isNotEmpty ? rawSubj : 'General Study';
        nextBySubject[subjKey] = (nextBySubject[subjKey] ?? 0) + 1;
      }
      if (expiredIds.isEmpty) return;

      final addedCount = expiredIds.length;
      final nextArchivedTotal = archivedCompletedCount + addedCount;
      final nowIso = DateTime.now().toUtc().toIso8601String();

      final batch = _db.batch();
      for (final id in expiredIds) {
        if (!id.startsWith('local_')) {
          batch.delete(_db.collection('tasks').doc(id));
        }
      }
      final archiveStatsPatch = <String, dynamic>{
        'archivedCompletedCount': FieldValue.increment(addedCount),
        'archivedCompletedBySubject': nextBySubject,
        'updatedAt': nowIso,
      };
      batch.set(
        _db.collection('userStats').doc(uid),
        archiveStatsPatch,
        SetOptions(merge: true),
      );
      batch.set(
        _db.collection('users').doc(uid),
        archiveStatsPatch,
        SetOptions(merge: true),
      );

      await batch.commit();

      archivedCompletedCount = nextArchivedTotal;
      archivedCompletedBySubject = nextBySubject;
      allTasks = allTasks
          .where((t) => !expiredIds.contains(t['id']?.toString() ?? ''))
          .toList();
      userStats = {
        ...userStats,
        'archivedCompletedCount': nextArchivedTotal,
        'archivedCompletedBySubject': nextBySubject,
      };
      userProfile = {
        ...userProfile,
        'archivedCompletedCount': nextArchivedTotal,
        'archivedCompletedBySubject': nextBySubject,
      };
      await _saveJsonPref(StorageKeys.tasksCache, allTasks);
      await _saveJsonPref(StorageKeys.statsCache, userStats);
      if (!_isDisposed) {
        notifyListeners();
        _syncWidgetsNow();
      }
    } catch (e) {
      debugPrint('Prune expired tasks skipped: $e');
    } finally {
      _pruningExpiredTasks = false;
    }
  }

  Future<void> toggleTaskSubtask(String taskId, int subtaskIndex) async {
    final idx = allTasks.indexWhere((t) => t['id'] == taskId);
    if (idx == -1) return;
    final task = allTasks[idx];
    final rawSubtasks = (task['subtasks'] as List?) ?? [];
    if (subtaskIndex < 0 || subtaskIndex >= rawSubtasks.length) return;

    final seedPayload = <String, dynamic>{
      ...task,
      if (user?.uid != null) 'userId': user!.uid,
      if (user?.email != null) 'userEmail': user!.email,
    };
    _lastSyncedTaskPayloadHashes.putIfAbsent(
      taskId,
      () => _taskSyncHash(seedPayload),
    );

    final updatedSubtasks = rawSubtasks.asMap().entries.map((entry) {
      final map = Map<String, dynamic>.from(entry.value as Map);
      if (entry.key == subtaskIndex) {
        map['done'] = !(map['done'] == true);
      }
      return map;
    }).toList();

    final nowIso = DateTime.now().toUtc().toIso8601String();
    final updatedTask = {
      ...task,
      'subtasks': updatedSubtasks,
      'updatedAt': nowIso,
      if (isOffline || taskId.startsWith('local_')) '_pendingSync': true,
    };

    allTasks = [
      for (int i = 0; i < allTasks.length; i++)
        i == idx ? updatedTask : allTasks[i],
    ];
    await _saveJsonPref(StorageKeys.tasksCache, allTasks);
    notifyListeners();
    await syncTasksToHomeWidget();

    final fullPayload = <String, dynamic>{
      ...task,
      'subtasks': updatedSubtasks,
      'updatedAt': nowIso,
      if (user?.uid != null) 'userId': user!.uid,
      if (user?.email != null) 'userEmail': user!.email,
    };

    if (isOffline || taskId.startsWith('local_')) {
      _clearPendingTaskDebounce(taskId);
      await _enqueueOfflineAction({
        'type': 'UPDATE_TASK',
        'taskId': taskId,
        'payload': {
          'subtasks': updatedSubtasks,
          'updatedAt': nowIso,
        },
      });
      return;
    }

    _scheduleDebouncedTaskSync(taskId, fullPayload);
  }

  void deleteTask(String taskId) {
    showConfirm(
      ConfirmOptions(
        title: 'Delete Task?',
        message: 'This task will be permanently deleted.',
        icon: 'delete-outline',
        confirmText: 'Delete',
        danger: true,
        onConfirm: () async {
          _clearPendingTaskDebounce(taskId);
          _lastSyncedTaskPayloadHashes.remove(taskId);
          await NotificationService.cancelTaskReminders(taskId);
          Future<void> removeLocally() async {
            allTasks = allTasks.where((t) => t['id'] != taskId).toList();
            await _saveJsonPref(StorageKeys.tasksCache, allTasks);
            await _enqueueOfflineAction({'type': 'DELETE_TASK', 'taskId': taskId});
            notifyListeners();
            await syncTasksToHomeWidget();
            showToast('Task deleted offline. Will sync when online.', type: 'task-deleted');
          }

          if (isOffline || taskId.startsWith('local_')) {
            await removeLocally();
            return;
          }

          try {
            await _db.collection('tasks').doc(taskId).delete();
            allTasks = allTasks.where((t) => t['id'] != taskId).toList();
            await _saveJsonPref(StorageKeys.tasksCache, allTasks);
            notifyListeners();
            await syncTasksToHomeWidget();
            showToast('Task deleted from your study plan.', type: 'task-deleted');
          } catch (err) {
            if (_isNetworkFailure(err)) {
              await removeLocally();
            } else {
              showToast('Error: $err', type: 'error');
            }
          }
        },
      ),
    );
  }

  ({
    String today,
    int newStreak,
    int newBest,
    int streakBonus,
    int totalAddedPoints,
    List<String> currentUnlocked,
    List<String> newlyUnlocked,
  }) _computeCompleteStats(int taskPoints, Map<String, dynamic> currentStats) {
    final today = getTodayStr();
    final lastDate = currentStats['lastCompletedDate']?.toString();
    int newStreak = (currentStats['currentStreak'] as num?)?.toInt() ?? 0;
    final yesterdayStr = getDateStrFromDate(
      DateTime.now().subtract(const Duration(days: 1)),
    );

    bool isFirstToday = false;
    if (lastDate == today) {
      isFirstToday = false;
    } else if (lastDate == yesterdayStr) {
      newStreak += 1;
      isFirstToday = true;
    } else {
      newStreak = 1;
      isFirstToday = true;
    }

    final streakBonus = isFirstToday ? getDailyStreakBonus(newStreak) : 0;
    final totalAddedPoints = taskPoints + streakBonus;
    final newBest =
        math.max((currentStats['bestStreak'] as num?)?.toInt() ?? 0, newStreak);
    final currentUnlocked = ((currentStats['unlockedAchievements'] as List?) ?? [])
        .map((e) => e.toString())
        .toList();

    final statsCheck = AchievementStatsCheck(
      completedTasks: ((currentStats['completedTasks'] as num?)?.toInt() ?? 0) + 1,
      points: ((currentStats['totalPoints'] as num?)?.toInt() ?? 0) + totalAddedPoints,
      bestStreak: newBest,
    );

    final newlyUnlocked = <String>[];
    for (final a in achievements) {
      if (!currentUnlocked.contains(a.id) && a.check(statsCheck)) {
        currentUnlocked.add(a.id);
        newlyUnlocked.add(a.name);
      }
    }

    return (
      today: today,
      newStreak: newStreak,
      newBest: newBest,
      streakBonus: streakBonus,
      totalAddedPoints: totalAddedPoints,
      currentUnlocked: currentUnlocked,
      newlyUnlocked: newlyUnlocked,
    );
  }

  Future<void> toggleTask(String taskId, bool currentStatus) async {
    if (_processingTasks.contains(taskId)) return;
    _processingTasks.add(taskId);
    _clearPendingTaskDebounce(taskId);
    try {
      final idx = allTasks.indexWhere((t) => t['id'] == taskId);
      final current = _auth.currentUser;
      if (idx == -1 || current == null) return;
      final task = allTasks[idx];
      final statsNow = Map<String, dynamic>.from(userStats);

      if (currentStatus) {
        final pts = (task['earnedPoints'] as num?)?.toInt() ?? 0;
        final newCompleted =
            math.max(0, ((statsNow['completedTasks'] as num?)?.toInt() ?? 0) - 1);
        final newPoints =
            math.max(0, ((statsNow['totalPoints'] as num?)?.toInt() ?? 0) - pts);
        final tempStats = {
          'completedTasks': newCompleted,
          'totalPoints': newPoints,
          'bestStreak': (statsNow['bestStreak'] as num?)?.toInt() ?? 0,
          'unlockedAchievements': statsNow['unlockedAchievements'] ?? [],
        };
        final validAchievements = recalcAchievementsFromStats(tempStats);
        final taskPatch = <String, dynamic>{'completed': false, 'earnedPoints': 0};

        Future<void> applyOfflineReopen() async {
          allTasks = allTasks
              .map((t) => t['id'] == taskId ? {...t, ...taskPatch, '_pendingSync': true} : t)
              .toList();
          final updatedStats = {
            ...statsNow,
            'totalPoints': newPoints,
            'completedTasks': newCompleted,
            'unlockedAchievements': validAchievements,
          };
          userStats = updatedStats;
          totalEarnedPoints = newPoints;
          unlockedAchievements = validAchievements;
          await _saveJsonPref(StorageKeys.tasksCache, allTasks);
          await _saveJsonPref(StorageKeys.statsCache, updatedStats);
          await _enqueueOfflineAction({
            'type': 'TOGGLE_TASK',
            'taskId': taskId,
            'taskPatch': taskPatch,
            'statsDelta': {
              'pointsDelta': -pts,
              'completedDelta': -1,
              'currentStreak': statsNow['currentStreak'] ?? 0,
              'bestStreak': statsNow['bestStreak'] ?? 0,
              'lastCompletedDate': statsNow['lastCompletedDate'],
              'unlockedAchievements': validAchievements,
            },
          });
          await NotificationService.scheduleTaskReminders({...task, ...taskPatch});
          notifyListeners();
          await syncTasksToHomeWidget();
          showToast('Task reopened offline.', type: 'info');
        }

        if (isOffline || taskId.startsWith('local_')) {
          await applyOfflineReopen();
          return;
        }

        try {
          allTasks = allTasks
              .map((t) => t['id'] == taskId ? {...t, ...taskPatch} : t)
              .toList();
          if (statsNow['totalPoints'] != null) {
            userStats = {
              ...statsNow,
              'totalPoints': newPoints,
              'completedTasks': newCompleted,
              'unlockedAchievements': validAchievements,
            };
            totalEarnedPoints = newPoints;
            unlockedAchievements = validAchievements;
            await _saveJsonPref(StorageKeys.statsCache, userStats);
          }
          await _saveJsonPref(StorageKeys.tasksCache, allTasks);
          notifyListeners();
          await syncTasksToHomeWidget();

          final batch = _db.batch();
          batch.set(
            _db.collection('tasks').doc(taskId),
            {
              ...task,
              ...taskPatch,
              'userId': current.uid,
              'userEmail': current.email,
            },
            SetOptions(merge: true),
          );
          if (statsNow['totalPoints'] != null) {
            batch.set(
              _db.collection('userStats').doc(current.uid),
              {
                'totalPoints': newPoints,
                'completedTasks': newCompleted,
                'unlockedAchievements': validAchievements,
                'updatedAt': DateTime.now().toUtc().toIso8601String(),
              },
              SetOptions(merge: true),
            );
          }
          await batch.commit();
          await NotificationService.scheduleTaskReminders({...task, ...taskPatch});
          showToast('Task reopened.', type: 'info');
        } catch (err) {
          if (_isNetworkFailure(err)) {
            await applyOfflineReopen();
          } else {
            rethrow;
          }
        }
      } else {
        await NotificationService.cancelTaskReminders(taskId);
        final ptsInfo = calculatePoints(task['deadline']?.toString());
        final res = _computeCompleteStats(ptsInfo.points, statsNow);

        final completedAt = DateTime.now().toUtc().toIso8601String();
        final nextTreeHealth = math.min(100, treeHealth + 25);
        final taskPatch = <String, dynamic>{
          'completed': true,
          'earnedPoints': res.totalAddedPoints,
          'completedAt': completedAt,
        };

        final msg = res.streakBonus > 0
            ? '+${ptsInfo.points} pts (${ptsInfo.label}) + ${res.streakBonus} streak bonus!'
            : '+${res.totalAddedPoints} pts (${ptsInfo.label})';

        Future<void> applyTreeBoostLocal() async {
          lastStudyActivityAt = completedAt;
          treeHealth = nextTreeHealth;
          treePulseKey += 1;
          await _saveJsonPref(StorageKeys.treeState, {
            'treeHealth': nextTreeHealth,
            'lastStudyActivityAt': completedAt,
          });
        }

        Future<void> applyOfflineComplete() async {
          final newTotal = ((statsNow['totalPoints'] as num?)?.toInt() ?? 0) + res.totalAddedPoints;
          final newComp = ((statsNow['completedTasks'] as num?)?.toInt() ?? 0) + 1;
          allTasks = allTasks
              .map((t) => t['id'] == taskId ? {...t, ...taskPatch, '_pendingSync': true} : t)
              .toList();
          final updatedStats = {
            ...statsNow,
            'totalPoints': newTotal,
            'completedTasks': newComp,
            'currentStreak': res.newStreak,
            'bestStreak': res.newBest,
            'lastCompletedDate': res.today,
            'unlockedAchievements': res.currentUnlocked,
            'lastStudyActivityAt': completedAt,
            'treeHealth': nextTreeHealth,
          };
          userStats = updatedStats;
          totalEarnedPoints = newTotal;
          unlockedAchievements = res.currentUnlocked;
          await applyTreeBoostLocal();
          await _saveJsonPref(StorageKeys.tasksCache, allTasks);
          await _saveJsonPref(StorageKeys.statsCache, updatedStats);
          await _enqueueOfflineAction({
            'type': 'TOGGLE_TASK',
            'taskId': taskId,
            'taskPatch': taskPatch,
            'statsDelta': {
              'pointsDelta': res.totalAddedPoints,
              'completedDelta': 1,
              'currentStreak': res.newStreak,
              'bestStreak': res.newBest,
              'lastCompletedDate': res.today,
              'unlockedAchievements': res.currentUnlocked,
              'lastStudyActivityAt': completedAt,
              'treeHealth': nextTreeHealth,
            },
          });
          notifyListeners();
          await syncTasksToHomeWidget();
          unawaited(_refreshSmartStudyNudges(markActivityCompleted: true));
          showToast('$msg (Saved offline)', type: 'task-completed');
        }

        if (isOffline || taskId.startsWith('local_')) {
          await applyOfflineComplete();
          return;
        }

        try {
          final newTotal = ((statsNow['totalPoints'] as num?)?.toInt() ?? 0) + res.totalAddedPoints;
          final newComp = ((statsNow['completedTasks'] as num?)?.toInt() ?? 0) + 1;
          allTasks = allTasks
              .map((t) => t['id'] == taskId ? {...t, ...taskPatch} : t)
              .toList();
          userStats = {
            ...statsNow,
            'totalPoints': newTotal,
            'completedTasks': newComp,
            'currentStreak': res.newStreak,
            'bestStreak': res.newBest,
            'lastCompletedDate': res.today,
            'unlockedAchievements': res.currentUnlocked,
            'lastStudyActivityAt': completedAt,
            'treeHealth': nextTreeHealth,
          };
          totalEarnedPoints = newTotal;
          unlockedAchievements = res.currentUnlocked;
          await applyTreeBoostLocal();
          await _saveJsonPref(StorageKeys.tasksCache, allTasks);
          await _saveJsonPref(StorageKeys.statsCache, userStats);
          notifyListeners();
          await syncTasksToHomeWidget();
          unawaited(_refreshSmartStudyNudges(markActivityCompleted: true));
          final batch = _db.batch();
          batch.set(
            _db.collection('tasks').doc(taskId),
            {
              ...task,
              ...taskPatch,
              'userId': current.uid,
              'userEmail': current.email,
            },
            SetOptions(merge: true),
          );
          batch.set(
            _db.collection('userStats').doc(current.uid),
            {
              'totalPoints': FieldValue.increment(res.totalAddedPoints),
              'completedTasks': FieldValue.increment(1),
              'currentStreak': res.newStreak,
              'bestStreak': res.newBest,
              'lastCompletedDate': res.today,
              'unlockedAchievements': res.currentUnlocked,
              'lastStudyActivityAt': completedAt,
              'treeHealth': nextTreeHealth,
              'updatedAt': completedAt,
            },
            SetOptions(merge: true),
          );
          await batch.commit();
          if (res.newlyUnlocked.isNotEmpty) {
            showToast('Achievement Unlocked: ${res.newlyUnlocked.first}!',
                type: 'achievement');
          } else {
            showToast(msg, type: 'task-completed');
          }
        } catch (err) {
          if (_isNetworkFailure(err)) {
            await applyOfflineComplete();
          } else {
            rethrow;
          }
        }
      }
    } catch (err) {
      showToast('Error: $err', type: 'error');
    } finally {
      _processingTasks.remove(taskId);
    }
  }

  Future<void> _runCompletedTasksRecoveryMigration(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final migrationKey = 'migrated_v225_restore_completed_$uid';
      if (prefs.getBool(migrationKey) == true) return;

      final restored = <Map<String, dynamic>>[];
      final existingIds = allTasks.map((t) => t['id']?.toString()).toSet();

      // 1. Check local cache / legacy cleared keys for any completed tasks marked cleared/archived
      for (final legacyKey in const ['studyPlannerClearedTasks', 'studyPlannerArchivedTasks']) {
        final raw = prefs.getString(legacyKey);
        if (raw != null && raw.isNotEmpty) {
          try {
            final decoded = jsonDecode(raw);
            if (decoded is List) {
              for (final item in decoded) {
                if (item is Map) {
                  final map = Map<String, dynamic>.from(item);
                  if (map['completed'] == true || map['isCompleted'] == true) {
                    map['completed'] = true;
                    map['isCompleted'] = true;
                    map['isCleared'] = false;
                    map['cleared'] = false;
                    map['isArchived'] = false;
                    map['archived'] = false;
                    map['deleted'] = false;
                    final id = map['id']?.toString() ?? '';
                    if (id.isNotEmpty && !existingIds.contains(id)) {
                      restored.add(map);
                      existingIds.add(id);
                    }
                  }
                }
              }
            }
          } catch (_) {}
        }
      }

      // 2. Restore any in-place soft-deleted / cleared / archived completed tasks in Firestore & check legacy subcollections
      if (!isOffline) {
        try {
          final snap = await _db
              .collection('tasks')
              .where('userId', isEqualTo: uid)
              .get();
          final batch = _db.batch();
          int updates = 0;
          for (final doc in snap.docs) {
            final d = doc.data();
            final isDone = d['completed'] == true || d['isCompleted'] == true;
            final hiddenFlag = d['isCleared'] == true ||
                d['cleared'] == true ||
                d['isArchived'] == true ||
                d['archived'] == true ||
                d['deleted'] == true ||
                d['isDeleted'] == true;
            if (isDone && hiddenFlag) {
              batch.update(doc.reference, {
                'completed': true,
                'isCompleted': true,
                'isCleared': false,
                'cleared': false,
                'isArchived': false,
                'archived': false,
                'deleted': false,
                'isDeleted': false,
              });
              updates++;
            }
          }
          for (final subCol in const ['archivedTasks', 'clearedTasks', 'completedTasks']) {
            QuerySnapshot<Map<String, dynamic>>? subSnap;
            try {
              subSnap = await _db
                  .collection('users')
                  .doc(uid)
                  .collection(subCol)
                  .get();
            } catch (_) {}
            if (subSnap != null && subSnap.docs.isNotEmpty) {
              for (final doc in subSnap.docs) {
                final data = Map<String, dynamic>.from(doc.data());
                if (!existingIds.contains(doc.id)) {
                  data['userId'] = uid;
                  data['completed'] = true;
                  data['isCompleted'] = true;
                  data['isCleared'] = false;
                  data['cleared'] = false;
                  data['isArchived'] = false;
                  data['archived'] = false;
                  data['deleted'] = false;
                  batch.set(_db.collection('tasks').doc(doc.id), data, SetOptions(merge: true));
                  restored.add({'id': doc.id, ...data});
                  existingIds.add(doc.id);
                  updates++;
                }
              }
            }
          }
          if (updates > 0) {
            await batch.commit();
          }
        } catch (_) {}
      }

      if (restored.isNotEmpty) {
        allTasks = [...allTasks, ...restored];
        await _saveJsonPref(StorageKeys.tasksCache, allTasks);
        notifyListeners();
        _syncWidgetsNow();
        showToast('Restored ${restored.length} completed task(s).', type: 'success');
      }

      await prefs.setBool(migrationKey, true);
    } catch (_) {}
  }

  // Classes Actions
  Future<void> addClass(String name) async {
    final current = _auth.currentUser;
    if (current == null) return;
    final clean = name.trim();
    if (clean.isEmpty) return;
    if (allClasses.any(
        (c) => (c['name']?.toString() ?? '').toLowerCase() == clean.toLowerCase())) {
      throw Exception('This class already exists!');
    }
    final payload = <String, dynamic>{
      'name': clean,
      'userId': current.uid,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    };

    Future<void> addOffline() async {
      final tempId = 'local_cls_${DateTime.now().millisecondsSinceEpoch}';
      final updated = [...allClasses, {'id': tempId, ...payload}];
      updated.sort(
          (a, b) => (a['name']?.toString() ?? '').compareTo(b['name']?.toString() ?? ''));
      allClasses = updated;
      await _saveJsonPref(StorageKeys.classesCache, updated);
      await _enqueueOfflineAction({'type': 'ADD_CLASS', 'payload': payload});
      notifyListeners();
      showToast('Class saved offline.', type: 'info');
    }

    if (isOffline) {
      await addOffline();
      return;
    }

    try {
      await _db.collection('classes').add(payload);
      showToast('Class added!', type: 'success');
    } catch (err) {
      if (_isNetworkFailure(err)) {
        await addOffline();
      } else {
        rethrow;
      }
    }
  }

  Future<void> deleteClassNow(String classId) async {
    Future<void> removeOffline() async {
      allClasses = allClasses.where((c) => c['id'] != classId).toList();
      await _saveJsonPref(StorageKeys.classesCache, allClasses);
      await _enqueueOfflineAction({'type': 'DELETE_CLASS', 'classId': classId});
      notifyListeners();
      showToast('Class deleted offline.', type: 'info');
    }

    if (isOffline || classId.startsWith('local_')) {
      await removeOffline();
      return;
    }

    try {
      await _db.collection('classes').doc(classId).delete();
      allClasses = allClasses.where((c) => c['id'] != classId).toList();
      await _saveJsonPref(StorageKeys.classesCache, allClasses);
      notifyListeners();
      showToast('Class deleted.', type: 'info');
    } catch (err) {
      if (_isNetworkFailure(err)) {
        await removeOffline();
      } else {
        showToast('Error: $err', type: 'error');
      }
    }
  }

  void deleteClass(String classId) {
    final idx = allClasses.indexWhere((c) => c['id'] == classId);
    if (idx == -1) return;
    final cls = allClasses[idx];
    showConfirm(
      ConfirmOptions(
        title: 'Delete Class?',
        message: 'Delete "${cls['name']}"? Tasks will not be deleted.',
        icon: 'delete-outline',
        confirmText: 'Delete',
        danger: true,
        onConfirm: () => deleteClassNow(classId),
      ),
    );
  }

  // Profile Actions
  Future<void> updateDisplayName(String newName) async {
    final current = _auth.currentUser;
    if (current == null) return;
    await current.updateDisplayName(newName.trim());
    await current.reload();
    user = _auth.currentUser;
    notifyListeners();
    showToast('Display name updated!', type: 'success');
  }

  Future<void> updateNickname(String newNick) async {
    final current = _auth.currentUser;
    if (current == null) return;
    final clean = newNick.trim();
    if (clean.isEmpty ||
        clean == (userProfile['nickname']?.toString().trim() ?? '')) {
      return;
    }
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final patch = {
      'nickname': clean,
      'updatedAt': nowIso,
    };
    final batch = _db.batch();
    batch.set(
      _db.collection('users').doc(current.uid),
      patch,
      SetOptions(merge: true),
    );
    batch.set(
      _db.collection('userStats').doc(current.uid),
      patch,
      SetOptions(merge: true),
    );
    await batch.commit();
    userProfile = {...userProfile, 'nickname': clean};
    userStats = {...userStats, 'nickname': clean};
    await _saveJsonPref(StorageKeys.statsCache, userStats);
    notifyListeners();
    showToast('Nickname updated!', type: 'success');
  }

  Future<void> updateAvatar(String avatar, [String avatarType = 'icon']) async {
    final current = _auth.currentUser;
    if (current == null) return;
    if (avatar == userProfile['avatar']?.toString() &&
        avatarType == (userProfile['avatarType']?.toString() ?? 'icon')) {
      return;
    }
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final patch = {
      'avatar': avatar,
      'avatarType': avatarType,
      'updatedAt': nowIso,
    };
    final batch = _db.batch();
    batch.set(
      _db.collection('users').doc(current.uid),
      patch,
      SetOptions(merge: true),
    );
    batch.set(
      _db.collection('userStats').doc(current.uid),
      patch,
      SetOptions(merge: true),
    );
    await batch.commit();
    userProfile = {...userProfile, 'avatar': avatar, 'avatarType': avatarType};
    userStats = {...userStats, 'avatar': avatar, 'avatarType': avatarType};
    await _saveJsonPref(StorageKeys.statsCache, userStats);
    notifyListeners();
    showToast(
      avatarType == 'photo' ? 'Profile photo updated!' : 'Avatar icon updated!',
      type: 'success',
    );
  }

  Future<void> toggleLeaderboardVisibility() async {
    final current = _auth.currentUser;
    if (current == null) return;
    final newValue = userProfile['showInLeaderboard'] != true;
    try {
      final nowIso = DateTime.now().toUtc().toIso8601String();
      final patch = {
        'showInLeaderboard': newValue,
        'updatedAt': nowIso,
      };
      final batch = _db.batch();
      batch.set(
        _db.collection('users').doc(current.uid),
        patch,
        SetOptions(merge: true),
      );
      batch.set(
        _db.collection('userStats').doc(current.uid),
        patch,
        SetOptions(merge: true),
      );
      await batch.commit();
      userProfile = {...userProfile, 'showInLeaderboard': newValue};
      userStats = {...userStats, 'showInLeaderboard': newValue};
      await _saveJsonPref(StorageKeys.statsCache, userStats);
      if (!newValue && cachedLeaderboardRows.isNotEmpty) {
        cachedLeaderboardRows = cachedLeaderboardRows
            .where((r) => r.uid != current.uid)
            .toList();
      }
      _leaderboardLastFetchedAt = null;
      notifyListeners();
      showToast(
        newValue ? 'Visible on leaderboard' : 'Hidden from leaderboard',
        type: newValue ? 'success' : 'info',
      );
    } catch (err) {
      showToast('Error: $err', type: 'error');
    }
  }

  Future<void> changePassword(String currentPw, String newPw) async {
    final current = _auth.currentUser;
    if (current == null || current.email == null) {
      throw Exception('Please login first!');
    }
    final cred = EmailAuthProvider.credential(
      email: current.email!,
      password: currentPw,
    );
    await current.reauthenticateWithCredential(cred);
    await current.updatePassword(newPw);
    showToast('Password updated!', type: 'success');
  }

  Future<void> exportStudyReportPdf() async {
    if (allTasks.isEmpty && archivedCompletedCount == 0) {
      showToast('No tasks yet to include in your report.', type: 'info');
      return;
    }
    try {
      showToast('Generating PDF study report...', type: 'info');
      final name = (user?.displayName?.trim().isNotEmpty == true)
          ? user!.displayName!.trim()
          : (userProfile['displayName']?.toString().trim() ?? 'Student');
      final totalFocusAllTime =
          math.max(totalFocusMinutesAccumulated, todayFocusMinutes);
      final res = await PdfReportService.generateAndOpenReport(
        studentName: name,
        streamId: userProfile['stream']?.toString() ?? uniStreamId,
        examDate: examDate ?? userProfile['examDate']?.toString(),
        totalPoints: totalEarnedPoints,
        currentStreak: (userStats['currentStreak'] as num?)?.toInt() ?? 0,
        totalFocusMinutes: totalFocusAllTime,
        archivedCompletedCount: archivedCompletedCount,
        archivedCompletedBySubject: archivedCompletedBySubject,
        tasks: allTasks,
        classes: allClasses,
      );
      showToast(
        res.openedCleanly
            ? 'Study Report PDF opened!'
            : 'Study Report saved cleanly.',
        type: 'success',
      );
    } catch (err) {
      showToast('PDF export error: $err', type: 'error');
    }
  }

  // News Actions (Admin)
  Future<void> addNews({
    required String title,
    required String content,
    String? icon,
    String? downloadUrl,
  }) async {
    final current = _auth.currentUser;
    if (current == null || !isAdmin) throw Exception('Unauthorized');
    final nowIso = DateTime.now().toUtc().toIso8601String();
    await _db.collection('news').add({
      'title': title.trim(),
      'content': content.trim(),
      'icon': (icon != null && icon.isNotEmpty) ? icon : 'bullhorn',
      'downloadUrl':
          (downloadUrl != null && downloadUrl.trim().isNotEmpty) ? downloadUrl.trim() : null,
      'authorId': current.uid,
      'createdAt': nowIso,
      'updatedAt': nowIso,
    });
    showToast('News published!', type: 'success');
  }

  Future<void> updateNews(
    String newsId, {
    required String title,
    required String content,
    String? icon,
    String? downloadUrl,
  }) async {
    final current = _auth.currentUser;
    if (current == null || !isAdmin) throw Exception('Unauthorized');
    await _db.collection('news').doc(newsId).update({
      'title': title.trim(),
      'content': content.trim(),
      'icon': (icon != null && icon.isNotEmpty) ? icon : 'bullhorn',
      'downloadUrl':
          (downloadUrl != null && downloadUrl.trim().isNotEmpty) ? downloadUrl.trim() : null,
      'authorId': current.uid,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    });
    showToast('News updated!', type: 'success');
  }

  void deleteNews(String newsId) {
    showConfirm(
      ConfirmOptions(
        title: 'Delete News?',
        message: 'This news post will be permanently deleted.',
        icon: 'delete-outline',
        confirmText: 'Delete',
        danger: true,
        onConfirm: () async {
          try {
            await _db.collection('news').doc(newsId).delete();
            showToast('News deleted.', type: 'info');
          } catch (err) {
            showToast('Error: $err', type: 'error');
          }
        },
      ),
    );
  }

  LeaderboardRow _buildLeaderboardRow({
    required String uid,
    required Map<String, dynamic> statsData,
    Map<String, dynamic>? userData,
  }) {
    final unlockedList = ((statsData['unlockedAchievements'] as List?) ?? [])
        .map((e) => e.toString())
        .toList();
    final validUnlocked = unlockedList.isNotEmpty
        ? unlockedList
        : recalcAchievementsFromStats(statsData);
    String? latestBadgeId;
    for (int i = validUnlocked.length - 1; i >= 0; i--) {
      final cand = validUnlocked[i];
      if (achievements.any((a) => a.id == cand)) {
        latestBadgeId = cand;
        break;
      }
    }
    return LeaderboardRow(
      uid: uid,
      nickname: statsData['nickname']?.toString() ??
          userData?['nickname']?.toString() ??
          'Anonymous',
      avatar: statsData['avatar']?.toString() ??
          userData?['avatar']?.toString() ??
          defaultAvatar,
      avatarType: statsData['avatarType']?.toString() ??
          userData?['avatarType']?.toString() ??
          'auto',
      points: (statsData['totalPoints'] as num?)?.toInt() ?? 0,
      completedTasks: (statsData['completedTasks'] as num?)?.toInt() ?? 0,
      bestStreak: (statsData['bestStreak'] as num?)?.toInt() ?? 0,
      latestBadgeId: latestBadgeId,
    );
  }

  Future<List<LeaderboardRow>> fetchLeaderboard({
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh &&
        cachedLeaderboardRows.isNotEmpty &&
        !shouldRefreshLeaderboard) {
      return cachedLeaderboardRows;
    }
    if (isOffline && cachedLeaderboardRows.isNotEmpty) {
      return cachedLeaderboardRows;
    }

    try {
      final currentUid = _auth.currentUser?.uid;
      final topStatsSnap = await _db
          .collection('userStats')
          .orderBy('totalPoints', descending: true)
          .limit(50)
          .get();

      final uidsNeedingUserDoc = <String>[];
      for (final doc in topStatsSnap.docs) {
        final data = doc.data();
        if (data['showInLeaderboard'] == null || data['nickname'] == null) {
          uidsNeedingUserDoc.add(doc.id);
        }
      }

      final userDocsById = <String, Map<String, dynamic>>{};
      if (uidsNeedingUserDoc.isNotEmpty) {
        final chunkFutures = <Future<QuerySnapshot<Map<String, dynamic>>>>[];
        for (int i = 0; i < uidsNeedingUserDoc.length; i += 10) {
          final end = math.min(i + 10, uidsNeedingUserDoc.length);
          final chunk = uidsNeedingUserDoc.sublist(i, end);
          chunkFutures.add(
            _db
                .collection('users')
                .where(FieldPath.documentId, whereIn: chunk)
                .get(),
          );
        }
        final chunkSnaps = await Future.wait(chunkFutures);
        for (final snap in chunkSnaps) {
          for (final uDoc in snap.docs) {
            userDocsById[uDoc.id] = uDoc.data();
          }
        }
      }

      final leaderboardData = <LeaderboardRow>[];
      for (final statsDoc in topStatsSnap.docs) {
        final statsData = statsDoc.data();
        final uData = userDocsById[statsDoc.id];
        final isVisible =
            (statsData['showInLeaderboard'] ?? uData?['showInLeaderboard']) ==
                true;
        if (!isVisible) continue;
        leaderboardData.add(
          _buildLeaderboardRow(
            uid: statsDoc.id,
            statsData: statsData,
            userData: uData,
          ),
        );
      }

      if (currentUid != null &&
          userProfile['showInLeaderboard'] == true &&
          !leaderboardData.any((r) => r.uid == currentUid)) {
        Map<String, dynamic> ownStats = Map<String, dynamic>.from(userStats);
        if (ownStats.isEmpty) {
          final ownSnap =
              await _db.collection('userStats').doc(currentUid).get();
          if (ownSnap.exists && ownSnap.data() != null) {
            ownStats = ownSnap.data()!;
          }
        }
        if (ownStats.isNotEmpty) {
          leaderboardData.add(
            _buildLeaderboardRow(
              uid: currentUid,
              statsData: ownStats,
              userData: userProfile,
            ),
          );
        }
      }

      leaderboardData.sort((a, b) => b.points.compareTo(a.points));
      cachedLeaderboardRows = leaderboardData;
      _leaderboardLastFetchedAt = DateTime.now();
      await _saveJsonPref(StorageKeys.leaderboardCache, {
        'fetchedAtMs': _leaderboardLastFetchedAt!.millisecondsSinceEpoch,
        'rows': leaderboardData.map((r) => r.toJson()).toList(),
      });
      if (!_isDisposed) notifyListeners();
      return leaderboardData;
    } catch (_) {
      if (cachedLeaderboardRows.isNotEmpty) {
        return cachedLeaderboardRows;
      }
      rethrow;
    }
  }

  bool get currentUserHasPasswordProvider {
    final current = _auth.currentUser;
    if (current == null) return false;
    return current.providerData.any((p) => p.providerId == 'password');
  }

  bool get currentUserHasGoogleProvider {
    final current = _auth.currentUser;
    if (current == null) return false;
    return current.providerData.any((p) => p.providerId == 'google.com');
  }

  Future<void> verifyDeletePassword(String password) async {
    final current = _auth.currentUser;
    if (current == null || current.email == null) {
      throw Exception('Please login first');
    }
    final cred = EmailAuthProvider.credential(
      email: current.email!,
      password: password,
    );
    await current.reauthenticateWithCredential(cred);
  }

  Future<void> reauthenticateWithGoogle() async {
    final current = _auth.currentUser;
    if (current == null) {
      throw Exception('Please login first');
    }
    final serverClientId = await _resolveGoogleServerClientId();
    final googleSignIn = GoogleSignIn(
      scopes: const ['email', 'profile'],
      serverClientId: serverClientId,
    );
    final googleUser = await googleSignIn.signIn();
    if (googleUser == null) {
      throw Exception('Google verification was cancelled.');
    }
    final googleAuth = await googleUser.authentication;
    final cred = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    await current.reauthenticateWithCredential(cred);
  }

  Future<void> _deleteDocsInChunks(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) async {
    for (int i = 0; i < docs.length; i += 400) {
      final batch = _db.batch();
      final end = math.min(i + 400, docs.length);
      for (int j = i; j < end; j++) {
        batch.delete(docs[j].reference);
      }
      await batch.commit();
    }
  }

  Future<void> deleteAccountForever(
    void Function(int pct, String msg) onProgress,
  ) async {
    final current = _auth.currentUser;
    if (current == null) throw Exception('Not authenticated');
    final uid = current.uid;
    _isDeletingAccount = true;
    try {
      for (final timer in _taskWriteDebounceTimers.values) {
        timer.cancel();
      }
      _taskWriteDebounceTimers.clear();
      _pendingDebouncedTaskPatches.clear();
      _lastSyncedTaskPayloadHashes.clear();

      onProgress(15, 'Deleting study tasks...');
      final tasksSnap = await _db
          .collection('tasks')
          .where('userId', isEqualTo: uid)
          .get();
      if (tasksSnap.docs.isNotEmpty) {
        await _deleteDocsInChunks(tasksSnap.docs);
      }

      onProgress(35, 'Deleting classes & subjects...');
      final classesSnap = await _db
          .collection('classes')
          .where('userId', isEqualTo: uid)
          .get();
      if (classesSnap.docs.isNotEmpty) {
        await _deleteDocsInChunks(classesSnap.docs);
      }

      onProgress(55, 'Removing leaderboard & study streaks...');
      await _db.collection('userStats').doc(uid).delete().catchError((_) {});
      await _db.collection('reviews').doc(uid).delete().catchError((_) {});

      onProgress(70, 'Deleting profile record...');
      await _db.collection('users').doc(uid).delete().catchError((_) {});

      onProgress(85, 'Deleting authentication account...');
      await current.delete();

      onProgress(95, 'Clearing local device data...');
      _cleanupUserListeners();
      _focusTicker?.cancel();
      focusRunning = false;
      await NotificationService.cancelAllNotifications();
      try {
        await GoogleSignIn().signOut();
      } catch (_) {}
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.clear();
      } catch (_) {}

      allTasks = [];
      allClasses = [];
      userStats = {};
      userProfile = {};
      cachedLeaderboardRows = const [];
      _leaderboardLastFetchedAt = null;
      totalEarnedPoints = 0;
      unlockedAchievements = [];
      archivedCompletedCount = 0;
      archivedCompletedBySubject = {};
      totalFocusMinutesAccumulated = 0;
      todayFocusSessions = 0;
      todayFocusMinutes = 0;
      examDate = null;
      pendingSyncCount = 0;
      _userProfileLoaded = false;

      await syncTasksToHomeWidget();

      onProgress(100, 'Account and data deleted!');
      user = null;
      accountDeleted = true;
      showProfile = false;
      activeTab = 'tasks';
      notifyListeners();
    } finally {
      _isDeletingAccount = false;
    }
  }

  void openAddTaskWithDate(String dateStr) {
    prefilledDeadline = dateStr;
    showProfile = false;
    activeTab = 'dashboard';
    addTaskModalVisible = true;
    notifyListeners();
    final dt = DateTime.tryParse('${dateStr}T00:00:00');
    final dateLabel = dt != null ? DateFormat('EEEE, MMM d').format(dt) : dateStr;
    showToast('Adding task for $dateLabel', type: 'info');
  }

  String _resolveFocusTaskTitle() {
    if (focusTaskId == null) return '';
    for (final t in allTasks) {
      if (t['id']?.toString() == focusTaskId) {
        return t['title']?.toString() ?? '';
      }
    }
    return '';
  }

  void _startFocusTicker() {
    _focusTicker?.cancel();
    _focusTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_focusEndTime == null || !focusRunning) return;
      final rem =
          ((_focusEndTime!.millisecondsSinceEpoch - DateTime.now().millisecondsSinceEpoch) / 1000)
              .ceil();
      if (rem <= 0) {
        focusRemainingSeconds = 0;
        focusSecondsNotifier.value = 0;
        unawaited(_completeFocusSession());
      } else if (rem != focusRemainingSeconds) {
        focusRemainingSeconds = rem;
        focusSecondsNotifier.value = rem;
      }
    });
  }

  Future<void> _persistPomodoroSession({int? targetEndEpochMs}) async {
    await _saveJsonPref(StorageKeys.pomodoroSession, {
      'isRunning': focusRunning,
      'mode': focusMode,
      'targetEndEpochMillis': targetEndEpochMs ?? (_focusEndTime?.millisecondsSinceEpoch ?? 0),
      'remainingSeconds': focusRemainingSeconds,
      'selectedTaskId': focusTaskId,
      'selectedTaskTitle': _resolveFocusTaskTitle(),
      'focusCustomFocusMins': focusCustomFocusMins,
      'focusCustomShortMins': focusCustomShortMins,
      'focusCustomLongMins': focusCustomLongMins,
    });
  }

  Future<void> _restoreLocalAndNativePomodoro(SharedPreferences prefs) async {
    try {
      final raw = prefs.getString(StorageKeys.pomodoroSession);
      if (raw != null && raw.isNotEmpty) {
        final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
        if (map['focusCustomFocusMins'] != null) {
          focusCustomFocusMins =
              (map['focusCustomFocusMins'] as num).toInt().clamp(5, 90);
        }
        if (map['focusCustomShortMins'] != null) {
          focusCustomShortMins =
              (map['focusCustomShortMins'] as num).toInt().clamp(1, 30);
        }
        if (map['focusCustomLongMins'] != null) {
          focusCustomLongMins =
              (map['focusCustomLongMins'] as num).toInt().clamp(5, 60);
        }
        final savedMode = map['mode']?.toString();
        if (savedMode == 'focus' || savedMode == 'short' || savedMode == 'long') {
          focusMode = savedMode!;
        }
        focusTaskId = map['selectedTaskId']?.toString();
        final wasRunning = map['isRunning'] == true;
        final targetEndMs = (map['targetEndEpochMillis'] as num?)?.toInt() ?? 0;
        final savedRem = (map['remainingSeconds'] as num?)?.toInt();

        if (wasRunning && targetEndMs > 0) {
          final rem =
              ((targetEndMs - DateTime.now().millisecondsSinceEpoch) / 1000).ceil();
          if (rem > 0) {
            focusRunning = true;
            _focusEndTime = DateTime.fromMillisecondsSinceEpoch(targetEndMs);
            focusRemainingSeconds = rem;
            focusSecondsNotifier.value = rem;
            _startFocusTicker();
          } else {
            focusRunning = false;
            _focusEndTime = null;
            focusRemainingSeconds = 0;
            focusSecondsNotifier.value = 0;
          }
        } else if (savedRem != null && savedRem > 0) {
          focusRemainingSeconds = savedRem;
          focusSecondsNotifier.value = savedRem;
        } else {
          focusRemainingSeconds = focusDurationMinutes * 60;
          focusSecondsNotifier.value = focusRemainingSeconds;
        }
      }
    } catch (_) {}

    await _syncFromNativePomodoroState();
  }

  Future<void> _syncFromNativePomodoroState() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final native = await _pomodoroChannel
          .invokeMapMethod<String, dynamic>('getNativeState');
      if (native == null) return;

      final todayKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
      if (_focusDateKey != todayKey) {
        _focusDateKey = todayKey;
        todayFocusSessions = 0;
        todayFocusMinutes = 0;
      }

      final pendingSessions =
          (native['pendingCompletedFocusSessions'] as num?)?.toInt() ?? 0;
      final pendingMinutes =
          (native['pendingCompletedFocusMinutes'] as num?)?.toInt() ?? 0;
      if (pendingSessions > 0) {
        todayFocusSessions += pendingSessions;
        todayFocusMinutes += pendingMinutes;
        await _saveJsonPref(StorageKeys.focusProgress, {
          'date': todayKey,
          'sessions': todayFocusSessions,
          'minutes': todayFocusMinutes,
        });
        await _recordFocusCompletionStats(addedMinutes: pendingMinutes);
      }

      final pendingAction = native['pendingFlutterAction']?.toString() ?? '';
      final nativeRunning = native['isRunning'] == true;
      final nativeMode = native['mode']?.toString() ?? focusMode;
      final targetEndMs = (native['targetEndEpochMs'] as num?)?.toInt() ?? 0;
      final nativeRem =
          (native['remainingSeconds'] as num?)?.toInt() ?? focusRemainingSeconds;
      final alarmRinging = native['alarmRinging'] == true;

      if (pendingAction == 'paused') {
        _focusTicker?.cancel();
        focusRunning = false;
        _focusEndTime = null;
        focusRemainingSeconds = nativeRem.clamp(0, focusTotalSeconds);
        focusSecondsNotifier.value = focusRemainingSeconds;
        await _persistPomodoroSession(targetEndEpochMs: 0);
      } else if (pendingAction == 'stopped') {
        _focusTicker?.cancel();
        focusRunning = false;
        _focusEndTime = null;
        focusRemainingSeconds = focusDurationMinutes * 60;
        focusSecondsNotifier.value = focusRemainingSeconds;
        await _persistPomodoroSession(targetEndEpochMs: 0);
      } else if (pendingAction == 'completed_dismissed') {
        _focusTicker?.cancel();
        focusRunning = false;
        _focusEndTime = null;
        if (nativeMode == 'focus' || nativeMode == 'short' || nativeMode == 'long') {
          focusMode = nativeMode;
        }
        focusRemainingSeconds = focusDurationMinutes * 60;
        focusSecondsNotifier.value = focusRemainingSeconds;
        focusCompletionAlert = null;
        await _persistPomodoroSession(targetEndEpochMs: 0);
      } else if (pendingAction == 'started_next') {
        if (nativeMode == 'focus' || nativeMode == 'short' || nativeMode == 'long') {
          focusMode = nativeMode;
        }
        focusCompletionAlert = null;
        activeTab = 'focus';
        showProfile = false;
        if (nativeRunning && targetEndMs > 0) {
          final rem =
              ((targetEndMs - DateTime.now().millisecondsSinceEpoch) / 1000).ceil();
          if (rem > 0) {
            focusRunning = true;
            _focusEndTime = DateTime.fromMillisecondsSinceEpoch(targetEndMs);
            focusRemainingSeconds = rem;
            focusSecondsNotifier.value = rem;
            _startFocusTicker();
            await _persistPomodoroSession(targetEndEpochMs: targetEndMs);
          }
        }
      } else if (nativeRunning && targetEndMs > 0) {
        if (nativeMode == 'focus' || nativeMode == 'short' || nativeMode == 'long') {
          focusMode = nativeMode;
        }
        final rem =
            ((targetEndMs - DateTime.now().millisecondsSinceEpoch) / 1000).ceil();
        if (rem <= 0) {
          await _completeFocusSession();
        } else {
          focusRunning = true;
          _focusEndTime = DateTime.fromMillisecondsSinceEpoch(targetEndMs);
          focusRemainingSeconds = rem;
          focusSecondsNotifier.value = rem;
          _startFocusTicker();
          await _persistPomodoroSession(targetEndEpochMs: targetEndMs);
        }
      } else if (alarmRinging) {
        _focusTicker?.cancel();
        focusRunning = false;
        _focusEndTime = null;
        if (nativeMode == 'focus' || nativeMode == 'short' || nativeMode == 'long') {
          focusMode = nativeMode;
        }
        focusRemainingSeconds = focusDurationMinutes * 60;
        focusSecondsNotifier.value = focusRemainingSeconds;
        final compMode = native['completedMode']?.toString() ?? 'focus';
        final compLabel =
            native['completedModeLabel']?.toString() ?? 'Focus Session';
        final compDurationSec =
            (native['completedDurationSeconds'] as num?)?.toInt() ?? 0;
        final compMins = compDurationSec > 0
            ? (compDurationSec / 60).round().clamp(1, 180)
            : focusCustomFocusMins;
        final nextLbl = native['nextModeLabel']?.toString() ?? focusModeLabel;
        focusCompletionAlert = FocusCompletionAlert(
          title: compMode == 'focus'
              ? 'Focus Session Complete!'
              : 'Break Time Over!',
          message: '$compLabel finished.',
          completedMode: compMode,
          completedMinutes: compMins,
          todaySessions: todayFocusSessions > 0 ? todayFocusSessions : 1,
          nextMode: focusMode,
          nextMinutes: focusDurationMinutes,
          nextModeLabel: nextLbl,
          taskTitle: native['completedTaskTitle']?.toString(),
        );
      }

      if (pendingSessions > 0 || pendingAction.isNotEmpty) {
        await _pomodoroChannel
            .invokeMethod('clearPendingSync')
            .catchError((_) => null);
      }
    } catch (_) {}
  }

  void setFocusMode(String mode) {
    if (mode != 'focus' && mode != 'short' && mode != 'long') return;
    _focusTicker?.cancel();
    focusRunning = false;
    _focusEndTime = null;
    focusMode = mode;
    focusRemainingSeconds = focusDurationMinutes * 60;
    focusSecondsNotifier.value = focusRemainingSeconds;
    unawaited(_persistPomodoroSession(targetEndEpochMs: 0));
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      unawaited(_pomodoroChannel.invokeMethod('stopSession').catchError((_) => null));
    }
    notifyListeners();
  }

  void adjustFocusMinutes(int delta) {
    if (focusRunning) return;
    if (focusMode == 'short') {
      focusCustomShortMins = (focusCustomShortMins + delta).clamp(1, 30);
    } else if (focusMode == 'long') {
      focusCustomLongMins = (focusCustomLongMins + delta).clamp(5, 60);
    } else {
      focusCustomFocusMins = (focusCustomFocusMins + delta).clamp(5, 90);
    }
    focusRemainingSeconds = focusDurationMinutes * 60;
    focusSecondsNotifier.value = focusRemainingSeconds;
    unawaited(_persistPomodoroSession(targetEndEpochMs: 0));
    notifyListeners();
  }

  void setFocusTaskId(String? taskId) {
    focusTaskId = (taskId != null && taskId.isNotEmpty) ? taskId : null;
    unawaited(_persistPomodoroSession());
    notifyListeners();
  }

  void toggleFocusRunning() {
    if (focusRunning) {
      _focusTicker?.cancel();
      if (_focusEndTime != null) {
        final rem =
            ((_focusEndTime!.millisecondsSinceEpoch - DateTime.now().millisecondsSinceEpoch) /
                    1000)
                .ceil();
        focusRemainingSeconds = rem.clamp(0, focusTotalSeconds);
      }
      focusRunning = false;
      _focusEndTime = null;
      focusSecondsNotifier.value = focusRemainingSeconds;
      unawaited(_persistPomodoroSession(targetEndEpochMs: 0));
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        unawaited(_pomodoroChannel.invokeMethod('pauseSession', {
          'remainingSeconds': focusRemainingSeconds,
        }).catchError((_) => null));
      }
      notifyListeners();
      return;
    }

    if (focusRemainingSeconds <= 0) {
      focusRemainingSeconds = focusDurationMinutes * 60;
    }
    focusCompletionAlert = null;
    focusRunning = true;
    _focusEndTime = DateTime.now().add(Duration(seconds: focusRemainingSeconds));
    final targetMs = _focusEndTime!.millisecondsSinceEpoch;
    focusSecondsNotifier.value = focusRemainingSeconds;
    _startFocusTicker();
    unawaited(_persistPomodoroSession(targetEndEpochMs: targetMs));

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      unawaited(_pomodoroChannel.invokeMethod('startSession', {
        'mode': focusMode,
        'modeLabel': focusModeLabel,
        'targetEndEpochMs': targetMs,
        'durationSeconds': focusTotalSeconds,
        'taskTitle': _resolveFocusTaskTitle(),
        'soundEnabled': notificationSoundEnabled,
        'todayFocusSessions': todayFocusSessions,
        'focusMins': focusCustomFocusMins,
        'shortBreakMins': focusCustomShortMins,
        'longBreakMins': focusCustomLongMins,
      }).catchError((_) => null));
    }

    notifyListeners();
  }

  void resetFocusTimer() {
    _focusTicker?.cancel();
    focusRunning = false;
    _focusEndTime = null;
    focusRemainingSeconds = focusDurationMinutes * 60;
    focusSecondsNotifier.value = focusRemainingSeconds;
    unawaited(_persistPomodoroSession(targetEndEpochMs: 0));
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      unawaited(_pomodoroChannel.invokeMethod('stopSession').catchError((_) => null));
    }
    notifyListeners();
  }

  void skipFocusSession() {
    _focusTicker?.cancel();
    focusRunning = false;
    _focusEndTime = null;
    if (focusMode == 'focus') {
      focusMode = (todayFocusSessions > 0 && (todayFocusSessions + 1) % 4 == 0)
          ? 'long'
          : 'short';
    } else {
      focusMode = 'focus';
    }
    focusRemainingSeconds = focusDurationMinutes * 60;
    focusSecondsNotifier.value = focusRemainingSeconds;
    unawaited(_persistPomodoroSession(targetEndEpochMs: 0));
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      unawaited(_pomodoroChannel.invokeMethod('stopSession').catchError((_) => null));
    }
    notifyListeners();
  }

  void dismissFocusCompletionAlert() {
    if (focusCompletionAlert == null && _focusAudioPlayer == null) return;
    focusCompletionAlert = null;
    try {
      _focusAudioPlayer?.stop();
    } catch (_) {}
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      unawaited(_pomodoroChannel.invokeMethod('dismissAlarm').catchError((_) => null));
    }
    notifyListeners();
  }

  void startShortBreakFromAlarm() {
    dismissFocusCompletionAlert();
    setFocusMode('short');
    if (!focusRunning) {
      toggleFocusRunning();
    }
  }

  void startNextPhaseFromAlarm() {
    dismissFocusCompletionAlert();
    if (!focusRunning) {
      toggleFocusRunning();
    }
  }

  Future<void> _recordFocusCompletionStats({required int addedMinutes}) async {
    if (addedMinutes <= 0) return;
    totalFocusMinutesAccumulated += addedMinutes;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    lastStudyActivityAt = nowIso;
    userStats = {
      ...userStats,
      'totalFocusMinutes': totalFocusMinutesAccumulated,
      'todayFocusSessions': todayFocusSessions,
      'todayFocusMinutes': todayFocusMinutes,
      'lastStudyActivityAt': nowIso,
    };
    await _saveJsonPref(StorageKeys.statsCache, userStats);
    unawaited(_refreshSmartStudyNudges(markActivityCompleted: true));

    final current = _auth.currentUser;
    if (current != null && !isOffline) {
      unawaited(
        _db
            .collection('userStats')
            .doc(current.uid)
            .set(
              {
                'totalFocusMinutes': FieldValue.increment(addedMinutes),
                'todayFocusSessions': todayFocusSessions,
                'todayFocusMinutes': todayFocusMinutes,
                'lastStudyActivityAt': nowIso,
                'updatedAt': nowIso,
              },
              SetOptions(merge: true),
            )
            .catchError((_) {}),
      );
    }
  }

  Future<void> _completeFocusSession() async {
    if (!focusRunning && _focusEndTime == null && focusRemainingSeconds > 0) return;
    _focusTicker?.cancel();
    focusRunning = false;
    final endedAtMs =
        _focusEndTime?.millisecondsSinceEpoch ?? DateTime.now().millisecondsSinceEpoch;
    _focusEndTime = null;
    final completedMode = focusMode;
    final completedLabel = focusModeLabel;
    final completedMins = focusDurationMinutes;
    final completedDurationSec = focusTotalSeconds;
    final taskTitle = _resolveFocusTaskTitle();

    final todayKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
    if (_focusDateKey != todayKey) {
      _focusDateKey = todayKey;
      todayFocusSessions = 0;
      todayFocusMinutes = 0;
    }

    if (completedMode == 'focus') {
      todayFocusSessions += 1;
      todayFocusMinutes += completedMins;
      await _saveJsonPref(StorageKeys.focusProgress, {
        'date': todayKey,
        'sessions': todayFocusSessions,
        'minutes': todayFocusMinutes,
      });
      await _recordFocusCompletionStats(addedMinutes: completedMins);
    }

    try {
      await HapticFeedback.heavyImpact();
    } catch (_) {}

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await _pomodoroChannel.invokeMethod('triggerAlarm', {
        'targetEndEpochMs': endedAtMs,
        'mode': completedMode,
        'modeLabel': completedLabel,
        'durationSeconds': completedDurationSec,
        'taskTitle': taskTitle,
      }).catchError((_) => null);
      await _pomodoroChannel
          .invokeMethod('clearPendingSync')
          .catchError((_) => null);
    } else {
      if (notificationSoundEnabled) {
        try {
          _focusAudioPlayer ??= AudioPlayer();
          final meta = NotificationService.getToneMeta(notificationTone);
          await _focusAudioPlayer!.stop();
          await _focusAudioPlayer!.play(AssetSource(meta.assetPath));
        } catch (_) {}
      }
      await NotificationService.sendFocusCompleteNotification(
        modeLabel: completedLabel,
        taskTitle: taskTitle.isNotEmpty ? taskTitle : null,
      );
    }

    if (completedMode == 'focus') {
      focusMode = (todayFocusSessions % 4 == 0) ? 'long' : 'short';
    } else {
      focusMode = 'focus';
    }
    focusRemainingSeconds = focusDurationMinutes * 60;
    focusSecondsNotifier.value = focusRemainingSeconds;
    await _persistPomodoroSession(targetEndEpochMs: 0);

    final alertTitle = completedMode == 'focus'
        ? 'Focus Session Complete!'
        : 'Break Time Over!';
    final alertMsg = taskTitle.isNotEmpty
        ? '$completedLabel finished while studying "$taskTitle".'
        : '$completedLabel finished. ${focusMode == 'focus' ? 'Start your next focus sprint when ready.' : 'Take a breather, hydrate, and recharge.'}';

    focusCompletionAlert = FocusCompletionAlert(
      title: alertTitle,
      message: alertMsg,
      completedMode: completedMode,
      completedMinutes: completedMins,
      todaySessions: todayFocusSessions > 0 ? todayFocusSessions : 1,
      nextMode: focusMode,
      nextMinutes: focusDurationMinutes,
      nextModeLabel: focusModeLabel,
      taskTitle: taskTitle.isNotEmpty ? taskTitle : null,
    );

    showToast(alertTitle, type: 'success');
    notifyListeners();
  }

  Future<Map<String, dynamic>?> getSavedReview() async {
    Map<String, dynamic>? localReview = cachedUserReview;
    if (localReview == null) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final raw = prefs.getString(StorageKeys.userReview);
        if (raw != null && raw.isNotEmpty) {
          localReview = Map<String, dynamic>.from(jsonDecode(raw) as Map);
          cachedUserReview = localReview;
        }
      } catch (_) {}
    }

    final current = _auth.currentUser;
    if (current != null && !isOffline) {
      try {
        final doc = await _db
            .collection('reviews')
            .doc(current.uid)
            .get()
            .timeout(const Duration(seconds: 4));
        if (doc.exists && doc.data() != null) {
          final remote = Map<String, dynamic>.from(doc.data()!);
          cachedUserReview = remote;
          await _saveJsonPref(StorageKeys.userReview, remote);
          return remote;
        }
      } catch (_) {}
    }

    return localReview;
  }

  ReviewsSummary _summarizeReviews(List<Map<String, dynamic>> items) {
    if (items.isEmpty) {
      return const ReviewsSummary(
        averageRating: 0.0,
        totalCount: 0,
        recentReviews: [],
      );
    }

    double sum = 0;
    int validCount = 0;
    for (final r in items) {
      final rating = (r['rating'] as num?)?.toInt() ?? 0;
      if (rating >= 1 && rating <= 5) {
        sum += rating;
        validCount += 1;
      }
    }

    final avg = validCount > 0 ? sum / validCount : 0.0;
    return ReviewsSummary(
      averageRating: avg,
      totalCount: validCount,
      recentReviews: items.take(20).toList(),
    );
  }

  Future<ReviewsSummary> fetchCommunityReviews() async {
    final List<Map<String, dynamic>> items = [];
    if (!isOffline) {
      try {
        final snap = await _db
            .collection('reviews')
            .orderBy('updatedAt', descending: true)
            .limit(100)
            .get()
            .timeout(const Duration(seconds: 5));
        for (final doc in snap.docs) {
          final data = Map<String, dynamic>.from(doc.data());
          data['id'] = doc.id;
          items.add(data);
        }
      } catch (_) {}
    }

    final local = cachedUserReview ?? await getSavedReview();
    if (local != null) {
      final uid = local['userId']?.toString() ?? 'local';
      final alreadyIncluded = items.any(
        (r) => r['id']?.toString() == uid || r['userId']?.toString() == uid,
      );
      if (!alreadyIncluded) {
        items.insert(0, local);
      }
    }

    if (items.isEmpty && cachedCommunityReviews.totalCount > 0) {
      return cachedCommunityReviews;
    }

    final summary = _summarizeReviews(items);
    cachedCommunityReviews = summary;
    await _saveJsonPref(StorageKeys.communityReviewsCache, {
      'averageRating': summary.averageRating,
      'totalCount': summary.totalCount,
      'recentReviews': summary.recentReviews,
    });
    return summary;
  }

  Future<bool> submitReview({
    required int rating,
    required String comment,
  }) async {
    final safeRating = rating.clamp(1, 5);
    final trimmedComment = comment.trim();
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final current = _auth.currentUser;
    final userName = (userProfile['nickname']?.toString().trim().isNotEmpty == true)
        ? userProfile['nickname'].toString().trim()
        : (current?.displayName?.trim().isNotEmpty == true
            ? current!.displayName!.trim()
            : 'Student');

    final payload = <String, dynamic>{
      'id': current?.uid ?? 'local',
      'userId': current?.uid ?? 'local',
      'userName': userName,
      'rating': safeRating,
      'comment': trimmedComment,
      'appVersion': installedAppVersion,
      'updatedAt': nowIso,
    };

    cachedUserReview = payload;
    await _saveJsonPref(StorageKeys.userReview, payload);

    final updatedList = List<Map<String, dynamic>>.from(
      cachedCommunityReviews.recentReviews,
    );
    final myUid = payload['userId'].toString();
    final existingIdx = updatedList.indexWhere(
      (r) => r['id']?.toString() == myUid || r['userId']?.toString() == myUid,
    );
    if (existingIdx != -1) {
      updatedList[existingIdx] = payload;
    } else {
      updatedList.insert(0, payload);
    }
    cachedCommunityReviews = _summarizeReviews(updatedList);
    await _saveJsonPref(StorageKeys.communityReviewsCache, {
      'averageRating': cachedCommunityReviews.averageRating,
      'totalCount': cachedCommunityReviews.totalCount,
      'recentReviews': cachedCommunityReviews.recentReviews,
    });

    if (current != null && !isOffline) {
      try {
        await _db
            .collection('reviews')
            .doc(current.uid)
            .set(payload, SetOptions(merge: true));
      } catch (_) {}
    }

    showToast('Thank you for rating StudyPlaner!', type: 'success');
    return true;
  }
}
