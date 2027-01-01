import '../../core/l10n/tr.dart';
import 'package:flutter/material.dart';

import '../../core/services/session.dart';
import '../../core/theme/look.dart';
import '../camera_gallery/screens/scan_tips.dart';
import '../homepage/screens/homepage_screens.dart';
import '../settings/services/settings_controller.dart';
import '../user/screens/my_activity.dart';
import '../user/screens/my_history.dart';
import '../user/screens/my_profile.dart';

class AppScaffold extends StatefulWidget {
  final Map user;
  final SettingsController controller;
  const AppScaffold({super.key, required this.controller, required this.user});
  @override
  State<AppScaffold> createState() => _AppScaffoldState();
}

class _AppScaffoldState extends State<AppScaffold> {
  var _page = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
        bottomNavigationBar: MainMenu(
          page: _page,
          onPage: (page) => setState(() => _page = page),
          onScan: () => startScan(context),
        ),
        body: IndexedStack(
          index: _page,
          children: [
            HomepageScreens(
                user: widget.user, onSeeAll: () => setState(() => _page = 1)),
            MyHistory(currentUserId: widget.user['user_id']),
            MyActivity(
                userId: widget.user['user_id'],
                name: widget.user['user_id'] == guestUserId
                    ? null
                    : widget.user['fullName'] as String?),
            MyProfile(
                controller: widget.controller,
                user: widget.user,
                onScans: () => setState(() => _page = 1)),
          ],
        ),
      );
}

/// The menu at the bottom, with the raised round Scan button.
class MainMenu extends StatelessWidget {
  final int page;
  final ValueChanged<int> onPage;
  final VoidCallback onScan;
  const MainMenu(
      {super.key,
      required this.page,
      required this.onPage,
      required this.onScan});

  static const _raised = 29.0;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    TextStyle label(Color color, [FontWeight weight = FontWeight.w600]) =>
        TextStyle(
            fontFamily: Look.font,
            fontSize: 13,
            fontWeight: weight,
            color: color);

    Widget item(int index, IconData icon, String text) {
      final color = index == page ? look.green : look.muted;
      return Expanded(
        child: Semantics(
          button: true,
          selected: index == page,
          child: InkResponse(
            onTap: () => onPage(index),
            child: Padding(
              padding: const EdgeInsets.only(top: 13),
              child: Column(children: [
                Icon(icon, size: 25, color: color),
                const SizedBox(height: 3),
                FittedBox(child: Text(text, style: label(color))),
              ]),
            ),
          ),
        ),
      );
    }

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Material(
        color: look.panel,
        child: SafeArea(
          top: false,
          child: Container(
            height: 76,
            decoration: BoxDecoration(
                border: Border(top: BorderSide(color: look.line))),
            child: Stack(clipBehavior: Clip.none, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                item(0, Icons.home_rounded, tr('Home')),
                item(1, Icons.history_rounded, tr('History')),
                Expanded(
                  child: Semantics(
                    button: true,
                    child: InkResponse(
                      onTap: onScan,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 41),
                        child: Column(children: [
                          FittedBox(
                              child: Text(tr('Scan'),
                                  style: label(look.green, FontWeight.w700))),
                        ]),
                      ),
                    ),
                  ),
                ),
                item(2, Icons.person_rounded, tr('My Activity')),
                item(3, Icons.settings_rounded, tr('Settings')),
              ]),
              Positioned(
                top: -_raised,
                left: 0,
                right: 0,
                child: Center(
                  child: ExcludeSemantics(
                    child: GestureDetector(
                      onTap: onScan,
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: look.fill,
                          border: Border.all(color: look.panel, width: 5),
                          boxShadow: const [
                            BoxShadow(
                                color: Color(0x4D17733D),
                                blurRadius: 16,
                                offset: Offset(0, 6)),
                          ],
                        ),
                        child: const Icon(Icons.center_focus_strong_rounded,
                            size: 32, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
