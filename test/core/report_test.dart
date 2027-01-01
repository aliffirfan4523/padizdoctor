import 'dart:io';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padizdoctor/core/l10n/tr.dart';
import 'package:padizdoctor/core/theme/look.dart';
import 'package:padizdoctor/features/report/marked_photo.dart';
import 'package:padizdoctor/features/report/report_pdf.dart';
import 'package:padizdoctor/features/report/scan_report.dart';
import 'package:padizdoctor/features/report/send_scan_screen.dart';
import 'package:padizdoctor/features/user/screens/detection_analysis_result.dart';
import 'package:padizdoctor/features/user/services/report_service.dart';
import 'package:padizdoctor/features/user/services/scan_summary.dart';
import 'package:padizdoctor/model/MyActivityData.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Set this to a folder to keep the files the tests make, to look at them.
final _out = Platform.environment['REPORT_OUT'];

void _keep(String name, Uint8List bytes) {
  if (_out != null) File('$_out/$name').writeAsBytesSync(bytes);
}

Map<String, dynamic> _data(List<String> diseases, {String photo = ''}) => {
      'record': {
        'image_id': '1',
        'timestamp': Timestamp.fromDate(DateTime(2026, 12, 30, 14, 5)),
        'latitude': 5.68,
        'longitude': 100.5,
        'location_name': 'Kedah',
      },
      'image': {'file_name': photo},
      'results': [
        for (final (i, d) in diseases.indexed)
          {
            'id': '$i',
            'disease_id': d,
            'confidence_score': .8 - i * .2,
            'bounding_boxes': [
              {
                'label': d,
                'x1': 40 + i * 120,
                'y1': 60,
                'x2': 140 + i * 120,
                'y2': 200,
                'confidence': .8
              }
            ],
          }
      ],
      'suggestions': [],
      'diseases': {},
    };

Future<Uint8List> _png() async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawColor(const Color(0xFF6B8F4E), BlendMode.src);
  final image = await recorder.endRecording().toImage(400, 300);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  return bytes!.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    final figtree = FontLoader(Look.font);
    for (final weight in [
      'Regular',
      'Medium',
      'SemiBold',
      'Bold',
      'ExtraBold'
    ]) {
      figtree.addFont(rootBundle.load('assets/fonts/Figtree-$weight.ttf'));
    }
    await figtree.load();
  });
  tearDown(() => setAppLanguage(AppLanguage.en));

  test('the message has the result, sender, note and a map link', () {
    final report = ScanReport.of(ScanResult.fromData(_data(['rice_blast'])),
        sender: ' Ali ', note: 'Since Monday');
    expect(report.message, contains('Rice Blast (80%)'));
    expect(report.message, contains('Sent by: Ali'));
    expect(report.message, contains('Note: Since Monday'));
    expect(report.message,
        contains('https://maps.google.com/?q=5.68000,100.50000'));
  });

  test('leaving the place out removes it everywhere', () {
    final report = ScanReport.of(ScanResult.fromData(_data(['rice_blast'])),
        withPlace: false);
    expect(report.mapLink, isNull);
    expect(report.message, isNot(contains('Kedah')));
    expect(report.facts.map((f) => f.$1), ['Scanned on']);
  });

  test('the report follows the app language', () async {
    await setAppLanguage(AppLanguage.ms);
    final report = ScanReport.of(ScanResult.fromData(_data([])));
    expect(report.result, 'Tiada penyakit dikesan');
    expect(report.message, contains('Diimbas pada'));
  });

  testWidgets('boxes are drawn on a JPEG and go into a PDF', (tester) async {
    await tester.runAsync(() async {
      final scan = ScanResult.fromData(_data(['rice_blast', 'brown_spot']));
      final photo = await drawMarks(await _png(), scan.marks);
      expect(photo.take(2), [0xFF, 0xD8]);
      final pdf = await buildScanPdf(
          ScanReport.of(scan, sender: 'Ali', note: 'Since Monday'), photo);
      expect(String.fromCharCodes(pdf.take(4)), '%PDF');
      _keep('scan.pdf', pdf);
    });
  });

  testWidgets('the month PDF has a page for each scan', (tester) async {
    await tester.runAsync(() async {
      final data = _data(['rice_blast']);
      final summary = ScanSummary({...data, 'record_id': '1'});
      final steps = <String>[];
      final pdf = await ReportService.buildReport(
        ActivityData([summary, summary]),
        month: DateTime(2026, 12),
        name: 'Ali',
        details: (_) async => data,
        loadPhoto: (_, marks) async => drawMarks(await _png(), marks),
        onProgress: steps.add,
      );
      expect(steps, contains('Processing record 2 of 2...'));
      _keep('month.pdf', pdf!);
    });
  });

  testWidgets('sends what is typed, as a picture', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final sent = <(Uint8List, String, String)>[];
    final photo = await tester.runAsync(() async => drawMarks(
        await _png(), ScanResult.fromData(_data(['rice_blast'])).marks));
    await tester.pumpWidget(MaterialApp(
      theme: Look.theme(Brightness.light),
      home: SendScanScreen(
        scan: ScanResult.fromData(_data(['rice_blast'])),
        loadPhoto: () async => photo,
        send: (bytes, name, message) async => sent.add((bytes, name, message)),
      ),
    ));
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await settle();
    await tester.enterText(find.byType(TextFormField).first, 'Ali');
    await tester.pump();
    await tester.tap(find.text('Send picture (WhatsApp)'));
    await settle();
    expect(sent.single.$2, 'PadizDoctor_20261230_1405.png');
    expect(sent.single.$3, contains('Sent by: Ali'));
    expect(sent.single.$1.take(4), [0x89, 0x50, 0x4E, 0x47]);
    _keep('picture.png', sent.single.$1);
  });
}
