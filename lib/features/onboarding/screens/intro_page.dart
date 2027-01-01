import '../../../core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/look.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/look_widgets.dart';
import '../../../model/model.dart';
import '../../../core/widgets/status_bar_cover.dart';

/// Welcome, shown once on a new phone.
class IntroPage extends StatelessWidget {
  const IntroPage({super.key});

  Future<void> _finish(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isFirstTime', false);
    if (context.mounted) {
      Navigator.pushReplacementNamed(context, AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    Widget point(IconData icon, String text) => Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 20, color: look.green),
            const SizedBox(width: 10),
            Flexible(
                child: Text(text,
                    style: look.rowTitle.copyWith(fontSize: 15))),
          ]),
        );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: StatusBarCover(child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: Column(children: [
              Stack(children: [
                PhotoHeader(minHeight: constraints.maxHeight * .49 + 32),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      width: 108,
                      height: 108,
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                          shape: BoxShape.circle, color: Colors.white),
                      child: Image.asset('assets/images/logo_small.png',
                          semanticLabel: 'PadizDoctor'),
                    ),
                  ),
                ),
              ]),
              Padding(
                padding: EdgeInsets.fromLTRB(
                    22, 22, 22, 20 + MediaQuery.paddingOf(context).bottom),
                child: Column(children: [
                  Text(tr('Welcome to PadizDoctor'),
                      textAlign: TextAlign.center, style: look.title(27)),
                  const SizedBox(height: 10),
                  Text(
                      tr('Take a photo of a padi leaf to find its disease and what to do about it.'),
                      textAlign: TextAlign.center,
                      style: look.bodyText.copyWith(color: look.muted)),
                  const SizedBox(height: 10),
                  point(Icons.wifi_off_rounded, tr('Works without internet')),
                  point(Icons.smartphone_rounded,
                      tr('Your scans stay on this phone')),
                  const SizedBox(height: 28),
                  BigButton(tr('Get started'), onTap: () => _finish(context)),
                ]),
              ),
            ]),
          ),
        )),
      ),
    );
  }
}
