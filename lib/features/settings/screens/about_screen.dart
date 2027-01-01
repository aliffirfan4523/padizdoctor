import '../../../core/l10n/tr.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/look.dart';
import '../../../core/widgets/avatar_header.dart';
import '../../../core/widgets/look_widgets.dart';
import '../../../core/widgets/status_bar_cover.dart';

const appVersion = '2.0';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    Widget part(String title, String text) => Padding(
          padding: const EdgeInsets.only(top: 18),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: look.section.copyWith(fontSize: 19)),
            const SizedBox(height: 6),
            Text(text, style: look.bodyText),
          ]),
        );
    return Scaffold(
      body: StatusBarCover(child: ListView(
        padding: const EdgeInsets.only(bottom: 34),
        children: [
          AvatarHeader(CircleAvatar(
            backgroundColor: Colors.white,
            child: Image.asset('assets/images/logo_small.png',
                semanticLabel: tr('PadizDoctor logo')),
          )),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('PadizDoctor',
                    textAlign: TextAlign.center, style: look.title(27)),
                Text(tr('Version {v}', {'v': appVersion}),
                    textAlign: TextAlign.center, style: look.small()),
                const SizedBox(height: 18),
                Text(
                    tr('Finds four padi leaf diseases from a photo and tells you what to do. It works without internet.'),
                    style: look.bodyText),
                part(tr('Results can be wrong'),
                    tr('Ask an agriculture officer before you use any chemical.')),
                part(tr('Your data'),
                    tr('Scans and photos stay on this phone. If you sign in, your name and email are kept online. The map downloads streets from OpenStreetMap when you have internet. The optional AI model downloads once from Hugging Face and then runs on this phone.')),
                part(tr('Where the guides come from'),
                    tr('IRRI Rice Knowledge Bank, UC IPM, CABI Plantwise, EPPO, Britannica, RRDI Sri Lanka and Plantix.')),
                const SizedBox(height: 22),
                BigButton(tr('Open source licences'),
                    kind: ButtonKind.soft,
                    onTap: () => showLicensePage(
                        context: context,
                        applicationName: 'PadizDoctor',
                        applicationVersion: appVersion)),
              ],
            ),
          ),
        ],
      )),
    );
  }
}
