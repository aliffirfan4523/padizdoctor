import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padizdoctor/core/l10n/tr.dart';
import 'package:padizdoctor/core/services/ai/description_engine.dart';
import 'package:padizdoctor/core/services/ai/description_models.dart';
import 'package:padizdoctor/core/services/ai/description_prompt.dart';
import 'package:padizdoctor/core/services/ai/descriptions.dart';
import 'package:padizdoctor/core/services/ai/phone_spec.dart';
import 'package:padizdoctor/core/theme/look.dart';
import 'package:padizdoctor/core/utils/disease_info.dart';
import 'package:padizdoctor/features/settings/screens/ai_model_screen.dart';
import 'package:padizdoctor/features/user/screens/explanation_screen.dart';
import 'package:padizdoctor/features/user/widgets/ai_description.dart';
import 'package:shared_preferences/shared_preferences.dart';

PhoneSpec phone(int ram,
        {int sdk = 34, bool arm64 = true, int free = 20000000000}) =>
    PhoneSpec(androidSdk: sdk, arm64: arm64, ramBytes: ram, freeBytes: free);

class FakeEngine implements DescriptionEngine {
  final have = <String>{};
  Object? failDownload, failWrite;
  @override
  Future<bool> isInstalled(DescriptionModel m) async => have.contains(m.id);
  @override
  Future<void> download(DescriptionModel m, void Function(int) progress) async {
    if (failDownload != null) throw failDownload!;
    progress(100);
    have.add(m.id);
  }

  @override
  Future<int> downloadedBytes(DescriptionModel m) async => 0;
  @override
  void cancelDownload() {}
  @override
  Future<void> delete(DescriptionModel m) async => have.remove(m.id);
  @override
  Stream<String> write(DescriptionModel m, String prompt) async* {
    if (failWrite != null) throw failWrite!;
    yield 'A fungus.';
    yield 'A fungus. Look for long marks.';
  }
}

List<String> ids(PhoneSpec p) => [for (final m in modelsFor(p)) m.id];

final photo = MemoryImage(base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=='));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('suggests a model by the memory the phone reports', () {
    expect(ids(phone(4000000000)), isEmpty);
    // A Galaxy A14 5G sold as 6 GB reports 5.87 GB.
    expect(ids(phone(5867000000)), ['qwen2.5-1.5b']);
    expect(ids(phone(7800000000)).last, 'gemma-4-e2b');
    expect(ids(phone(11860000000)).last, 'gemma-4-e4b');
  });

  test('no model below Android 11 or on 32-bit phones', () {
    expect(ids(phone(11860000000, sdk: 29)), isEmpty);
    expect(ids(phone(11860000000, arm64: false)), isEmpty);
  });

  test('the prompt carries the guide but no advice', () {
    for (final guide in diseaseGuides) {
      final prompt = descriptionPrompt(guide);
      expect(prompt, contains(guide.name));
      expect(prompt, contains(guide.symptoms.first));
      expect(prompt, isNot(contains(guide.chemical)));
    }
  });

  test('downloads, remembers, writes and removes a model', () async {
    final engine = FakeEngine();
    Descriptions make() =>
        Descriptions(engine, readPhone: () async => phone(7800000000));
    final first = make();
    await first.load();
    await first.download(first.choices.last);
    expect(first.installed!.id, 'gemma-4-e2b');

    final again = make();
    await again.load();
    expect(again.installed!.id, 'gemma-4-e2b');
    await again.write(diseaseGuides.first);
    expect(again.written['rice_blast'], 'A fungus. Look for long marks.');

    // Changing model keeps only the new one.
    await again.download(again.choices.first);
    expect(engine.have, {'qwen2.5-1.5b'});
    await again.delete();
    expect(again.installed, isNull);
    expect(engine.have, isEmpty);
  });

  test('says so when space, download or writing fails', () async {
    final engine = FakeEngine();
    final full = Descriptions(engine,
        readPhone: () async => phone(7800000000, free: 1000000000));
    await full.load();
    await full.download(full.choices.last);
    expect(full.error, startsWith('Not enough free space'));
    expect(engine.have, isEmpty);

    final d =
        Descriptions(engine, readPhone: () async => phone(7800000000));
    await d.load();
    engine.failDownload = Exception('offline');
    await d.download(d.choices.last);
    expect(d.installed, isNull);
    expect(d.error, startsWith('The download stopped'));
    engine.failDownload = DownloadCancelled();
    await d.download(d.choices.last);
    expect(d.error, isNull);

    engine.failDownload = null;
    await d.download(d.choices.last);
    engine.failWrite = Exception('out of memory');
    await d.write(diseaseGuides.first);
    expect(d.written, isEmpty);
    expect(d.writing, isNull);
    expect(d.error, startsWith('The AI could not write it'));
  });

  Widget app(Widget child, {double scale = 1}) => MaterialApp(
        theme: Look.theme(Brightness.light),
        builder: (context, inner) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: inner!),
        home: child,
      );

  testWidgets('result shows nothing on a phone that cannot run a model',
      (tester) async {
    Descriptions.instance = Descriptions(FakeEngine(),
        readPhone: () async => phone(3000000000));
    await tester.pumpWidget(
        app(Scaffold(body: AiDescription(diseaseGuides.first, photo: photo))));
    await tester.pumpAndSettle();
    expect(find.textContaining('AI'), findsNothing);
  });

  testWidgets('download on the model screen, then describe a result',
      (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Descriptions.instance = Descriptions(FakeEngine(),
        readPhone: () async => phone(11860000000));
    await tester.pumpWidget(app(const AiModelScreen(), scale: 1.6));
    await tester.pumpAndSettle();
    // Large text: the suggested model is further down.
    await tester.scrollUntilVisible(find.text('Download 3.5 GB'), 200);
    expect(find.textContaining('suggested for this phone'), findsOneWidget);
    await tester.ensureVisible(find.text('Download 3.5 GB'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Download 3.5 GB'));
    await tester.pumpAndSettle();
    expect(find.text('Remove from this phone'), findsOneWidget);

    await tester.pumpWidget(
        app(Scaffold(body: AiDescription(diseaseGuides.first, photo: photo))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('AI explanation'));
    await tester.pumpAndSettle();
    expect(find.text('A fungus. Look for long marks.'), findsOneWidget);
    expect(find.textContaining('Written by AI'), findsOneWidget);
    // What to do comes from the guide, not the model.
    expect(find.text(diseaseGuides.first.chemical), findsOneWidget);
  });

  testWidgets('the smallest model does not write Malay', (tester) async {
    final engine = FakeEngine();
    final d = Descriptions.instance =
        Descriptions(engine, readPhone: () async => phone(5867000000));
    await d.load();
    await d.download(d.choices.last);
    await setAppLanguage(AppLanguage.ms);
    addTearDown(() => setAppLanguage(AppLanguage.en));
    await tester.pumpWidget(app(ExplanationScreen(
        guide: diseaseGuides.first, photo: photo)));
    await tester.pumpAndSettle();
    expect(d.written, isEmpty);
    expect(find.text(diseaseGuides.first.description), findsOneWidget);
  });
}
