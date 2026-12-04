import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../utils/uni_selector_data.dart';
import '../utils/z_score_calculator.dart';
import 'al_profile_editor_modal.dart';
import 'glass_card.dart';

String _formatSignedZ(double val) {
  if (val.isNaN) return '0.0000';
  return '${val >= 0 ? '+' : ''}${val.toStringAsFixed(4)}';
}

class ZScoreCalculatorCard extends StatefulWidget {
  const ZScoreCalculatorCard({super.key});

  @override
  State<ZScoreCalculatorCard> createState() => _ZScoreCalculatorCardState();
}

class _ZScoreCalculatorCardState extends State<ZScoreCalculatorCard> {
  final List<TextEditingController> _markControllers = [
    TextEditingController(text: '75'),
    TextEditingController(text: '72'),
    TextEditingController(text: '68'),
  ];

  @override
  void dispose() {
    for (final c in _markControllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final colors = app.colors;
    final profile = app.userProfile;

    final hasRegisteredProfile =
        (profile['stream']?.toString().trim().isNotEmpty == true) &&
            ((profile['subjects'] as List?)?.length == 3);
    final stream = resolveALStream(profile['stream']?.toString() ?? app.uniStreamId);
    final subjects = resolveUserALSubjects(
      stream.id,
      profile['subjects'] as List<dynamic>?,
    );
    final distId = profile['district']?.toString() ?? app.uniDistrictId;
    final district = sriLankaDistricts.firstWhere(
      (d) => d.id == distId,
      orElse: () => sriLankaDistricts.first,
    );

    final entries = List.generate(3, (idx) {
      final subj = subjects[idx];
      final raw = _markControllers[idx].text.trim();
      final parsed = raw.isEmpty ? double.nan : (double.tryParse(raw) ?? double.nan);
      return ZScoreEntry(subject: subj, mark: parsed);
    });

    final hasInvalidMark = _markControllers.any((c) {
      final txt = c.text.trim();
      if (txt.isEmpty) return true;
      final n = double.tryParse(txt);
      return n == null || n < 0 || n > 100;
    });

    final result = hasInvalidMark ? null : calculateALZScore(entries);

    return Column(
      children: [
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.blueBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colors.blueBorder),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      MdiIcons.calculatorVariantOutline,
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
                          'G.C.E. A/L Z-Score Calculator',
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Locked to your registered A/L Stream & 3 Subjects',
                          style: TextStyle(color: colors.textMuted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () => ALProfileEditorModal.show(context),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: colors.blueBg,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(color: colors.blueBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.slidersHorizontal, size: 12, color: colors.blue),
                          const SizedBox(width: 5),
                          Text(
                            'Edit',
                            style: TextStyle(
                              color: colors.blue,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                    decoration: BoxDecoration(
                      color: colors.blueBg,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(color: colors.blueBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(MdiIcons.schoolOutline, size: 13, color: colors.blue),
                        const SizedBox(width: 6),
                        Text(
                          stream.label,
                          style: TextStyle(
                            color: colors.blueLight,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                    decoration: BoxDecoration(
                      color: colors.bgInput,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(color: colors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(LucideIcons.mapPin, size: 12, color: colors.green),
                        const SizedBox(width: 5),
                        Text(
                          '${district.name} District',
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (!hasRegisteredProfile) ...[
                const SizedBox(height: 10),
                InkWell(
                  onTap: () => ALProfileEditorModal.show(
                    context,
                    title: 'Set Your A/L Stream & Subjects',
                    subtitle: 'Lock Z-Score Calculator to your registered subjects.',
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.goldBg,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: colors.goldBorder),
                    ),
                    child: Row(
                      children: [
                        Icon(LucideIcons.alertCircle, size: 15, color: colors.goldLight),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Your A/L stream or subjects are not saved yet. Tap here to set them in Profile.',
                            style: TextStyle(
                              color: colors.goldLight,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Text(
                'REGISTERED SUBJECTS & MARKS (0–100)',
                style: TextStyle(
                  color: colors.textMuted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 8),
              ...List.generate(entries.length, (idx) {
                final entry = entries[idx];
                final markStr = _markControllers[idx].text;
                final numVal = double.tryParse(markStr.trim());
                final invalid =
                    markStr.trim().isNotEmpty && (numVal == null || numVal < 0 || numVal > 100);
                final gradeInfo = (!invalid && numVal != null)
                    ? getALGradeInfo(numVal)
                    : null;

                return Container(
                  margin: EdgeInsets.only(bottom: idx < 2 ? 9 : 0),
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                  decoration: BoxDecoration(
                    color: colors.bgInput,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: invalid ? colors.red : colors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.subject.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: colors.textPrimary,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'μ = ${entry.subject.mu.toStringAsFixed(1)} • σ = ${entry.subject.sigma.toStringAsFixed(1)}',
                              style: TextStyle(color: colors.textMuted, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      if (gradeInfo != null) ...[
                        Container(
                          width: 28,
                          height: 28,
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            color: gradeInfo.color.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: gradeInfo.color.withOpacity(0.42)),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            gradeInfo.grade,
                            style: TextStyle(
                              color: gradeInfo.color,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                      SizedBox(
                        width: 76,
                        child: TextField(
                          controller: _markControllers[idx],
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          maxLength: 5,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: '0-100',
                            hintStyle: TextStyle(color: colors.textDim),
                            filled: true,
                            fillColor: colors.bgCard,
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                              borderSide: BorderSide(color: invalid ? colors.red : colors.border),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                              borderSide: BorderSide(color: invalid ? colors.red : colors.blue),
                            ),
                          ),
                          onChanged: (txt) {
                            final cleaned = txt.replaceAll(RegExp(r'[^0-9.]'), '');
                            if (cleaned != txt) {
                              _markControllers[idx].value = TextEditingValue(
                                text: cleaned,
                                selection: TextSelection.collapsed(offset: cleaned.length),
                              );
                            }
                            setState(() {});
                          },
                        ),
                      ),
                    ],
                  ),
                );
              }),
              if (hasInvalidMark)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    'Enter valid marks between 0 and 100 for all 3 registered subjects.',
                    style: TextStyle(
                      color: colors.redSoft,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (result != null) ...[
          const SizedBox(height: 12),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CALCULATED A/L Z-SCORE',
                          style: TextStyle(
                            color: colors.textMuted,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatSignedZ(result.overallZ),
                          style: TextStyle(
                            color: result.indicator.color,
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: result.indicator.color.withOpacity(0.125),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(color: result.indicator.color.withOpacity(0.33)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            MdiIcons.chartBellCurveCumulative,
                            size: 14,
                            color: result.indicator.color,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            result.indicator.tier,
                            style: TextStyle(
                              color: result.indicator.color,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  result.indicator.detail,
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 12.5,
                    height: 1.44,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: colors.bgInput,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(color: colors.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Formula: Z = (Z1 + Z2 + Z3) / 3',
                        style: TextStyle(
                          color: colors.textMuted,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Grades: ${result.breakdown.map((b) => b.grade).join(' • ')}',
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'SUBJECT Z-SCORES & GRADES',
                  style: TextStyle(
                    color: colors.textMuted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 8),
                ...result.breakdown.map((b) {
                  final positive = b.z >= 0;
                  final pillColor = positive ? colors.green : colors.red;
                  final gInfo = getALGradeInfo(b.mark);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 12),
                    decoration: BoxDecoration(
                      color: colors.bgInput,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      border: Border.all(color: colors.border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          margin: const EdgeInsets.only(right: 10),
                          decoration: BoxDecoration(
                            color: gInfo.color.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(color: gInfo.color.withOpacity(0.4)),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            b.grade,
                            style: TextStyle(
                              color: gInfo.color,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                b.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: colors.textPrimary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Mark: ${b.mark % 1 == 0 ? b.mark.toInt() : b.mark} • μ=${b.mu} • σ=${b.sigma}',
                                style: TextStyle(color: colors.textMuted, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: pillColor.withOpacity(0.11),
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(color: pillColor.withOpacity(0.33)),
                          ),
                          child: Text(
                            _formatSignedZ(b.z),
                            style: TextStyle(
                              color: pillColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () =>
                        context.read<AppProvider>().openUniSelectorWithZScore(
                              zScoreStreamId: stream.id,
                              zScore: result.overallZ,
                            ),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                      backgroundColor: colors.blue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                    icon: const Icon(LucideIcons.graduationCap, size: 15),
                    label: Text(
                      'Check Eligible ${stream.short} Degrees (${district.name})',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.bgInput,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(color: colors.border),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(MdiIcons.informationOutline, size: 14, color: colors.textMuted),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Uses calibrated Sri Lankan G.C.E. A/L national subject means (μ) and standard deviations (σ) with grade thresholds A>=75, B>=65, C>=55, S>=35.',
                          style: TextStyle(
                            color: colors.textMuted,
                            fontSize: 11,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
