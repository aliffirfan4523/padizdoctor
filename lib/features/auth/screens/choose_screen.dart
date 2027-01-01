import '../../../core/l10n/tr.dart';
import 'package:flutter/material.dart';

import '../../../core/services/session.dart';
import '../../../core/theme/look.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/look_widgets.dart';
import '../../../core/widgets/language_picker.dart';
import '../../../model/model.dart';
import '../../settings/services/settings_controller.dart';

/// Guest or account. The first screen for anyone who is not signed in.
class ChooseScreen extends StatelessWidget {
  final SettingsController? controller;
  const ChooseScreen({super.key, this.controller});

  Future<void> _continueAsGuest(BuildContext context) async {
    await setGuest(true);
    if (!context.mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    Widget choice(IconData icon, String title, String text) => Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            IconDisc(icon),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: look.rowTitle),
                    const SizedBox(height: 3),
                    Text(text, style: look.small()),
                  ]),
            ),
          ]),
        );
    return FormPage(
      title: tr('Do you want\nan account?'),
      headerHeight: 255,
      children: [
        if (controller case final controller?) ...[
          LanguagePicker(controller),
          const SizedBox(height: 18),
        ],
        choice(Icons.smartphone_rounded, tr('Guest'),
            tr('No sign-in and no internet needed.')),
        choice(Icons.person_rounded, tr('Account'),
            tr('Sign in with your email or Google to keep your scans under your name.')),
        choice(Icons.photo_library_rounded, tr('Your scans'),
            tr('For now they stay on this phone either way. If the phone is lost, they are lost too.')),
      ],
      footer: [
        const SizedBox(height: 16),
        BigButton(tr('Continue as guest'), onTap: () => _continueAsGuest(context)),
        const SizedBox(height: 8),
        BigButton(tr('Sign in'),
            kind: ButtonKind.soft,
            onTap: () => Navigator.pushNamed(context, AppRoutes.signin)),
        const SizedBox(height: 4),
        TextLink(tr('Create account'),
            onTap: () => Navigator.pushNamed(context, AppRoutes.signup)),
        const SizedBox(height: 10),
        Text(
            tr('Finding disease works without internet either way. You can sign in later.'),
            textAlign: TextAlign.center,
            style: look.small(13)),
      ],
    );
  }
}
