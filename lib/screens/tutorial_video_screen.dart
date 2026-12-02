import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../services/tutorial_service.dart';
import '../widgets/tutorial_video_player.dart';

class TutorialVideoScreen extends StatelessWidget {
  const TutorialVideoScreen({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const TutorialVideoScreen(),
      ),
    );
  }

  static const List<({IconData icon, String title, String description})>
      _featureGuides = [
    (
      icon: LucideIcons.compass,
      title: 'Getting Started',
      description:
          'Add your A/L stream subjects, set your exam target date, and personalize your theme in seconds.',
    ),
    (
      icon: LucideIcons.checkSquare,
      title: 'Task Planning',
      description:
          'Create tasks with deadlines, checklists, and custom alerts while earning points, streaks, and badges.',
    ),
    (
      icon: LucideIcons.timer,
      title: 'Pomodoro Focus Timer',
      description:
          'Run 25-minute focus sprints and breaks linked directly to active tasks, tracking daily study sessions.',
    ),
    (
      icon: LucideIcons.layoutGrid,
      title: 'Home Screen Widgets',
      description:
          'Pin live auto-updating A/L Countdown, Task List, and monthly Calendar widgets directly to your launcher.',
    ),
    (
      icon: LucideIcons.graduationCap,
      title: 'UniSelector',
      description:
          'Compare Sri Lankan university degree cutoffs by stream, district, and Z-Score to shortlist your goals.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;

    return Scaffold(
      backgroundColor: colors.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Header Bar
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 16, 12),
              decoration: BoxDecoration(
                color: colors.bgCard,
                border: Border(bottom: BorderSide(color: colors.border)),
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      LucideIcons.arrowLeft,
                      size: 20,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'How It Works',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: colors.textPrimary,
                          ),
                        ),
                        Text(
                          'Video guide & feature walkthrough',
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: colors.blueBg,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      border: Border.all(color: colors.blueBorder),
                    ),
                    child: Icon(
                      LucideIcons.playCircle,
                      size: 18,
                      color: colors.blue,
                    ),
                  ),
                ],
              ),
            ),

            // Body Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Live Video Section
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: colors.bgCard,
                            borderRadius: BorderRadius.circular(AppRadius.xl),
                            border: Border.all(color: colors.border),
                          ),
                          child: StreamBuilder<String>(
                            stream: TutorialService.watchTutorialVideoUrl(),
                            initialData: '',
                            builder: (context, snapshot) {
                              final url = snapshot.data ?? '';
                              return TutorialVideoPlayer(
                                videoUrl: url,
                                colors: colors,
                                borderRadius: AppRadius.md,
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 18),

                        Padding(
                          padding: const EdgeInsets.only(left: 4, bottom: 10),
                          child: Text(
                            'QUICK FEATURE OVERVIEW',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.9,
                              color: colors.textMuted,
                            ),
                          ),
                        ),

                        for (final item in _featureGuides)
                          Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: colors.bgCard,
                              borderRadius: BorderRadius.circular(AppRadius.lg),
                              border: Border.all(color: colors.border),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: colors.blueBg,
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.sm),
                                    border:
                                        Border.all(color: colors.blueBorder),
                                  ),
                                  alignment: Alignment.center,
                                  child: Icon(
                                    item.icon,
                                    size: 18,
                                    color: colors.blueSoft,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.title,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: colors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        item.description,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          height: 1.4,
                                          color: colors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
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
