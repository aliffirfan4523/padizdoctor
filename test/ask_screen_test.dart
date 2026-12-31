import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padizdoctor/core/services/ai/description_engine.dart';
import 'package:padizdoctor/core/services/ai/description_models.dart';
import 'package:padizdoctor/core/services/ai/descriptions.dart';
import 'package:padizdoctor/core/services/ai/phone_spec.dart';
import 'package:padizdoctor/core/theme/look.dart';
import 'package:padizdoctor/features/guide/screens/ask_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeEngine implements DescriptionEngine {
  final prompts = <String>[];
  @override
  Future<bool> isInstalled(DescriptionModel m) async => true;
  @override
  Future<void> download(
      DescriptionModel m, void Function(int) progress) async {}
  @override
  Future<int> downloadedBytes(DescriptionModel m) async => 0;
  @override
  void cancelDownload() {}
  @override
  Future<void> delete(DescriptionModel m) async {}
  @override
  Stream<String> write(DescriptionModel m, String prompt) async* {
    prompts.add(prompt);
    yield 'Lower the water and pick them up.';
  }
}

void main() {
  late FakeEngine engine;

  Future<void> open(WidgetTester tester, {required int ram}) async {
    engine = FakeEngine();
    Descriptions.instance = Descriptions(engine,
        readPhone: () async => PhoneSpec(
            androidSdk: 34,
            arm64: true,
            ramBytes: ram,
            freeBytes: 20000000000));
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        theme: Look.theme(Brightness.light), home: const AskScreen()));
    await tester.pumpAndSettle();
  }

  Future<void> ask(WidgetTester tester, String question) async {
    await tester.enterText(find.byType(TextField), question);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
  }

  setUp(() => SharedPreferences.setMockInitialValues(
      {'description_model': 'qwen2.5-1.5b'}));

  testWidgets('a phone without a model still gets the pages', (tester) async {
    await open(tester, ram: 4000000000);
    await ask(tester, 'snail eggs');
    expect(find.text('Golden apple snail'), findsOneWidget);
    expect(find.text('Answer with AI'), findsNothing);

    await tester.tap(find.text('Golden apple snail'));
    await tester.pumpAndSettle();
    expect(find.textContaining('bright pink egg'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Sources'), 200,
        scrollable: find.byType(Scrollable).last);
  });

  testWidgets('the AI answers from the matching pages', (tester) async {
    await open(tester, ram: 6000000000);
    await ask(tester, 'snail eggs');
    await tester.tap(find.text('Answer with AI'));
    await tester.pumpAndSettle();
    expect(find.text('Lower the water and pick them up.'), findsOneWidget);
    expect(engine.prompts.single, contains('bright pink egg'));

    // The old answer does not stay under a new question.
    await ask(tester, 'rats');
    expect(find.text('Lower the water and pick them up.'), findsNothing);
  });

  testWidgets('no AI for chemicals or for what the library lacks',
      (tester) async {
    await open(tester, ram: 6000000000);
    await ask(tester, 'what poison for snails');
    expect(find.text('Answer with AI'), findsNothing);
    expect(
        find.textContaining('does not answer about chemicals'), findsOneWidget);

    await ask(tester, 'football results');
    expect(find.text('Answer with AI'), findsNothing);
    expect(find.textContaining('nothing on that yet'), findsOneWidget);
    expect(engine.prompts, isEmpty);
  });
}
