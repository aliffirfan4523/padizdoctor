import 'package:flutter/material.dart';

import '../../../core/services/session.dart';
import '../../../core/theme/look.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/look_widgets.dart';
import '../../../model/model.dart';

/// Guest or account. The first screen for anyone who is not signed in.
class ChooseScreen extends StatelessWidget {
  const ChooseScreen({super.key});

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
      title: 'Do you want\nan account?',
      headerHeight: 255,
      children: [
        choice(Icons.smartphone_rounded, 'Guest',
            'No sign-in and no internet needed.'),
        choice(Icons.person_rounded, 'Account',
            'Sign in with your email or Google to keep your scans under your name.'),
        choice(Icons.photo_library_rounded, 'Your scans',
            'For now they stay on this phone either way. If the phone is lost, they are lost too.'),
      ],
      footer: [
        const SizedBox(height: 16),
        BigButton('Continue as guest', onTap: () => _continueAsGuest(context)),
        const SizedBox(height: 8),
        BigButton('Sign in',
            kind: ButtonKind.soft,
            onTap: () => Navigator.pushNamed(context, AppRoutes.signin)),
        const SizedBox(height: 4),
        TextLink('Create account',
            onTap: () => Navigator.pushNamed(context, AppRoutes.signup)),
        const SizedBox(height: 10),
        Text(
            'Finding disease works without internet either way. You can sign in later.',
            textAlign: TextAlign.center,
            style: look.small(13)),
      ],
    );
  }
}
