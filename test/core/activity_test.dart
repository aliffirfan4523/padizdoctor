import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padizdoctor/features/user/screens/my_activity.dart';
import 'package:padizdoctor/features/user/services/report_service.dart';
import 'package:padizdoctor/features/user/services/scan_summary.dart';
import 'package:padizdoctor/features/user/widgets/activity_charts.dart';
import 'package:padizdoctor/model/MyActivityData.dart';

Map<String, dynamic> scan(DateTime time, List<String> diseases,
        {double? lat}) =>
    {
      'record': {
        'image_id': '1',
        'timestamp': Timestamp.fromDate(time),
        if (lat != null) 'latitude': lat,
        if (lat != null) 'longitude': 102.0,
      },
      'record_id': '1',
      'image': {'file_name': ''},
      'results': [
        for (final d in diseases) {'disease_id': d, 'confidence_score': .8},
      ],
    };

void main() {
  final now = DateTime(2026, 12, 30, 12);
  final data = ActivityData([
    ScanSummary(scan(now, ['rice_blast', 'brown_spot'], lat: 3.7001)),
    ScanSummary(scan(now, [], lat: 3.7002)),
    ScanSummary(scan(now.subtract(const Duration(days: 9)), ['rice_blast'])),
  ]);

  test('counts scans, results and places', () {
    expect((data.total, data.diseased, data.clear), (3, 2, 1));
    expect(data.found, {'rice_blast': 2, 'brown_spot': 1, 'clear': 1});
    expect(data.places.single.scans, hasLength(2));
  });

  test('the chart covers seven days or four weeks', () {
    final week = chartBars(data.scans, month: false, now: now);
    expect(week, hasLength(7));
    expect(week.last.counts, {'rice_blast': 1, 'brown_spot': 1, 'clear': 1});
    final month = chartBars(data.scans, month: true, now: now);
    expect(month.map((b) => b.counts.length), [0, 0, 1, 3]);
  });

  testWidgets('shows the figures', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ActivityView(
          scans: Stream.value([scan(DateTime.now(), ['rice_blast'])]),
          onOpen: (_) {},
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('with disease'), findsOneWidget);
    expect(find.text('Diseases found'), findsOneWidget);
  });

  testWidgets('builds a PDF for a month', (tester) async {
    final pdf = await tester.runAsync(() => ReportService.buildReport(
          ActivityData([]),
          month: DateTime(2026, 12),
          name: 'A Farmer',
        ));
    expect(String.fromCharCodes(pdf!.take(4)), '%PDF');
  });
}
