import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/l10n/tr.dart';
import '../../../model/MyActivityData.dart';
import '../../../model/model.dart';
import '../../report/marked_photo.dart';
import '../../report/report_pdf.dart';
import '../../report/scan_report.dart';
import '../screens/detection_analysis_result.dart';
import '../widgets/activity_charts.dart';
import 'my_history_service.dart';

class ReportService {
  /// The most scans that get a page of their own.
  static const limit = 20;

  /// Builds the PDF report, or returns null when cancelled.
  /// [onProgress] is called with a status message at each step.
  static Future<Uint8List?> buildReport(
    ActivityData data, {
    required DateTime month,
    String? name,
    void Function(String message)? onProgress,
    bool Function()? isCancelled,
    Future<Map<String, dynamic>> Function(Map<String, dynamic> scan)? details,
    Future<Uint8List?> Function(String photo, List<BoundingBoxes> marks)?
        loadPhoto,
  }) async {
    bool cancelled() => isCancelled?.call() ?? false;
    details ??= _details;
    loadPhoto ??= markedPhoto;
    if (cancelled()) return null;
    onProgress?.call(tr('Loading fonts...'));
    final pdf = await newReportDocument();
    final shown = data.scans.take(limit).toList();

    onProgress?.call(tr('Building summary pages...'));
    pdf.addPage(reportPages(() => [
          pdfBanner(
              tr('Padi scan report'),
              [
                DateFormat.yMMMM().format(month),
                if (name?.trim().isNotEmpty ?? false) name!.trim(),
                tr('Made on {date}',
                    {'date': DateFormat('d MMM yyyy').format(DateTime.now())}),
              ].join('  |  ')),
          pdfHeading(tr('Summary')),
          pdfTable([
            tr('Scans'),
            tr('With disease'),
            tr('Clear')
          ], [
            ['${data.total}', '${data.diseased}', '${data.clear}']
          ]),
          pdfHeading(tr('Disease')),
          pdfTable([
            tr('Disease'),
            tr('Scans'),
            tr('Share of scans')
          ], [
            for (final MapEntry(:key, :value) in data.found.entries)
              [
                chartName(key),
                '$value',
                '${(value / data.total * 100).round()}%'
              ]
          ]),
          pdfHeading(tr('Scans')),
          pdfTable([
            tr('Date'),
            tr('Disease'),
            tr('Match'),
            tr('Place')
          ], [
            for (final scan in shown)
              [
                scan.time == null
                    ? tr('Not known')
                    : DateFormat('d MMM, HH:mm').format(scan.time!),
                scan.name,
                scan.clear ? '' : scan.badge,
                scan.scan['record']['location_name'] as String? ?? '',
              ]
          ]),
        ]));

    // One page per scan, then the advice for each disease once.
    final advice = <String, FoundDisease>{};
    for (final (i, summary) in shown.indexed) {
      if (cancelled()) return null;
      onProgress?.call(tr('Processing record {i} of {total}...',
          {'i': i + 1, 'total': shown.length}));

      final ScanResult scan;
      try {
        scan = ScanResult.fromData(await details(summary.scan));
      } catch (e) {
        debugPrint('Report details error: $e');
        continue;
      }
      if (cancelled()) return null;
      final photo = await loadPhoto(scan.photo, scan.marks);
      if (cancelled()) return null;

      // Advice written for an older scan stays on that scan's page.
      final written = scan.data['suggestions'] is List &&
          (scan.data['suggestions'] as List)
              .any((s) => s['type'] != 'Built-in guide');
      if (!written) {
        for (final disease in scan.diseases) {
          advice[disease.id] = disease;
        }
      }
      pdf.addPage(reportPages(() => [
            pdfBanner(tr('Scan {i}', {'i': i + 1})),
            pw.SizedBox(height: 14),
            ...pdfScan(ScanReport.of(scan), photo, advice: written),
          ]));
    }

    if (advice.isNotEmpty) {
      pdf.addPage(reportPages(() => [
            pdfBanner(tr('What to do')),
            for (final disease in advice.values) ...pdfAdviceFor(disease),
            pdfWarning(),
          ]));
    }

    if (cancelled()) return null;
    onProgress?.call(tr('Finalizing PDF...'));
    return pdf.save();
  }

  static Future<Map<String, dynamic>> _details(Map<String, dynamic> scan) =>
      fetchFullAnalysisData(
        scan['record_id']?.toString() ?? '',
        scan['record']['image_id']?.toString() ?? '',
        cachedImageData: scan['image'] as Map<String, dynamic>?,
        cachedRecordData: scan['record'] as Map<String, dynamic>?,
      );
}
