import 'package:flutter_test/flutter_test.dart';
import 'package:studyplan/utils/helpers.dart';
import 'package:studyplan/utils/study_tree.dart';
import 'package:studyplan/utils/uni_selector_data.dart';
import 'package:studyplan/utils/z_score_calculator.dart';

void main() {
  test('compareSemver compares versions accurately', () {
    expect(compareSemver('1.3.0', '2.0.0'), -1);
    expect(compareSemver('2.0.0', '2.0.0'), 0);
    expect(compareSemver('2.1.0', '2.0.0'), 1);
  });

  test('calculateALZScore computes Physical Science Z-Score accurately', () {
    final stream = alStreams.first; // physical_science
    final entries = [
      ZScoreEntry(subject: stream.subjects[0], mark: 75),
      ZScoreEntry(subject: stream.subjects[1], mark: 72),
      ZScoreEntry(subject: stream.subjects[2], mark: 68),
    ];
    final result = calculateALZScore(entries);
    expect(result, isNotNull);
    expect(result!.breakdown.length, 3);
    expect(result.overallZ, closeTo(1.281, 0.01));
  });

  test('computeTreeState transitions through stages properly', () {
    final sapling = computeTreeState(allTasks: [], currentStreak: 0);
    expect(sapling.stage, 3);
    expect(sapling.health, 50);

    final todayIso = DateTime.now().toUtc().toIso8601String();
    final blooming = computeTreeState(
      allTasks: [
        {'completed': true, 'completedAt': '${getTodayStr()}T10:00:00.000Z'},
      ],
      currentStreak: 3,
      lastStudyActivityAt: todayIso,
    );
    expect(blooming.stage, 5);
    expect(blooming.health, 100);
    expect(blooming.isWilted, isFalse);

    final twoDaysAgoMs = DateTime.now()
        .subtract(const Duration(hours: 52))
        .millisecondsSinceEpoch;
    final thirsty = computeTreeState(
      allTasks: [
        {'completed': false, 'deadline': '2026-01-01'},
      ],
      currentStreak: 0,
      lastStudyActivityAt:
          DateTime.fromMillisecondsSinceEpoch(twoDaysAgoMs).toUtc().toIso8601String(),
    );
    expect(thirsty.stage, 4);
    expect(thirsty.isWilted, isTrue);
  });

  test('uniDegreePrograms covers all 6 streams and computes district cutoffs', () {
    for (final stream in uniStreams) {
      final matches = uniDegreePrograms.where((p) => p.streamId == stream.id);
      expect(matches, isNotEmpty);
    }
    final colombo = sriLankaDistricts.firstWhere((d) => d.id == 'colombo');
    final monaragala = sriLankaDistricts.firstWhere((d) => d.id == 'monaragala');
    final prog = uniDegreePrograms.first;
    expect(prog.cutoffForDistrict(monaragala) < prog.cutoffForDistrict(colombo), isTrue);
  });
}
