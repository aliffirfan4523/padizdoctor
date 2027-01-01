import '../../l10n/tr.dart';
import '../../utils/disease_info.dart';
import '../../utils/padi_library.dart';

/// The guide's facts for one disease, and nothing else, for the model to put
/// in its own words. What to do is left out on purpose: the app shows it word
/// for word from the guide, as small models get advice wrong.
///
/// The facts are one run of text. With a label on each line, the smallest
/// model copied them back as a list instead of explaining them.
String descriptionPrompt(DiseaseGuide guide) {
  final notes = '${guide.description} ${guide.symptoms.join(' ')}';
  final spread = guide.spread.join(' ');
  return appLanguage == AppLanguage.ms
      ? '''
Nota: $notes Perkara yang menyebarkan atau menggalakkannya: $spread

Padi seorang petani dijangkiti ${guide.name}. Terangkan kepada petani itu dengan ayat anda sendiri yang mudah, dalam Bahasa Melayu Malaysia, dalam 2 perenggan pendek: mula-mula apa yang berlaku pada pokok, kemudian mengapa ia berlaku. Panggil petani itu "anda". Guna nota ini sahaja dan jangan tambah sebab lain. Jangan beri nasihat dan jangan sebut bahan kimia atau semburan. Tanpa salam, tanpa senarai, tanpa tajuk.
'''
      : '''
Notes: $notes Things that spread it or help it grow: $spread

A farmer's padi has ${guide.name}. Explain it to the farmer in your own simple words, in 2 short paragraphs: first what is happening to the plant, then why it happens. Use only the notes and do not add other causes. Do not give advice and do not mention chemicals or sprays. No greeting, no sign-off, no lists, no headings.
''';
}

/// A question and the library pages to answer it from. The pages are cut to
/// fit the model, which also needs room to reply.
String questionPrompt(String question, List<LibraryPage> pages) {
  final facts = [
    for (final page in pages) '${page.title}\n${page.body}',
  ].join('\n\n');
  if (appLanguage == AppLanguage.ms) {
    return '''
Anda membantu petani padi. Jawab soalan dalam beberapa ayat pendek dalam Bahasa Melayu Malaysia, menggunakan fakta di bawah sahaja. Jangan tambah apa-apa. Jangan beri nama bahan kimia, semburan atau dos.
Jika fakta tidak menjawab soalan, balas: Perpustakaan tidak menyatakannya.

Fakta:
${_cut(facts, 2000)}

Soalan: ${_cut(question, 300)}
''';
  }
  return '''
You help padi farmers. Answer the question in a few short sentences of plain English, using only the facts below. Do not add anything. Do not give chemical names, sprays or doses.
If the facts do not answer the question, reply only: The library does not say.

Facts:
${_cut(facts, 2000)}

Question: ${_cut(question, 300)}
''';
}

String _cut(String text, int length) =>
    text.length <= length ? text : text.substring(0, length);
