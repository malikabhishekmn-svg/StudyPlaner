import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';

class _ToastPalette {
  final String title;
  final Color bg;
  final Color border;
  final Color accent;
  final Color badgeBg;
  final Color text;
  final Color subText;
  final IconData icon;

  const _ToastPalette({
    required this.title,
    required this.bg,
    required this.border,
    required this.accent,
    required this.badgeBg,
    required this.text,
    required this.subText,
    required this.icon,
  });
}

class ToastBanner extends StatefulWidget {
  const ToastBanner({super.key});

  @override
  State<ToastBanner> createState() => _ToastBannerState();
}

class _ToastBannerState extends State<ToastBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progressController;
  int? _lastToastId;

  @override
  void initState() {
    super.initState();
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    );
  }

  @override
  void dispose() {
    _progressController.dispose();
    super.dispose();
  }

  _ToastPalette _resolvePalette(String type, bool isDark) {
    if (isDark) {
      switch (type) {
        case 'task-added':
          return _ToastPalette(
            title: 'Task Added',
            bg: const Color(0xFF18181B),
            border: const Color.fromRGBO(59, 130, 246, 0.5),
            accent: const Color(0xFF3B82F6),
            badgeBg: const Color.fromRGBO(59, 130, 246, 0.18),
            text: const Color(0xFFFAFAFA),
            subText: const Color(0xFFD4D4D8),
            icon: MdiIcons.playlistCheck,
          );
        case 'task-completed':
          return _ToastPalette(
            title: 'Task Completed',
            bg: const Color(0xFF18181B),
            border: const Color.fromRGBO(251, 191, 36, 0.5),
            accent: const Color(0xFFFBBF24),
            badgeBg: const Color.fromRGBO(251, 191, 36, 0.18),
            text: const Color(0xFFFEF3C7),
            subText: const Color(0xFFFDE68A),
            icon: MdiIcons.starCircle,
          );
        case 'task-deleted':
          return _ToastPalette(
            title: 'Task Deleted',
            bg: const Color(0xFF18181B),
            border: const Color.fromRGBO(248, 113, 113, 0.5),
            accent: const Color(0xFFF87171),
            badgeBg: const Color.fromRGBO(248, 113, 113, 0.18),
            text: const Color(0xFFFEE2E2),
            subText: const Color(0xFFFCA5A5),
            icon: MdiIcons.trashCanOutline,
          );
        case 'points':
          return _ToastPalette(
            title: 'Points Earned',
            bg: const Color(0xFF18181B),
            border: const Color.fromRGBO(251, 191, 36, 0.5),
            accent: const Color(0xFFFBBF24),
            badgeBg: const Color.fromRGBO(251, 191, 36, 0.18),
            text: const Color(0xFFFEF3C7),
            subText: const Color(0xFFFDE68A),
            icon: MdiIcons.starCircle,
          );
        case 'achievement':
          return _ToastPalette(
            title: 'Achievement Unlocked',
            bg: const Color(0xFF18181B),
            border: const Color.fromRGBO(251, 191, 36, 0.55),
            accent: const Color(0xFFFBBF24),
            badgeBg: const Color.fromRGBO(251, 191, 36, 0.2),
            text: const Color(0xFFFEF3C7),
            subText: const Color(0xFFFDE68A),
            icon: MdiIcons.trophy,
          );
        case 'success':
          return _ToastPalette(
            title: 'Success',
            bg: const Color(0xFF18181B),
            border: const Color.fromRGBO(52, 211, 153, 0.45),
            accent: const Color(0xFF34D399),
            badgeBg: const Color.fromRGBO(52, 211, 153, 0.16),
            text: const Color(0xFFFAFAFA),
            subText: const Color(0xFFD4D4D8),
            icon: MdiIcons.checkCircle,
          );
        case 'error':
          return _ToastPalette(
            title: 'Action Failed',
            bg: const Color(0xFF1F1215),
            border: const Color.fromRGBO(248, 113, 113, 0.5),
            accent: const Color(0xFFF87171),
            badgeBg: const Color.fromRGBO(248, 113, 113, 0.18),
            text: const Color(0xFFFEE2E2),
            subText: const Color(0xFFFCA5A5),
            icon: MdiIcons.alertCircle,
          );
        default:
          return _ToastPalette(
            title: 'Notice',
            bg: const Color(0xFF18181B),
            border: const Color.fromRGBO(161, 161, 170, 0.4),
            accent: const Color(0xFF60A5FA),
            badgeBg: const Color.fromRGBO(59, 130, 246, 0.16),
            text: const Color(0xFFFAFAFA),
            subText: const Color(0xFFD4D4D8),
            icon: MdiIcons.information,
          );
      }
    } else {
      switch (type) {
        case 'task-added':
          return _ToastPalette(
            title: 'Task Added',
            bg: Colors.white,
            border: const Color(0xFFBFDBFE),
            accent: const Color(0xFF2563EB),
            badgeBg: const Color(0xFFEFF6FF),
            text: const Color(0xFF0F172A),
            subText: const Color(0xFF475569),
            icon: MdiIcons.playlistCheck,
          );
        case 'task-completed':
        case 'points':
          return _ToastPalette(
            title: type == 'points' ? 'Points Earned' : 'Task Completed',
            bg: Colors.white,
            border: const Color(0xFFFCD34D),
            accent: const Color(0xFFD97706),
            badgeBg: const Color(0xFFFEF3C7),
            text: const Color(0xFF0F172A),
            subText: const Color(0xFF92400E),
            icon: MdiIcons.starCircle,
          );
        case 'task-deleted':
          return _ToastPalette(
            title: 'Task Deleted',
            bg: Colors.white,
            border: const Color(0xFFFECACA),
            accent: const Color(0xFFDC2626),
            badgeBg: const Color(0xFFFEF2F2),
            text: const Color(0xFF0F172A),
            subText: const Color(0xFF991B1B),
            icon: MdiIcons.trashCanOutline,
          );
        case 'achievement':
          return _ToastPalette(
            title: 'Achievement Unlocked',
            bg: Colors.white,
            border: const Color(0xFFFCD34D),
            accent: const Color(0xFFD97706),
            badgeBg: const Color(0xFFFEF3C7),
            text: const Color(0xFF0F172A),
            subText: const Color(0xFF92400E),
            icon: MdiIcons.trophy,
          );
        case 'success':
          return _ToastPalette(
            title: 'Success',
            bg: Colors.white,
            border: const Color(0xFFA7F3D0),
            accent: const Color(0xFF059669),
            badgeBg: const Color(0xFFECFDF5),
            text: const Color(0xFF0F172A),
            subText: const Color(0xFF475569),
            icon: MdiIcons.checkCircle,
          );
        case 'error':
          return _ToastPalette(
            title: 'Action Failed',
            bg: const Color(0xFFFEF2F2),
            border: const Color(0xFFFECACA),
            accent: const Color(0xFFDC2626),
            badgeBg: const Color(0xFFFEE2E2),
            text: const Color(0xFF7F1D1D),
            subText: const Color(0xFF991B1B),
            icon: MdiIcons.alertCircle,
          );
        default:
          return _ToastPalette(
            title: 'Notice',
            bg: Colors.white,
            border: const Color(0xFFE2E8F0),
            accent: const Color(0xFF2563EB),
            badgeBg: const Color(0xFFEFF6FF),
            text: const Color(0xFF0F172A),
            subText: const Color(0xFF475569),
            icon: MdiIcons.information,
          );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final toast = app.toast;
    if (toast == null) {
      _lastToastId = null;
      return const SizedBox.shrink();
    }

    if (_lastToastId != toast.id) {
      _lastToastId = toast.id;
      _progressController.duration = Duration(milliseconds: toast.duration);
      _progressController.reverse(from: 1.0);
    }

    final cfg = _resolvePalette(toast.type, app.colors.isDark);
    final isDark = app.colors.isDark;
    final topPad = MediaQuery.of(context).padding.top;
    final glassBg = isDark
        ? Color.alphaBlend(cfg.accent.withOpacity(0.08), const Color(0xD90E1016))
        : Color.alphaBlend(cfg.accent.withOpacity(0.06), const Color(0xEBFFFFFF));

    return Positioned(
      top: topPad + 8 > 14 ? topPad + 8 : 14,
      left: 16,
      right: 16,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: TweenAnimationBuilder<double>(
            key: ValueKey<int>(toast.id),
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            builder: (context, animVal, child) {
              return Opacity(
                opacity: animVal.clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(0, -18 * (1.0 - animVal)),
                  child: child,
                ),
              );
            },
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: app.dismissToast,
                borderRadius: BorderRadius.circular(22),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: isDark
                            ? const Color.fromRGBO(0, 0, 0, 0.45)
                            : const Color.fromRGBO(15, 23, 42, 0.14),
                        offset: const Offset(0, 10),
                        blurRadius: 24,
                      ),
                      BoxShadow(
                        color: cfg.accent.withOpacity(isDark ? 0.14 : 0.08),
                        blurRadius: 16,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                      child: Container(
                        decoration: BoxDecoration(
                          color: glassBg,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: cfg.accent.withOpacity(isDark ? 0.42 : 0.35),
                            width: 1.1,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 10, 12, 9),
                              child: Row(
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: cfg.accent.withOpacity(0.16),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: cfg.accent.withOpacity(0.32),
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: Icon(
                                      cfg.icon,
                                      size: 18,
                                      color: cfg.accent,
                                    ),
                                  ),
                                  const SizedBox(width: 11),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          cfg.title.toUpperCase(),
                                          style: TextStyle(
                                            color: cfg.accent,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.7,
                                          ),
                                        ),
                                        const SizedBox(height: 1),
                                        Text(
                                          toast.message,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: cfg.text,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            height: 1.35,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(
                                    MdiIcons.close,
                                    size: 15,
                                    color: cfg.subText,
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              height: 2.5,
                              width: double.infinity,
                              color: isDark
                                  ? const Color.fromRGBO(255, 255, 255, 0.08)
                                  : const Color.fromRGBO(15, 23, 42, 0.06),
                              alignment: Alignment.centerLeft,
                              child: AnimatedBuilder(
                                animation: _progressController,
                                builder: (context, _) {
                                  return FractionallySizedBox(
                                    widthFactor: _progressController.value
                                        .clamp(0.0, 1.0),
                                    child: Container(
                                      height: 2.5,
                                      color: cfg.accent,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
