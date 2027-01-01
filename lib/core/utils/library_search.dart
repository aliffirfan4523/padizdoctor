import '../l10n/tr.dart';
import 'padi_library.dart';

/// Words too common to say which page a question is about.
const _common = {
  'a', 'about', 'all', 'am', 'an', 'and', 'are', 'at', 'be', 'best', 'can',
  'crop', 'do', 'does', 'field', 'for', 'from', 'get', 'good', 'has', 'have',
  'how', 'i', 'in', 'is', 'it', 'leaf', 'leaves', 'many', 'me', 'much', 'my',
  'of', 'on', 'or', 'paddy', 'padi', 'plant', 'plants', 'rice', 'should',
  'some', 'that', 'the', 'them', 'there', 'they', 'this', 'to', 'turn', 'use',
  'what', 'when', 'where', 'which', 'why', 'will', 'with', 'you', 'your',
  // Malay
  'ada', 'akan', 'anak', 'apa', 'atau', 'bagaimana', 'bila', 'boleh',
  'buat', 'cara', 'dalam', 'dan', 'daripada', 'daun', 'dengan', 'di', 'hendak',
  'ini', 'itu', 'kenapa', 'ke', 'mana', 'mengapa', 'nak', 'patut',
  'perlu', 'pokok', 'sawah', 'saya', 'tanaman', 'tidak', 'untuk', 'yang',
};

/// Lower case words, with plural endings removed.
List<String> _words(String text) => [
      for (final word in text.toLowerCase().split(RegExp(r'[^a-z0-9]+')))
        if (word.isNotEmpty)
          // Malay endings, as in "benihnya".
          if (word.length > 5 && word.endsWith('nya'))
            word.substring(0, word.length - 3)
          else if (word.length > 4 && word.endsWith('ies'))
            '${word.substring(0, word.length - 3)}y'
          else if (word.length > 3 &&
              word.endsWith('s') &&
              !word.endsWith('ss'))
            word.substring(0, word.length - 1)
          else
            word
    ];

int _score(LibraryPage page, String question, Set<String> asked) {
  var score = 0;
  // A whole name such as "golden apple snail" or "padi angin".
  for (final name in [page.title, ...page.keywords]) {
    final words = _words(name);
    if (words.length > 1 && question.contains(' ${words.join(' ')} ')) {
      score += 10;
    }
  }
  final title = _words(page.title).toSet();
  final keywords = {
    for (final keyword in page.keywords)
      if (_words(keyword) case [final word]) word
  };
  final keywordParts = {
    for (final keyword in page.keywords) ..._words(keyword)
  };
  final body = _words(page.body).toSet();
  for (final word in asked) {
    if (title.contains(word) || keywords.contains(word)) {
      score += 5;
    } else if (keywordParts.contains(word)) {
      score += 2;
    } else if (body.contains(word)) {
      score += 1;
    }
  }
  return score;
}

/// The pages that best match [question], best first. Empty when the library
/// has nothing on it, so that the AI is not asked to guess. The question may
/// be in English or Malay; the pages are in the app's language.
List<LibraryPage> searchLibrary(String question,
    {int limit = 3, List<LibraryPage>? pages}) {
  final words = _words(question);
  final asked = words.where((w) => !_common.contains(w)).toSet();
  final spaced = ' ${words.join(' ')} ';
  final shown = pages ?? padiLibrary;
  final scores = {for (final page in shown) page.id: 0};
  for (final library in pages != null
      ? [pages]
      : [for (final language in AppLanguage.values) libraryIn(language)]) {
    for (final page in library) {
      final score = _score(page, spaced, asked);
      if (score > scores[page.id]!) scores[page.id] = score;
    }
  }
  final scored = [
    for (final page in shown) (page, scores[page.id]!)
  ].where((e) => e.$2 >= 4).toList()
    // Equal scores keep the library's order.
    ..sort((a, b) => b.$2.compareTo(a.$2));
  if (scored.isEmpty) return const [];
  // Leave out pages that only brush against the question.
  final least = scored.first.$2 / 2;
  return [
    for (final (page, score) in scored.take(limit))
      if (score >= least) page
  ];
}

const _chemicalWords = {
  'spray',
  'spraying',
  'pesticide',
  'insecticide',
  'fungicide',
  'herbicide',
  'weedicide',
  'molluscicide',
  'rodenticide',
  'chemical',
  'poison',
  'dose',
  'dosage',
  'racun',
  'sembur',
  'semburan',
  'menyembur',
  'disembur',
  'dos',
  'kimia',
  'sukatan',
  'pestisid',
  'insektisid',
  'fungisid',
  'herbisid',
  'moluskisid',
};

/// Questions about chemical products are not put to the AI: a wrong dose can
/// hurt people and crops.
bool asksAboutChemicals(String question) => question
    .toLowerCase()
    .split(RegExp('[^a-z]+'))
    .any((word) => _chemicalWords.contains(word.endsWith('nya')
        ? word.substring(0, word.length - 3)
        : word));
