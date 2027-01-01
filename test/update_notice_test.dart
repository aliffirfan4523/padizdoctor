import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padizdoctor/core/widgets/update_notice.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

class FakeUpdater implements ShorebirdUpdater {
  FakeUpdater(this.statuses, {this.isAvailable = true});

  final List<UpdateStatus> statuses;
  int downloads = 0;

  @override
  final bool isAvailable;

  @override
  Future<UpdateStatus> checkForUpdate({UpdateTrack? track}) async =>
      statuses.removeAt(0);

  @override
  Future<void> update({UpdateTrack? track}) async => downloads++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> open(WidgetTester tester, FakeUpdater updater,
    {VoidCallback? close}) async {
  await tester.pumpWidget(MaterialApp(
    home: Builder(builder: (context) {
      return TextButton(
        onPressed: () => offerUpdate(context, updater: updater, close: close),
        child: const Text('open'),
      );
    }),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('downloads a new update and offers to close', (tester) async {
    var closed = false;
    final updater =
        FakeUpdater([UpdateStatus.outdated, UpdateStatus.restartRequired]);
    await open(tester, updater, close: () => closed = true);
    expect(updater.downloads, 1);
    expect(find.text('A new update is ready'), findsOneWidget);
    await tester.tap(find.text('Close app'));
    expect(closed, isTrue);
  });

  testWidgets('says nothing when up to date', (tester) async {
    await open(tester, FakeUpdater([UpdateStatus.upToDate]));
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('says nothing outside a Shorebird build', (tester) async {
    await open(tester, FakeUpdater([], isAvailable: false));
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('says nothing when the check fails', (tester) async {
    await open(tester, FakeUpdater([]));
    expect(find.byType(AlertDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
