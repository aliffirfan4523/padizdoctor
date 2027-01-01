import '../../../core/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/services/session.dart';
import '../../../core/theme/look.dart';
import '../../../core/utils/scan_time.dart';
import '../../../core/widgets/look_widgets.dart';
import '../../camera_gallery/screens/scan_tips.dart';
import '../../guide/screens/ask_screen.dart';
import '../../guide/screens/disease_guide.dart';
import '../../user/services/my_history_service.dart';
import '../../user/services/scan_summary.dart';
import '../../user/widgets/scan_tile.dart';
import '../../../core/widgets/status_bar_cover.dart';

class HomepageScreens extends StatefulWidget {
  final Map user;
  final VoidCallback onSeeAll;
  const HomepageScreens(
      {super.key, required this.user, required this.onSeeAll});
  @override
  State<HomepageScreens> createState() => _HomepageScreensState();
}

class _HomepageScreensState extends State<HomepageScreens> {
  late final _scans =
      ScanService.getDetailedScans(widget.user['user_id'] as String);

  @override
  Widget build(BuildContext context) => HomeView(
        name: widget.user['user_id'] == guestUserId
            ? null
            : widget.user['fullName'] as String?,
        scans: _scans,
        onSeeAll: widget.onSeeAll,
        onOpenScan: (scan) =>
            openScan(context, widget.user['user_id'] as String, scan),
      );
}

class HomeView extends StatelessWidget {
  final String? name;
  final Stream<List<Map<String, dynamic>>> scans;
  final VoidCallback onSeeAll;
  final void Function(Map<String, dynamic> scan) onOpenScan;
  const HomeView(
      {super.key,
      required this.name,
      required this.scans,
      required this.onSeeAll,
      required this.onOpenScan});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: StatusBarCover(child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _hero(context),
          Container(
            color: look.panel,
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 0),
            child: Transform.translate(
              // The panel starts inside the photo.
              offset: const Offset(0, 22 - PanelTop.height),
              child: Column(children: [
                LinkRow(
                  icon: Icons.menu_book_rounded,
                  title: tr('Disease guide'),
                  subtitle: tr('4 diseases and their treatment'),
                  onTap: () => openGuide(context),
                ),
                const SizedBox(height: 10),
                LinkRow(
                  icon: Icons.forum_rounded,
                  title: tr('Ask about padi'),
                  subtitle: tr('Pests, fertiliser, water and more'),
                  onTap: () => openAsk(context),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: Text(tr('Recent scans'), style: look.section)),
                  TextButton(
                    onPressed: onSeeAll,
                    style: TextButton.styleFrom(
                      foregroundColor: look.green,
                      minimumSize: const Size(44, 44),
                      padding: const EdgeInsets.only(left: 12),
                      textStyle: const TextStyle(
                          fontFamily: Look.font,
                          fontSize: 15,
                          fontWeight: FontWeight.w600),
                    ),
                    child: Text(tr('See all')),
                  ),
                ]),
              ]),
            ),
          ),
          Container(
            color: look.panel,
            width: double.infinity,
            padding: const EdgeInsets.only(bottom: 44),
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: scans,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _Note(tr('Could not load your scans.'));
                }
                if (!snapshot.hasData) return const SizedBox(height: 210);
                final list = snapshot.data!.take(10).toList();
                if (list.isEmpty) {
                  return Column(children: [
                    _Note(tr('No scans yet. Your results will show here.')),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      child: BigButton(tr('Scan your first leaf'),
                          icon: Icons.center_focus_strong_rounded,
                          onTap: () => startScan(context)),
                    ),
                  ]);
                }
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (i, scan) in list.indexed) ...[
                        if (i > 0) const SizedBox(width: 14),
                        SizedBox(
                          width: 158,
                          child: ScanTile(ScanSummary(scan),
                              onTap: () => onOpenScan(scan)),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ]),
      )),
    );
  }

  Widget _hero(BuildContext context) {
    final look = Look.of(context);
    final top = MediaQuery.paddingOf(context).top;
    final hello = greeting(DateTime.now());
    final person = name?.trim() ?? '';
    // Grows with the text, so that large font sizes still fit.
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: 356 + top),
      child: IntrinsicHeight(
        child: Stack(fit: StackFit.passthrough, children: [
          // Positioned, so that the photo's own size doesn't count.
          Positioned.fill(
            child: Image.asset('assets/images/field.jpg',
                fit: BoxFit.cover,
                alignment: const Alignment(0, -.3),
                excludeFromSemantics: true),
          ),
          const Positioned.fill(
              child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0, .45, 1],
                colors: [
                  Color(0x80061C0E),
                  Color(0x14061C0E),
                  Color(0xB3061C0E)
                ],
              ),
            ),
          )),
          Padding(
            padding: EdgeInsets.fromLTRB(22, top + 14, 22, 54),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The name must stay readable beside the chip at large sizes.
                MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.15,
                  child: Row(children: [
                    Image.asset('assets/images/logo_small.png',
                        width: 40, height: 40, excludeFromSemantics: true),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text('PadizDoctor',
                            style: look.rowTitle
                                .copyWith(fontSize: 18, color: Colors.white)),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                          color: Colors.black45,
                          borderRadius: BorderRadius.circular(16)),
                      child: Row(children: [
                        Icon(Icons.wifi_off_rounded,
                            size: 16, color: Colors.white),
                        SizedBox(width: 6),
                        Text(tr('Works offline'),
                            style: TextStyle(
                                fontFamily: Look.font,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.white)),
                      ]),
                    ),
                  ]),
                ),
                const SizedBox(height: 40),
                const Spacer(),
                Text(person.isEmpty ? hello : '$hello, $person',
                    style: look.small().copyWith(
                        color: Colors.white, fontWeight: FontWeight.w500)),
                Text(tr('Check your padi leaf in one photo'),
                    style: look.title(31).copyWith(color: Colors.white)),
              ],
            ),
          ),
          const PanelTop(),
        ]),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  final String text;
  const _Note(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        child: Text(text,
            style: Look.of(context)
                .bodyText
                .copyWith(color: Look.of(context).muted)),
      );
}
