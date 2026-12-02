import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../screens/widget_settings_screen.dart';
import 'profile_modals.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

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
                              'v2.1.1',
                              style: TextStyle(
                                color: colors.textMuted,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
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

            // MENU ITEMS
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
                children: [
                  // Show Leaderboard (Toggle moved from Profile)
                  InkWell(
                    onTap: app.toggleLeaderboardVisibility,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 11),
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: colors.bgInput,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: colors.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: colors.blueBg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              showInLeaderboard
                                  ? LucideIcons.eye
                                  : LucideIcons.eyeOff,
                              size: 16,
                              color: colors.blue,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Show Leaderboard',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: colors.textPrimary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  showInLeaderboard ? 'Visible to others' : 'Hidden',
                                  style: TextStyle(
                                    color: colors.textMuted,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: showInLeaderboard
                                  ? colors.greenBg
                                  : colors.redBg,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.pill),
                              border: Border.all(
                                color: showInLeaderboard
                                    ? colors.greenBorder
                                    : colors.redBorder,
                              ),
                            ),
                            child: Text(
                              showInLeaderboard ? 'ON' : 'OFF',
                              style: TextStyle(
                                color: showInLeaderboard
                                    ? colors.greenSoft
                                    : colors.redSoft,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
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
                    icon: LucideIcons.graduationCap,
                    title: 'UniSelector',
                    subtitle: 'A/L degree & Z-Score finder',
                    active: !app.showProfile && app.activeTab == 'uniselector',
                    colors: colors,
                    onTap: () {
                      Navigator.of(context).pop();
                      app.setShowProfile(false);
                      app.setActiveTab('uniselector');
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
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: active ? colors.blueBg : colors.bgInput,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: active ? colors.blueBorder : colors.border,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: active ? colors.blue : colors.blueBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(
                  icon,
                  size: 16,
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
