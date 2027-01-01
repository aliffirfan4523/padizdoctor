import '../../l10n/tr.dart';
import '../../utils/disease_info.dart';
import '../../utils/padi_library.dart';

/// The guide's facts for one disease, and nothing else, for the model to put
/// in its own words. Chemical advice is left out on purpose: the app only
/// shows it word for word from the guide.
String descriptionPrompt(DiseaseGuide guide) =>
    appLanguage == AppLanguage.ms ? _malayDescription(guide) : '''
You help padi farmers. Describe the disease below in short sentences of plain English: what it is, what to look for, then what helps it spread.
Use only these facts. Do not add anything. Do not mention chemicals, sprays or doses.
Keep separate signs in separate sentences, and say which part of the plant each one is on. Do not join a sign on the leaf with a sign on the grain.

Disease: ${guide.name}
About: ${guide.description}
Signs: ${guide.symptoms.join(' ')}
Spreads through: ${guide.spread.join(' ')}
''';

String _malayDescription(DiseaseGuide guide) => '''
Anda membantu petani padi. Terangkan penyakit di bawah dalam ayat pendek dalam Bahasa Melayu Malaysia yang mudah: apa itu, tanda yang perlu dicari, kemudian apa yang menyebarkannya.
Guna fakta ini sahaja. Jangan tambah apa-apa. Jangan sebut bahan kimia, semburan atau dos.
Tulis tanda yang berlainan dalam ayat berasingan, dan nyatakan bahagian pokok bagi setiap satu. Jangan gabungkan tanda pada daun dengan tanda pada bijirin.

Penyakit: ${guide.name}
Tentang: ${guide.description}
Tanda: ${guide.symptoms.join(' ')}
Merebak melalui: ${guide.spread.join(' ')}
''';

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
