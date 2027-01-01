import '../../../core/l10n/tr.dart';
import 'package:flutter/material.dart';

import '../../../core/services/ai/descriptions.dart';
import '../../../core/theme/look.dart';
import '../../../core/utils/disease_info.dart';
import '../../../core/widgets/look_widgets.dart';
import '../../settings/screens/ai_model_screen.dart';

/// The AI's description on a result. Takes no space on phones that cannot run
/// a model.
class AiDescription extends StatefulWidget {
  final DiseaseGuide guide;
  const AiDescription(this.guide, {super.key});

  @override
  State<AiDescription> createState() => _AiDescriptionState();
}

class _AiDescriptionState extends State<AiDescription> {
  final descriptions = Descriptions.instance;

  @override
  void initState() {
    super.initState();
    descriptions.load();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: descriptions,
        builder: (context, _) {
          if (descriptions.choices.isEmpty) return const SizedBox.shrink();
          final look = Look.of(context);
          final id = widget.guide.id;
          final text = descriptions.written[id];
          final busy = descriptions.writing != null;
          return Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (descriptions.installed == null)
                  LinkRow(
                      icon: Icons.auto_awesome_rounded,
                      title: tr('AI description'),
                      subtitle: tr('Download a model to use it offline'),
                      onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const AiModelScreen())))
                else if (text != null) ...[
                  Text(tr('In plain words'), style: look.rowTitle),
                  const SizedBox(height: 3),
                  Text(text.trim(), style: look.bodyText),
                  const SizedBox(height: 6),
                  Text(
                      descriptions.writing == id
                          ? tr('Writing…')
                          : tr('Written by AI on this phone from the guide. It '
                              'can be wrong.'),
                      style: look.small(14)),
                ] else
                  BigButton(
                      descriptions.writing == id
                          ? tr('Starting the AI…')
                          : tr('Describe it with AI'),
                      icon: Icons.auto_awesome_rounded,
                      kind: ButtonKind.soft,
                      onTap: busy ? null : () => descriptions.write(widget.guide)),
                if (descriptions.error case final error? when !busy) ...[
                  const SizedBox(height: 6),
                  Text(error, style: look.small(14)),
                ],
              ],
            ),
          );
        },
      );
}
