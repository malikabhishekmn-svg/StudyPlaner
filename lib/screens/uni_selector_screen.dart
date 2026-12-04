import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../utils/uni_selector_data.dart';
import '../utils/z_score_calculator.dart';
import '../widgets/al_profile_editor_modal.dart';
import '../widgets/glass_card.dart';

class UniSelectorScreen extends StatefulWidget {
  const UniSelectorScreen({super.key});

  @override
  State<UniSelectorScreen> createState() => _UniSelectorScreenState();
}

class _UniSelectorScreenState extends State<UniSelectorScreen> {
  final _searchCtrl = TextEditingController();
  late final TextEditingController _zCtrl;
  String _viewFilter = 'all'; // 'all' | 'eligible' | 'saved'
  double? _lastSyncedZ;

  @override
  void initState() {
    super.initState();
    final initialZ = context.read<AppProvider>().uniZScore;
    _lastSyncedZ = initialZ;
    _zCtrl = TextEditingController(text: initialZ.toStringAsFixed(4));
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _zCtrl.dispose();
    super.dispose();
  }

  void _showDistrictPicker(BuildContext context, AppProvider app) {
    final colors = app.colors;
    final queryCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      barrierColor: const Color.fromRGBO(2, 6, 23, 0.72),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final q = queryCtrl.text.trim().toLowerCase();
          final filtered = q.isEmpty
              ? sriLankaDistricts
              : sriLankaDistricts
                  .where((d) => d.name.toLowerCase().contains(q))
                  .toList();

          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 420,
                maxHeight: MediaQuery.of(context).size.height * 0.78,
              ),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: colors.bgCard,
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Select District',
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          icon: Icon(LucideIcons.x,
                              size: 16, color: colors.textMuted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: queryCtrl,
                      onChanged: (_) => setModalState(() {}),
                      style: TextStyle(color: colors.textPrimary, fontSize: 13),
                      decoration: InputDecoration(
                        prefixIcon: Icon(LucideIcons.search,
                            size: 14, color: colors.textMuted),
                        hintText: 'Search Sri Lankan district...',
                        hintStyle: TextStyle(color: colors.textDim),
                        filled: true,
                        fillColor: colors.bgInput,
                        contentPadding: const EdgeInsets.symmetric(vertical: 10),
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
                    const SizedBox(height: 10),
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: filtered.length,
                        itemBuilder: (context, idx) {
                          final d = filtered[idx];
                          final active = d.id == app.uniDistrictId;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: InkWell(
                              onTap: () {
                                app.updateUniSelectorFilters(districtId: d.id);
                                Navigator.of(ctx).pop();
                              },
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 11),
                                decoration: BoxDecoration(
                                  color: active ? colors.blueBg : colors.bgInput,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.md),
                                  border: Border.all(
                                    color: active ? colors.blue : colors.border,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          LucideIcons.mapPin,
                                          size: 14,
                                          color: active
                                              ? colors.blue
                                              : colors.textMuted,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          d.name,
                                          style: TextStyle(
                                            color: active
                                                ? colors.blue
                                                : colors.textPrimary,
                                            fontSize: 13.5,
                                            fontWeight: active
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (active)
                                      Icon(LucideIcons.check,
                                          size: 14, color: colors.blue),
                                  ],
                                ),
                              ),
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
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;

    if (_lastSyncedZ != app.uniZScore) {
      _lastSyncedZ = app.uniZScore;
      _zCtrl.text = app.uniZScore.toStringAsFixed(4);
    }

    final district = sriLankaDistricts.firstWhere(
      (d) => d.id == app.uniDistrictId,
      orElse: () => sriLankaDistricts.first,
    );
    final userZ = double.tryParse(_zCtrl.text.trim()) ?? app.uniZScore;
    final hasValidZ = !userZ.isNaN && userZ >= -3.0 && userZ <= 4.0;

    final registeredStreamRaw =
        app.userProfile['stream']?.toString().trim() ?? '';
    final resolvedAL = resolveALStream(
      registeredStreamRaw.isNotEmpty ? registeredStreamRaw : app.uniStreamId,
    );
    final lockedStreamId = uniStreams.any((s) => s.id == resolvedAL.id)
        ? resolvedAL.id
        : (app.uniStreamId.isNotEmpty ? app.uniStreamId : uniStreams.first.id);
    final lockedStreamOption = uniStreams.firstWhere(
      (s) => s.id == lockedStreamId,
      orElse: () => uniStreams.first,
    );

    final streamPrograms = _viewFilter == 'saved'
        ? uniDegreePrograms
            .where((p) =>
                p.streamId == lockedStreamId &&
                app.savedDegreeIds.contains(p.id))
            .toList()
        : uniDegreePrograms
            .where((p) => p.streamId == lockedStreamId)
            .toList();

    final search = _searchCtrl.text.trim().toLowerCase();
    final searched = search.isEmpty
        ? streamPrograms
        : streamPrograms.where((p) {
            return p.university.toLowerCase().contains(search) ||
                p.universityShort.toLowerCase().contains(search) ||
                p.degreeName.toLowerCase().contains(search) ||
                p.faculty.toLowerCase().contains(search) ||
                p.minRequirements.toLowerCase().contains(search);
          }).toList();

    final eligibleCountInStream = uniDegreePrograms
        .where((p) => p.streamId == lockedStreamId)
        .where((p) => hasValidZ && userZ >= p.cutoffForDistrict(district))
        .length;

    final displayed = _viewFilter == 'eligible'
        ? searched
            .where((p) => hasValidZ && userZ >= p.cutoffForDistrict(district))
            .toList()
        : searched;

    displayed.sort((a, b) {
      final cutA = a.cutoffForDistrict(district);
      final cutB = b.cutoffForDistrict(district);
      final elA = hasValidZ && userZ >= cutA ? 0 : 1;
      final elB = hasValidZ && userZ >= cutB ? 0 : 1;
      if (elA != elB) return elA.compareTo(elB);
      return cutB.compareTo(cutA);
    });

    final savedCount = uniDegreePrograms
        .where((p) =>
            p.streamId == lockedStreamId && app.savedDegreeIds.contains(p.id))
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // HEADER & FILTERS
        GlassCard(
          margin: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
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
                    child: Icon(LucideIcons.graduationCap,
                        size: 20, color: colors.blue),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'UniSelector',
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Sri Lankan State University & Course Finder',
                          style: TextStyle(color: colors.textMuted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Search bar
              TextField(
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                style: TextStyle(color: colors.textPrimary, fontSize: 13.5),
                decoration: InputDecoration(
                  prefixIcon: Icon(LucideIcons.search,
                      size: 15, color: colors.textMuted),
                  suffixIcon: _searchCtrl.text.trim().isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() {});
                          },
                          icon: Icon(LucideIcons.x,
                              size: 14, color: colors.textMuted),
                        )
                      : null,
                  hintText: 'Search university, degree, or faculty...',
                  hintStyle: TextStyle(color: colors.textDim),
                  filled: true,
                  fillColor: colors.bgInput,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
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

              // Registered A/L Stream (Locked to Profile)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'YOUR REGISTERED A/L STREAM',
                    style: TextStyle(
                      color: colors.textMuted,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  InkWell(
                    onTap: () => ALProfileEditorModal.show(context),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      child: Text(
                        'Edit Stream in Profile',
                        style: TextStyle(
                          color: colors.blue,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: colors.blueBg,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: colors.blueBorder),
                ),
                child: Row(
                  children: [
                    Icon(MdiIcons.schoolOutline, size: 16, color: colors.blue),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        lockedStreamOption.label,
                        style: TextStyle(
                          color: colors.blueLight,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${uniDegreePrograms.where((p) => p.streamId == lockedStreamId).length} courses',
                      style: TextStyle(
                        color: colors.blue,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // District + Z-Score row
              Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'DISTRICT',
                          style: TextStyle(
                            color: colors.textMuted,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: () => _showDistrictPicker(context, app),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          child: Container(
                            height: 46,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: colors.bgInput,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              border: Border.all(color: colors.border),
                            ),
                            child: Row(
                              children: [
                                Icon(LucideIcons.mapPin,
                                    size: 14, color: colors.blue),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    district.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: colors.textPrimary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Icon(LucideIcons.chevronDown,
                                    size: 13, color: colors.textMuted),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'YOUR Z-SCORE',
                          style: TextStyle(
                            color: colors.textMuted,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _zCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true, signed: true),
                          maxLength: 7,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: '1.5000',
                            hintStyle: TextStyle(color: colors.textDim),
                            filled: true,
                            fillColor: colors.bgInput,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 12),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              borderSide: BorderSide(
                                color: hasValidZ ? colors.border : colors.red,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              borderSide: BorderSide(
                                color: hasValidZ ? colors.blue : colors.red,
                              ),
                            ),
                          ),
                          onChanged: (txt) {
                            final parsed = double.tryParse(txt.trim());
                            if (parsed != null &&
                                parsed >= -3.0 &&
                                parsed <= 4.0) {
                              _lastSyncedZ = parsed;
                              app.updateUniSelectorFilters(zScore: parsed);
                            } else {
                              setState(() {});
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Filter Mode Segmented Tabs
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: colors.bgInput,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  children: [
                    _FilterTab(
                      label: 'All',
                      active: _viewFilter == 'all',
                      colors: colors,
                      onTap: () => setState(() => _viewFilter = 'all'),
                    ),
                    _FilterTab(
                      label: 'Eligible ($eligibleCountInStream)',
                      active: _viewFilter == 'eligible',
                      colors: colors,
                      onTap: () => setState(() => _viewFilter = 'eligible'),
                    ),
                    _FilterTab(
                      label: 'Saved ($savedCount)',
                      active: _viewFilter == 'saved',
                      colors: colors,
                      onTap: () => setState(() => _viewFilter = 'saved'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // SUMMARY BAR
        GlassCard(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
          child: Row(
            children: [
              _SummaryStat(
                label: 'ELIGIBLE',
                value: '$eligibleCountInStream',
                color: colors.green,
                labelColor: colors.textMuted,
              ),
              _SummaryStat(
                label: 'SHOWING',
                value: '${displayed.length}',
                color: colors.blue,
                labelColor: colors.textMuted,
              ),
              _SummaryStat(
                label: 'TARGETS',
                value: '$savedCount',
                color: colors.gold,
                labelColor: colors.textMuted,
              ),
            ],
          ),
        ),

        // DEGREE PROGRAMS LIST
        if (displayed.isEmpty)
          GlassCard(
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
            child: Column(
              children: [
                Icon(
                  _viewFilter == 'saved'
                      ? LucideIcons.bookmark
                      : MdiIcons.schoolOutline,
                  size: 38,
                  color: colors.textDim,
                ),
                const SizedBox(height: 10),
                Text(
                  _viewFilter == 'saved'
                      ? 'No saved target degrees yet. Tap the bookmark icon on any course to save it.'
                      : _viewFilter == 'eligible'
                          ? 'No programs match this Z-Score in ${district.name}. Try switching to "All" to see needed Z-Scores.'
                          : 'No university programs matched your search.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.textMuted, fontSize: 13.5),
                ),
              ],
            ),
          )
        else
          ...displayed.map((prog) {
            final cutoff = prog.cutoffForDistrict(district);
            final diff = hasValidZ ? (userZ - cutoff) : 0.0;
            final isEligible = hasValidZ && diff >= 0;
            final isClose = hasValidZ && !isEligible && diff >= -0.20;
            final isSaved = app.savedDegreeIds.contains(prog.id);

            final statusColor = isEligible
                ? colors.green
                : isClose
                    ? colors.orange
                    : colors.red;
            final statusBg = isEligible
                ? colors.greenBg
                : isClose
                    ? colors.orangeBg
                    : colors.redBg;
            final statusBorder = isEligible
                ? colors.greenBorder
                : isClose
                    ? colors.orangeBorder
                    : colors.redBorder;
            final statusText = !hasValidZ
                ? 'Enter Z-Score'
                : isEligible
                    ? 'Eligible (+${diff.toStringAsFixed(4)})'
                    : '${diff.toStringAsFixed(4)} needed';

            final progressRatio = hasValidZ && cutoff > 0
                ? (userZ / cutoff).clamp(0.0, 1.0)
                : 0.0;

            return GlassCard(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 5),
                        decoration: BoxDecoration(
                          color: colors.blueBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: colors.blueBorder),
                        ),
                        child: Text(
                          prog.universityShort,
                          style: TextStyle(
                            color: colors.blue,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              prog.university,
                              style: TextStyle(
                                color: colors.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              prog.faculty,
                              style: TextStyle(
                                color: colors.textMuted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      InkWell(
                        onTap: () => app.toggleSavedDegree(prog.id),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: isSaved ? colors.goldBg : colors.bgInput,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isSaved ? colors.goldBorder : colors.border,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            isSaved
                                ? MdiIcons.bookmark
                                : MdiIcons.bookmarkOutline,
                            size: 18,
                            color: isSaved ? colors.gold : colors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    prog.degreeName,
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      height: 1.32,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Z-SCORE COMPARISON ROW
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: colors.bgInput,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            border: Border.all(color: colors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${district.name.toUpperCase()} CUTOFF Z',
                                style: TextStyle(
                                  color: colors.textMuted,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                cutoff.toStringAsFixed(4),
                                style: TextStyle(
                                  color: colors.textPrimary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: statusBg,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: Border.all(color: statusBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isEligible
                                      ? LucideIcons.checkCircle2
                                      : LucideIcons.trendingUp,
                                  size: 12,
                                  color: statusColor,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  isEligible
                                      ? 'ELIGIBLE'
                                      : isClose
                                          ? 'CLOSE TARGET'
                                          : 'TARGET GAP',
                                  style: TextStyle(
                                    color: statusColor,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              statusText,
                              style: TextStyle(
                                color: statusColor,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Z-Score Progress Comparison Bar
                  Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: colors.bgInput,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    clipBehavior: Clip.antiAlias,
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: progressRatio,
                      child: Container(color: statusColor),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Metadata: Duration & Minimum Subject Requirements
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: colors.purpleBg,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(color: colors.purpleBorder),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(LucideIcons.clock,
                                size: 11, color: colors.purpleSoft),
                            const SizedBox(width: 4),
                            Text(
                              prog.duration,
                              style: TextStyle(
                                color: colors.purpleSoft,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.bgInput,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      border: Border.all(color: colors.border),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(MdiIcons.fileDocumentCheckOutline,
                            size: 14, color: colors.blue),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            prog.minRequirements,
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 11.5,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),

        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: colors.bgCard,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(MdiIcons.informationOutline,
                  size: 14, color: colors.textMuted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Cutoff Z-Scores shown are representative Sri Lankan UGC reference baselines by district. Official annual UGC handbook cutoffs apply for university admissions.',
                  style: TextStyle(
                    color: colors.textMuted,
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FilterTab extends StatelessWidget {
  final String label;
  final bool active;
  final AppColors colors;
  final VoidCallback onTap;

  const _FilterTab({
    required this.label,
    required this.active,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: active ? colors.blue : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: active ? Colors.white : colors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final Color labelColor;

  const _SummaryStat({
    required this.label,
    required this.value,
    required this.color,
    required this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: labelColor,
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
            ),
          ),
        ],
      ),
    );
  }
}
