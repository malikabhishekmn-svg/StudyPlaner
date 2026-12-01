import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../providers/app_provider.dart';
import '../utils/z_score_calculator.dart';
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
  late String _streamId;
  late List<String> _subjectIds;
  final List<TextEditingController> _markControllers = [
    TextEditingController(text: '75'),
    TextEditingController(text: '72'),
    TextEditingController(text: '68'),
  ];

  @override
  void initState() {
    super.initState();
    _streamId = alStreams.first.id;
    _subjectIds = List<String>.from(alStreams.first.defaultSubjects);
  }

  @override
  void dispose() {
    for (final c in _markControllers) {
      c.dispose();
    }
    super.dispose();
  }

  ALStream get _currentStream => alStreams.firstWhere(
        (s) => s.id == _streamId,
        orElse: () => alStreams.first,
      );

  void _selectStream(String nextId) {
    final stream = alStreams.firstWhere(
      (s) => s.id == nextId,
      orElse: () => alStreams.first,
    );
    setState(() {
      _streamId = stream.id;
      _subjectIds = List<String>.from(stream.defaultSubjects);
    });
  }

  void _pickSubject(int slotIdx, String subjId) {
    setState(() {
      final existingIdx = _subjectIds.indexOf(subjId);
      if (existingIdx != -1 && existingIdx != slotIdx) {
        final prev = _subjectIds[slotIdx];
        _subjectIds[existingIdx] = prev;
        _subjectIds[slotIdx] = subjId;
      } else {
        _subjectIds[slotIdx] = subjId;
      }
    });
  }

  void _showSubjectPicker(BuildContext context, int slotIdx, AppColors colors) {
    showDialog<void>(
      context: context,
      barrierColor: const Color.fromRGBO(2, 6, 23, 0.72),
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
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
                Text(
                  'Choose Subject ${slotIdx + 1}',
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 340),
                  child: SingleChildScrollView(
                    child: Column(
                      children: _currentStream.subjects.map((sub) {
                        final selectedHere = _subjectIds[slotIdx] == sub.id;
                        return InkWell(
                          onTap: () {
                            _pickSubject(slotIdx, sub.id);
                            Navigator.of(context).pop();
                          },
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: selectedHere ? colors.blueBg : colors.bgInput,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              border: Border.all(
                                color: selectedHere ? colors.blue : colors.border,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        sub.name,
                                        style: TextStyle(
                                          color: selectedHere ? colors.blue : colors.textPrimary,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'μ = ${sub.mu} • σ = ${sub.sigma}',
                                        style: TextStyle(
                                          color: colors.textMuted,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (selectedHere)
                                  Icon(LucideIcons.check, size: 15, color: colors.blue),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.watch<AppProvider>().colors;
    final stream = _currentStream;

    final entries = List.generate(3, (idx) {
      final id = _subjectIds[idx];
      final subj = stream.subjects.firstWhere(
        (s) => s.id == id,
        orElse: () => stream.subjects[idx],
      );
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
                    child: Icon(MdiIcons.calculatorVariantOutline, size: 20, color: colors.blue),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sri Lankan A/L Z-Score Estimator',
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Select stream & enter 3 term-test marks (0–100)',
                          style: TextStyle(color: colors.textMuted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'A/L STREAM',
                style: TextStyle(
                  color: colors.textMuted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: alStreams.map((st) {
                    final active = st.id == _streamId;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InkWell(
                        onTap: () => _selectStream(st.id),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                          decoration: BoxDecoration(
                            color: active ? colors.blue : colors.bgInput,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(color: active ? colors.blue : colors.border),
                          ),
                          child: Text(
                            st.label,
                            style: TextStyle(
                              color: active ? Colors.white : colors.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'SUBJECTS & TERM MARKS',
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
                final canSwap = stream.subjects.length > 3;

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
                        child: InkWell(
                          onTap: canSwap ? () => _showSubjectPicker(context, idx, colors) : null,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      entry.subject.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: colors.textPrimary,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  if (canSwap) ...[
                                    const SizedBox(width: 6),
                                    Icon(LucideIcons.chevronDown, size: 12, color: colors.blue),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'μ = ${entry.subject.mu.toStringAsFixed(1)} • σ = ${entry.subject.sigma.toStringAsFixed(1)}',
                                style: TextStyle(color: colors.textMuted, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 78,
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
                    'Enter valid marks between 0 and 100 for all 3 subjects.',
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
                          'ESTIMATED Z-SCORE',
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
                const SizedBox(height: 14),
                Text(
                  'SUBJECT Z-CONTRIBUTIONS',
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
                                'Mark: ${b.mark % 1 == 0 ? b.mark.toInt() : b.mark} • Mean ${b.mu} • SD ${b.sigma}',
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
                              zScoreStreamId: _streamId,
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
                    label: const Text(
                      'Check Eligible Degrees in UniSelector',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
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
                          'Uses reference national subject means (μ) and standard deviations (σ). Official UGC Z-Scores depend on actual national exam cohort distributions.',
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
