import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padizdoctor/core/services/local_scan_store.dart';
import 'package:padizdoctor/core/services/reminders.dart';
import 'package:padizdoctor/core/utils/crop_stage.dart';
import 'package:padizdoctor/core/utils/follow_up.dart';
import 'package:padizdoctor/features/camera_gallery/services/gallery_service.dart';
import 'package:padizdoctor/features/homepage/screens/homepage_screens.dart';
import 'package:padizdoctor/features/report/scan_report.dart';
import 'package:padizdoctor/features/user/screens/detection_analysis_result.dart';
import 'package:padizdoctor/features/user/widgets/scan_record.dart';
import 'package:padizdoctor/model/field.dart';

class FakeReminders extends Reminders {
  final set = <String, DateTime>{};
  final cancelled = <String>[];

  @override
  Future<bool> schedule(String scanId, DateTime when, String text) async {
    set[scanId] = when;
    return true;
  }

  @override
  Future<void> cancel(String scanId) async => cancelled.add(scanId);
}

Map<String, dynamic> scan(String id, {int marks = 1, String? disease}) => {
      'record': {
        'image_id': id,
        'timestamp': Timestamp.fromMillisecondsSinceEpoch(int.parse(id)),
        'user_id': 'a',
      },
      'image': {'file_name': ''},
      'results': [
        {
          'id': '${id}_0',
          'disease_id': disease ?? (marks == 0 ? 'Healthy' : 'rice_blast'),
          'bounding_boxes': List.filled(marks, <String, dynamic>{}),
        }
      ],
      'suggestions': [],
    };

void main() {
  late Directory dir;
  late LocalScanStore store;
  late FakeReminders reminders;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('fields');
    store = LocalScanStore(baseDirectory: () async => dir);
    Reminders.instance = reminders = FakeReminders();
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<void> save(String id, {String user = 'a'}) => store.save(
      userId: user,
      id: id,
      scan: scan(id),
      photo: Uint8List.fromList([1, 2, 3]));

  final north =
      Field(id: 'f1', name: 'North plot', sown: DateTime(2026, 11, 1));

  test('a scan saved before fields existed can be filed, and keeps its photo',
      () async {
    await save('1');
    await store.saveField('a', north);
    expect(await store.updateRecord('a', '1', {'field_id': 'f1'}), isTrue);

    final reopened = LocalScanStore(baseDirectory: () async => dir);
    final loaded = (await reopened.load('a', '1'))!;
    expect(loaded['record']['field_id'], 'f1');
    expect(
        loaded['record']['timestamp'], Timestamp.fromMillisecondsSinceEpoch(1));
    expect(File(loaded['image']['file_name']).readAsBytesSync(), [1, 2, 3]);
    expect((await reopened.fields('a')).single.sown, north.sown);
    // The fields file is not mistaken for a scan.
    expect(await reopened.loadAll('a'), hasLength(1));

    await store.updateRecord('a', '1', {'field_id': null});
    expect((await store.load('a', '1'))!['record'].containsKey('field_id'),
        isFalse);
    expect(await store.updateRecord('a', 'missing', {'x': 1}), isFalse);
  });

  test('changes made at the same time are all kept', () async {
    await save('1');
    await Future.wait([
      store.saveField('a', north),
      store.saveField('a', const Field(id: 'f2', name: 'South plot')),
      store.updateRecord('a', '1', {'field_id': 'f1'}),
      store.updateRecord('a', '1', {'follow_up_of': '0'}),
    ]);
    expect(await store.fields('a'), hasLength(2));
    final record = (await store.load('a', '1'))!['record'];
    expect(record['field_id'], 'f1');
    expect(record['follow_up_of'], '0');
  });

  test('a damaged fields file is set aside, not written over', () async {
    final file = File('${dir.path}/fields/a.json')
      ..createSync(recursive: true)
      ..writeAsStringSync('[{');
    await store.saveField('a', north);
    expect(await store.fields('a'), hasLength(1));
    expect(File('${file.path}.damaged').readAsStringSync(), '[{');
  });

  test("a guest's fields move to the account with their scans", () async {
    await save('1', user: 'guest');
    await store.saveField('guest', north);
    await store.updateRecord('guest', '1', {'field_id': 'f1'});
    await store.moveAll('guest', 'a');
    expect(await store.fields('guest'), isEmpty);
    expect((await store.fields('a')).single.name, 'North plot');
    expect((await store.load('a', '1'))!['record']['field_id'], 'f1');
  });

  test('a follow-up joins the field and ends the reminder', () async {
    await save('1');
    await save('2');
    await store.updateRecord('a', '1', {
      'field_id': 'f1',
      'remind_at': Timestamp.fromDate(DateTime(2027)),
    });
    expect(toCheckAgain(await store.loadAll('a')).map(scanId), ['1']);

    await linkFollowUp(store, 'a', '2', '1');
    final follow = (await store.load('a', '2'))!['record'];
    expect(follow['follow_up_of'], '1');
    expect(follow['field_id'], 'f1');
    expect(toCheckAgain(await store.loadAll('a')), isEmpty);
    expect(reminders.cancelled, ['1']);
  });

  test('comparing says what changed', () {
    String compare(int before, int after, [String? disease]) => compareScans(
        scan('1', marks: before),
        scan('2', marks: after, disease: disease),
        (id) => 'Brown Spot');
    expect(compare(2, 5), 'More marks than before: 2 then, 5 now.');
    expect(compare(5, 2), 'Fewer marks than before: 5 then, 2 now.');
    expect(compare(3, 3), 'The same number of marks as before: 3.');
    expect(compare(3, 0), 'No disease marks were found this time.');
    expect(compare(0, 0), 'No disease was found either time.');
    expect(compare(1, 1, 'brown_spot'),
        'Found this time but not before: Brown Spot.');
  });

  test('crop age and stage come from the sowing date', () {
    final sown = DateTime(2026, 11, 1, 23);
    expect(cropDay(sown, DateTime(2026, 11, 2, 1)), 1);
    expect(cropDay(sown, DateTime(2026, 10, 31)), isNull);
    expect(cropDay(null, DateTime(2026)), isNull);
    expect([45, 46, 80, 81, 131].map(CropStage.of), [
      CropStage.vegetative,
      CropStage.reproductive,
      CropStage.reproductive,
      CropStage.ripening,
      CropStage.pastHarvest,
    ]);
  });

  test('a sent report names the field and how old the crop was', () {
    final data = scan('${DateTime(2026, 12, 23).millisecondsSinceEpoch}');
    final report = ScanReport.of(ScanResult.fromData({
      ...data,
      'diseases': <String, dynamic>{},
      'field': north.toJson(),
    }));
    expect(report.facts,
        containsAll([('Field', 'North plot'), ('Crop age', 'Day 52')]));
    expect(report.message, contains('Field: North plot'));
  });

  /// Lets file work finish, which only happens outside the test's fake clock.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 40; i++) {
      await tester
          .runAsync(() => Future.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('a result can be filed under a new field and set to remind',
      (tester) async {
    await tester.runAsync(() => save('1'));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
            child: ScanRecordSection(userId: 'a', scanId: '1', store: store)),
      ),
    ));
    await settle(tester);

    await tester.tap(find.text('Add to a field'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New field'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save field'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a name.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'North plot');
    await tester.tap(find.text('Save field'));
    await settle(tester);
    expect(find.text('North plot'), findsOneWidget);

    await tester.tap(find.text('5 days'));
    await settle(tester);
    expect(reminders.set.keys, ['1']);
    expect(find.textContaining('Check in 5 days'), findsOneWidget);

    await tester.tap(find.text('Remove reminder'));
    await settle(tester);
    expect(reminders.cancelled, ['1']);
    expect(find.text('5 days'), findsOneWidget);
  });

  testWidgets('home lists the spots to check again', (tester) async {
    final due = scan('1');
    due['record']['remind_at'] = Timestamp.now();
    Map<String, dynamic>? opened;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: HomeView(
          name: null,
          scans: Stream.value([
            {...due, 'record_id': '1'}
          ]),
          onSeeAll: () {},
          onFields: () {},
          onOpenScan: (scan) => opened = scan,
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Check today'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check today'));
    expect(opened?['record_id'], '1');
  });
}
