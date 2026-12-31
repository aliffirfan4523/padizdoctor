import '../../utils/disease_info.dart';
import '../../utils/padi_library.dart';

/// The guide's facts for one disease, and nothing else, for the model to put
/// in its own words. Chemical advice is left out on purpose: the app only
/// shows it word for word from the guide.
String descriptionPrompt(DiseaseGuide guide) => '''
You help padi farmers. Describe the disease below in short sentences of plain English: what it is, what to look for, then what helps it spread.
Use only these facts. Do not add anything. Do not mention chemicals, sprays or doses.
Keep separate signs in separate sentences, and say which part of the plant each one is on. Do not join a sign on the leaf with a sign on the grain.

Disease: ${guide.name}
About: ${guide.description}
Signs: ${guide.symptoms.join(' ')}
Spreads through: ${guide.spread.join(' ')}
''';

/// A question and the library pages to answer it from. The pages are cut to
/// fit the model, which also needs room to reply.
String questionPrompt(String question, List<LibraryPage> pages) {
  final facts = [
    for (final page in pages) '${page.title}\n${page.body}',
  ].join('\n\n');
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
