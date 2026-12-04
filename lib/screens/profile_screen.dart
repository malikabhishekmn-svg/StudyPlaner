import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../services/notification_service.dart';
import '../utils/helpers.dart';
import '../utils/uni_selector_data.dart';
import '../utils/z_score_calculator.dart';
import '../widgets/al_profile_editor_modal.dart';
import '../widgets/avatar_view.dart';
import '../widgets/glass_card.dart';
import '../widgets/graphical_badge.dart';
import '../widgets/news_modals.dart';
import '../widgets/notification_tone_modal.dart';
import '../widgets/profile_modals.dart';

class ProfileScreen extends StatelessWidget {
  final VoidCallback onBack;

  const ProfileScreen({super.key, required this.onBack});

  void _handleDeletePress(BuildContext context, AppProvider app) {
    if (app.isAdmin) {
      app.showConfirm(
        const ConfirmOptions(
          title: 'Admin Account Protected',
          message:
              'Admin accounts cannot be deleted from here. Please contact support if you need to delete this account.',
          icon: 'crown-outline',
          confirmText: 'OK',
          cancelText: '',
        ),
      );
      return;
    }
    DeleteAccountFlowDialog.show(context);
  }

  void _handleLogoutPress(AppProvider app) {
    app.showConfirm(
      ConfirmOptions(
        title: 'Logout?',
        message: 'Are you sure you want to sign out?',
        icon: 'logout',
        confirmText: 'Logout',
        danger: true,
        onConfirm: app.logout,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;

    final displayName = app.user?.displayName ?? 'Student';
    final email = app.user?.email ?? 'No email';
    final creationTime = app.user?.metadata.creationTime;
    final createdTime = creationTime != null
        ? DateFormat('MMM d, y').format(creationTime.toLocal())
        : '—';

    final totalTasks = app.allTasks.length;
    final completedTasks =
        app.allTasks.where((t) => t['completed'] == true).length;
    final pendingTasks = totalTasks - completedTasks;

    final levelInfo = getLevelInfo(app.totalEarnedPoints);
    final currentLevel = levelInfo.currentLevel;
    final nextLevel = levelInfo.nextLevel;
    final progressRange =
        nextLevel != null ? nextLevel.minPoints - currentLevel.minPoints : 1;
    final progressVal =
        nextLevel != null ? app.totalEarnedPoints - currentLevel.minPoints : 1;
    final progressPct = nextLevel != null
        ? (progressVal / progressRange).clamp(0.0, 1.0)
        : 1.0;

    final isDark = app.themeMode == 'dark';

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              onTap: onBack,
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: colors.bgCard,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(LucideIcons.arrowLeft, size: 14, color: colors.blue),
                    const SizedBox(width: 8),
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
          const SizedBox(height: 12),

          // POINTS & LEVEL PROGRESS
          GlassCard(
            variant: 'gold',
            padding: const EdgeInsets.all(18),
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(MdiIcons.star, size: 12, color: colors.gold),
                            const SizedBox(width: 5),
                            Text(
                              'TOTAL POINTS',
                              style: TextStyle(
                                color: colors.textMuted,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${app.totalEarnedPoints}',
                          style: TextStyle(
                            color: colors.gold,
                            fontSize: 40,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: currentLevel.color.withOpacity(0.125),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(
                            color: currentLevel.color.withOpacity(0.44)),
                      ),
                      child: Row(
                        children: [
                          Icon(MdiIcons.medal,
                              size: 14, color: currentLevel.color),
                          const SizedBox(width: 6),
                          Text(
                            currentLevel.name,
                            style: TextStyle(
                              color: currentLevel.color,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      nextLevel != null
                          ? '$progressVal / $progressRange'
                          : 'MAX',
                      style: TextStyle(
                        color: colors.goldLight,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Next: ${nextLevel != null ? nextLevel.name : 'Legend'}',
                      style: TextStyle(
                        color: colors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  height: 10,
                  decoration: BoxDecoration(
                    color: colors.bgCard,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(color: colors.goldBorder),
                  ),
                  clipBehavior: Clip.antiAlias,
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: progressPct,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [colors.goldDark, colors.gold],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // AVATAR & SUMMARY
          GlassCard(
            padding: const EdgeInsets.all(18),
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              children: [
                InkWell(
                  onTap: () => EmojiPickerModal.show(context),
                  borderRadius: BorderRadius.circular(48),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      AvatarView(
                        avatar: app.userProfile['avatar']?.toString(),
                        avatarType:
                            app.userProfile['avatarType']?.toString() ?? 'auto',
                        size: 96,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: colors.blue,
                            shape: BoxShape.circle,
                            border: Border.all(color: colors.bgCard, width: 2),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(LucideIcons.camera,
                              size: 13, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (app.latestUnlockedBadge != null) ...[
                  LatestBadgePill(
                    achievement: app.latestUnlockedBadge!,
                    colors: colors,
                  ),
                  const SizedBox(height: 8),
                ],
                Text(
                  'TAP AVATAR TO CHANGE',
                  style: TextStyle(
                    color: colors.textMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  displayName,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  email,
                  style: TextStyle(color: colors.textMuted, fontSize: 13),
                ),
                const SizedBox(height: 10),
                if (app.user?.emailVerified == true)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: colors.greenBg,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(color: colors.greenBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(LucideIcons.checkCircle2,
                            size: 12, color: colors.greenSoft),
                        const SizedBox(width: 6),
                        Text(
                          'Verified',
                          style: TextStyle(
                            color: colors.greenSoft,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Column(
                    children: [
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 10,
                        runSpacing: 6,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 5),
                            decoration: BoxDecoration(
                              color: colors.goldBg,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.pill),
                              border: Border.all(color: colors.goldBorder),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(LucideIcons.alertTriangle,
                                    size: 12, color: colors.goldLight),
                                const SizedBox(width: 6),
                                Text(
                                  'Email not verified',
                                  style: TextStyle(
                                    color: colors.goldLight,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          InkWell(
                            onTap: app.resendVerification,
                            child: Text(
                              'Resend',
                              style: TextStyle(
                                color: colors.blue,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: app.refreshUser,
                            child: Text(
                              'Refresh',
                              style: TextStyle(
                                color: colors.blue,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'If you do not see the verification link in your Inbox, please check your Spam or Junk folder.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: colors.textMuted,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    _MiniStatBox(
                      value: '$totalTasks',
                      label: 'TOTAL',
                      color: colors.textPrimary,
                      colors: colors,
                    ),
                    const SizedBox(width: 10),
                    _MiniStatBox(
                      value: '$completedTasks',
                      label: 'DONE',
                      color: colors.green,
                      colors: colors,
                    ),
                    const SizedBox(width: 10),
                    _MiniStatBox(
                      value: '$pendingTasks',
                      label: 'PENDING',
                      color: colors.blue,
                      colors: colors,
                    ),
                  ],
                ),
              ],
            ),
          ),

          // APPEARANCE & SYNC
          GlassCard(
            padding: const EdgeInsets.all(18),
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'APPEARANCE & SYNC',
                  style: TextStyle(
                    color: colors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 10),
                _ToggleMenuRow(
                  icon: isDark
                      ? MdiIcons.weatherNight
                      : MdiIcons.whiteBalanceSunny,
                  title: 'App Theme',
                  desc: isDark
                      ? 'AMOLED Dark Mode enabled'
                      : 'Clean Light Mode enabled',
                  pillText: isDark ? 'DARK' : 'LIGHT',
                  pillBg: colors.blueBg,
                  pillBorder: colors.blueBorder,
                  pillColor: colors.blue,
                  onTap: app.toggleThemeMode,
                  colors: colors,
                ),
                _ActionMenuRow(
                  icon: MdiIcons.musicNoteOutline,
                  title: 'Notification Sound',
                  desc:
                      'Current: ${NotificationService.getToneMeta(app.notificationTone).label} (Tap to preview & change)',
                  trailingIcon: LucideIcons.chevronRight,
                  trailingColor: colors.blue,
                  onTap: () => NotificationToneModal.show(context),
                  colors: colors,
                ),
                _ActionMenuRow(
                  icon: LucideIcons.bellRing,
                  title: 'Test Notification',
                  desc: 'Send a sample reminder using your phone notification sound',
                  trailingIcon: LucideIcons.chevronRight,
                  trailingColor: colors.green,
                  onTap: () => app.sendTestReminderNotification(),
                  colors: colors,
                ),
                _ActionMenuRow(
                  icon: MdiIcons.cloudSyncOutline,
                  title: 'Offline Sync Queue',
                  desc: app.isSyncing
                      ? 'Syncing changes...'
                      : app.pendingSyncCount > 0
                          ? '${app.pendingSyncCount} offline change(s) waiting to sync'
                          : 'All changes synced with cloud',
                  trailingIcon: LucideIcons.refreshCw,
                  trailingColor: colors.blue,
                  onTap: app.syncOfflineQueue,
                  colors: colors,
                  last: true,
                ),
              ],
            ),
          ),

          // ACCOUNT INFO
          GlassCard(
            padding: const EdgeInsets.all(18),
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ACCOUNT INFO',
                  style: TextStyle(
                    color: colors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 10),
                _InfoRow(
                    icon: LucideIcons.user,
                    label: 'Display Name',
                    value: displayName,
                    colors: colors),
                _InfoRow(
                    icon: LucideIcons.penTool,
                    label: 'Leaderboard Nickname',
                    value: app.userProfile['nickname']?.toString() ?? '—',
                    colors: colors),
                _InfoRow(
                    icon: LucideIcons.mail,
                    label: 'Email',
                    value: email,
                    colors: colors),
                _InfoRow(
                    icon: LucideIcons.shield,
                    label: 'Sign-in Method',
                    value: app.userProfile['authProvider'] == 'google'
                        ? 'Google Sign-In'
                        : 'Email & Password',
                    colors: colors),
                _InfoRow(
                    icon: MdiIcons.schoolOutline,
                    label: 'A/L Stream',
                    value: (app.userProfile['stream']?.toString().isNotEmpty == true)
                        ? resolveALStream(app.userProfile['stream']?.toString()).label
                        : 'Not set',
                    colors: colors),
                _InfoRow(
                    icon: LucideIcons.bookOpen,
                    label: 'A/L Subjects',
                    value: ((app.userProfile['subjects'] as List?)?.length == 3)
                        ? resolveUserALSubjects(
                            app.userProfile['stream']?.toString(),
                            app.userProfile['subjects'] as List<dynamic>?,
                          ).map((s) => s.name).join(', ')
                        : 'Not set',
                    colors: colors),
                _InfoRow(
                    icon: LucideIcons.mapPin,
                    label: 'Exam District',
                    value: (app.userProfile['district']?.toString().isNotEmpty == true)
                        ? sriLankaDistricts
                            .firstWhere(
                              (d) => d.id == app.userProfile['district'].toString(),
                              orElse: () => sriLankaDistricts.first,
                            )
                            .name
                        : 'Not set',
                    colors: colors),
                _InfoRow(
                    icon: MdiIcons.cakeVariantOutline,
                    label: 'Birthday',
                    value: (app.userProfile['birthday']?.toString().isNotEmpty == true)
                        ? app.userProfile['birthday'].toString()
                        : 'Not set',
                    colors: colors),
                _InfoRow(
                  icon: LucideIcons.calendar,
                  label: 'Member Since',
                  value: createdTime,
                  colors: colors,
                  last: true,
                ),
              ],
            ),
          ),

          // ACTIONS
          GlassCard(
            padding: const EdgeInsets.all(18),
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ACTIONS',
                  style: TextStyle(
                    color: colors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 10),
                _ActionMenuRow(
                  icon: MdiIcons.accountEditOutline,
                  title: 'Edit Profile & A/L Details',
                  desc: 'Name, Photo, Birthday, Exam Date, Stream, Subjects & District',
                  onTap: () => ALProfileEditorModal.show(context),
                  colors: colors,
                ),
                _ActionMenuRow(
                  icon: LucideIcons.userCheck,
                  title: 'Edit Display Name',
                  desc: 'Change your profile name',
                  onTap: () => EditNameModal.show(context),
                  colors: colors,
                ),
                _ActionMenuRow(
                  icon: LucideIcons.penTool,
                  title: 'Edit Nickname',
                  desc: 'Name shown on leaderboard',
                  onTap: () => EditNicknameModal.show(context),
                  colors: colors,
                ),
                _ActionMenuRow(
                  icon: LucideIcons.palette,
                  title: 'Change Avatar',
                  desc: 'Pick an icon or upload a photo',
                  onTap: () => EmojiPickerModal.show(context),
                  colors: colors,
                ),
                _ActionMenuRow(
                  icon: LucideIcons.key,
                  title: 'Change Password',
                  desc: 'Update your account password',
                  onTap: () => ChangePasswordModal.show(context),
                  colors: colors,
                ),
                _ActionMenuRow(
                  icon: LucideIcons.fileSpreadsheet,
                  title: 'Export to Excel (CSV)',
                  desc: 'Download or share your tasks spreadsheet',
                  onTap: app.exportTasksCsv,
                  colors: colors,
                ),
                _ActionMenuRow(
                  icon: LucideIcons.clipboardList,
                  title: 'Daily Summary',
                  desc: "View today's overview",
                  onTap: () => DailySummaryModal.show(context),
                  colors: colors,
                  last: true,
                ),
              ],
            ),
          ),

          // ADMIN TOOLS
          if (app.isAdmin)
            GlassCard(
              variant: 'gold',
              padding: const EdgeInsets.all(18),
              margin: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ADMIN TOOLS',
                    style: TextStyle(
                      color: colors.goldLight,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () => ManageNewsModal.show(
                      context,
                      onAdd: () => NewsFormModal.show(context),
                      onEdit: (item) =>
                          NewsFormModal.show(context, editingNews: item),
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 56),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.bgCard,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: colors.goldBorder),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: colors.goldBg,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            alignment: Alignment.center,
                            child: Icon(LucideIcons.newspaper,
                                size: 17, color: colors.gold),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Manage News',
                                  style: TextStyle(
                                    color: colors.textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  'Add / edit / delete news posts',
                                  style: TextStyle(
                                      color: colors.textMuted, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          Icon(LucideIcons.chevronRight,
                              size: 14, color: colors.gold),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // DANGER ZONE
          GlassCard(
            variant: 'danger',
            padding: const EdgeInsets.all(18),
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DANGER ZONE',
                  style: TextStyle(
                    color: colors.redSoft,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 10),
                InkWell(
                  onTap: () => _handleDeletePress(context, app),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 56),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.bgCard,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: colors.redBorder),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: colors.redBg,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          alignment: Alignment.center,
                          child: Icon(LucideIcons.userX,
                              size: 17, color: colors.red),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Delete Account',
                                style: TextStyle(
                                  color: colors.redSoft,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                'Permanently delete your account and all data',
                                style: TextStyle(
                                    color: colors.textMuted, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Icon(LucideIcons.chevronRight,
                            size: 14, color: colors.red),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ACCOUNT / LOGOUT
          GlassCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ACCOUNT',
                  style: TextStyle(
                    color: colors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 10),
                InkWell(
                  onTap: () => _handleLogoutPress(app),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 56),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.bgInput,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: colors.border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: colors.redBg,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          alignment: Alignment.center,
                          child: Icon(LucideIcons.logOut,
                              size: 17, color: colors.red),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Logout',
                                style: TextStyle(
                                  color: colors.textPrimary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                'Sign out from this account',
                                style: TextStyle(
                                    color: colors.textMuted, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Icon(LucideIcons.chevronRight,
                            size: 14, color: colors.textMuted),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStatBox extends StatelessWidget {
  final String value;
  final String label;
  final Color color;
  final AppColors colors;

  const _MiniStatBox({
    required this.value,
    required this.label,
    required this.color,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: colors.bgInput,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: colors.border),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: colors.textMuted,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final AppColors colors;
  final bool last;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.colors,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: last ? 0 : 8),
      padding: const EdgeInsets.all(12),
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
            child: Icon(icon, size: 15, color: colors.blue),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: TextStyle(
                    color: colors.textMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionMenuRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String desc;
  final IconData? trailingIcon;
  final Color? trailingColor;
  final VoidCallback onTap;
  final AppColors colors;
  final bool last;

  const _ActionMenuRow({
    required this.icon,
    required this.title,
    required this.desc,
    this.trailingIcon,
    this.trailingColor,
    required this.onTap,
    required this.colors,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colors.bgInput,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: colors.blueBg,
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 17, color: colors.blue),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      desc,
                      style: TextStyle(color: colors.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Icon(
                trailingIcon ?? LucideIcons.chevronRight,
                size: 14,
                color: trailingColor ?? colors.textDim,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToggleMenuRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String desc;
  final String pillText;
  final Color pillBg;
  final Color pillBorder;
  final Color pillColor;
  final VoidCallback onTap;
  final AppColors colors;

  const _ToggleMenuRow({
    required this.icon,
    required this.title,
    required this.desc,
    required this.pillText,
    required this.pillBg,
    required this.pillBorder,
    required this.pillColor,
    required this.onTap,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colors.bgInput,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: colors.blueBg,
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 17, color: colors.blue),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      desc,
                      style: TextStyle(color: colors.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: pillBg,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: pillBorder),
                ),
                child: Text(
                  pillText,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: pillColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
