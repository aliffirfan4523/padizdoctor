import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padizdoctor/core/services/local_scan_store.dart';
import 'package:padizdoctor/core/utils/scan_image.dart';
import 'package:padizdoctor/features/camera_gallery/services/gallery_service.dart';
import 'package:padizdoctor/features/user/services/my_history_service.dart';
import 'package:padizdoctor/features/user/services/scan_summary.dart';
import 'package:padizdoctor/features/user/widgets/scan_tile.dart';
import 'package:padizdoctor/model/model.dart';

final _png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');

BoundingBoxes _box(String label, double confidence) => BoundingBoxes(
    label: label, x1: 1, y1: 2, x2: 11, y2: 22, width: 10, height: 20,
    confidence: confidence);

ExpertAdvice _advice(String disease) => ExpertAdvice(
    diseaseName: disease, status: 'success', severity: 'High',
    treatment: 'Treat $disease', symptoms: 'Spots', source: 'test');

LlmResult _result(List<BoundingBoxes> boxes, List<ExpertAdvice> advice) =>
    LlmResult(
        detections: boxes, count: boxes.length, processing_time_ms: 250,
        expert_advice: advice, original_width: 100, original_height: 200);

void main() {
  late Directory dir;
  late LocalScanStore store;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('flow');
    store = LocalScanStore(baseDirectory: () async => dir);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<void> save(String id, LlmResult result) => store.save(
      userId: 'u', id: id, photo: _png, photoExtension: 'png',
      scan: buildLocalScan(result,
          id: id, userId: 'u', format: 'png', sizeBytes: _png.length));

  test('a scan with two diseases keeps both, with their own treatment',
      () async {
    await save('7', _result(
        [_box('brown_spot', .6), _box('rice_blast', .9)],
        [_advice('brown_spot'), _advice('rice_blast')]));
    final data = localAnalysisData((await store.load('u', '7'))!);

    expect(data['results'], hasLength(2));
    expect(data['diseases']['rice_blast']['disease_name'], 'Rice Blast');
    for (final r in data['results']) {
      expect(r['bounding_boxes'], hasLength(1));
      final own =
          (data['suggestions'] as List).where((s) => s['id'] == r['id']);
      expect(own.single['text'], 'Treat ${r['disease_id']}');
    }
  });

  test('phone scans show when the cloud never answers or fails', () async {
    await save('7', _result([_box('rice_blast', .9)], [_advice('rice_blast')]));
    final silent = StreamController<List<Map<String, dynamic>>>();
    for (final cloud in [
      silent.stream,
      Stream<List<Map<String, dynamic>>>.error('offline'),
    ]) {
      final list =
          await ScanService.mergeScans(store.watch('u'), cloud).first;
      expect(list.single['record_id'], '7');
      expect(list.single['disease']['disease_name'], 'Rice Blast');
      expect(list.single['record']['processing_time_ms'], 250);
    }
  });

  test('older cloud scans are listed after newer phone scans', () async {
    await save('7', _result([], [_advice('Healthy')]));
    final cloud = Stream.value([
      {
        'record': {'timestamp': Timestamp.fromMillisecondsSinceEpoch(1)},
        'record_id': 'cloud',
      }
    ]);
    final list = await ScanService.mergeScans(store.watch('u'), cloud)
        .firstWhere((l) => l.length == 2);
    expect(list.map((s) => s['record_id']), ['7', 'cloud']);
  });

  test('picks the photo source from where it is saved', () {
    expect(scanImageProvider('/data/scans/u/7.jpg'), isA<FileImage>());
    expect(isCloudImage('https://example.com/a.jpg'), isTrue);
  });

  testWidgets('a history tile shows a photo from the phone', (tester) async {
    final photo = File('${dir.path}/7.png')..writeAsBytesSync(_png);
    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 160,
            child: ScanTile(
              ScanSummary({
                'record': {'image_id': '7'},
                'record_id': '7',
                'image': {'file_name': photo.path},
                'result': {'disease_id': 'rice_blast', 'confidence_score': .75},
              }),
              onTap: () {},
            ),
          ),
        ),
      ));
      await Future.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    expect(find.text('Rice Blast'), findsOneWidget);
    expect(find.text('75%'), findsOneWidget);
    expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
  });
}
