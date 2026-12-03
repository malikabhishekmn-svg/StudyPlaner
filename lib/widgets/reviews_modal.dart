import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';

class ReviewsModal extends StatefulWidget {
  const ReviewsModal({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => const ReviewsModal(),
    );
  }

  @override
  State<ReviewsModal> createState() => _ReviewsModalState();
}

class _ReviewsModalState extends State<ReviewsModal> {
  int _rating = 5;
  final TextEditingController _commentCtrl = TextEditingController();
  bool _submitting = false;
  bool _submitted = false;
  bool _loadedExisting = false;
  bool _loadingCommunity = true;
  ReviewsSummary _community = const ReviewsSummary(
    averageRating: 0.0,
    totalCount: 0,
    recentReviews: [],
  );

  @override
  void initState() {
    super.initState();
    final app = context.read<AppProvider>();
    // Render cached user review & cached community summary IMMEDIATELY on frame 1
    final cachedUser = app.cachedUserReview;
    if (cachedUser != null) {
      final savedRating = (cachedUser['rating'] as num?)?.toInt();
      if (savedRating != null && savedRating >= 1 && savedRating <= 5) {
        _rating = savedRating;
      }
      _commentCtrl.text = cachedUser['comment']?.toString() ?? '';
      _loadedExisting = true;
    }
    _community = app.cachedCommunityReviews;
    _loadingCommunity = false;
    _refreshInBackground();
  }

  Future<void> _refreshInBackground() async {
    final app = context.read<AppProvider>();
    final savedFuture = app.getSavedReview();
    final communityFuture = app.fetchCommunityReviews();
    final saved = await savedFuture;
    final community = await communityFuture;

    if (!mounted) return;
    setState(() {
      if (saved != null && !_submitting) {
        final savedRating = (saved['rating'] as num?)?.toInt();
        if (savedRating != null && savedRating >= 1 && savedRating <= 5 && !_loadedExisting) {
          _rating = savedRating;
        }
        if (!_loadedExisting && _commentCtrl.text.isEmpty) {
          _commentCtrl.text = saved['comment']?.toString() ?? '';
        }
        _loadedExisting = true;
      }
      _community = community;
      _loadingCommunity = false;
    });
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  String _ratingLabel(int stars) {
    switch (stars) {
      case 1:
        return 'Needs work';
      case 2:
        return 'Fair';
      case 3:
        return 'Good';
      case 4:
        return 'Great';
      case 5:
        return 'Excellent';
      default:
        return '';
    }
  }

  String _formatReviewDate(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '';
    return DateFormat('MMM d, yyyy').format(dt);
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    final app = context.read<AppProvider>();
    final ok = await app.submitReview(
      rating: _rating,
      comment: _commentCtrl.text,
    );
    final updatedCommunity = await app.fetchCommunityReviews();
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _submitted = ok;
      _loadedExisting = ok || _loadedExisting;
      _community = updatedCommunity;
    });
  }

  Widget _buildStarRow(double value, double size, AppColors colors) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (idx) {
        final pos = idx + 1;
        IconData icon;
        Color color;
        if (value >= pos - 0.25) {
          icon = MdiIcons.star;
          color = colors.gold;
        } else if (value >= pos - 0.75) {
          icon = MdiIcons.starHalfFull;
          color = colors.gold;
        } else {
          icon = MdiIcons.starOutline;
          color = colors.textDim;
        }
        return Icon(icon, size: size, color: color);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;

    return Dialog(
      backgroundColor: colors.bgCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        side: BorderSide(color: colors.border),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440, maxHeight: 680),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Modal Header
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: colors.goldBg,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      border: Border.all(color: colors.goldBorder),
                    ),
                    child: Icon(
                      MdiIcons.starOutline,
                      size: 20,
                      color: colors.gold,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _loadedExisting ? 'Your Review & Ratings' : 'Rate StudyPlaner',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: colors.textPrimary,
                          ),
                        ),
                        Text(
                          'Community feedback & suggestions',
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      LucideIcons.x,
                      size: 18,
                      color: colors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Community Average Rating Banner
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.bgInput,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: colors.border),
                ),
                child: _loadingCommunity
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colors.gold,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Loading community ratings...',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: colors.textMuted,
                            ),
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    _community.totalCount > 0
                                        ? _community.averageRating.toStringAsFixed(1)
                                        : '—',
                                    style: TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w800,
                                      color: colors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '/ 5.0',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: colors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              _buildStarRow(_community.averageRating, 16, colors),
                            ],
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: colors.goldBg,
                                    borderRadius: BorderRadius.circular(AppRadius.pill),
                                    border: Border.all(color: colors.goldBorder),
                                  ),
                                  child: Text(
                                    'Community Rating',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: colors.gold,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _community.totalCount == 0
                                      ? 'Be the first to review'
                                      : 'Based on ${_community.totalCount} ${_community.totalCount == 1 ? 'review' : 'reviews'}',
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: colors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 14),

              if (_submitted)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.greenBg,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: colors.greenBorder),
                  ),
                  child: Column(
                    children: [
                      Icon(LucideIcons.checkCircle2,
                          size: 28, color: colors.greenSoft),
                      const SizedBox(height: 8),
                      Text(
                        'Review Saved',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Your $_rating-star feedback has been recorded. You can edit it anytime.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () =>
                                  setState(() => _submitted = false),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: colors.border),
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.md),
                                ),
                              ),
                              child: Text(
                                'Edit Review',
                                style: TextStyle(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => Navigator.of(context).pop(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: colors.blue,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.md),
                                ),
                              ),
                              child: const Text(
                                'Done',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                )
              else ...[
                // Interactive Star Rating Selector (One Review Per User)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    color: colors.bgInput,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: colors.border),
                  ),
                  child: Column(
                    children: [
                      if (_loadedExisting)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            'EDITING YOUR SUBMITTED REVIEW',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: colors.blueSoft,
                            ),
                          ),
                        ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(5, (idx) {
                          final star = idx + 1;
                          final filled = star <= _rating;
                          return IconButton(
                            onPressed: () => setState(() => _rating = star),
                            visualDensity: VisualDensity.compact,
                            icon: Icon(
                              filled ? MdiIcons.star : MdiIcons.starOutline,
                              size: 30,
                              color: filled ? colors.gold : colors.textDim,
                            ),
                          );
                        }),
                      ),
                      Text(
                        '$_rating / 5 • ${_ratingLabel(_rating)}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: colors.gold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                TextField(
                  controller: _commentCtrl,
                  maxLines: 3,
                  maxLength: 500,
                  style: TextStyle(
                    fontSize: 13,
                    color: colors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText:
                        'What do you enjoy or what should we improve? (Optional)',
                    hintStyle: TextStyle(
                      fontSize: 12.5,
                      color: colors.textDim,
                    ),
                    filled: true,
                    fillColor: colors.bgInput,
                    counterStyle: TextStyle(
                      fontSize: 11,
                      color: colors.textMuted,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: BorderSide(color: colors.border),
                    ),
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
                const SizedBox(height: 8),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _submitting
                            ? null
                            : () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: colors.border),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        child: Text(
                          'Close',
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: _submitting ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colors.blue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        child: _submitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                _loadedExisting
                                    ? 'Edit & Update'
                                    : 'Submit Review',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ],

              // Recent Community Reviews List
              if (_community.recentReviews.isNotEmpty) ...[
                const SizedBox(height: 18),
                Text(
                  'RECENT COMMUNITY REVIEWS',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: colors.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                for (final rev in _community.recentReviews.take(10))
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: colors.bgInput,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: colors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                rev['userName']?.toString().isNotEmpty == true
                                    ? rev['userName'].toString()
                                    : 'Student',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: colors.textPrimary,
                                ),
                              ),
                            ),
                            _buildStarRow(
                              ((rev['rating'] as num?)?.toDouble() ?? 5.0),
                              13,
                              colors,
                            ),
                          ],
                        ),
                        if ((rev['comment']?.toString().trim() ?? '')
                            .isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Text(
                            rev['comment'].toString().trim(),
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.35,
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                        if (_formatReviewDate(rev['updatedAt']?.toString())
                            .isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            _formatReviewDate(rev['updatedAt']?.toString()),
                            style: TextStyle(
                              fontSize: 10,
                              color: colors.textDim,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
