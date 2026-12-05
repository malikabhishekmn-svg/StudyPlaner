import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../widgets/avatar_view.dart';
import '../widgets/glass_card.dart';
import '../widgets/graphical_badge.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  bool _loading = false;
  bool _refreshing = false;
  String _error = '';
  List<LeaderboardRow> _rows = [];

  @override
  void initState() {
    super.initState();
    final app = context.read<AppProvider>();
    if (app.cachedLeaderboardRows.isNotEmpty) {
      // Frame-1 instant cache-first rendering with no blocking spinner
      _rows = app.cachedLeaderboardRows;
      _loading = false;
    } else {
      _loading = true;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load({bool forceRefresh = false}) async {
    if (!mounted) return;
    final app = context.read<AppProvider>();
    if (!forceRefresh && _rows.isNotEmpty && !app.shouldRefreshLeaderboard) {
      if (_loading) setState(() => _loading = false);
      return;
    }
    setState(() {
      if (_rows.isEmpty) {
        _loading = true;
      } else {
        _refreshing = true;
      }
      _error = '';
    });
    try {
      final data = await app.fetchLeaderboard(forceRefresh: forceRefresh);
      if (mounted) {
        setState(() {
          _rows = data;
          _loading = false;
          _refreshing = false;
        });
      }
    } catch (err) {
      if (mounted) {
        setState(() {
          if (_rows.isEmpty) _error = err.toString();
          _loading = false;
          _refreshing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;
    final showOnLeaderboard = app.userProfile['showInLeaderboard'] == true;
    final rows = app.cachedLeaderboardRows.isNotEmpty
        ? app.cachedLeaderboardRows
        : _rows;

    return GlassCard(
      child: Column(
        children: [
          Column(
            children: [
              Container(
                width: 58,
                height: 58,
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: colors.goldBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.goldBorder),
                ),
                alignment: Alignment.center,
                child: Icon(MdiIcons.trophy, size: 28, color: colors.gold),
              ),
              Text(
                'Leaderboard',
                style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Top 50 Students by Points',
                style: TextStyle(color: colors.textMuted, fontSize: 13),
              ),
              const SizedBox(height: 10),
              InkWell(
                onTap: _refreshing ? null : () => _load(forceRefresh: true),
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: colors.blueBg,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(color: colors.blueBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        LucideIcons.refreshCw,
                        size: 12,
                        color: colors.blue,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _refreshing ? 'Refreshing...' : 'Refresh',
                        style: TextStyle(
                          color: colors.blue,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (_loading && rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 34),
              child: Column(
                children: [
                  CircularProgressIndicator(color: colors.blue),
                  const SizedBox(height: 10),
                  Text(
                    'Loading leaderboard...',
                    style: TextStyle(color: colors.textMuted, fontSize: 13),
                  ),
                ],
              ),
            )
          else if (_error.isNotEmpty && rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 34),
              child: Column(
                children: [
                  Text(
                    'Failed to load leaderboard',
                    style: TextStyle(
                        color: colors.red, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _error,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.textMuted, fontSize: 13),
                  ),
                ],
              ),
            )
          else if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 34),
              child: Column(
                children: [
                  Icon(MdiIcons.accountGroupOutline,
                      size: 44, color: colors.textDim),
                  const SizedBox(height: 10),
                  Text(
                    'No one has joined the leaderboard yet!',
                    style: TextStyle(
                      color: colors.textSecondary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Be the first - enable "Show in Leaderboard" in your profile',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.textMuted, fontSize: 12),
                  ),
                ],
              ),
            )
          else
            Column(
              children: List.generate(rows.length, (idx) {
                final u = rows[idx];
                final rank = idx + 1;
                final isMe = app.user?.uid == u.uid;

                Color rankBg = colors.bgInput;
                Color rankBorder = colors.border;
                Color? medalColor;

                if (rank == 1) {
                  medalColor = const Color(0xFFF59E0B);
                  rankBg = colors.goldBg;
                  rankBorder = colors.goldBorder;
                } else if (rank == 2) {
                  medalColor = const Color(0xFF94A3B8);
                } else if (rank == 3) {
                  medalColor = const Color(0xFFEA580C);
                  rankBg = colors.orangeBg;
                  rankBorder = colors.orangeBorder;
                }

                return Container(
                  margin: EdgeInsets.only(bottom: idx < _rows.length - 1 ? 8 : 0),
                  padding: const EdgeInsets.symmetric(
                      vertical: 12, horizontal: 14),
                  decoration: BoxDecoration(
                    color: isMe ? colors.blueBg : rankBg,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: isMe ? colors.blue : rankBorder),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 36,
                        child: Center(
                          child: medalColor != null
                              ? Icon(MdiIcons.medal,
                                  size: 24, color: medalColor)
                              : Text(
                                  '#$rank',
                                  style: TextStyle(
                                    color: colors.textSecondary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          AvatarView(
                            avatar: u.avatar,
                            avatarType: u.avatarType,
                            size: 42,
                          ),
                          if (findAchievementById(u.latestBadgeId) != null)
                            Positioned(
                              right: -3,
                              bottom: -3,
                              child: Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  color: colors.bgCard,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: colors.borderActive,
                                    width: 1,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: GraphicalBadgeEmblem(
                                  achievement:
                                      findAchievementById(u.latestBadgeId)!,
                                  unlocked: true,
                                  size: 16,
                                  showRibbons: false,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    u.nickname,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: isMe
                                          ? colors.blue
                                          : colors.textPrimary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (isMe) ...[
                                  const SizedBox(width: 4),
                                  Text(
                                    '(You)',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: colors.blue,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 10,
                              runSpacing: 2,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(MdiIcons.checkCircleOutline,
                                        size: 12, color: colors.green),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${u.completedTasks} tasks',
                                      style: TextStyle(
                                          color: colors.textMuted, fontSize: 12),
                                    ),
                                  ],
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(MdiIcons.fire,
                                        size: 12, color: colors.orange),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${u.bestStreak} streak',
                                      style: TextStyle(
                                          color: colors.textMuted, fontSize: 12),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${u.points}',
                            style: TextStyle(
                              color: colors.gold,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'POINTS',
                            style: TextStyle(
                              color: colors.textMuted,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
            ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    showOnLeaderboard ? LucideIcons.eye : LucideIcons.eyeOff,
                    size: 16,
                    color: colors.blue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Show my name on Leaderboard',
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        showOnLeaderboard
                            ? 'Your rank & points are public'
                            : 'Your name is hidden from others',
                        style: TextStyle(
                          color: colors.textMuted,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: showOnLeaderboard,
                  activeColor: colors.blue,
                  onChanged: (_) async {
                    final wasVisible = app.userProfile['showInLeaderboard'] == true;
                    await app.toggleLeaderboardVisibility();
                    if (!mounted) return;
                    final isVisibleNow =
                        app.userProfile['showInLeaderboard'] == true;
                    if (wasVisible && !isVisibleNow) {
                      final myUid = app.user?.uid;
                      setState(() {
                        _rows = _rows.where((r) => r.uid != myUid).toList();
                      });
                    } else if (isVisibleNow) {
                      _load();
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
