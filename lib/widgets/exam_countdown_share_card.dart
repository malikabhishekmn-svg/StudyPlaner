import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../utils/helpers.dart';
import '../utils/study_tree.dart';
import '../utils/z_score_calculator.dart';

class ExamCountdownShareCard extends StatelessWidget {
  final String streamLabel;
  final int daysLeft;
  final String headline;
  final String targetDateLabel;
  final int currentStreak;
  final int totalFocusMinutes;

  const ExamCountdownShareCard({
    super.key,
    required this.streamLabel,
    required this.daysLeft,
    required this.headline,
    required this.targetDateLabel,
    required this.currentStreak,
    required this.totalFocusMinutes,
  });

  @override
  Widget build(BuildContext context) {
    final focusHoursText = '${(totalFocusMinutes / 60).toStringAsFixed(1)} hrs';
    final streakText = '$currentStreak ${currentStreak == 1 ? 'Day' : 'Days'}';

    return Container(
      width: 380,
      height: 520,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF050812),
            Color(0xFF0B1325),
            Color(0xFF101B35),
          ],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: const Color.fromRGBO(148, 163, 184, 0.22),
          width: 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            top: -70,
            left: -60,
            child: Container(
              width: 240,
              height: 240,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Color.fromRGBO(59, 130, 246, 0.34),
                    Color.fromRGBO(59, 130, 246, 0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -80,
            right: -60,
            child: Container(
              width: 260,
              height: 260,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Color.fromRGBO(139, 92, 246, 0.28),
                    Color.fromRGBO(139, 92, 246, 0.0),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
              decoration: BoxDecoration(
                color: const Color.fromRGBO(15, 23, 42, 0.72),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: const Color.fromRGBO(255, 255, 255, 0.12),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 11, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color.fromRGBO(59, 130, 246, 0.16),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(
                            color: const Color.fromRGBO(96, 165, 250, 0.38),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              MdiIcons.schoolOutline,
                              size: 13,
                              color: const Color(0xFF60A5FA),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              streamLabel.toUpperCase(),
                              style: const TextStyle(
                                color: Color(0xFF93C5FD),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.7,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        LucideIcons.sparkles,
                        size: 16,
                        color: Color(0xFF60A5FA),
                      ),
                    ],
                  ),
                  Column(
                    children: [
                      Text(
                        '$daysLeft',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 82,
                          fontWeight: FontWeight.w900,
                          height: 0.98,
                          letterSpacing: -2.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        headline,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFFF8FAFC),
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        targetDateLabel,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _ShareStatTile(
                              icon: LucideIcons.flame,
                              iconColor: const Color(0xFFF59E0B),
                              iconBg: const Color.fromRGBO(245, 158, 11, 0.16),
                              label: 'STUDY STREAK',
                              value: streakText,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _ShareStatTile(
                              icon: LucideIcons.timer,
                              iconColor: const Color(0xFF3B82F6),
                              iconBg: const Color.fromRGBO(59, 130, 246, 0.16),
                              label: 'FOCUS HOURS',
                              value: focusHoursText,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Container(
                        height: 1,
                        color: const Color.fromRGBO(148, 163, 184, 0.16),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF3B82F6), Color(0xFF6366F1)],
                              ),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              MdiIcons.school,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'StudyPlaner',
                            style: TextStyle(
                              color: Color(0xFFE2E8F0),
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const Text(
                            '  |  A/L Study Tracker',
                            style: TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShareStatTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String label;
  final String value;

  const _ShareStatTile({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: const Color.fromRGBO(30, 41, 59, 0.65),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color.fromRGBO(148, 163, 184, 0.16),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(7),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 13, color: iconColor),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> shareExamCountdownCard({
  required BuildContext context,
  required AppProvider app,
}) async {
  final countdown = formatExamCountdown(app.examDate, 'days');
  if (!countdown.isSet) {
    app.showToast('Set your target A/L Exam Date first.', type: 'info');
    return;
  }

  final streamId = app.userProfile['stream']?.toString() ?? app.uniStreamId;
  final streamInfo = resolveALStream(streamId);
  final parsedTarget = parseExamDateLocal(app.examDate);
  final targetDateLabel = parsedTarget != null
      ? 'Target Date: ${DateFormat('MMM d, y').format(parsedTarget)}'
      : 'G.C.E. Advanced Level';

  final headline = countdown.isPast
      ? 'G.C.E. A/L Completed'
      : countdown.days == 0
          ? 'Exam Day for G.C.E. A/L'
          : '${countdown.days} ${countdown.days == 1 ? 'Day' : 'Days'} Left for G.C.E. A/L';

  final currentStreak = (app.userStats['currentStreak'] as num?)?.toInt() ?? 0;
  final totalFocusMins =
      math.max(app.totalFocusMinutesAccumulated, app.todayFocusMinutes);

  final overlay = Overlay.of(context, rootOverlay: true);
  final boundaryKey = GlobalKey();
  late final OverlayEntry entry;

  entry = OverlayEntry(
    builder: (_) => Positioned(
      left: -2400,
      top: 0,
      child: IgnorePointer(
        child: Material(
          type: MaterialType.transparency,
          child: Directionality(
            textDirection: ui.TextDirection.ltr,
            child: RepaintBoundary(
              key: boundaryKey,
              child: ExamCountdownShareCard(
                streamLabel: streamInfo.label,
                daysLeft: countdown.days,
                headline: headline,
                targetDateLabel: targetDateLabel,
                currentStreak: currentStreak,
                totalFocusMinutes: totalFocusMins,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  overlay.insert(entry);
  try {
    await WidgetsBinding.instance.endOfFrame;
    await Future<void>.delayed(const Duration(milliseconds: 30));
    final renderObj = boundaryKey.currentContext?.findRenderObject();
    if (renderObj is! RenderRepaintBoundary) {
      throw Exception('Unable to render countdown share card.');
    }
    final image = await renderObj.toImage(pixelRatio: 3.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (byteData == null) {
      throw Exception('Failed to encode countdown share card.');
    }

    final tmpDir = await getTemporaryDirectory();
    final outFile = File('${tmpDir.path}/studyplaner_countdown.png');
    await outFile.writeAsBytes(
      byteData.buffer.asUint8List(),
      flush: true,
    );

    await Share.shareXFiles(
      [XFile(outFile.path, mimeType: 'image/png')],
      text: '$headline — Tracked with StudyPlaner',
    );
  } finally {
    entry.remove();
  }
}
