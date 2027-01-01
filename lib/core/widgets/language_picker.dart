import 'package:flutter/material.dart';

import '../../features/settings/services/settings_controller.dart';
import '../l10n/tr.dart';
import 'look_widgets.dart';

/// English or Bahasa Melayu. Each is written in its own language.
class LanguagePicker extends StatelessWidget {
  final SettingsController controller;
  const LanguagePicker(this.controller, {super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) => Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final language in AppLanguage.values)
              PillTab(language.label,
                  selected: controller.language == language,
                  onTap: () => controller.updateLanguage(language)),
          ],
        ),
      );
}
