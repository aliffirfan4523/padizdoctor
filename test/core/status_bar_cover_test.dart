import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padizdoctor/core/theme/look.dart';
import 'package:padizdoctor/core/widgets/status_bar_cover.dart';

void main() {
  testWidgets('a strip hides text behind the clock only after scrolling',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: Look.theme(Brightness.light),
      home: MediaQuery(
        data: const MediaQueryData(padding: EdgeInsets.only(top: 24)),
        child: StatusBarCover(
            child: ListView(children: const [SizedBox(height: 2000)])),
      ),
    ));
    final strip = find.descendant(
        of: find.byType(StatusBarCover), matching: find.byType(Positioned));
    expect(strip, findsNothing);
    await tester.drag(find.byType(ListView), const Offset(0, -200));
    await tester.pump();
    expect(tester.getSize(strip).height, 24);
    await tester.drag(find.byType(ListView), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(strip, findsNothing);
  });
}
