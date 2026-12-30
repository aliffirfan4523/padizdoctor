import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:flutter_test/flutter_test.dart';
import 'package:padizdoctor/core/services/local_scan_store.dart';

void main() {
  late Directory dir;
  late LocalScanStore store;
  final photo = Uint8List.fromList([1, 2, 3]);

  setUp(() {
    dir = Directory.systemTemp.createTempSync('scans');
    store = LocalScanStore(baseDirectory: () async => dir);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Map<String, dynamic> scan(int micros) => {
        'record': {
          'image_id': '1',
          'timestamp': Timestamp.fromMicrosecondsSinceEpoch(micros),
          'latitude': 3.7,
        },
        'image': {'file_name': '', 'width': 10},
        'results': [
          {'id': '1_success', 'disease_id': 'rice_blast', 'bounding_boxes': []}
        ],
        'suggestions': [],
      };

  Future<void> save(String id, int micros, {String user = 'a'}) =>
      store.save(userId: user, id: id, scan: scan(micros), photo: photo);

  test('a saved scan and its photo survive a restart', () async {
    await save('1', 1234567);
    final reopened = LocalScanStore(baseDirectory: () async => dir);
    final loaded = (await reopened.load('a', '1'))!;
    expect(loaded['record']['timestamp'],
        Timestamp.fromMicrosecondsSinceEpoch(1234567));
    expect(loaded['record']['latitude'], 3.7);
    expect(loaded['results'][0]['disease_id'], 'rice_blast');
    expect(File(loaded['image']['file_name']).readAsBytesSync(), photo);
  });

  test('the photo is still found when the app folder moves', () async {
    await save('1', 1);
    final moved = Directory('${dir.path}/moved')..createSync();
    Directory('${dir.path}/scans').renameSync('${moved.path}/scans');
    final loaded = await LocalScanStore(baseDirectory: () async => moved)
        .load('a', '1');
    expect(File(loaded!['image']['file_name']).existsSync(), isTrue);
  });

  test('lists newest first and keeps users apart', () async {
    await save('1', 1);
    await save('2', 2);
    await save('3', 3, user: 'b');
    final times = (await store.loadAll('a'))
        .map((s) => (s['record']['timestamp'] as Timestamp)
            .microsecondsSinceEpoch)
        .toList();
    expect(times, [2, 1]);
  });

  test('skips a damaged file', () async {
    await save('1', 1);
    File('${dir.path}/scans/a/2.json').writeAsStringSync('{"rec');
    expect(await store.loadAll('a'), hasLength(1));
  });

  test('delete removes the scan and photo', () async {
    await save('1', 1);
    expect(await store.delete('a', '1'), isTrue);
    expect(Directory('${dir.path}/scans/a').listSync(), isEmpty);
    expect(await store.delete('a', '1'), isFalse);
  });

  test('watch emits after a save and a delete', () async {
    final counts = <int>[];
    final sub = store.watch('a').listen((s) => counts.add(s.length));
    await Future.delayed(const Duration(milliseconds: 50));
    await save('1', 1);
    await Future.delayed(const Duration(milliseconds: 50));
    await store.delete('a', '1');
    await Future.delayed(const Duration(milliseconds: 50));
    await sub.cancel();
    expect(counts, [0, 1, 0]);
  });

  test("a guest's scans can be moved to an account", () async {
    await save('1', 1, user: 'guest');
    await save('2', 2, user: 'guest');
    expect(await store.moveAll('guest', 'a'), 2);
    expect(await store.loadAll('guest'), isEmpty);
    final mine = await store.loadAll('a');
    expect(mine, hasLength(2));
    expect(mine.first['record']['user_id'], 'a');
    expect(File(mine.first['image']['file_name']).readAsBytesSync(), photo);
  });
}
