import 'package:flutter_test/flutter_test.dart';
import 'package:padizdoctor/core/services/ai/description_prompt.dart';
import 'package:padizdoctor/core/utils/disease_info.dart';
import 'package:padizdoctor/core/utils/library_search.dart';
import 'package:padizdoctor/core/utils/padi_library.dart';

void main() {
  String? best(String question) => searchLibrary(question).firstOrNull?.id;

  test('every page has its own id, text and a source', () {
    expect({for (final p in padiLibrary) p.id}.length, padiLibrary.length);
    for (final page in padiLibrary) {
      expect(page.body, isNotEmpty, reason: page.id);
      expect(page.sources, isNotEmpty, reason: page.id);
    }
  });

  test('common questions find the right page first', () {
    const questions = {
      'What is killing my seedlings? I see pink eggs': 'golden_apple_snail',
      'how to get rid of rats': 'rats',
      'bena perang': 'brown_planthopper',
      'When should I harvest?': 'harvest',
      'How do I save water?': 'water',
      'what is padi angin': 'weedy_rice',
      'How to control stem borer': 'stem_borer',
      'white empty panicles': 'stem_borer',
      'brown spot': 'brown_spot',
      'what is rice blast': 'rice_blast',
      'bacterial leaf streak': 'leaf_streak',
      'when to add urea fertiliser': 'nitrogen',
      'which variety should I plant, MR297?': 'varieties',
      'how to dry and store grain': 'drying_storage',
    };
    for (final MapEntry(key: question, value: id) in questions.entries) {
      expect(best(question), id, reason: question);
    }
  });

  test('finds nothing for questions the library does not cover', () {
    for (final question in [
      '',
      'hello',
      'who won the football match',
      'what is the price of rice today',
      'how do I grow durian',
    ]) {
      expect(searchLibrary(question), isEmpty, reason: question);
    }
  });

  test('notices questions about chemicals', () {
    expect(asksAboutChemicals('Which poison kills snails?'), isTrue);
    expect(asksAboutChemicals('racun tikus'), isTrue);
    expect(asksAboutChemicals('How do I save water?'), isFalse);
  });

  test('the AI never gets chemical advice from the disease guides', () {
    for (final guide in diseaseGuides) {
      final page = padiLibrary.firstWhere((p) => p.id == guide.id);
      expect(page.body, isNot(contains(guide.chemical)));
    }
  });

  test('the prompt for any two pages stays small enough for the model', () {
    final longest = [...padiLibrary]
      ..sort((a, b) => b.body.length.compareTo(a.body.length));
    final prompt = questionPrompt('why?' * 200, longest.take(2).toList());
    expect(prompt.length, lessThan(2800));
    expect(prompt, contains(longest.first.title));
  });
}
