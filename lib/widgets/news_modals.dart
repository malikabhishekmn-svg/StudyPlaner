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

String resolveNewsIconName(String? icon) {
  if (icon == null || icon.isEmpty) return 'bullhorn';
  final match = newsIcons.where((n) => n.id == icon);
  return match.isNotEmpty ? match.first.id : 'bullhorn';
}

class NewsFormModal extends StatefulWidget {
  final Map<String, dynamic>? editingNews;

  const NewsFormModal({super.key, this.editingNews});

  static Future<void> show(
    BuildContext context, {
    Map<String, dynamic>? editingNews,
  }) {
    return showDialog<void>(
      context: context,
      barrierColor: const Color.fromRGBO(15, 23, 42, 0.6),
      builder: (_) => NewsFormModal(editingNews: editingNews),
    );
  }

  @override
  State<NewsFormModal> createState() => _NewsFormModalState();
}

class _NewsFormModalState extends State<NewsFormModal> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _contentCtrl;
  late final TextEditingController _urlCtrl;
  late String _icon;
  String _error = '';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _titleCtrl =
        TextEditingController(text: widget.editingNews?['title']?.toString() ?? '');
    _contentCtrl =
        TextEditingController(text: widget.editingNews?['content']?.toString() ?? '');
    _urlCtrl = TextEditingController(
        text: widget.editingNews?['downloadUrl']?.toString() ?? '');
    _icon = resolveNewsIconName(widget.editingNews?['icon']?.toString());
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;
    final isEdit = widget.editingNews != null;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 480,
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colors.bgCard,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: colors.border),
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Column(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: colors.blueBg,
                        shape: BoxShape.circle,
                        border: Border.all(color: colors.blueBorder),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        isEdit ? MdiIcons.pencilOutline : MdiIcons.bullhornOutline,
                        size: 26,
                        color: colors.blue,
                      ),
                    ),
                    Text(
                      isEdit ? 'Edit News' : 'Add News',
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isEdit
                          ? 'Update the news post'
                          : 'Share an update with your users',
                      style: TextStyle(color: colors.textMuted, fontSize: 13),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (_error.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.redBg,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      border: Border.all(color: colors.redBorder),
                    ),
                    child: Text(
                      _error,
                      style: TextStyle(color: colors.redSoft, fontSize: 13),
                    ),
                  ),
                Text(
                  'TITLE',
                  style: TextStyle(
                    color: colors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _titleCtrl,
                  maxLength: 80,
                  style: TextStyle(color: colors.textPrimary, fontSize: 14),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: 'News title...',
                    hintStyle: TextStyle(color: colors.textDim),
                    filled: true,
                    fillColor: colors.bgInput,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: BorderSide(color: colors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: BorderSide(color: colors.blue),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'ICON (OPTIONAL)',
                  style: TextStyle(
                    color: colors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: newsIcons.map((ic) {
                    final selected = _icon == ic.id;
                    return InkWell(
                      onTap: () => setState(() => _icon = ic.id),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: selected ? colors.blue : colors.bgInput,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected ? colors.blue : colors.border,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          resolveMdiIcon(ic.id),
                          size: 20,
                          color: selected ? Colors.white : colors.blue,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Text(
                  'CONTENT',
                  style: TextStyle(
                    color: colors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _contentCtrl,
                  maxLines: 4,
                  maxLength: 500,
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(color: colors.textPrimary, fontSize: 14),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: "What's the news?",
                    hintStyle: TextStyle(color: colors.textDim),
                    filled: true,
                    fillColor: colors.bgInput,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: BorderSide(color: colors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: BorderSide(color: colors.blue),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${_contentCtrl.text.length} / 500 characters',
                  style: TextStyle(color: colors.textMuted, fontSize: 11),
                ),
                const SizedBox(height: 14),
                Text(
                  'DOWNLOAD / LINK URL (OPTIONAL)',
                  style: TextStyle(
                    color: colors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _urlCtrl,
                  keyboardType: TextInputType.url,
                  style: TextStyle(color: colors.textPrimary, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'https://example.com/study-planner.apk',
                    hintStyle: TextStyle(color: colors.textDim),
                    filled: true,
                    fillColor: colors.bgInput,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: BorderSide(color: colors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: BorderSide(color: colors.blue),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          backgroundColor: colors.bgInput,
                          side: BorderSide(color: colors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        icon: Icon(LucideIcons.x,
                            size: 14, color: colors.textSecondary),
                        label: Text(
                          'Cancel',
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _saving
                            ? null
                            : () async {
                                if (_titleCtrl.text.trim().isEmpty) {
                                  setState(() => _error = 'Title is required');
                                  return;
                                }
                                if (_contentCtrl.text.trim().isEmpty) {
                                  setState(() => _error = 'Content is required');
                                  return;
                                }
                                setState(() {
                                  _saving = true;
                                  _error = '';
                                });
                                try {
                                  if (isEdit) {
                                    await app.updateNews(
                                      widget.editingNews!['id'].toString(),
                                      title: _titleCtrl.text,
                                      content: _contentCtrl.text,
                                      icon: _icon,
                                      downloadUrl: _urlCtrl.text,
                                    );
                                  } else {
                                    await app.addNews(
                                      title: _titleCtrl.text,
                                      content: _contentCtrl.text,
                                      icon: _icon,
                                      downloadUrl: _urlCtrl.text,
                                    );
                                  }
                                  if (context.mounted) Navigator.of(context).pop();
                                } catch (err) {
                                  setState(() => _error = err.toString());
                                } finally {
                                  if (mounted) setState(() => _saving = false);
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          backgroundColor: colors.blue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        icon: const Icon(LucideIcons.check, size: 14),
                        label: Text(
                          _saving ? 'Saving...' : 'Save',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ManageNewsModal extends StatelessWidget {
  final VoidCallback onAdd;
  final void Function(Map<String, dynamic> item) onEdit;

  const ManageNewsModal({
    super.key,
    required this.onAdd,
    required this.onEdit,
  });

  static Future<void> show(
    BuildContext context, {
    required VoidCallback onAdd,
    required void Function(Map<String, dynamic> item) onEdit,
  }) {
    return showDialog<void>(
      context: context,
      barrierColor: const Color.fromRGBO(15, 23, 42, 0.6),
      builder: (_) => ManageNewsModal(onAdd: onAdd, onEdit: onEdit),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 480,
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colors.bgCard,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: colors.goldBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: colors.goldBorder),
                        ),
                        alignment: Alignment.center,
                        child: Icon(MdiIcons.newspaperVariantOutline,
                            size: 22, color: colors.gold),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Manage News',
                            style: TextStyle(
                              color: colors.textPrimary,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'ADMIN PANEL',
                            style: TextStyle(
                              color: colors.textMuted,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(LucideIcons.x, size: 17, color: colors.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  onAdd();
                },
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(46),
                  backgroundColor: colors.blue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
                icon: const Icon(LucideIcons.plus, size: 14),
                label: const Text(
                  'Add New News',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: app.allNews.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Text(
                          'No news yet. Click "Add New News" to create one!',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: colors.textMuted, fontSize: 13),
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: app.allNews.length,
                        itemBuilder: (context, idx) {
                          final item = app.allNews[idx];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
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
                                  child: Icon(
                                    resolveMdiIcon(resolveNewsIconName(
                                        item['icon']?.toString())),
                                    size: 18,
                                    color: colors.blue,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item['title']?.toString() ?? '',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: colors.textPrimary,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        formatNewsDate(
                                            item['createdAt']?.toString()),
                                        style: TextStyle(
                                          color: colors.textMuted,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                InkWell(
                                  onTap: () {
                                    Navigator.of(context).pop();
                                    onEdit(item);
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.all(9),
                                    child: Icon(LucideIcons.pencil,
                                        size: 14, color: colors.blue),
                                  ),
                                ),
                                InkWell(
                                  onTap: () =>
                                      app.deleteNews(item['id'].toString()),
                                  child: Padding(
                                    padding: const EdgeInsets.all(9),
                                    child: Icon(LucideIcons.trash2,
                                        size: 14, color: colors.red),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class NewsDetailDialog extends StatelessWidget {
  final Map<String, dynamic> newsItem;
  final VoidCallback? onOpenAllNews;

  const NewsDetailDialog({
    super.key,
    required this.newsItem,
    this.onOpenAllNews,
  });

  static Future<void> show(
    BuildContext context,
    Map<String, dynamic> newsItem, {
    VoidCallback? onOpenAllNews,
  }) {
    return showDialog<void>(
      context: context,
      barrierColor: const Color.fromRGBO(2, 6, 23, 0.72),
      builder: (_) => NewsDetailDialog(
        newsItem: newsItem,
        onOpenAllNews: onOpenAllNews,
      ),
    );
  }

  Widget _buildContentWithLinks(
    BuildContext context,
    String text,
    AppColors colors,
    AppProvider app,
  ) {
    final regex = RegExp(r'(https?://[^\s]+)', caseSensitive: false);
    final spans = <TextSpan>[];
    int lastEnd = 0;
    for (final m in regex.allMatches(text)) {
      if (m.start > lastEnd) {
        spans.add(TextSpan(text: text.substring(lastEnd, m.start)));
      }
      final url = m.group(0)!;
      spans.add(
        TextSpan(
          text: url,
          style: TextStyle(
            color: colors.blue,
            decoration: TextDecoration.underline,
            fontWeight: FontWeight.w600,
          ),
          recognizer: TapGestureRecognizer()
            ..onTap = () async {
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
            },
        ),
      );
      lastEnd = m.end;
    }
    if (lastEnd < text.length) {
      spans.add(TextSpan(text: text.substring(lastEnd)));
    }
    return RichText(
      text: TextSpan(
        style: TextStyle(
          color: colors.textSecondary,
          fontSize: 13.5,
          height: 1.55,
        ),
        children: spans,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;
    final title = newsItem['title']?.toString() ?? 'Announcement';
    final content = newsItem['content']?.toString() ?? '';
    final linkUrl = newsItem['linkUrl']?.toString().trim() ?? '';
    final dateStr = formatNewsDate(newsItem['createdAt']?.toString());
    final iconName = resolveNewsIconName(newsItem['icon']?.toString());

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(18),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 460,
          maxHeight: MediaQuery.of(context).size.height * 0.82,
        ),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colors.bgCard,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: colors.border),
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: colors.blueBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colors.blueBorder),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        resolveMdiIcon(iconName),
                        size: 20,
                        color: colors.blue,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ANNOUNCEMENT',
                            style: TextStyle(
                              color: colors.blue,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.9,
                            ),
                          ),
                          if (dateStr.isNotEmpty)
                            Text(
                              dateStr,
                              style: TextStyle(
                                color: colors.textMuted,
                                fontSize: 11.5,
                              ),
                            ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: colors.bgInput,
                          shape: BoxShape.circle,
                          border: Border.all(color: colors.border),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          LucideIcons.x,
                          size: 14,
                          color: colors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 10),
                _buildContentWithLinks(context, content, colors, app),
                if (linkUrl.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () async {
                      try {
                        final uri = Uri.parse(linkUrl);
                        if (await canLaunchUrl(uri)) {
                          await launchUrl(uri, mode: LaunchMode.externalApplication);
                        } else {
                          app.showToast('Cannot open this link.', type: 'error');
                        }
                      } catch (err) {
                        app.showToast('Failed to open link: $err', type: 'error');
                      }
                    },
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: colors.blueBg,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: colors.blueBorder),
                      ),
                      child: Row(
                        children: [
                          Icon(LucideIcons.externalLink,
                              size: 14, color: colors.blue),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              linkUrl,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: colors.blue,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (onOpenAllNews != null) ...[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            onOpenAllNews!();
                          },
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(44),
                            backgroundColor: colors.bgInput,
                            side: BorderSide(color: colors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                          ),
                          child: Text(
                            'View All News',
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.of(context).pop(),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size.fromHeight(44),
                          backgroundColor: colors.blue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        icon: const Icon(LucideIcons.check, size: 14),
                        label: const Text(
                          'Got It',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
