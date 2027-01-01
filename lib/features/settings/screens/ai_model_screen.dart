import '../../../core/l10n/tr.dart';
import 'package:flutter/material.dart';

import '../../../core/services/ai/description_models.dart';
import '../../../core/services/ai/descriptions.dart';
import '../../../core/theme/look.dart';
import '../../../core/widgets/look_widgets.dart';
import '../../../core/widgets/status_bar_cover.dart';

/// Checks the phone, suggests a description model and downloads it.
class AiModelScreen extends StatefulWidget {
  const AiModelScreen({super.key});

  @override
  State<AiModelScreen> createState() => _AiModelScreenState();
}

class _AiModelScreenState extends State<AiModelScreen> {
  final descriptions = Descriptions.instance;
  late final _loading = descriptions.load();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: StatusBarCover(
          child: FutureBuilder(
            future: _loading,
            builder: (context, snapshot) => ListenableBuilder(
              listenable: descriptions,
              builder: (context, _) => ListView(
                padding: EdgeInsets.fromLTRB(
                    22, 0, 22, 34 + MediaQuery.paddingOf(context).bottom),
                children: snapshot.connectionState == ConnectionState.done
                    ? _content(Look.of(context))
                    : const [Center(child: CircularProgressIndicator())],
              ),
            ),
          ),
        ),
      );

  List<Widget> _content(Look look) {
    final phone = descriptions.phone;
    final choices = descriptions.choices;
    return [
      Text(tr('AI descriptions'), style: look.title(30)),
      const SizedBox(height: 10),
      Text(
          tr('A small AI model can put a disease guide into plain words and answer '
          'questions about padi, without internet. It is optional: scans, '
          'guides and the library work without it.'),
          style: look.bodyText),
      const SizedBox(height: 16),
      if (choices.isEmpty)
        Text(
            phone != null && phone.canRunModels
                ? tr('This phone does not have enough memory for a model.')
                : tr('This phone cannot run a model. It needs Android 11 or '
                    'newer, 64-bit.'),
            style: look.bodyText)
      else ...[
        Text(
            tr(
                'This phone has {n} GB of memory. Download once, on Wi-Fi if you can, and keep the app open until it finishes.',
                {'n': (phone!.ramBytes / 1e9).toStringAsFixed(1)}),
            style: look.small()),
        // Suggested first.
        for (final model in choices.reversed) _model(look, model),
      ],
      if (descriptions.error case final error?) ...[
        const SizedBox(height: 14),
        Text(error, style: look.bodyText),
      ],
    ];
  }

  Widget _model(Look look, DescriptionModel model) {
    final installed = descriptions.installed?.id == model.id;
    final downloading = descriptions.downloading?.id == model.id;
    final suggested = model.id == descriptions.choices.last.id;
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(model.name, style: look.rowTitle),
          Text(
              [
                model.sizeText,
                if (suggested) tr('suggested for this phone'),
                if (installed) tr('downloaded'),
              ].join(', '),
              style: look.small(14)),
          const SizedBox(height: 10),
          if (downloading) ...[
            LinearProgressIndicator(value: descriptions.percent / 100),
            const SizedBox(height: 6),
            Text(tr('{n}% downloaded', {'n': descriptions.percent}),
                style: look.small(14)),
            const SizedBox(height: 8),
            BigButton(tr('Cancel download'),
                kind: ButtonKind.soft, onTap: descriptions.cancelDownload),
          ] else if (installed)
            BigButton(tr('Remove from this phone'),
                kind: ButtonKind.soft,
                onTap:
                    descriptions.writing == null ? descriptions.delete : null)
          else
            BigButton(tr('Download {size}', {'size': model.sizeText}),
                kind: suggested ? ButtonKind.main : ButtonKind.soft,
                onTap: descriptions.downloading == null
                    ? () => descriptions.download(model)
                    : null),
        ],
      ),
    );
  }
}
