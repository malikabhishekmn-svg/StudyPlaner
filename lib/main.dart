import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'constants/theme.dart';
import 'firebase_options.dart';
import 'providers/app_provider.dart';
import 'services/app_update_service.dart';
import 'services/notification_service.dart';
import 'services/tutorial_service.dart';
import 'screens/auth_screen.dart';
import 'screens/calendar_screen.dart';
import 'screens/focus_screen.dart';
import 'screens/leaderboard_screen.dart';
import 'screens/news_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/score_badges_screen.dart';
import 'screens/stats_screen.dart';
import 'screens/tasks_screen.dart';
import 'screens/thank_you_screen.dart';
import 'screens/uni_selector_screen.dart';
import 'widgets/add_task_wizard_modal.dart';
import 'widgets/app_drawer.dart';
import 'widgets/app_update_modal.dart';
import 'widgets/avatar_view.dart';
import 'widgets/coach_marks_overlay.dart';
import 'widgets/confirm_modal.dart';
import 'widgets/news_modals.dart';
import 'widgets/toast_banner.dart';
import 'widgets/tutorial_welcome_modal.dart';
import 'widgets/update_banner.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await NotificationService.ensureNotificationSetup();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppProvider(),
      child: const StudyPlannerApp(),
    ),
  );
}

class StudyPlannerApp extends StatefulWidget {
  const StudyPlannerApp({super.key});

  @override
  State<StudyPlannerApp> createState() => _StudyPlannerAppState();
}

class _StudyPlannerAppState extends State<StudyPlannerApp> {
  String _authInitialMode = 'login';
  bool _startAtAuthCard = false;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;

    final baseTheme = ThemeData(
      useMaterial3: true,
      fontFamily: 'Outfit',
      brightness: colors.isDark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: colors.bg,
      colorScheme: colors.isDark
          ? ColorScheme.dark(
              primary: colors.blue,
              surface: colors.bgCard,
            )
          : ColorScheme.light(
              primary: colors.blue,
              surface: colors.bgCard,
            ),
    );

    return MaterialApp(
      title: 'Study Planner',
      debugShowCheckedModeBanner: false,
      theme: baseTheme.copyWith(
        textTheme: baseTheme.textTheme.apply(
          fontFamily: 'Outfit',
          bodyColor: colors.textPrimary,
          displayColor: colors.textPrimary,
        ),
      ),
      builder: (context, child) {
        return Stack(
          children: [
            if (child != null) child,
            const ToastBanner(),
            const ConfirmModalOverlay(),
          ],
        );
      },
      home: _buildRootScreen(app, colors),
    );
  }

  Widget _buildRootScreen(AppProvider app, AppColors colors) {
    if (app.authLoading) {
      return Scaffold(
        backgroundColor: colors.bg,
        body: SafeArea(
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 78,
                      height: 78,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF3B6DF6), Color(0xFF482C93)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: const [
                          BoxShadow(
                            color: Color.fromRGBO(59, 109, 246, 0.28),
                            blurRadius: 24,
                            offset: Offset(0, 10),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        MdiIcons.bookOpenPageVariant,
                        size: 38,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'StudyPlaner',
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 28,
                child: Text(
                  'from roxy',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.textDim,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (app.accountDeleted) {
      return ThankYouScreen(
        onCreateNew: () => setState(() {
          _authInitialMode = 'signup';
          _startAtAuthCard = true;
        }),
      );
    }

    if (app.user == null) {
      return AuthScreen(
        initialMode: _authInitialMode,
        startAtAuthCard: _startAtAuthCard,
      );
    }

    return const _MainShell();
  }
}

class _MainShell extends StatefulWidget {
  const _MainShell();

  @override
  State<_MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<_MainShell> {
  static const String _hasSeenCoachMarksKey = 'has_seen_coach_marks';
  static const List<String> _swipeTabIds = [
    'dashboard',
    'focus',
    'calendar',
    'stats',
    'leaderboard',
  ];

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final GlobalKey _fabKey = GlobalKey();
  final GlobalKey _scoreKey = GlobalKey();
  final GlobalKey _focusTabKey = GlobalKey();
  final GlobalKey _menuKey = GlobalKey();
  late final PageController _tabPageController;

  bool _checkedStartupOverlays = false;
  bool _showCoachMarks = false;
  String _lastSyncedTab = 'dashboard';

  @override
  void initState() {
    super.initState();
    final initialTab = context.read<AppProvider>().activeTab;
    final initialIdx = _swipeTabIds.indexOf(initialTab);
    _lastSyncedTab = initialTab;
    _tabPageController = PageController(
      initialPage: initialIdx >= 0 ? initialIdx : 0,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeShowStartupOverlays();
    });
  }

  @override
  void dispose() {
    _tabPageController.dispose();
    super.dispose();
  }

  void _switchToTab(AppProvider app, String tabId) {
    final idx = _swipeTabIds.indexOf(tabId);
    _lastSyncedTab = tabId;
    app.setActiveTab(tabId);
    if (idx >= 0 && _tabPageController.hasClients) {
      final curr = (_tabPageController.page ?? _tabPageController.initialPage.toDouble()).round();
      if ((curr - idx).abs() > 1) {
        _tabPageController.jumpToPage(idx);
      } else if (curr != idx) {
        _tabPageController.animateToPage(
          idx,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        );
      }
    }
  }

  Future<void> _maybeShowStartupOverlays() async {
    if (_checkedStartupOverlays || !mounted) return;
    _checkedStartupOverlays = true;

    final seenTutorial = await TutorialService.hasSeenTutorialVideo();
    if (!seenTutorial && mounted) {
      final url = await TutorialService.getTutorialVideoUrl();
      if (url.isNotEmpty && mounted) {
        await TutorialWelcomeModal.show(context, videoUrl: url);
      }
    }

    if (!mounted) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final seenCoach = prefs.getBool(_hasSeenCoachMarksKey) ?? false;
      if (!seenCoach && mounted) {
        final app = context.read<AppProvider>();
        if (app.showProfile) app.setShowProfile(false);
        if (app.activeTab != 'dashboard') app.setActiveTab('dashboard');
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            setState(() => _showCoachMarks = true);
          }
        });
      }

      if (!mounted) return;
      final app = context.read<AppProvider>();
      final update =
          app.updateInfo ?? await AppUpdateService.checkForUpdate();
      if (update != null && mounted) {
        final dismissedVer = prefs.getString('dismissed_update_version');
        if (update.forceUpdate || dismissedVer != update.latestVersion) {
          await AppUpdateModal.show(
            context,
            info: update,
            installedVersion: app.installedAppVersion,
          );
          if (!update.forceUpdate) {
            await prefs.setString(
              'dismissed_update_version',
              update.latestVersion,
            );
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _dismissCoachMarks() async {
    if (mounted) {
      setState(() => _showCoachMarks = false);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_hasSeenCoachMarksKey, true);
    } catch (_) {}
  }

  Widget _wrapTabContent(Widget child) {
    return _KeepAliveTabPage(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const UpdateBanner(),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;

    if (!app.showProfile && _lastSyncedTab != app.activeTab) {
      final targetIdx = _swipeTabIds.indexOf(app.activeTab);
      _lastSyncedTab = app.activeTab;
      if (targetIdx >= 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_tabPageController.hasClients) return;
          final curr = (_tabPageController.page ?? _tabPageController.initialPage.toDouble()).round();
          if (curr != targetIdx) {
            if ((curr - targetIdx).abs() > 1) {
              _tabPageController.jumpToPage(targetIdx);
            } else {
              _tabPageController.animateToPage(
                targetIdx,
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
              );
            }
          }
        });
      }
    }

    final tabs = [
      (id: 'dashboard', label: 'Tasks', icon: LucideIcons.checkSquare),
      (id: 'focus', label: 'Focus', icon: LucideIcons.timer),
      (id: 'calendar', label: 'Calendar', icon: LucideIcons.calendar),
      (id: 'stats', label: 'Stats', icon: LucideIcons.barChart2),
      (id: 'leaderboard', label: 'Rank', icon: LucideIcons.trophy),
    ];

    final unreadNews = app.latestUnreadNews;

    Widget bodyContent;
    if (app.showProfile) {
      bodyContent = ProfileScreen(onBack: () => app.setShowProfile(false));
    } else if (app.activeTab == 'uniselector' || app.activeTab == 'news') {
      final isUni = app.activeTab == 'uniselector';
      bodyContent = SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const UpdateBanner(),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      onTap: () => _switchToTab(app, 'dashboard'),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 40),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: colors.bgCard,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(color: colors.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(LucideIcons.arrowLeft,
                                size: 14, color: colors.blue),
                            const SizedBox(width: 7),
                            Text(
                              'Back to Tasks',
                              style: TextStyle(
                                color: colors.blue,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                isUni ? const UniSelectorScreen() : const NewsScreen(),
              ],
            ),
          ),
        ),
      );
    } else {
      bodyContent = PageView(
        controller: _tabPageController,
        physics: const PageScrollPhysics(),
        onPageChanged: (idx) {
          if (idx >= 0 && idx < _swipeTabIds.length) {
            final nextId = _swipeTabIds[idx];
            if (app.activeTab != nextId) {
              _lastSyncedTab = nextId;
              app.setActiveTab(nextId);
            }
          }
        },
        children: [
          _wrapTabContent(const TasksScreen()),
          _wrapTabContent(const FocusScreen()),
          _wrapTabContent(const CalendarScreen()),
          _wrapTabContent(const StatsScreen()),
          _wrapTabContent(const LeaderboardScreen()),
        ],
      );
    }

    final showFab = !app.showProfile && app.activeTab == 'dashboard';

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (didPop) return;
        if (_scaffoldKey.currentState?.isDrawerOpen == true) {
          Navigator.of(context).pop();
          return;
        }
        if (app.confirmState != null) {
          app.closeConfirm();
          return;
        }
        if (app.showProfile) {
          app.setShowProfile(false);
          return;
        }
        if (app.activeTab != 'dashboard') {
          _switchToTab(app, 'dashboard');
          return;
        }
        SystemNavigator.pop();
      },
      child: Stack(
        children: [
        Scaffold(
          key: _scaffoldKey,
      backgroundColor: colors.bg,
      drawer: const AppDrawer(),
      floatingActionButton: showFab
          ? FloatingActionButton(
              key: _fabKey,
              onPressed: () => AddTaskWizardModal.show(context),
              shape: const CircleBorder(),
              backgroundColor: colors.blue,
              foregroundColor: Colors.white,
              elevation: 4,
              child: const Icon(LucideIcons.plus, size: 24),
            )
          : null,
      bottomNavigationBar: !app.showProfile
          ? SafeArea(
              top: false,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: colors.bgCard,
                  border: Border(top: BorderSide(color: colors.border)),
                ),
                child: Row(
                  children: tabs.map((tab) {
                    final active = app.activeTab == tab.id;
                    final showDot = tab.id == 'focus' && app.focusRunning;
                    return Expanded(
                      child: InkWell(
                        key: tab.id == 'focus' ? _focusTabKey : null,
                        onTap: () => _switchToTab(app, tab.id),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          decoration: BoxDecoration(
                            color: active ? colors.blueBg : Colors.transparent,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Icon(
                                    tab.icon,
                                    size: 19,
                                    color:
                                        active ? colors.blue : colors.textMuted,
                                  ),
                                  if (showDot)
                                    Positioned(
                                      top: -2,
                                      right: -4,
                                      child: Container(
                                        width: 7,
                                        height: 7,
                                        decoration: BoxDecoration(
                                          color: colors.green,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                tab.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color:
                                      active ? colors.blue : colors.textMuted,
                                  fontSize: 10.5,
                                  fontWeight: active
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            )
          : null,
      body: SafeArea(
        bottom: app.showProfile,
        child: Column(
          children: [
            // TOP HEADER
            Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              decoration: BoxDecoration(
                color: colors.bgCard,
                border: Border(bottom: BorderSide(color: colors.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF3B6DF6), Color(0xFF482C93)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        alignment: Alignment.center,
                        child: Icon(MdiIcons.bookOpenPageVariant,
                            size: 20, color: Colors.white),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Study Planner',
                              style: TextStyle(
                                color: colors.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                              ),
                            ),
                            if (app.isOffline || app.pendingSyncCount > 0)
                              Row(
                                children: [
                                  Icon(
                                    app.isOffline
                                        ? MdiIcons.cloudOffOutline
                                        : MdiIcons.cloudSyncOutline,
                                    size: 11,
                                    color: app.isOffline
                                        ? colors.orange
                                        : colors.blue,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    app.isOffline
                                        ? 'Offline (${app.pendingSyncCount} pending)'
                                        : 'Syncing ${app.pendingSyncCount}...',
                                    style: TextStyle(
                                      color: app.isOffline
                                          ? colors.orange
                                          : colors.blue,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                      // CLICKABLE SCORE INDICATOR -> SCORE & BADGES SCREEN
                      InkWell(
                        key: _scoreKey,
                        onTap: () => ScoreBadgesScreen.open(context),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: colors.goldBg,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(color: colors.goldBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(MdiIcons.star, size: 13, color: colors.gold),
                          const SizedBox(width: 4),
                          Text(
                            '${app.totalEarnedPoints}',
                            style: TextStyle(
                              color: colors.goldLight,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () => app.setShowProfile(!app.showProfile),
                    borderRadius: BorderRadius.circular(20),
                    child: AvatarView(
                      avatar: app.userProfile['avatar']?.toString(),
                      avatarType:
                          app.userProfile['avatarType']?.toString() ?? 'auto',
                      size: 36,
                      showOnlineDot: !app.isOffline,
                      borderColor: app.showProfile ? colors.blue : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  // TOP-RIGHT 3-LINE HAMBURGER MENU -> OPENS LEFT-TO-RIGHT DRAWER
                  InkWell(
                    key: _menuKey,
                    onTap: () => _scaffoldKey.currentState?.openDrawer(),
                    borderRadius: BorderRadius.circular(11),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: colors.bgInput,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: colors.border),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        LucideIcons.menu,
                        size: 18,
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                    ],
                  ),
                  if (app.hasUnreadNews && unreadNews != null) ...[
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () async {
                        final id = unreadNews['id']?.toString() ?? '';
                        await NewsDetailDialog.show(
                          context,
                          unreadNews,
                          onOpenAllNews: () => app.setActiveTab('news'),
                        );
                        if (id.isNotEmpty) {
                          await app.markNewsItemRead(id);
                        }
                      },
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: colors.blueBg,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(color: colors.blueBorder),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: colors.red,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 7),
                            Icon(LucideIcons.megaphone,
                                size: 13, color: colors.blue),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                unreadNews['title']?.toString() ??
                                    'New StudyPlaner Announcement',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: colors.blueLight,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Read',
                              style: TextStyle(
                                color: colors.blue,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(LucideIcons.chevronRight,
                                size: 13, color: colors.blue),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            if (app.focusCompletionAlert != null &&
                (app.showProfile || app.activeTab != 'focus'))
              Container(
                margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: colors.greenBg,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: colors.greenBorder),
                ),
                child: Row(
                  children: [
                    Icon(LucideIcons.bellRing,
                        size: 16, color: colors.greenSoft),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            app.focusCompletionAlert!.title,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: colors.textPrimary,
                            ),
                          ),
                          Text(
                            app.focusCompletionAlert!.message,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        app.setShowProfile(false);
                        app.setActiveTab('focus');
                      },
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'Open',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: colors.greenSoft,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: app.dismissFocusCompletionAlert,
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          LucideIcons.x,
                          size: 15,
                          color: colors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // CONTENT
            Expanded(
              child: app.showProfile
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 640),
                          child: bodyContent,
                        ),
                      ),
                    )
                  : bodyContent,
            ),
          ],
        ),
      ),
        ),
        if (_showCoachMarks)
          CoachMarksOverlay(
            colors: colors,
            onFinish: _dismissCoachMarks,
            steps: [
              CoachMarkStep(
                targetKey: _fabKey,
                title: 'Add Study Tasks',
                description:
                    'Tap here to add study tasks & set reminders',
                icon: LucideIcons.plusCircle,
              ),
              CoachMarkStep(
                targetKey: _scoreKey,
                title: 'Score & Badges',
                description:
                    'Track your study points, streaks & badges',
                icon: MdiIcons.starOutline,
              ),
              CoachMarkStep(
                targetKey: _focusTabKey,
                title: 'Pomodoro Focus Timer',
                description:
                    'Use the 25/5 Pomodoro timer for deep study',
                icon: LucideIcons.timer,
              ),
              CoachMarkStep(
                targetKey: _menuKey,
                title: 'Menu & Settings',
                description:
                    'Access UniSelector, Theme, Widgets & Settings',
                icon: LucideIcons.menu,
              ),
            ],
          ),
      ],
      ),
    );
  }
}

class _KeepAliveTabPage extends StatefulWidget {
  final Widget child;
  const _KeepAliveTabPage({required this.child});

  @override
  State<_KeepAliveTabPage> createState() => _KeepAliveTabPageState();
}

class _KeepAliveTabPageState extends State<_KeepAliveTabPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
