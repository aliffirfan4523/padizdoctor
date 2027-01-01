import '../../../core/l10n/tr.dart';
import 'package:flutter/material.dart';

import '../../../core/services/ai/descriptions.dart';
import '../../../core/theme/look.dart';
import '../../../core/utils/library_search.dart';
import '../../../core/utils/padi_library.dart';
import '../../../core/widgets/look_widgets.dart';
import '../../settings/screens/ai_model_screen.dart';
import 'disease_guide.dart';

void openAsk(BuildContext context) => Navigator.push(
    context, MaterialPageRoute(builder: (_) => const AskScreen()));

void openPage(BuildContext context, LibraryPage page) {
  if (page.guide case final guide?) return openGuide(context, guide);
  Navigator.push(
      context, MaterialPageRoute(builder: (_) => LibraryPageScreen(page)));
}

const _examples = [
  'What is killing my seedlings?',
  'When should I harvest?',
  'How do I save water?',
  'What is padi angin?',
];

/// A question box over the built-in library. Matching pages show on every
/// phone; with a model downloaded, the AI can also answer from them.
class AskScreen extends StatefulWidget {
  const AskScreen({super.key});

  @override
  State<AskScreen> createState() => _AskScreenState();
}

class _AskScreenState extends State<AskScreen> {
  final descriptions = Descriptions.instance;
  final controller = TextEditingController();

  /// Empty until something is asked.
  String question = '';
  List<LibraryPage> matches = const [];

  @override
  void initState() {
    super.initState();
    descriptions.load();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _search(String text) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      question = text.trim();
      matches = searchLibrary(question);
    });
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return GuidePage(children: [
      Text(tr('Ask about padi'), style: look.title(31)),
      const SizedBox(height: 8),
      Text(
          tr('Answers come from a small library inside the app. It works offline.'),
          style: look.bodyText),
      const SizedBox(height: 16),
      TextField(
        controller: controller,
        textInputAction: TextInputAction.search,
        maxLength: 300,
        minLines: 1,
        maxLines: 3,
        onSubmitted: _search,
        decoration: InputDecoration(
          hintText: tr('Type your question'),
          counterText: '',
          suffixIcon: IconButton(
              tooltip: tr('Ask'),
              icon: const Icon(Icons.search_rounded),
              onPressed: () => _search(controller.text)),
        ),
      ),
      const SizedBox(height: 14),
      if (question.isEmpty) ...[
        for (final example in _examples)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: BigButton(tr(example), kind: ButtonKind.soft, onTap: () {
              controller.text = tr(example);
              _search(tr(example));
            }),
          ),
        const SizedBox(height: 10),
        for (final topic in {for (final page in padiLibrary) page.topic}) ...[
          Padding(
            padding: const EdgeInsets.only(top: 14, bottom: 10),
            child: Text(tr(topic), style: look.section),
          ),
          for (final page in padiLibrary)
            if (page.topic == topic) _link(page),
        ],
      ] else if (matches.isEmpty)
        Text(
            tr('The library has nothing on that yet. Try other words, or ask your '
            'agriculture office.'),
            style: look.bodyText)
      else ...[
        _answer(look),
        Text(tr('Pages about this'), style: look.section),
        const SizedBox(height: 10),
        for (final page in matches) _link(page),
      ],
    ]);
  }

  Widget _link(LibraryPage page) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: LinkRow(
          icon: Icons.menu_book_rounded,
          title: page.title,
          subtitle: tr(page.topic),
          onTap: () => openPage(context, page),
        ),
      );

  /// The AI's part. Takes no space on phones that cannot run a model.
  Widget _answer(Look look) => ListenableBuilder(
        listenable: descriptions,
        builder: (context, _) {
          if (descriptions.choices.isEmpty) return const SizedBox.shrink();
          final busy = descriptions.writing != null;
          final mine = descriptions.question == question;
          final writing = descriptions.writing == Descriptions.answer && mine;
          final text = mine ? descriptions.written[Descriptions.answer] : null;
          return Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (asksAboutChemicals(question))
                  Text(
                      tr('The AI does not answer about chemicals or doses. Follow '
                      'the product label and ask your agriculture office.'),
                      style: look.bodyText)
                else if (descriptions.installed == null)
                  LinkRow(
                      icon: Icons.auto_awesome_rounded,
                      title: tr('Answer with AI'),
                      subtitle: tr('Download a model to use it offline'),
                      onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const AiModelScreen())))
                else if (text != null) ...[
                  Text(tr('Answer'), style: look.rowTitle),
                  const SizedBox(height: 3),
                  Text(text.trim(), style: look.bodyText),
                  const SizedBox(height: 6),
                  Text(
                      writing
                          ? tr('Writing…')
                          : tr('Written by AI on this phone. It can be wrong, so '
                              'check the pages below.'),
                      style: look.small(14)),
                ] else
                  BigButton(writing ? tr('Starting the AI…') : tr('Answer with AI'),
                      icon: Icons.auto_awesome_rounded,
                      kind: ButtonKind.soft,
                      onTap: busy
                          ? null
                          : () => descriptions.ask(question, _forAi())),
                if (descriptions.error case final error? when !busy) ...[
                  const SizedBox(height: 6),
                  Text(error, style: look.small(14)),
                ],
              ],
            ),
          );
        },
      );

  /// The two best pages: more would not fit in a small model.
  List<LibraryPage> _forAi() => matches.take(2).toList();
}

class LibraryPageScreen extends StatelessWidget {
  final LibraryPage page;
  const LibraryPageScreen(this.page, {super.key});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return GuidePage(children: [
      Text(page.title, style: look.title(30)),
      const SizedBox(height: 12),
      Text(page.body, style: look.bodyText),
      const SizedBox(height: 24),
      Text(tr('Sources'), style: look.rowTitle),
      for (final (name, url) in page.sources) ...[
        const SizedBox(height: 8),
        Text(name, style: look.small(14)),
        if (url != null) SelectableText(url, style: look.small(12)),
      ],
    ]);
  }
}
