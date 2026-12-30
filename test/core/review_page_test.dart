import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padizdoctor/core/services/disease_detector.dart';
import 'package:padizdoctor/features/camera_gallery/screens/image_preview.dart';
import 'package:padizdoctor/features/camera_gallery/services/gallery_service.dart';
import 'package:padizdoctor/features/user/screens/detection_analysis_result.dart';
import 'package:padizdoctor/features/user/services/my_history_service.dart';
import 'package:padizdoctor/model/model.dart';

BoundingBoxes _box(String label, double confidence, double x) => BoundingBoxes(
    label: label, x1: x, y1: 10, x2: x + 20, y2: 30, width: 20, height: 20,
    confidence: confidence);

DetectionOutcome _outcome(List<BoundingBoxes> boxes, {double sharp = 500}) =>
    DetectionOutcome(boxes, 400, 300, sharp, 5);

ScanResult _saved(List<BoundingBoxes> boxes) {
  final data = localAnalysisData(buildLocalScan(
      resultFromDetection(_outcome(boxes)),
      id: '7', userId: 'guest', format: 'png', sizeBytes: 1));
  return ScanResult.fromData(data);
}

void main() {
  var saved = 0;
  Future<void> open(WidgetTester tester,
      Future<DetectionOutcome> Function(PlatformFile) detect) async {
    saved = 0;
    await tester.pumpWidget(MaterialApp(
      home: ReviewCapturePage(
        photo: PlatformFile(
            name: 'a.png', path: File('missing.png').path, size: 1),
        detect: detect,
        locate: () async => null,
        save: (_, __, ___) async {
          saved++;
          return '7';
        },
      ),
      onGenerateRoute: (settings) => MaterialPageRoute(
          builder: (_) => Scaffold(
              body: Text(
                  'result ${(settings.arguments as AnalysisResultsArgs).recordId}'))),
    ));
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  testWidgets('a clear photo is saved and opens its result', (tester) async {
    await open(tester, (_) async => _outcome([_box('rice_blast', .9, 0)]));
    await tester.tap(find.text('Find disease'));
    await settle(tester);
    expect(saved, 1);
    expect(find.text('result 7'), findsOneWidget);
  });

  testWidgets('a blurry photo is saved only after Scan anyway', (tester) async {
    await open(tester, (_) async => _outcome([], sharp: 10));
    await tester.tap(find.text('Find disease'));
    await settle(tester);
    expect(find.text('This photo is blurry'), findsOneWidget);
    expect(saved, 0);
    await tester.tap(find.text('Scan anyway'));
    await settle(tester);
    expect(saved, 1);
    expect(find.text('result 7'), findsOneWidget);
  });

  testWidgets('a photo too dark to judge is not saved', (tester) async {
    await open(tester,
        (_) async => DetectionOutcome([], 400, 300, 5, 5, brightness: 8));
    await tester.tap(find.text('Find disease'));
    await settle(tester);
    expect(find.text('This photo is too dark'), findsOneWidget);
    expect(find.text('Scan anyway'), findsNothing);
    expect(saved, 0);
  });

  testWidgets('a cancelled check saves nothing', (tester) async {
    final answer = Completer<DetectionOutcome>();
    await open(tester, (_) => answer.future);
    await tester.tap(find.text('Find disease'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Cancel'));
    answer.complete(_outcome([_box('rice_blast', .9, 0)]));
    await settle(tester);
    expect(find.text('Photo ready'), findsOneWidget);
    expect(saved, 0);
  });

  testWidgets('a failed check can be tried again', (tester) async {
    var tries = 0;
    await open(tester, (_) async {
      if (tries++ == 0) throw Exception('no model');
      return _outcome([]);
    });
    await tester.tap(find.text('Find disease'));
    await settle(tester);
    expect(find.text('The scan did not finish'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await settle(tester);
    expect(find.text('result 7'), findsOneWidget);
  });

  test('a result counts the marks of each disease, best match first', () {
    final scan = _saved([
      _box('brown_spot', .57, 0),
      _box('rice_blast', .76, 30),
      _box('rice_blast', .6, 60),
    ]);
    expect(scan.diseases.map((d) => (d.name, d.match, d.marks)),
        [('Rice Blast', 76, 2), ('Brown Spot', 57, 1)]);
    expect(scan.diseases.first.source, 'From the built-in guide.');
    expect(_saved([]).diseases, isEmpty);
  });

  test('an older scan keeps the advice written for it', () {
    final scan = ScanResult.fromData({
      'results': [
        {'id': 'a', 'disease_id': 'rice_blast', 'confidence_score': .8,
          'bounding_boxes': []}
      ],
      'diseases': {},
      'suggestions': [
        {'id': 'a', 'type': 'AI', 'text': 'Organic: Drain it.\nChemical: Spray.'}
      ],
      'record': {},
      'image': {'file_name': 'https://x/y.jpg'},
    });
    expect(scan.diseases.single.organic, 'Drain it.');
    expect(scan.diseases.single.chemical, 'Spray.');
    expect(scan.diseases.single.source, contains('AI'));
  });

  testWidgets('tapping a disease shows its own advice', (tester) async {
    tester.view.physicalSize = const Size(1200, 6000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        home: ResultView(
            scan: _saved([_box('rice_blast', .76, 0), _box('brown_spot', .57, 30)]),
            onShare: (_) {},
            onDelete: () {})));
    expect(find.textContaining('Hold back on extra nitrogen'), findsOneWidget);
    await tester.tap(find.text('Brown Spot'));
    await tester.pump();
    expect(find.textContaining('Test the soil'), findsOneWidget);
    await tester.tap(find.text('Symptoms'));
    await tester.pump();
    expect(find.textContaining('purple-brown spots'), findsOneWidget);
  });
}
