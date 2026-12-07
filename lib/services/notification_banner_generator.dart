import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

enum NotificationBannerEmblem {
  countdown,
  morningPlan,
  taskReminder,
  streakFlame,
  announcement,
}

/// Offline `dart:ui` generator for crisp 800x400 dark-glass BigPicture
/// notification banners stored in `getTemporaryDirectory()`.
class NotificationBannerGenerator {
  static const int bannerWidth = 800;
  static const int bannerHeight = 400;

  static Future<Directory?> _bannerDir() async {
    if (kIsWeb) return null;
    try {
      final tmp = await getTemporaryDirectory();
      final dir = Directory('${tmp.path}/notif_banners');
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir;
    } catch (_) {
      return null;
    }
  }

  static String _safeKey(String raw) {
    final clean = raw.trim().replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return clean.isEmpty ? 'default' : clean;
  }

  /// 1. Idle / Distraction Study Nudge Banner
  static Future<String?> generateIdleNudgeBanner({
    int? daysLeft,
    required String streamLabel,
  }) {
    final hasDays = daysLeft != null && daysLeft >= 0;
    final headline = !hasDays
        ? 'Stay Locked In for G.C.E. A/L'
        : daysLeft == 0
            ? 'G.C.E. A/L Exam Day'
            : '$daysLeft Day${daysLeft == 1 ? '' : 's'} Left for G.C.E. A/L';
    final badgeText = streamLabel.trim().isNotEmpty
        ? streamLabel.trim().toUpperCase()
        : 'G.C.E. A/L STUDY NUDGE';
    return _renderAndSaveBanner(
      fileName: 'idle_nudge_${hasDays ? 'd$daysLeft' : 'open'}_${_safeKey(streamLabel.toLowerCase())}.png',
      badge: badgeText,
      title: headline,
      subtitle: 'Small daily progress beats last-minute panic',
      footerTag: '25-Min Focus Sprint Ready',
      accentColor: const Color(0xFF3B82F6),
      secondaryGlow: const Color(0xFF6366F1),
      emblem: NotificationBannerEmblem.countdown,
    );
  }

  /// 2. Morning Plan Banner
  static Future<String?> generateMorningPlanBanner({
    required int pendingCount,
    int? daysLeft,
  }) {
    final subtitle = pendingCount > 0
        ? '$pendingCount Pending ${pendingCount == 1 ? 'Task' : 'Tasks'} Queued for Today'
        : 'Map out your study priorities for a productive day';
    final footerTag = (daysLeft != null && daysLeft > 0)
        ? '$daysLeft Days Left for G.C.E. A/L'
        : 'Daily Study Plan';
    return _renderAndSaveBanner(
      fileName: 'morning_plan_${pendingCount}_${daysLeft ?? 'x'}.png',
      badge: 'MORNING STUDY BRIEF',
      title: "Today's Focus Plan",
      subtitle: subtitle,
      footerTag: footerTag,
      accentColor: const Color(0xFF0EA5E9),
      secondaryGlow: const Color(0xFF3B82F6),
      emblem: NotificationBannerEmblem.morningPlan,
    );
  }

  /// 3. Task / Class Reminder Banner
  static Future<String?> generateTaskReminderBanner({
    required String taskId,
    required String title,
    String? subject,
    String? dueDisplay,
  }) {
    final cleanSubject = (subject != null && subject.trim().isNotEmpty)
        ? subject.trim().toUpperCase()
        : 'STUDY TASK REMINDER';
    final cleanTitle =
        title.trim().isNotEmpty ? title.trim() : 'Scheduled Study Session';
    final cleanDue = (dueDisplay != null && dueDisplay.trim().isNotEmpty)
        ? 'Due $dueDisplay'
        : 'Tap to mark complete or launch Focus timer';
    return _renderAndSaveBanner(
      fileName: 'task_${taskId.hashCode & 0x7FFFFFFF}.png',
      badge: cleanSubject,
      title: cleanTitle,
      subtitle: cleanDue,
      footerTag: 'Study Reminder',
      accentColor: const Color(0xFF3B82F6),
      secondaryGlow: const Color(0xFF1D4ED8),
      emblem: NotificationBannerEmblem.taskReminder,
    );
  }

  /// 4. Streak Protection Banner
  static Future<String?> generateStreakProtectionBanner({
    required int streakDays,
    int? pendingCount,
  }) {
    final headline = streakDays > 0
        ? 'Protect Your $streakDays-Day Streak'
        : 'Build Your Study Streak';
    final subtitle = (pendingCount != null && pendingCount > 0)
        ? '$pendingCount pending ${pendingCount == 1 ? 'task' : 'tasks'} left before midnight'
        : 'Complete one study sprint before midnight to stay consistent';
    return _renderAndSaveBanner(
      fileName: 'streak_protect_${streakDays}_${pendingCount ?? 0}.png',
      badge: 'STREAK PROTECTION ALERT',
      title: headline,
      subtitle: subtitle,
      footerTag: streakDays > 0 ? '$streakDays-Day Active Streak' : 'Daily Consistency',
      accentColor: const Color(0xFFF59E0B),
      secondaryGlow: const Color(0xFFEA580C),
      emblem: NotificationBannerEmblem.streakFlame,
    );
  }

  /// 5. Generic High-Contrast Banner for Focus Complete, News, App Updates & Tests
  static Future<String?> generateGenericBanner({
    required String fileKey,
    required String badge,
    required String title,
    required String subtitle,
    String footerTag = 'StudyPlaner',
    Color accentColor = const Color(0xFF3B82F6),
    Color secondaryGlow = const Color(0xFF6366F1),
    NotificationBannerEmblem emblem = NotificationBannerEmblem.announcement,
  }) {
    return _renderAndSaveBanner(
      fileName: '${_safeKey(fileKey)}.png',
      badge: badge.toUpperCase(),
      title: title,
      subtitle: subtitle,
      footerTag: footerTag,
      accentColor: accentColor,
      secondaryGlow: secondaryGlow,
      emblem: emblem,
    );
  }

  static Future<String?> _renderAndSaveBanner({
    required String fileName,
    required String badge,
    required String title,
    required String subtitle,
    required String footerTag,
    required Color accentColor,
    required Color secondaryGlow,
    required NotificationBannerEmblem emblem,
  }) async {
    if (kIsWeb) return null;
    try {
      final dir = await _bannerDir();
      if (dir == null) return null;

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(
        recorder,
        Rect.fromLTWH(0, 0, bannerWidth.toDouble(), bannerHeight.toDouble()),
      );

      final w = bannerWidth.toDouble();
      final h = bannerHeight.toDouble();

      // Base dark navy-space gradient
      final bgPaint = Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(w, h),
          const [
            Color(0xFF050812),
            Color(0xFF0B1426),
            Color(0xFF0F1B33),
          ],
          const [0.0, 0.55, 1.0],
        );
      canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);

      // Luminous top-left accent glow
      final glowLeft = Paint()
        ..shader = ui.Gradient.radial(
          const Offset(110, 65),
          290,
          [
            accentColor.withOpacity(0.32),
            accentColor.withOpacity(0.0),
          ],
        );
      canvas.drawCircle(const Offset(110, 65), 290, glowLeft);

      // Luminous bottom-right secondary glow
      final glowRight = Paint()
        ..shader = ui.Gradient.radial(
          Offset(w - 95, h - 40),
          270,
          [
            secondaryGlow.withOpacity(0.28),
            secondaryGlow.withOpacity(0.0),
          ],
        );
      canvas.drawCircle(Offset(w - 95, h - 40), 270, glowRight);

      // Dark-glass card surface
      final cardRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(24, 22, w - 48, h - 44),
        const Radius.circular(28),
      );
      canvas.drawRRect(
        cardRect,
        Paint()..color = const Color.fromRGBO(15, 23, 42, 0.78),
      );
      canvas.drawRRect(
        cardRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = const Color.fromRGBO(255, 255, 255, 0.14),
      );

      // Top accent edge highlight inside glass card
      canvas.drawLine(
        const Offset(54, 23),
        Offset(w - 54, 23),
        Paint()
          ..strokeWidth = 2.0
          ..shader = ui.Gradient.linear(
            const Offset(54, 23),
            Offset(w - 54, 23),
            [
              accentColor.withOpacity(0.0),
              accentColor.withOpacity(0.75),
              accentColor.withOpacity(0.0),
            ],
            const [0.0, 0.5, 1.0],
          ),
      );

      // Right-side emblem halo card (matches 800x400 aspect ratio cleanly)
      final emblemCenter = Offset(w - 126, h / 2 - 12);
      canvas.drawCircle(
        emblemCenter,
        62,
        Paint()..color = accentColor.withOpacity(0.14),
      );
      canvas.drawCircle(
        emblemCenter,
        62,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = accentColor.withOpacity(0.40),
      );
      _drawEmblem(canvas, emblemCenter, emblem, accentColor);

      // Left column text layout (max width cleanly clears right emblem)
      const double textLeft = 56;
      const double textMaxWidth = 515;

      // Top pill badge
      final badgeParagraph = _buildParagraph(
        text: badge,
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: Color.lerp(accentColor, Colors.white, 0.45)!,
        maxWidth: textMaxWidth - 32,
        maxLines: 1,
        letterSpacing: 1.1,
      );
      final badgeWidth = math.min(
        textMaxWidth,
        badgeParagraph.maxIntrinsicWidth + 32,
      );
      final badgeRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(textLeft, 52, badgeWidth, 34),
        const Radius.circular(17),
      );
      canvas.drawRRect(
        badgeRect,
        Paint()..color = accentColor.withOpacity(0.16),
      );
      canvas.drawRRect(
        badgeRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = accentColor.withOpacity(0.45),
      );
      canvas.drawParagraph(
        badgeParagraph,
        Offset(textLeft + 16, 52 + (34 - badgeParagraph.height) / 2),
      );

      // Primary headline
      final titleFontSize = title.length > 34 ? 33.0 : 40.0;
      final titleParagraph = _buildParagraph(
        text: title,
        fontSize: titleFontSize,
        fontWeight: FontWeight.w800,
        color: Colors.white,
        maxWidth: textMaxWidth,
        maxLines: 2,
        height: 1.14,
      );
      const double titleTop = 108;
      canvas.drawParagraph(titleParagraph, const Offset(textLeft, titleTop));

      // Subtitle
      final subtitleTop = math.min(246.0, titleTop + titleParagraph.height + 14);
      final subtitleParagraph = _buildParagraph(
        text: subtitle,
        fontSize: 21,
        fontWeight: FontWeight.w500,
        color: const Color(0xFFCBD5E1),
        maxWidth: textMaxWidth,
        maxLines: 2,
        height: 1.32,
      );
      canvas.drawParagraph(subtitleParagraph, Offset(textLeft, subtitleTop));

      // Footer divider & subtle StudyPlaner branding
      canvas.drawLine(
        Offset(textLeft, h - 78),
        Offset(w - 56, h - 78),
        Paint()
          ..strokeWidth = 1.0
          ..color = const Color.fromRGBO(148, 163, 184, 0.18),
      );

      // Small rounded brand square at bottom-left
      final brandIconRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(textLeft, h - 62, 24, 24),
        const Radius.circular(7),
      );
      canvas.drawRRect(
        brandIconRect,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(textLeft, h - 62),
            Offset(textLeft + 24, h - 38),
            [accentColor, secondaryGlow],
          ),
      );
      _drawSmallBookMark(canvas, Offset(textLeft + 12, h - 50));

      final brandText = _buildParagraph(
        text: 'StudyPlaner  •  $footerTag',
        fontSize: 16.5,
        fontWeight: FontWeight.w700,
        color: const Color(0xFF94A3B8),
        maxWidth: w - 130,
        maxLines: 1,
      );
      canvas.drawParagraph(
        brandText,
        Offset(textLeft + 34, h - 62 + (24 - brandText.height) / 2),
      );

      final picture = recorder.endRecording();
      final image = await picture.toImage(bannerWidth, bannerHeight);
      picture.dispose();
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (byteData == null) return null;

      final outFile = File('${dir.path}/$fileName');
      await outFile.writeAsBytes(byteData.buffer.asUint8List(), flush: true);
      return outFile.path;
    } catch (e) {
      debugPrint('NotificationBannerGenerator error: $e');
      return null;
    }
  }

  static ui.Paragraph _buildParagraph({
    required String text,
    required double fontSize,
    required FontWeight fontWeight,
    required Color color,
    required double maxWidth,
    required int maxLines,
    double? height,
    double? letterSpacing,
  }) {
    final builder = ui.ParagraphBuilder(
      ui.ParagraphStyle(
        maxLines: maxLines,
        ellipsis: '...',
        fontSize: fontSize,
        fontWeight: fontWeight,
        height: height,
      ),
    )..pushStyle(
        ui.TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: fontWeight,
          height: height,
          letterSpacing: letterSpacing,
        ),
      );
    builder.addText(text);
    final paragraph = builder.build();
    paragraph.layout(ui.ParagraphConstraints(width: maxWidth));
    return paragraph;
  }

  static void _drawSmallBookMark(Canvas canvas, Offset c) {
    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(c.dx - 5, c.dy - 3)
      ..lineTo(c.dx, c.dy - 1)
      ..lineTo(c.dx + 5, c.dy - 3)
      ..lineTo(c.dx + 5, c.dy + 4)
      ..lineTo(c.dx, c.dy + 5.5)
      ..lineTo(c.dx - 5, c.dy + 4)
      ..close();
    canvas.drawPath(path, stroke);
  }

  static void _drawEmblem(
    Canvas canvas,
    Offset c,
    NotificationBannerEmblem emblem,
    Color accent,
  ) {
    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final accentFill = Paint()
      ..color = accent.withOpacity(0.9)
      ..style = PaintingStyle.fill;

    switch (emblem) {
      case NotificationBannerEmblem.streakFlame:
        final outer = Path()
          ..moveTo(c.dx + 2, c.dy - 34)
          ..cubicTo(
            c.dx + 22,
            c.dy - 16,
            c.dx + 28,
            c.dy + 4,
            c.dx + 20,
            c.dy + 20,
          )
          ..cubicTo(
            c.dx + 14,
            c.dy + 31,
            c.dx - 14,
            c.dy + 31,
            c.dx - 20,
            c.dy + 19,
          )
          ..cubicTo(
            c.dx - 27,
            c.dy + 4,
            c.dx - 17,
            c.dy - 14,
            c.dx - 4,
            c.dy - 21,
          )
          ..cubicTo(
            c.dx - 6,
            c.dy - 11,
            c.dx + 1,
            c.dy - 10,
            c.dx + 2,
            c.dy - 34,
          )
          ..close();
        canvas.drawPath(outer, accentFill);
        canvas.drawPath(outer, stroke);
        final inner = Path()
          ..moveTo(c.dx + 1, c.dy - 4)
          ..cubicTo(
            c.dx + 10,
            c.dy + 5,
            c.dx + 9,
            c.dy + 20,
            c.dx,
            c.dy + 21,
          )
          ..cubicTo(
            c.dx - 9,
            c.dy + 20,
            c.dx - 9,
            c.dy + 5,
            c.dx + 1,
            c.dy - 4,
          )
          ..close();
        canvas.drawPath(inner, Paint()..color = const Color(0xFFFDE68A));
        break;

      case NotificationBannerEmblem.morningPlan:
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: 46, height: 52),
          const Radius.circular(10),
        );
        canvas.drawRRect(rect, stroke);
        // Three crisp checklist bars
        for (int i = -1; i <= 1; i++) {
          final y = c.dy + i * 13.0;
          canvas.drawCircle(Offset(c.dx - 11, y), 2.5, accentFill);
          canvas.drawLine(
            Offset(c.dx - 3, y),
            Offset(c.dx + 14, y),
            stroke..strokeWidth = 3.4,
          );
        }
        break;

      case NotificationBannerEmblem.taskReminder:
        // Bell silhouette
        final bell = Path()
          ..moveTo(c.dx - 18, c.dy + 12)
          ..lineTo(c.dx + 18, c.dy + 12)
          ..cubicTo(
            c.dx + 15,
            c.dy + 6,
            c.dx + 15,
            c.dy - 16,
            c.dx,
            c.dy - 22,
          )
          ..cubicTo(
            c.dx - 15,
            c.dy - 16,
            c.dx - 15,
            c.dy + 6,
            c.dx - 18,
            c.dy + 12,
          )
          ..close();
        canvas.drawPath(bell, accentFill);
        canvas.drawPath(bell, stroke);
        canvas.drawArc(
          Rect.fromCircle(center: Offset(c.dx, c.dy + 16), radius: 5),
          0,
          math.pi,
          false,
          stroke,
        );
        break;

      case NotificationBannerEmblem.countdown:
      case NotificationBannerEmblem.announcement:
        // Graduation cap / focus circle
        final cap = Path()
          ..moveTo(c.dx, c.dy - 20)
          ..lineTo(c.dx + 28, c.dy - 6)
          ..lineTo(c.dx, c.dy + 8)
          ..lineTo(c.dx - 28, c.dy - 6)
          ..close();
        canvas.drawPath(cap, accentFill);
        canvas.drawPath(cap, stroke);
        final base = Path()
          ..moveTo(c.dx - 16, c.dy + 2)
          ..lineTo(c.dx - 16, c.dy + 16)
          ..quadraticBezierTo(c.dx, c.dy + 24, c.dx + 16, c.dy + 16)
          ..lineTo(c.dx + 16, c.dy + 2);
        canvas.drawPath(base, stroke);
        break;
    }
  }
}
