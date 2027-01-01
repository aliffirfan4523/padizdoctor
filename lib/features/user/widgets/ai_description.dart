import '../../../core/l10n/tr.dart';
import 'package:flutter/material.dart';

import '../../../core/services/ai/descriptions.dart';
import '../../../core/utils/disease_info.dart';
import '../../../core/widgets/look_widgets.dart';
import '../screens/explanation_screen.dart';

/// The row on a result that opens the AI's explanation. Takes no space on
/// phones that cannot run a model.
class AiDescription extends StatefulWidget {
  final DiseaseGuide guide;

  /// The scanned photo, shown at the top of the explanation.
  final ImageProvider photo;
  const AiDescription(this.guide, {super.key, required this.photo});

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
        builder: (context, _) => descriptions.choices.isEmpty
            ? const SizedBox.shrink()
            : Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: LinkRow(
                  icon: Icons.auto_awesome_rounded,
                  title: tr('AI explanation'),
                  subtitle: tr('This disease in plain words'),
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => ExplanationScreen(
                              guide: widget.guide, photo: widget.photo))),
                ),
              ),
      );
}
