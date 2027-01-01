import '../../../core/l10n/tr.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:flutter/material.dart';

import '../../../core/utils/disease_info.dart';
import '../../../core/utils/format_Name.dart';
import '../../../model/model.dart';

/// One disease found in a scan.
typedef Finding = ({String id, String name, int percent});

/// What a list needs to show about one scan, from a [ScanService] item.
class ScanSummary {
  final Map<String, dynamic> scan;

  /// Best match first. Empty when no disease was found.
  final List<Finding> findings;
  final DateTime? time;
  final String photo;

  ScanSummary._(this.scan, this.findings, this.time, this.photo);

  factory ScanSummary(Map<String, dynamic> scan) {
    final results = (scan['results'] as List?) ?? [scan['result']];
    final found = <String, Finding>{};
    for (final r in results.whereType<Map>()) {
      final id = r['disease_id'] as String?;
      if (id == null || id == 'Healthy') continue;
      final percent = ((r['confidence_score'] as num? ?? 0) * 100).round();
      if ((found[id]?.percent ?? -1) >= percent) continue;
      final name = diseaseGuide(id)?.name ??
          (scan['disease']?['disease_name'] as String? ?? formatName(id));
      found[id] = (id: id, name: name, percent: percent);
    }
    final time = scan['record']?['timestamp'];
    return ScanSummary._(
      scan,
      found.values.toList()..sort((a, b) => b.percent.compareTo(a.percent)),
      time is Timestamp ? time.toDate() : null,
      scan['image']?['file_name'] as String? ?? '',
    );
  }

  String get id => scan['record_id'].toString();
  String get imageId => scan['record']['image_id'].toString();
  bool get clear => findings.isEmpty;
  String get name =>
      clear ? tr('No disease') : findings.map((f) => f.name).join(', ');
  String get badge =>
      clear ? tr('Clear') : findings.map((f) => '${f.percent}%').join(' + ');
}

void openScan(BuildContext context, String userId, Map<String, dynamic> scan) {
  Navigator.pushNamed(
    context,
    AppRoutes.analysisResult,
    arguments: AnalysisResultsArgs(
      recordId: scan['record_id'].toString(),
      imageId: scan['record']['image_id'].toString(),
      userId: userId,
      cachedImageData: scan['image'] as Map<String, dynamic>?,
      cachedRecordData: scan['record'] as Map<String, dynamic>?,
    ),
  );
}
