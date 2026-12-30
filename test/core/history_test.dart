import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padizdoctor/features/user/screens/my_history.dart';

Map<String, dynamic> scan(String id, String? disease) => {
      'record': {'image_id': id, 'timestamp': Timestamp.now()},
      'record_id': id,
      'image': {'file_name': ''},
      'results': [
        if (disease != null)
          {'disease_id': disease, 'confidence_score': .8},
      ],
    };

void main() {
  test('scans are grouped by how old they are', () {
    final now = DateTime(2026, 12, 30, 9);
    expect(historyGroup(DateTime(2026, 12, 30, 1), now: now), 'Today');
    expect(historyGroup(DateTime(2026, 12, 29, 23), now: now), 'Last 7 days');
    expect(historyGroup(DateTime(2026, 12, 10), now: now), 'Last 30 days');
    expect(historyGroup(DateTime(2026, 10, 1), now: now), 'Older');
  });

  testWidgets('filtering, selecting and deleting', (tester) async {
    final deleted = <String>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: HistoryView(
          scans: Stream.value([scan('1', 'rice_blast'), scan('2', null)]),
          onOpen: (_) {},
          onDelete: (s) async => deleted.add(s.id),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Clear').first);
    await tester.tap(find.text('Clear').first);
    await tester.pumpAndSettle();
    expect(find.text('Rice Blast'), findsNothing);
    await tester.drag(find.byType(ListView), const Offset(0, 600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select all'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(deleted, ['2']); // Only what the filter shows.
  });
}
