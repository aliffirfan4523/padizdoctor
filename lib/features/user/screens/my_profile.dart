import 'package:flutter/material.dart';

import '../../../core/services/local_scan_store.dart';
import '../../../core/services/session.dart';
import '../../../core/theme/look.dart';
import '../../../core/widgets/avatar_header.dart';
import '../../../model/model.dart';
import '../../guide/screens/disease_guide.dart';
import '../../settings/screens/ai_model_screen.dart';
import '../../settings/screens/about_screen.dart';
import '../../settings/services/settings_controller.dart';
import 'account_screen.dart';
import '../../../core/widgets/status_bar_cover.dart';

/// The Settings page of the menu.
class MyProfile extends StatefulWidget {
  final SettingsController controller;
  final Map user;

  /// Opens History.
  final VoidCallback onScans;
  final LocalScanStore? store;
  const MyProfile(
      {super.key,
      required this.controller,
      required this.user,
      required this.onScans,
      this.store});

  @override
  State<MyProfile> createState() => _MyProfileState();
}

/// "7 scans, 9 MB. Saved here only."
String storedScans(int count, int bytes) {
  if (count == 0) return 'No scans yet.';
  final mb = bytes / (1024 * 1024);
  final size = mb < 1 ? 'under 1 MB' : '${mb.round()} MB';
  return '${count == 1 ? '1 scan' : '$count scans'}, $size. Saved here only.';
}

class _MyProfileState extends State<MyProfile> {
  LocalScanStore get _store => widget.store ?? LocalScanStore.instance;
  late final _stored = _store.watch(widget.user['user_id'] as String).asyncMap(
      (scans) async => storedScans(
          scans.length, await _store.bytes(widget.user['user_id'] as String)));

  bool get _isGuest => widget.user['user_id'] == guestUserId;

  void _push(Widget screen) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final name = (widget.user['fullName'] as String?)?.trim() ?? '';

    Widget heading(String text) => Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 6),
          child: Text(text, style: look.section),
        );

    return StatusBarCover(child: ListView(
      padding: const EdgeInsets.only(bottom: 44),
      children: [
        const AvatarHeader(PersonAvatar()),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Text(
              _isGuest
                  ? 'Guest'
                  : name.isEmpty
                      ? 'Your account'
                      : name,
              textAlign: TextAlign.center,
              style: look.title(27)),
        ),
        if (!_isGuest)
          Center(
            child: TextButton.icon(
              onPressed: () => editName(context, name),
              icon: const Icon(Icons.edit_rounded, size: 18),
              label: const Text('Edit name'),
            ),
          ),
        heading('On this phone'),
        StreamBuilder<String>(
          stream: _stored,
          builder: (context, snapshot) => SettingRow(
              icon: Icons.photo_rounded,
              title: 'Scans and photos',
              subtitle: snapshot.data ?? '',
              onTap: widget.onScans),
        ),
        heading('App'),
        SettingRow(
          icon: Icons.person_rounded,
          title: 'Account',
          subtitle:
              _isGuest ? 'Guest. Sign in or create an account.' : 'Signed in',
          onTap: _isGuest
              ? () => Navigator.pushNamed(context, AppRoutes.login)
              : () => _push(AccountScreen(user: widget.user)),
        ),
        _ThemeRow(widget.controller),
        SettingRow(
            icon: Icons.menu_book_rounded,
            title: 'Disease guide',
            subtitle: '4 diseases and their treatment',
            onTap: () => openGuide(context)),
        SettingRow(
            icon: Icons.auto_awesome_rounded,
            title: 'AI descriptions',
            subtitle: 'Optional offline model',
            onTap: () => _push(const AiModelScreen())),
        SettingRow(
            icon: Icons.info_rounded,
            title: 'About PadizDoctor',
            subtitle: 'Version $appVersion',
            onTap: () => _push(const AboutScreen())),
      ],
    ));
  }
}

class PersonAvatar extends StatelessWidget {
  const PersonAvatar({super.key});

  @override
  Widget build(BuildContext context) => CircleAvatar(
        backgroundColor: Look.of(context).paleGreen,
        child:
            Icon(Icons.person_rounded, size: 52, color: Look.of(context).green),
      );
}

class _ThemeRow extends StatelessWidget {
  final SettingsController controller;
  const _ThemeRow(this.controller);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final look = Look.of(context);
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 9),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 8,
              children: [
                Row(mainAxisSize: MainAxisSize.min, children: [
                  CircleAvatar(
                      radius: 20,
                      backgroundColor: look.paleGreen,
                      child: Icon(Icons.format_paint_rounded,
                          size: 21, color: look.green)),
                  const SizedBox(width: 14),
                  Text('Theme', style: look.rowTitle.copyWith(fontSize: 16)),
                ]),
                Container(
                  decoration: BoxDecoration(
                      color: look.chip,
                      borderRadius: BorderRadius.circular(24)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    for (final (mode, icon, label) in const [
                      (
                        ThemeMode.system,
                        Icons.brightness_auto_rounded,
                        'Same as phone'
                      ),
                      (ThemeMode.light, Icons.light_mode_rounded, 'Light'),
                      (ThemeMode.dark, Icons.dark_mode_rounded, 'Dark'),
                    ])
                      Semantics(
                        selected: controller.themeMode == mode,
                        child: IconButton(
                          tooltip: label,
                          icon: Icon(icon, size: 20),
                          onPressed: () => controller.updateThemeMode(mode),
                          style: IconButton.styleFrom(
                            backgroundColor: controller.themeMode == mode
                                ? look.fill
                                : Colors.transparent,
                            foregroundColor: controller.themeMode == mode
                                ? Colors.white
                                : look.muted,
                          ),
                        ),
                      ),
                  ]),
                ),
              ],
            ),
          );
        },
      );
}
