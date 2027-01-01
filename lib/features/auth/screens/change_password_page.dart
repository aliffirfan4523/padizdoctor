import '../../../core/l10n/tr.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/look_widgets.dart';
import '../../user/services/user_service.dart';
import 'forgot_password_screen.dart';

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _again = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _again.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    String result;
    try {
      result = await UserService().updatePassword(_current.text, _new.text);
    } catch (_) {
      result = tr('The password could not be changed. Try again.');
    }
    if (!mounted) return;
    if (result == 'Password updated successfully!') {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tr('Password changed'))));
      Navigator.pop(context);
    } else {
      setState(() {
        _busy = false;
        _error = result.replaceFirst('Error: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: FormPage(
          title: tr('Change password'),
          children: [
            LookField(
                label: tr('Current password'),
                hint: tr('Your password'),
                controller: _current,
                password: true,
                enabled: !_busy,
                error: _error,
                validator: (v) =>
                    (v ?? '').isEmpty ? tr('Enter your current password.') : null),
            LookField(
                label: tr('New password'),
                hint: tr('New password'),
                helper: tr('At least 6 characters.'),
                controller: _new,
                password: true,
                enabled: !_busy,
                validator: checkNewPassword),
            LookField(
                label: tr('New password again'),
                hint: tr('Same password'),
                controller: _again,
                password: true,
                enabled: !_busy,
                onSubmitted: _save,
                validator: (v) =>
                    v == _new.text ? null : tr('The passwords are not the same.')),
            TextLink(tr('Forgot password?'),
                onTap: _busy
                    ? null
                    : () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                            builder: (_) => ForgotPasswordScreen(
                                email:
                                    FirebaseAuth.instance.currentUser?.email ??
                                        '')))),
          ],
          footer: [
            const SizedBox(height: 16),
            BigButton(_busy ? tr('Saving…') : tr('Save password'),
                onTap: _busy ? null : _save),
          ],
        ),
      );
}
