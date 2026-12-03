import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../constants/theme.dart';
import '../services/tutorial_service.dart';

class TutorialVideoPlayer extends StatefulWidget {
  final String videoUrl;
  final AppColors colors;
  final double borderRadius;

  const TutorialVideoPlayer({
    super.key,
    required this.videoUrl,
    required this.colors,
    this.borderRadius = AppRadius.lg,
  });

  @override
  State<TutorialVideoPlayer> createState() => _TutorialVideoPlayerState();
}

class _TutorialVideoPlayerState extends State<TutorialVideoPlayer> {
  WebViewController? _controller;
  String? _loadedVideoId;
  bool _loading = true;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _syncController();
  }

  @override
  void didUpdateWidget(covariant TutorialVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl != widget.videoUrl) {
      _syncController();
    }
  }

  void _syncController() {
    final videoId = TutorialService.extractYouTubeVideoId(widget.videoUrl);
    if (videoId == null) {
      _controller = null;
      _loadedVideoId = null;
      _loading = false;
      _loadFailed = false;
      return;
    }

    if (videoId == _loadedVideoId && _controller != null) return;
    _loadedVideoId = videoId;
    _loading = true;
    _loadFailed = false;

    final html = '''
<!DOCTYPE html>
<html>
<head>
<meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
<meta name="referrer" content="strict-origin-when-cross-origin">
<style>
  html, body {
    margin: 0;
    padding: 0;
    width: 100%;
    height: 100%;
    background-color: #000000;
    overflow: hidden;
  }
  iframe {
    width: 100%;
    height: 100%;
    border: 0;
  }
</style>
</head>
<body>
  <iframe
    src="https://www.youtube-nocookie.com/embed/$videoId?rel=0&modestbranding=1&playsinline=1"
    referrerpolicy="strict-origin-when-cross-origin"
    allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; fullscreen"
    allowfullscreen>
  </iframe>
</body>
</html>
''';

    final ctrl = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
          onWebResourceError: (error) {
            if (mounted && (error.isForMainFrame ?? true)) {
              setState(() {
                _loading = false;
                _loadFailed = true;
              });
            }
          },
        ),
      )
      ..loadHtmlString(html, baseUrl: 'https://www.youtube-nocookie.com');

    _controller = ctrl;
  }

  Future<void> _openExternal() async {
    final uri = Uri.tryParse(widget.videoUrl.trim());
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    final trimmedUrl = widget.videoUrl.trim();
    final videoId = TutorialService.extractYouTubeVideoId(trimmedUrl);

    if (trimmedUrl.isEmpty) {
      return _ComingSoonPlaceholder(
        colors: colors,
        borderRadius: widget.borderRadius,
      );
    }

    if (videoId == null || _loadFailed || _controller == null) {
      return Container(
        decoration: BoxDecoration(
          color: colors.bgInput,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: Border.all(color: colors.border),
        ),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: colors.blueBg,
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.blueBorder),
                  ),
                  child: Icon(
                    LucideIcons.playCircle,
                    size: 24,
                    color: colors.blue,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Watch Walkthrough Video',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _loadFailed
                      ? 'Unable to load inline player on this connection.'
                      : 'Open this tutorial link in your video player.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: colors.textMuted),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: _openExternal,
                  icon: const Icon(LucideIcons.externalLink, size: 15),
                  label: const Text('Open in YouTube'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          child: Container(
            color: Colors.black,
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  WebViewWidget(controller: _controller!),
                  if (_loading)
                    Container(
                      color: Colors.black,
                      alignment: Alignment.center,
                      child: SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: colors.blue,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: InkWell(
            onTap: _openExternal,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.externalLink,
                      size: 13, color: colors.blueSoft),
                  const SizedBox(width: 5),
                  Text(
                    'Open in YouTube',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: colors.blueSoft,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ComingSoonPlaceholder extends StatelessWidget {
  final AppColors colors;
  final double borderRadius;

  const _ComingSoonPlaceholder({
    required this.colors,
    required this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: colors.bgInput,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: colors.border),
      ),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: colors.blueBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.blueBorder),
                ),
                child: Icon(
                  LucideIcons.video,
                  size: 26,
                  color: colors.blueSoft,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Tutorial Video Coming Soon',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'A guided video walkthrough will appear here once published.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: colors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
