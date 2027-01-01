import '../../../core/l10n/tr.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/look.dart';
import '../../../core/widgets/avatar_header.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/look_widgets.dart';
import '../../../model/model.dart';
import '../../auth/screens/set_password_screen.dart';
import '../../auth/services/auth_service.dart';
import '../services/user_service.dart';
import 'my_profile.dart';
import '../../../core/widgets/status_bar_cover.dart';

/// Asks for a new name and saves it. Returns it, or null.
Future<String?> editName(BuildContext context, String current) async {
  final name = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Look.of(context).panel,
    builder: (_) => _NameSheet(current),
  );
  if (name != null && name != current) {
    // Not awaited: without internet this finishes much later, but the new
    // name already shows.
    UserService()
        .updateUserInfo(name, '')
        .catchError((Object e) => debugPrint('Name not saved: $e'));
  }
  return name;
}

class _NameSheet extends StatefulWidget {
  final String current;
  const _NameSheet(this.current);

  @override
  State<_NameSheet> createState() => _NameSheetState();
}

class _NameSheetState extends State<_NameSheet> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.current);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    if (_form.currentState!.validate()) {
      Navigator.pop(context, _name.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            20, 24, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(tr('Your name'), style: Look.of(context).title(22)),
              const SizedBox(height: 16),
              LookField(
                  label: tr('Name'),
                  hint: tr('Your name'),
                  helper: tr('Shown on Home and in your reports.'),
                  controller: _name,
                  keyboard: TextInputType.name,
                  onSubmitted: _save,
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? tr('Enter your name.') : null),
              BigButton(tr('Save'), onTap: _save),
              const SizedBox(height: 10),
              BigButton(tr('Cancel'),
                  kind: ButtonKind.soft, onTap: () => Navigator.pop(context)),
            ],
          ),
        ),
      );
}

class AccountScreen extends StatefulWidget {
  final Map user;

  /// Null asks the signed-in account.
  final bool? googleOnly;
  const AccountScreen({super.key, required this.user, this.googleOnly});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  late String _name = (widget.user['fullName'] as String?)?.trim() ?? '';

  Future<void> _signOut() async {
    Navigator.of(context)
        .pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
    await AuthService.instance.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final email = widget.user['email'] as String? ??
        FirebaseAuth.instance.currentUser?.email ??
        '';
    final googleOnly = widget.googleOnly ?? AuthService.instance.isGoogleOnly;

    return Scaffold(
      body: StatusBarCover(child: ListView(
        padding: const EdgeInsets.only(bottom: 34),
        children: [
          const AvatarHeader(PersonAvatar()),
          const SizedBox(height: 8),
          Text(_name.isEmpty ? tr('Your account') : _name,
              textAlign: TextAlign.center, style: look.title(27)),
          const SizedBox(height: 4),
          Text(email, textAlign: TextAlign.center, style: look.small()),
          const SizedBox(height: 20),
          SettingRow(
              icon: Icons.edit_rounded,
              title: tr('Name'),
              subtitle: _name,
              onTap: () async {
                final name = await editName(context, _name);
                if (name != null && mounted) setState(() => _name = name);
              }),
          SettingRow(
              icon: Icons.lock_rounded,
              title: googleOnly ? tr('Set a password') : tr('Change password'),
              subtitle: googleOnly ? tr('To also sign in with your email') : null,
              onTap: () async {
                if (googleOnly) {
                  await Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                          builder: (_) => const SetPasswordScreen()));
                  if (mounted) setState(() {});
                } else {
                  Navigator.pushNamed(context, AppRoutes.changePassword);
                }
              }),
          SettingRow(
              icon: Icons.logout_rounded,
              title: tr('Sign out'),
              danger: true,
              onTap: _signOut),
        ],
      )),
    );
  }
}
