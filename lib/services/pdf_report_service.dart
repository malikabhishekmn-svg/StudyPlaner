import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../utils/helpers.dart';
import '../utils/study_tree.dart';
import '../utils/z_score_calculator.dart';

class StudyReportResult {
  final File file;
  final OpenResult openResult;

  bool get openedCleanly => openResult.type == ResultType.done;

  const StudyReportResult({
    required this.file,
    required this.openResult,
  });
}

class PdfReportService {
  static const String kReportFileName = 'StudyPlaner_Progress_Report.pdf';

  /// Strips emojis / unsupported non-Latin-1 glyphs so standard PDF Helvetica
  /// renders cleanly without missing-glyph boxes.
  static String _pdfSafe(String raw) {
    final cleaned = raw
        .replaceAll('•', '-')
        .replaceAll('—', '-')
        .replaceAll('–', '-')
        .replaceAll('’', "'")
        .replaceAll('‘', "'")
        .replaceAll('“', '"')
        .replaceAll('”', '"')
        .replaceAll(RegExp(r'[^\x20-\x7E\n]'), '');
    return cleaned.trim();
  }

  static Future<StudyReportResult> generateAndOpenReport({
    required String studentName,
    required String? streamId,
    required String? examDate,
    required int totalPoints,
    required int currentStreak,
    required int totalFocusMinutes,
    required int archivedCompletedCount,
    required Map<String, int> archivedCompletedBySubject,
    required List<Map<String, dynamic>> tasks,
    required List<Map<String, dynamic>> classes,
  }) async {
    final doc = pw.Document(
      title: 'StudyPlaner - Academic Progress Report',
      author: 'StudyPlaner',
    );

    final streamLabel = _pdfSafe(resolveALStream(streamId).label);
    final normExam = normalizeExamDateStr(examDate);
    final examSummary = normExam.isNotEmpty
        ? _pdfSafe(
            '$normExam (${formatExamCountdown(normExam, 'days').primaryText})')
        : 'Not set';
    final generatedLabel = DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now());

    final activeCompletedCount = tasks.where((t) => t['completed'] == true).length;
    final completedCount = activeCompletedCount + archivedCompletedCount;
    final pendingCount = tasks.where((t) => t['completed'] != true).length;
    final totalCount = tasks.length + archivedCompletedCount;
    final completionPct =
        totalCount > 0 ? ((completedCount * 100) / totalCount).round() : 0;
    final focusHoursText = totalFocusMinutes >= 60
        ? '${(totalFocusMinutes / 60).toStringAsFixed(1)} hrs'
        : '$totalFocusMinutes min';

    // Group subject stats across active tasks, archived subject counts, and classes
    final subjectMap = <String, ({int done, int pending})>{};
    for (final c in classes) {
      final cname = _pdfSafe(c['name']?.toString() ?? '');
      if (cname.isNotEmpty) {
        subjectMap.putIfAbsent(cname, () => (done: 0, pending: 0));
      }
    }
    for (final entry in archivedCompletedBySubject.entries) {
      final key = _pdfSafe(entry.key).isNotEmpty
          ? _pdfSafe(entry.key)
          : 'General Study';
      final prev = subjectMap[key] ?? (done: 0, pending: 0);
      subjectMap[key] = (done: prev.done + entry.value, pending: prev.pending);
    }
    for (final t in tasks) {
      final rawSubj = _pdfSafe(t['className']?.toString() ?? '');
      final key = rawSubj.isNotEmpty ? rawSubj : 'General Study';
      final prev = subjectMap[key] ?? (done: 0, pending: 0);
      if (t['completed'] == true) {
        subjectMap[key] = (done: prev.done + 1, pending: prev.pending);
      } else {
        subjectMap[key] = (done: prev.done, pending: prev.pending + 1);
      }
    }

    final subjectRows = subjectMap.entries.toList()
      ..sort((a, b) =>
          (b.value.done + b.value.pending).compareTo(a.value.done + a.value.pending));

    // Recent / active task history (up to 60 rows so multi-page reports stay snappy)
    final sortedTasks = List<Map<String, dynamic>>.from(tasks)
      ..sort((a, b) {
        final aComp = a['completed'] == true ? 1 : 0;
        final bComp = b['completed'] == true ? 1 : 0;
        if (aComp != bComp) return aComp.compareTo(bComp);
        return (b['updatedAt'] ?? b['createdAt'] ?? '')
            .toString()
            .compareTo((a['updatedAt'] ?? a['createdAt'] ?? '').toString());
      });

    final brandNavy = PdfColor.fromHex('#0F172A');
    final brandBlue = PdfColor.fromHex('#3B82F6');
    final lightSlate = PdfColor.fromHex('#F8FAFC');
    final borderGrey = PdfColor.fromHex('#CBD5E1');
    final mutedText = PdfColor.fromHex('#475569');
    final greenInk = PdfColor.fromHex('#059669');
    final amberInk = PdfColor.fromHex('#D97706');

    pw.Widget metricBox(String label, String value, String sub) {
      return pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            color: lightSlate,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
            border: pw.Border.all(color: borderGrey, width: 0.8),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                label,
                style: pw.TextStyle(
                  fontSize: 8.5,
                  fontWeight: pw.FontWeight.bold,
                  color: mutedText,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                value,
                style: pw.TextStyle(
                  fontSize: 15,
                  fontWeight: pw.FontWeight.bold,
                  color: brandNavy,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                sub,
                style: pw.TextStyle(fontSize: 8, color: mutedText),
              ),
            ],
          ),
        ),
      );
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        footer: (ctx) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 10),
          child: pw.Text(
            'StudyPlaner Academic Report  |  Page ${ctx.pageNumber} of ${ctx.pagesCount}',
            style: pw.TextStyle(fontSize: 8.5, color: mutedText),
          ),
        ),
        build: (ctx) => [
          // Branded Header Banner
          pw.Container(
            padding: const pw.EdgeInsets.all(18),
            decoration: pw.BoxDecoration(
              color: brandNavy,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text(
                      'StudyPlaner - Academic Progress Report',
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.white,
                      ),
                    ),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: pw.BoxDecoration(
                        color: brandBlue,
                        borderRadius: const pw.BorderRadius.all(
                          pw.Radius.circular(4),
                        ),
                      ),
                      child: pw.Text(
                        'G.C.E. A/L',
                        style: pw.TextStyle(
                          fontSize: 8.5,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 10),
                pw.Wrap(
                  spacing: 18,
                  runSpacing: 5,
                  children: [
                    pw.Text(
                      'Student: ${_pdfSafe(studentName.isNotEmpty ? studentName : 'Student')}',
                      style: const pw.TextStyle(
                        fontSize: 10,
                        color: PdfColors.white,
                      ),
                    ),
                    pw.Text(
                      'Stream: $streamLabel',
                      style: const pw.TextStyle(
                        fontSize: 10,
                        color: PdfColors.white,
                      ),
                    ),
                    pw.Text(
                      'Exam Date: $examSummary',
                      style: const pw.TextStyle(
                        fontSize: 10,
                        color: PdfColors.white,
                      ),
                    ),
                    pw.Text(
                      'Generated: $generatedLabel',
                      style: pw.TextStyle(
                        fontSize: 9.5,
                        color: PdfColor.fromHex('#CBD5E1'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),

          // Summary Metrics Row
          pw.Row(
            children: [
              metricBox(
                'TOTAL FOCUS TIME',
                focusHoursText,
                '$totalFocusMinutes mins focused',
              ),
              pw.SizedBox(width: 8),
              metricBox(
                'TASKS OVERVIEW',
                '$completedCount / $totalCount',
                '$pendingCount pending remaining',
              ),
              pw.SizedBox(width: 8),
              metricBox(
                'COMPLETION RATE',
                '$completionPct%',
                '$totalPoints total XP',
              ),
              pw.SizedBox(width: 8),
              metricBox(
                'CURRENT STREAK',
                '$currentStreak day${currentStreak == 1 ? '' : 's'}',
                'Daily consistency',
              ),
            ],
          ),
          pw.SizedBox(height: 18),

          // Subject Breakdown Table
          pw.Text(
            'Subject Breakdown',
            style: pw.TextStyle(
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
              color: brandNavy,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            border: pw.TableBorder.all(color: borderGrey, width: 0.7),
            headerStyle: pw.TextStyle(
              fontSize: 9.5,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration: pw.BoxDecoration(color: brandBlue),
            cellStyle: pw.TextStyle(fontSize: 9.5, color: brandNavy),
            cellPadding:
                const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            oddRowDecoration: pw.BoxDecoration(color: lightSlate),
            headers: const [
              'Subject',
              'Tasks Completed',
              'Pending',
              'Total Tasks',
              'Completion Rate',
            ],
            data: subjectRows.isEmpty
                ? const [
                    ['General Study', '0', '0', '0', '0%'],
                  ]
                : subjectRows.map((entry) {
                    final tot = entry.value.done + entry.value.pending;
                    final rate = tot > 0
                        ? '${((entry.value.done * 100) / tot).round()}%'
                        : '0%';
                    return [
                      entry.key,
                      '${entry.value.done}',
                      '${entry.value.pending}',
                      '$tot',
                      rate,
                    ];
                  }).toList(),
          ),
          pw.SizedBox(height: 18),

          // Task History Table
          pw.Text(
            'Task History (${sortedTasks.length} tasks)',
            style: pw.TextStyle(
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
              color: brandNavy,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Table(
            border: pw.TableBorder.all(color: borderGrey, width: 0.7),
            columnWidths: const {
              0: pw.FlexColumnWidth(3.2),
              1: pw.FlexColumnWidth(1.6),
              2: pw.FlexColumnWidth(1.3),
              3: pw.FlexColumnWidth(1.1),
              4: pw.FlexColumnWidth(0.9),
            },
            children: [
              pw.TableRow(
                decoration: pw.BoxDecoration(color: brandNavy),
                children: [
                  for (final col in [
                    'Task Title',
                    'Subject',
                    'Due Date',
                    'Status',
                    'Points',
                  ])
                    pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 6,
                      ),
                      child: pw.Text(
                        col,
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.white,
                        ),
                      ),
                    ),
                ],
              ),
              ...List.generate(
                sortedTasks.length > 80 ? 80 : sortedTasks.length,
                (index) {
                  final t = sortedTasks[index];
                  final isDone = t['completed'] == true;
                  final title = _pdfSafe(t['title']?.toString() ?? 'Untitled');
                  final subjRaw = _pdfSafe(t['className']?.toString() ?? '');
                  final subj = subjRaw.isNotEmpty ? subjRaw : 'General';
                  final dueRaw = _pdfSafe(t['deadline']?.toString() ?? '');
                  final due = dueRaw.isNotEmpty ? dueRaw : 'No due date';
                  final pts = isDone
                      ? (t['earnedPoints'] ?? 0)
                      : calculatePoints(t['deadline']?.toString()).points;
                  final rowBg = index % 2 == 1 ? lightSlate : PdfColors.white;

                  return pw.TableRow(
                    decoration: pw.BoxDecoration(color: rowBg),
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 5,
                        ),
                        child: pw.Text(
                          title,
                          style: pw.TextStyle(fontSize: 9, color: brandNavy),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 5,
                        ),
                        child: pw.Text(
                          subj,
                          style: pw.TextStyle(fontSize: 9, color: mutedText),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 5,
                        ),
                        child: pw.Text(
                          due,
                          style: pw.TextStyle(fontSize: 9, color: mutedText),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 5,
                        ),
                        child: pw.Text(
                          isDone ? 'Completed' : 'Pending',
                          style: pw.TextStyle(
                            fontSize: 9,
                            fontWeight: pw.FontWeight.bold,
                            color: isDone ? greenInk : amberInk,
                          ),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 5,
                        ),
                        child: pw.Text(
                          '+$pts',
                          style: pw.TextStyle(fontSize: 9, color: brandNavy),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );

    final bytes = await doc.save();

    Directory baseDir;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      baseDir = (await getExternalStorageDirectory()) ??
          await getApplicationDocumentsDirectory();
    } else {
      baseDir = await getApplicationDocumentsDirectory();
    }

    final file = File('${baseDir.path}/$kReportFileName');
    // Explicitly overwrite any previous report file
    await file.writeAsBytes(bytes, mode: FileMode.write, flush: true);

    final openResult = await OpenFilex.open(
      file.path,
      type: 'application/pdf',
    );
    if (openResult.type != ResultType.done) {
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'application/pdf')],
        subject: 'StudyPlaner - Academic Progress Report',
      );
    }

    return StudyReportResult(file: file, openResult: openResult);
  }
}
