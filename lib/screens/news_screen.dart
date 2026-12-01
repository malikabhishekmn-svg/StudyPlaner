import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constants/game_config.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../utils/helpers.dart';
import '../widgets/glass_card.dart';
import '../widgets/news_modals.dart';

final RegExp _urlRegex = RegExp(r'(https?://[^\s]+)', caseSensitive: false);

class NewsScreen extends StatelessWidget {
  const NewsScreen({super.key});

  Future<void> _openExternalUrl(BuildContext context, String url) async {
    final app = context.read<AppProvider>();
    if (url.trim().isEmpty) return;
    try {
      final uri = Uri.parse(url.trim());
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        app.showToast('Cannot open this link.', type: 'error');
      }
    } catch (err) {
      app.showToast('Failed to open link: $err', type: 'error');
    }
  }

  Widget _buildLinkedContent(
      BuildContext context, String content, AppColors colors) {
    final spans = <TextSpan>[];
    int lastEnd = 0;
    for (final match in _urlRegex.allMatches(content)) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(text: content.substring(lastEnd, match.start)));
      }
      final url = match.group(0)!;
      spans.add(
        TextSpan(
          text: url,
          style: TextStyle(
            color: colors.blue,
            decoration: TextDecoration.underline,
            fontWeight: FontWeight.w600,
          ),
          recognizer: TapGestureRecognizer()
            ..onTap = () => _openExternalUrl(context, url),
        ),
      );
      lastEnd = match.end;
    }
    if (lastEnd < content.length) {
      spans.add(TextSpan(text: content.substring(lastEnd)));
    }
    return RichText(
      text: TextSpan(
        style: TextStyle(
          color: colors.textSecondary,
          fontSize: 13,
          height: 1.54,
        ),
        children: spans,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;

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
                  color: colors.blueBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.blueBorder),
                ),
                alignment: Alignment.center,
                child: Icon(MdiIcons.bullhornOutline,
                    size: 26, color: colors.blue),
              ),
              Text(
                'News & Updates',
                style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Stay updated with the latest features',
                style: TextStyle(color: colors.textMuted, fontSize: 13),
              ),
              if (app.isAdmin) ...[
                const SizedBox(height: 12),
                InkWell(
                  onTap: () => NewsFormModal.show(context),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 40),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      color: colors.goldBg,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(color: colors.goldBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(LucideIcons.plus,
                            size: 13, color: colors.goldLight),
                        const SizedBox(width: 8),
                        Text(
                          'Add News Post (Admin)',
                          style: TextStyle(
                            color: colors.goldLight,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 18),
          if (app.allNews.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Column(
                children: [
                  Icon(MdiIcons.mailboxOutline, size: 44, color: colors.textDim),
                  const SizedBox(height: 8),
                  Text(
                    'No news yet',
                    style: TextStyle(
                      color: colors.textSecondary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Stay tuned for updates!',
                    style: TextStyle(color: colors.textMuted, fontSize: 12),
                  ),
                ],
              ),
            )
          else
            Column(
              children: List.generate(app.allNews.length, (idx) {
                final item = app.allNews[idx];
                final actionUrl = (item['downloadUrl'] ??
                        item['linkUrl'] ??
                        item['url'] ??
                        '')
                    .toString();
                final isApkOrDownload = item['downloadUrl'] != null &&
                    item['downloadUrl'].toString().isNotEmpty;

                return Container(
                  margin:
                      EdgeInsets.only(bottom: idx < app.allNews.length - 1 ? 10 : 0),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colors.bgInput,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: colors.border),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: colors.blueBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: colors.blueBorder),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          resolveMdiIcon(
                              resolveNewsIconName(item['icon']?.toString())),
                          size: 22,
                          color: colors.blue,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item['title']?.toString() ?? '',
                              style: TextStyle(
                                color: colors.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              formatNewsDate(item['createdAt']?.toString()),
                              style: TextStyle(
                                color: colors.textMuted,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            _buildLinkedContent(
                              context,
                              item['content']?.toString() ?? '',
                              colors,
                            ),
                            if (actionUrl.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              ElevatedButton.icon(
                                onPressed: () =>
                                    _openExternalUrl(context, actionUrl),
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(0, 38),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 8),
                                  backgroundColor: colors.blue,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.sm),
                                  ),
                                ),
                                icon: Icon(
                                  isApkOrDownload
                                      ? LucideIcons.download
                                      : LucideIcons.externalLink,
                                  size: 13,
                                ),
                                label: Text(
                                  isApkOrDownload
                                      ? 'Download Update'
                                      : 'Open Link',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (app.isAdmin)
                        Column(
                          children: [
                            InkWell(
                              onTap: () =>
                                  NewsFormModal.show(context, editingNews: item),
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Icon(LucideIcons.pencil,
                                    size: 14, color: colors.blue),
                              ),
                            ),
                            InkWell(
                              onTap: () =>
                                  app.deleteNews(item['id'].toString()),
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Icon(LucideIcons.trash2,
                                    size: 14, color: colors.red),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                );
              }),
            ),
        ],
      ),
    );
  }
}
