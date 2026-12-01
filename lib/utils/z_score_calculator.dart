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
    label: 'Physical Science',
    short: 'Maths',
    defaultSubjects: ['combined_maths', 'physics', 'chemistry'],
    subjects: [
      ALSubject(id: 'combined_maths', name: 'Combined Mathematics', mu: 46.5, sigma: 19.8),
      ALSubject(id: 'physics', name: 'Physics', mu: 48.2, sigma: 17.5),
      ALSubject(id: 'chemistry', name: 'Chemistry', mu: 49.0, sigma: 18.2),
      ALSubject(id: 'ict', name: 'Info & Comm. Technology (ICT)', mu: 54.0, sigma: 16.5),
    ],
  ),
  ALStream(
    id: 'bio_science',
    label: 'Bio Science',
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
    id: 'technology',
    label: 'Technology',
    short: 'Tech',
    defaultSubjects: ['eng_tech', 'sft', 'ict'],
    subjects: [
      ALSubject(id: 'eng_tech', name: 'Engineering Technology', mu: 50.8, sigma: 16.9),
      ALSubject(id: 'bio_tech', name: 'Bio-Systems Technology', mu: 52.4, sigma: 16.1),
      ALSubject(id: 'sft', name: 'Science for Technology (SFT)', mu: 48.6, sigma: 16.4),
      ALSubject(id: 'ict', name: 'Info & Comm. Technology (ICT)', mu: 54.0, sigma: 16.5),
      ALSubject(id: 'agriculture', name: 'Agricultural Science', mu: 55.2, sigma: 15.8),
    ],
  ),
  ALStream(
    id: 'arts',
    label: 'Arts',
    short: 'Arts',
    defaultSubjects: ['sinhala', 'political_science', 'geography'],
    subjects: [
      ALSubject(id: 'sinhala', name: 'Sinhala', mu: 58.2, sigma: 15.4),
      ALSubject(id: 'political_science', name: 'Political Science', mu: 54.6, sigma: 16.3),
      ALSubject(id: 'geography', name: 'Geography', mu: 53.8, sigma: 15.9),
      ALSubject(id: 'buddhist_civ', name: 'Buddhist Civilization', mu: 59.0, sigma: 15.2),
      ALSubject(id: 'logic', name: 'Logic & Scientific Method', mu: 51.5, sigma: 16.8),
      ALSubject(id: 'economics', name: 'Economics', mu: 51.0, sigma: 17.6),
      ALSubject(id: 'history', name: 'History', mu: 53.0, sigma: 16.0),
      ALSubject(id: 'ict', name: 'Info & Comm. Technology (ICT)', mu: 54.0, sigma: 16.5),
    ],
  ),
];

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
  final double mu;
  final double sigma;
  final double z;

  const ZScoreBreakdownItem({
    required this.id,
    required this.name,
    required this.mark,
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
