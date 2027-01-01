import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:padizdoctor/core/l10n/ms.dart';
import 'package:padizdoctor/core/l10n/tr.dart';
import 'package:padizdoctor/core/services/ai/description_prompt.dart';
import 'package:padizdoctor/core/utils/disease_info.dart';
import 'package:padizdoctor/core/utils/disease_info_ms.dart';
import 'package:padizdoctor/core/utils/library_search.dart';
import 'package:padizdoctor/core/utils/padi_library.dart';
import 'package:padizdoctor/core/utils/padi_library_ms.dart';
import 'package:padizdoctor/core/utils/scan_time.dart';

Set<String> placeholders(String text) =>
    RegExp(r'\{\w+\}').allMatches(text).map((m) => m.group(0)!).toSet();

void main() {
  tearDown(() => setAppLanguage(AppLanguage.en));

  test('every text passed to tr has Malay', () {
    // One or more string literals side by side, as the first argument of tr.
    const literal = r"""'(?:\\.|[^'\\\n])*'""";
    final call = RegExp('(?<![\\w.])tr\\(\\s*((?:$literal\\s*)+)');
    final missing = <String>{};
    for (final file in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      for (final match in call.allMatches(file.readAsStringSync())) {
        final text = RegExp(literal)
            .allMatches(match.group(1)!)
            .map((m) => m.group(0)!.substring(1, m.group(0)!.length - 1))
            .join()
            .replaceAll(r"\'", "'")
            .replaceAll(r'\n', '\n');
        if (!ms.containsKey(text)) missing.add(text);
      }
    }
    expect(missing, isEmpty);
  });

  test('Malay keeps the same placeholders', () {
    for (final MapEntry(:key, :value) in ms.entries) {
      expect(placeholders(value), placeholders(key), reason: key);
    }
  });

  test('tr follows the language and fills placeholders', () async {
    expect(tr('Delete {n} scans?', {'n': 3}), 'Delete 3 scans?');
    await setAppLanguage(AppLanguage.ms);
    expect(tr('Delete {n} scans?', {'n': 3}), 'Padam 3 imbasan?');
    expect(tr('Not translated yet'), 'Not translated yet');
    final now = DateTime(2027, 1, 1, 12);
    expect(scanTimeInText(DateTime(2027, 1, 1, 8, 5), now: now),
        'hari ini pada 08:05');
  });

  test('both languages have the same guides and pages', () {
    expect(diseaseGuidesMs.map((g) => g.id), diseaseGuidesEn.map((g) => g.id));
    for (final (i, guide) in diseaseGuidesMs.indexed) {
      final english = diseaseGuidesEn[i];
      expect(guide.symptoms.length, english.symptoms.length);
      expect(guide.care.length, english.care.length);
      expect(guide.confusedWith.keys, english.confusedWith.keys);
    }
    expect(libraryIn(AppLanguage.ms).map((p) => p.id),
        libraryIn(AppLanguage.en).map((p) => p.id));
    expect(padiPagesMs.length,
        libraryIn(AppLanguage.en).where((p) => p.guide == null).length);
    for (final page in libraryIn(AppLanguage.ms)) {
      expect(ms, contains(page.topic));
    }
  });

  test('questions in either language find pages in the app language',
      () async {
    expect(searchLibrary('siput makan anak benih').first.title,
        'Golden apple snail');
    await setAppLanguage(AppLanguage.ms);
    expect(searchLibrary('siput makan anak benih').first.title,
        'Siput gondang emas');
    expect(searchLibrary('snail eggs').first.title, 'Siput gondang emas');
    expect(searchLibrary('bila patut menuai').first.title, 'Bila hendak menuai');
    expect(searchLibrary('bagaimana hendak jimat air').first.id, 'water');
    expect(searchLibrary('apa itu padi angin').first.id, 'weedy_rice');
    expect(searchLibrary('keputusan bola sepak'), isEmpty);
    expect(asksAboutChemicals('berapa dosnya'), isTrue);
    expect(asksAboutChemicals('racun siput apa'), isTrue);
  });

  test('the AI is asked to write Malay from Malay facts', () async {
    await setAppLanguage(AppLanguage.ms);
    final prompt = descriptionPrompt(diseaseGuides.first);
    expect(prompt, contains('Bahasa Melayu'));
    expect(prompt, contains('Karah Padi'));
    expect(questionPrompt('siput', searchLibrary('siput')),
        contains('Bahasa Melayu'));
  });
}
