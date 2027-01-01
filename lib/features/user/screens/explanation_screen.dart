import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/l10n/tr.dart';
import '../../../core/services/ai/descriptions.dart';
import '../../../core/theme/look.dart';
import '../../../core/utils/disease_info.dart';
import '../../../core/widgets/look_widgets.dart';
import '../../../core/widgets/photo_area.dart';
import '../../../core/widgets/status_bar_cover.dart';
import '../../settings/screens/ai_model_screen.dart';

/// One disease explained by the AI, followed by the guide's own advice.
class ExplanationScreen extends StatefulWidget {
  final DiseaseGuide guide;
  final ImageProvider photo;
  const ExplanationScreen(
      {super.key, required this.guide, required this.photo});

  @override
  State<ExplanationScreen> createState() => _ExplanationScreenState();
}

class _ExplanationScreenState extends State<ExplanationScreen> {
  final descriptions = Descriptions.instance;

  @override
  void initState() {
    super.initState();
    descriptions.load().then((_) => _writeIfNeeded());
    descriptions.addListener(_writeIfNeeded);
  }

  @override
  void dispose() {
    descriptions.removeListener(_writeIfNeeded);
    super.dispose();
  }

  var _tried = false;

  /// Starts once, when a model is there and free.
  void _writeIfNeeded() {
    if (_tried ||
        !mounted ||
        descriptions.installed == null ||
        descriptions.writing != null ||
        !descriptions.canExplain) {
      return;
    }
    _tried = true;
    if (!descriptions.written.containsKey(widget.guide.id)) {
      // Not from inside the listener that called this.
      Future.microtask(() => descriptions.write(widget.guide));
    }
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final guide = widget.guide;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: look.panel,
        body: StatusBarCover(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PhotoArea(
                  image: widget.photo,
                  height: 280,
                  semanticLabel: tr('Scanned photo'),
                  children: [
                    PhotoTopBar(
                      leading: PhotoButton(Icons.arrow_back_rounded, tr('Back'),
                          () => Navigator.pop(context)),
                    ),
                  ],
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                      22, 0, 22, 28 + MediaQuery.paddingOf(context).bottom),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(guide.name, style: look.title(32)),
                      const SizedBox(height: 16),
                      ListenableBuilder(
                        listenable: descriptions,
                        builder: (context, _) => _explanation(look),
                      ),
                      const SizedBox(height: 24),
                      ..._whatToDo(look),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _explanation(Look look) {
    final guide = widget.guide;
    final text = descriptions.written[guide.id];
    Widget column(List<Widget> children) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: children);

    if (!descriptions.canExplain) {
      return column([
        Text(guide.description, style: look.bodyText),
        const SizedBox(height: 14),
        BulletList([...guide.symptoms, ...guide.spread]),
        const SizedBox(height: 10),
        Text(
            tr('The small AI model on this phone writes poor Malay, so this is '
                'the guide.'),
            style: look.small(14)),
      ]);
    }
    if (text != null) {
      // Models sometimes add marks that only a formatted page would hide.
      final paragraphs = text.replaceAll('**', '').split(RegExp(r'\n\s*\n'));
      return column([
        for (final paragraph in paragraphs)
          if (paragraph.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(paragraph.trim(), style: look.bodyText),
            ),
        Text(
            descriptions.writing == guide.id
                ? tr('Writing…')
                : tr('Written by AI on this phone from the guide. It can be '
                    'wrong.'),
            style: look.small(14)),
      ]);
    }
    if (descriptions.installed == null) {
      return LinkRow(
          icon: Icons.download_rounded,
          title: tr('AI model'),
          subtitle: tr('Download a model to use it offline'),
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const AiModelScreen())));
    }
    final busy = descriptions.writing != null;
    return column([
      BigButton(busy ? tr('Starting the AI…') : tr('Try again'),
          icon: Icons.auto_awesome_rounded,
          kind: ButtonKind.soft,
          onTap: busy ? null : () => descriptions.write(guide)),
      if (descriptions.error case final error? when !busy) ...[
        const SizedBox(height: 8),
        Text(error, style: look.small(14)),
      ],
    ]);
  }

  /// Word for word from the guide, never from the model.
  List<Widget> _whatToDo(Look look) {
    final guide = widget.guide;
    return [
      Text(tr('What to do'), style: look.section.copyWith(fontSize: 20)),
      const SizedBox(height: 12),
      Text(tr('Organic method'), style: look.rowTitle),
      const SizedBox(height: 8),
      BulletList(guide.care),
      const SizedBox(height: 16),
      Text(tr('Chemical method'), style: look.rowTitle),
      const SizedBox(height: 8),
      Text(guide.chemical, style: look.bodyText),
      const SizedBox(height: 16),
      Text(
          tr('This result can be wrong. Ask an agriculture officer before you '
              'use any chemical.'),
          style: look.small(14)),
    ];
  }
}
