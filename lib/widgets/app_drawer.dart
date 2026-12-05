import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../screens/tutorial_video_screen.dart';
import '../screens/widget_settings_screen.dart';
import 'al_profile_editor_modal.dart';
import 'app_update_modal.dart';
import 'profile_modals.dart';
import 'reviews_modal.dart';

class AppDrawer extends StatefulWidget {
  const AppDrawer({super.key});

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> {
  final Map<String, bool> _expanded = {
    'account': true,
    'academic': true,
    'app': true,
    'support': false,
  };

  void _handleLogout(BuildContext context, AppProvider app) {
    Navigator.of(context).pop();
    app.showConfirm(
      ConfirmOptions(
        title: 'Log Out?',
        message: 'Are you sure you want to sign out of your account?',
        icon: 'logout',
        confirmText: 'Log Out',
        danger: true,
        onConfirm: app.logout,
      ),
    );
  }

  Widget _buildSectionGroup({
    required String id,
    required String title,
    required IconData icon,
    required AppColors colors,
    required List<Widget> children,
  }) {
    final open = _expanded[id] ?? true;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: colors.bgInput.withOpacity(0.45),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded[id] = !open),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              child: Row(
                children: [
                  Icon(icon, size: 13, color: colors.blue),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        color: colors.textMuted,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                  Icon(
                    open ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                    size: 14,
                    color: colors.textMuted,
                  ),
                ],
              ),
            ),
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
              child: Column(children: children),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;
    final drawerWidth = MediaQuery.of(context).size.width * 0.65;
    final showInLeaderboard = app.userProfile['showInLeaderboard'] == true;
    final displayName = app.user?.displayName ?? 'Student';
    final email = app.user?.email ?? '';

    return Drawer(
      width: drawerWidth,
      backgroundColor: colors.bgCard,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(20)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // DRAWER HEADER
            Container(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: colors.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF3B6DF6), Color(0xFF482C93)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          MdiIcons.bookOpenPageVariant,
                          size: 20,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Study Planner',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: colors.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'v2.2.8',
                              style: TextStyle(
                                color: colors.textMuted,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Tooltip(
                        message: app.themeMode == 'dark'
                            ? 'Switch to Light Mode'
                            : 'Switch to Dark Mode',
                        child: InkWell(
                          onTap: app.toggleThemeMode,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: colors.bgInput,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.sm),
                              border: Border.all(color: colors.border),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              app.themeMode == 'dark'
                                  ? LucideIcons.sun
                                  : LucideIcons.moon,
                              size: 16,
                              color: app.themeMode == 'dark'
                                  ? colors.gold
                                  : colors.blue,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (email.isNotEmpty)
                    Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.textMuted,
                        fontSize: 11.5,
                      ),
                    ),
                ],
              ),
            ),

            // CATEGORIZED COMPACT MENU SECTIONS
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                children: [
                  _buildSectionGroup(
                    id: 'account',
                    title: 'ACCOUNT & PROFILE',
                    icon: LucideIcons.userCheck,
                    colors: colors,
                    children: [
                      _DrawerNavItem(
                        icon: MdiIcons.accountEditOutline,
                        title: 'Edit Profile & A/L Details',
                        subtitle: 'Avatar, bio, stream, subjects & exam',
                        colors: colors,
                        onTap: () {
                          Navigator.of(context).pop();
                          ALProfileEditorModal.show(context);
                        },
                      ),
                      _DrawerNavItem(
                        icon: LucideIcons.user,
                        title: 'Profile & Menu',
                        subtitle: 'Points, stats, settings & about',
                        active: app.showProfile,
                        colors: colors,
                        onTap: () {
                          Navigator.of(context).pop();
                          app.setShowProfile(true);
                        },
                      ),
                      _DrawerToggleItem(
                        icon: showInLeaderboard
                            ? LucideIcons.eye
                            : LucideIcons.eyeOff,
                        title: 'Show Leaderboard',
                        subtitle:
                            showInLeaderboard ? 'Visible to others' : 'Hidden',
                        enabled: showInLeaderboard,
                        colors: colors,
                        onTap: app.toggleLeaderboardVisibility,
                      ),
                    ],
                  ),
                  _buildSectionGroup(
                    id: 'academic',
                    title: 'ACADEMIC TOOLS',
                    icon: LucideIcons.graduationCap,
                    colors: colors,
                    children: [
                      _DrawerNavItem(
                        icon: LucideIcons.graduationCap,
                        title: 'UniSelector',
                        subtitle: 'Degrees filtered by your stream',
                        active:
                            !app.showProfile && app.activeTab == 'uniselector',
                        colors: colors,
                        onTap: () {
                          Navigator.of(context).pop();
                          app.setShowProfile(false);
                          app.setActiveTab('uniselector');
                        },
                      ),
                      _DrawerNavItem(
                        icon: LucideIcons.clipboardList,
                        title: 'Daily Summary',
                        subtitle: "Today's study overview",
                        colors: colors,
                        onTap: () {
                          Navigator.of(context).pop();
                          DailySummaryModal.show(context);
                        },
                      ),
                      _DrawerNavItem(
                        icon: LucideIcons.layoutGrid,
                        title: 'Widget Settings',
                        subtitle: 'Exam date & widget style',
                        colors: colors,
                        onTap: () {
                          Navigator.of(context).pop();
                          WidgetSettingsScreen.open(context);
                        },
                      ),
                    ],
                  ),
                  _buildSectionGroup(
                    id: 'app',
                    title: 'APP & SYNC',
                    icon: LucideIcons.sliders,
                    colors: colors,
                    children: [
                      _DrawerToggleItem(
                        icon: app.dailyMotivationEnabled
                            ? MdiIcons.bellRingOutline
                            : MdiIcons.bellOffOutline,
                        title: 'Daily Motivation',
                        subtitle: app.dailyMotivationEnabled
                            ? '8:00 AM & 6:00 PM boost'
                            : 'Reminders muted',
                        enabled: app.dailyMotivationEnabled,
                        colors: colors,
                        onTap: app.toggleDailyMotivation,
                      ),
                      _DrawerToggleItem(
                        icon: app.notificationSoundEnabled
                            ? LucideIcons.volume2
                            : LucideIcons.volumeX,
                        title: 'Notification Sound',
                        subtitle: app.notificationSoundEnabled
                            ? 'Alert tones enabled'
                            : 'Silent alerts',
                        enabled: app.notificationSoundEnabled,
                        colors: colors,
                        onTap: app.toggleNotificationSound,
                      ),
                      _DrawerNavItem(
                        icon: LucideIcons.bellRing,
                        title: 'Test Notification',
                        subtitle: 'Verify heads-up alert & sound',
                        colors: colors,
                        onTap: () {
                          Navigator.of(context).pop();
                          app.sendTestReminderNotification();
                        },
                      ),
                    ],
                  ),
                  _buildSectionGroup(
                    id: 'support',
                    title: 'SUPPORT & INFO',
                    icon: LucideIcons.info,
                    colors: colors,
                    children: [
                      _DrawerNavItem(
                        icon: LucideIcons.playCircle,
                        title: 'How It Works',
                        subtitle: 'Watch the app walkthrough',
                        colors: colors,
                        onTap: () {
                          Navigator.of(context).pop();
                          TutorialVideoScreen.open(context);
                        },
                      ),
                      _DrawerNavItem(
                        icon: MdiIcons.starOutline,
                        title: 'Reviews',
                        subtitle: 'Rate & send feedback',
                        colors: colors,
                        onTap: () {
                          Navigator.of(context).pop();
                          ReviewsModal.show(context);
                        },
                      ),
                      _DrawerNavItem(
                        icon: LucideIcons.downloadCloud,
                        title: 'Check for Updates',
                        subtitle: app.checkingForUpdates
                            ? 'Checking latest release...'
                            : (app.updateInfo != null
                                ? 'v${app.updateInfo!.latestVersion} available'
                                : 'Installed: v${app.installedAppVersion}'),
                        colors: colors,
                        onTap: () async {
                          final rootContext = Navigator.of(context).context;
                          Navigator.of(context).pop();
                          app.showToast('Checking for updates...', type: 'info');
                          final latest = await app.checkForUpdatesManually();
                          if (!rootContext.mounted) return;
                          if (latest != null) {
                            await AppUpdateModal.show(
                              rootContext,
                              info: latest,
                              installedVersion: app.installedAppVersion,
                            );
                          } else {
                            app.showToast(
                              'You are on the latest version (v${app.installedAppVersion}).',
                              type: 'success',
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // PINNED LOG OUT AT BOTTOM
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: colors.border)),
              ),
              child: InkWell(
                onTap: () => _handleLogout(context, app),
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: colors.redBg,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: colors.redBorder),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(LucideIcons.logOut, size: 16, color: colors.red),
                      const SizedBox(width: 8),
                      Text(
                        'Log Out',
                        style: TextStyle(
                          color: colors.redSoft,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerToggleItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool enabled;
  final AppColors colors;
  final VoidCallback onTap;

  const _DrawerToggleItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        margin: const EdgeInsets.only(bottom: 6),
        decoration: BoxDecoration(
          color: colors.bgCard,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: colors.blueBg,
                borderRadius: BorderRadius.circular(9),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 15, color: colors.blue),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: enabled ? colors.greenBg : colors.redBg,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(
                  color: enabled ? colors.greenBorder : colors.redBorder,
                ),
              ),
              child: Text(
                enabled ? 'ON' : 'OFF',
                style: TextStyle(
                  color: enabled ? colors.greenSoft : colors.redSoft,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerNavItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool active;
  final AppColors colors;
  final VoidCallback onTap;

  const _DrawerNavItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.active = false,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: active ? colors.blueBg : colors.bgCard,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: active ? colors.blueBorder : colors.border,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: active ? colors.blue : colors.blueBg,
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: Icon(
                  icon,
                  size: 15,
                  color: active ? Colors.white : colors.blue,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: active ? colors.blue : colors.textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                LucideIcons.chevronRight,
                size: 14,
                color: active ? colors.blue : colors.textDim,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
