import 'package:flutter/material.dart';

class ALSubject {
  final String id;
  final String name;
  final double mu;
  final double sigma;

  const ALSubject({
    required this.id,
    required this.name,
    required this.mu,
    required this.sigma,
  });
}

class ALStream {
  final String id;
  final String label;
  final String short;
  final List<String> defaultSubjects;
  final List<ALSubject> subjects;

  const ALStream({
    required this.id,
    required this.label,
    required this.short,
    required this.defaultSubjects,
    required this.subjects,
  });
}

const List<ALStream> alStreams = [
  ALStream(
    id: 'physical_science',
    label: 'Physical Science (Maths)',
    short: 'Maths',
    defaultSubjects: ['combined_maths', 'physics', 'chemistry'],
    subjects: [
      ALSubject(id: 'combined_maths', name: 'Combined Mathematics', mu: 46.5, sigma: 19.8),
      ALSubject(id: 'physics', name: 'Physics', mu: 48.2, sigma: 17.5),
      ALSubject(id: 'chemistry', name: 'Chemistry', mu: 49.0, sigma: 18.2),
      ALSubject(id: 'ict', name: 'Info & Comm. Technology (ICT)', mu: 54.0, sigma: 16.5),
      ALSubject(id: 'higher_maths', name: 'Higher Mathematics', mu: 44.0, sigma: 19.2),
    ],
  ),
  ALStream(
    id: 'bio_science',
    label: 'Biological Science',
    short: 'Bio',
    defaultSubjects: ['biology', 'chemistry', 'physics'],
    subjects: [
      ALSubject(id: 'biology', name: 'Biology', mu: 51.4, sigma: 17.2),
      ALSubject(id: 'chemistry', name: 'Chemistry', mu: 49.0, sigma: 18.2),
      ALSubject(id: 'physics', name: 'Physics', mu: 48.2, sigma: 17.5),
      ALSubject(id: 'agriculture', name: 'Agricultural Science', mu: 55.2, sigma: 15.8),
    ],
  ),
  ALStream(
    id: 'commerce',
    label: 'Commerce',
    short: 'Commerce',
    defaultSubjects: ['accounting', 'business_studies', 'economics'],
    subjects: [
      ALSubject(id: 'accounting', name: 'Accounting', mu: 52.8, sigma: 18.4),
      ALSubject(id: 'business_studies', name: 'Business Studies', mu: 56.5, sigma: 16.2),
      ALSubject(id: 'economics', name: 'Economics', mu: 51.0, sigma: 17.6),
      ALSubject(id: 'business_stats', name: 'Business Statistics', mu: 49.5, sigma: 18.0),
      ALSubject(id: 'ict', name: 'Info & Comm. Technology (ICT)', mu: 54.0, sigma: 16.5),
    ],
  ),
  ALStream(
    id: 'engineering_tech',
    label: 'Engineering Technology (ET)',
    short: 'Eng Tech',
    defaultSubjects: ['eng_tech', 'sft', 'ict'],
    subjects: [
      ALSubject(id: 'eng_tech', name: 'Engineering Technology (ET)', mu: 50.8, sigma: 16.9),
      ALSubject(id: 'sft', name: 'Science for Technology (SFT)', mu: 48.6, sigma: 16.4),
      ALSubject(id: 'ict', name: 'Info & Comm. Technology (ICT)', mu: 54.0, sigma: 16.5),
      ALSubject(id: 'agriculture', name: 'Agricultural Science', mu: 55.2, sigma: 15.8),
      ALSubject(id: 'geography', name: 'Geography', mu: 53.8, sigma: 15.9),
    ],
  ),
  ALStream(
    id: 'biosystems_tech',
    label: 'Biosystems Technology (BST)',
    short: 'Bio Tech',
    defaultSubjects: ['bio_tech', 'sft', 'ict'],
    subjects: [
      ALSubject(id: 'bio_tech', name: 'Biosystems Technology (BST)', mu: 52.4, sigma: 16.1),
      ALSubject(id: 'sft', name: 'Science for Technology (SFT)', mu: 48.6, sigma: 16.4),
      ALSubject(id: 'ict', name: 'Info & Comm. Technology (ICT)', mu: 54.0, sigma: 16.5),
      ALSubject(id: 'agriculture', name: 'Agricultural Science', mu: 55.2, sigma: 15.8),
      ALSubject(id: 'geography', name: 'Geography', mu: 53.8, sigma: 15.9),
    ],
  ),
  ALStream(
    id: 'arts',
    label: 'Arts',
    short: 'Arts',
    defaultSubjects: ['sinhala', 'political_science', 'geography'],
    subjects: [
      ALSubject(id: 'sinhala', name: 'Sinhala', mu: 58.2, sigma: 15.4),
      ALSubject(id: 'tamil', name: 'Tamil', mu: 57.6, sigma: 15.6),
      ALSubject(id: 'political_science', name: 'Political Science', mu: 54.6, sigma: 16.3),
      ALSubject(id: 'geography', name: 'Geography', mu: 53.8, sigma: 15.9),
      ALSubject(id: 'buddhist_civ', name: 'Buddhist Civilization', mu: 59.0, sigma: 15.2),
      ALSubject(id: 'hindu_civ', name: 'Hindu Civilization', mu: 58.4, sigma: 15.3),
      ALSubject(id: 'islam_civ', name: 'Islam', mu: 58.8, sigma: 15.1),
      ALSubject(id: 'christian_civ', name: 'Christian Civilization', mu: 57.9, sigma: 15.4),
      ALSubject(id: 'logic', name: 'Logic & Scientific Method', mu: 51.5, sigma: 16.8),
      ALSubject(id: 'economics', name: 'Economics', mu: 51.0, sigma: 17.6),
      ALSubject(id: 'history', name: 'History', mu: 53.0, sigma: 16.0),
      ALSubject(id: 'english_lit', name: 'English Literature', mu: 55.0, sigma: 16.4),
      ALSubject(id: 'home_econ', name: 'Home Economics', mu: 56.8, sigma: 15.0),
      ALSubject(id: 'media_comm', name: 'Media & Communication', mu: 55.6, sigma: 15.5),
      ALSubject(id: 'ict', name: 'Info & Comm. Technology (ICT)', mu: 54.0, sigma: 16.5),
    ],
  ),
];

ALStream resolveALStream(String? streamIdOrLabel) {
  final raw = (streamIdOrLabel ?? '').trim().toLowerCase();
  if (raw == 'technology' || raw == 'et' || raw.contains('engineering')) {
    return alStreams.firstWhere((s) => s.id == 'engineering_tech');
  }
  if (raw == 'bst' || raw.contains('biosystem') || raw.contains('bio_tech')) {
    return alStreams.firstWhere((s) => s.id == 'biosystems_tech');
  }
  return alStreams.firstWhere(
    (s) =>
        s.id.toLowerCase() == raw ||
        s.label.toLowerCase() == raw ||
        s.short.toLowerCase() == raw,
    orElse: () => alStreams.first,
  );
}

List<ALSubject> resolveUserALSubjects(
  String? streamId,
  List<dynamic>? savedSubjects,
) {
  final stream = resolveALStream(streamId);
  final selected = <ALSubject>[];
  if (savedSubjects != null) {
    for (final raw in savedSubjects) {
      final token = raw.toString().trim().toLowerCase();
      if (token.isEmpty) continue;
      final match = stream.subjects.where(
        (s) => s.id.toLowerCase() == token || s.name.toLowerCase() == token,
      );
      if (match.isNotEmpty && !selected.any((x) => x.id == match.first.id)) {
        selected.add(match.first);
      }
      if (selected.length == 3) break;
    }
  }
  if (selected.length < 3) {
    for (final defId in stream.defaultSubjects) {
      final match = stream.subjects.where((s) => s.id == defId);
      if (match.isNotEmpty && !selected.any((x) => x.id == match.first.id)) {
        selected.add(match.first);
      }
      if (selected.length == 3) break;
    }
  }
  for (final s in stream.subjects) {
    if (selected.length == 3) break;
    if (!selected.any((x) => x.id == s.id)) {
      selected.add(s);
    }
  }
  return selected.take(3).toList();
}

({String grade, Color color}) getALGradeInfo(double mark) {
  if (mark >= 75) return (grade: 'A', color: const Color(0xFF10B981));
  if (mark >= 65) return (grade: 'B', color: const Color(0xFF3B82F6));
  if (mark >= 55) return (grade: 'C', color: const Color(0xFF8B5CF6));
  if (mark >= 35) return (grade: 'S', color: const Color(0xFFF59E0B));
  return (grade: 'F', color: const Color(0xFFEF4444));
}

class ZScorePerformanceIndicator {
  final String tier;
  final String detail;
  final Color color;

  const ZScorePerformanceIndicator({
    required this.tier,
    required this.detail,
    required this.color,
  });
}

ZScorePerformanceIndicator getPerformanceIndicator(double zScore) {
  if (zScore >= 2.0) {
    return const ZScorePerformanceIndicator(
      tier: 'Top Island Competitive',
      detail: 'Strong merit trajectory for premier national degree programs.',
      color: Color(0xFF10B981),
    );
  }
  if (zScore >= 1.5) {
    return const ZScorePerformanceIndicator(
      tier: 'High District Rank Range',
      detail: 'Competitive for top district quota & state university admissions.',
      color: Color(0xFF22C55E),
    );
  }
  if (zScore >= 1.0) {
    return const ZScorePerformanceIndicator(
      tier: 'Solid University Entrance Range',
      detail: 'Well above national average; push weaker subjects for higher merit.',
      color: Color(0xFF3B82F6),
    );
  }
  if (zScore >= 0.4) {
    return const ZScorePerformanceIndicator(
      tier: 'Moderate Trajectory',
      detail: 'Above mean; focus on past papers to boost into strong university tiers.',
      color: Color(0xFFF59E0B),
    );
  }
  return const ZScorePerformanceIndicator(
    tier: 'Needs Focused Revision',
    detail: 'Prioritize fundamentals & timed paper practice on your lowest subject.',
    color: Color(0xFFEF4444),
  );
}

class ZScoreEntry {
  final ALSubject subject;
  final double mark;

  const ZScoreEntry({required this.subject, required this.mark});
}

class ZScoreBreakdownItem {
  final String id;
  final String name;
  final double mark;
  final String grade;
  final double mu;
  final double sigma;
  final double z;

  const ZScoreBreakdownItem({
    required this.id,
    required this.name,
    required this.mark,
    required this.grade,
    required this.mu,
    required this.sigma,
    required this.z,
  });
}

class ZScoreResult {
  final double overallZ;
  final List<ZScoreBreakdownItem> breakdown;
  final ZScorePerformanceIndicator indicator;

  const ZScoreResult({
    required this.overallZ,
    required this.breakdown,
    required this.indicator,
  });
}

ZScoreResult? calculateALZScore(List<ZScoreEntry> entries) {
  if (entries.length != 3) return null;

  final breakdown = <ZScoreBreakdownItem>[];
  double sumZ = 0;

  for (final item in entries) {
    final rawMark = item.mark;
    if (rawMark.isNaN || rawMark < 0 || rawMark > 100) return null;
    final z = (rawMark - item.subject.mu) / item.subject.sigma;
    sumZ += z;
    breakdown.add(
      ZScoreBreakdownItem(
        id: item.subject.id,
        name: item.subject.name,
        mark: rawMark,
        grade: getALGradeInfo(rawMark).grade,
        mu: item.subject.mu,
        sigma: item.subject.sigma,
        z: z,
      ),
    );
  }

  final overallZ = sumZ / 3.0;
  return ZScoreResult(
    overallZ: overallZ,
    breakdown: breakdown,
    indicator: getPerformanceIndicator(overallZ),
  );
}
